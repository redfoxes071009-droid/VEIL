class_name Unit
extends Node2D
## 전투 유닛 (아군 캐릭터와 적 공통). 로직은 CombatWorld.simulate() 가 매 프레임 tick() 으로 진행합니다.
## 그래픽은 임시 픽셀 도형입니다 (최종 픽셀 아트 스프라이트로 교체 예정).

signal died(unit: Unit)

enum Team { PLAYER, ENEMY }

const ULT_COST := 100.0
const DOWNED_FADE := 0.35

var world: CombatWorld
var team: int = Team.PLAYER
var data: CharacterData          ## 아군만
var enemy_kind: StringName       ## 적만
var display_name := ""
var level := 1
var element := 0

var max_hp := 1.0
var hp := 1.0
var base_atk := 1.0
var base_def := 0.0
var crit_rate := 0.0             ## %
var crit_dmg := 50.0             ## %
var base_move := 60.0
var base_range := 20.0
var attack_interval := 1.0
var basic_mult := 1.0
var radius := 6.0
var color_main := Color.WHITE
var color_sub := Color.GRAY

var contamination := 0.0         ## 오염도 = 궁극기 게이지 (0~100). 세계관의 변이와 무관한 전투 자원.
var skill_cd := 0.0
var ult_cd := 0.0
var attack_cd := 0.0
var statuses := {}               ## StringName -> {"t": 남은 초, ...}
var alive := true
var controlled := false
var auto_skills := false         ## 동료 스킬 자동 사용
var facing := Vector2.RIGHT
var target: Unit
var kit: SkillKit
var brain: RefCounted
var downed_time := 0.0


func setup_character(d: CharacterData, lvl: int, w: CombatWorld) -> void:
	world = w
	data = d
	team = Team.PLAYER
	level = lvl
	display_name = d.display_name
	element = d.element
	var s := Progression.stats_at(d, lvl)
	max_hp = s.hp
	hp = max_hp
	base_atk = s.atk
	base_def = s.def
	crit_rate = s.crit_rate
	crit_dmg = s.crit_dmg
	base_move = d.move_speed
	base_range = d.attack_range
	attack_interval = d.attack_interval
	basic_mult = d.basic_mult
	color_main = d.color_main
	color_sub = d.color_sub
	name = String(d.id)
	kit = SkillKit.create(self)


var skill_dmg := 0.0          ## 스킬 · 궁극기 피해 보너스 (Growth)
var break_dmg := 0.0          ## 격파 중인 적에게 주는 피해 보너스 (Growth)


## 각인 · 스킬 강화 · 동조 · 신뢰도 보너스 적용
func apply_mods(m: Dictionary) -> void:
	if m.is_empty():
		return
	max_hp *= 1.0 + float(m.get("hp_pct", 0.0))
	hp = max_hp
	base_atk *= 1.0 + float(m.get("atk_pct", 0.0))
	base_def *= 1.0 + float(m.get("def_pct", 0.0))
	crit_rate += float(m.get("crit_rate", 0.0))
	crit_dmg += float(m.get("crit_dmg", 0.0))
	skill_dmg = float(m.get("skill_dmg", 0.0))
	break_dmg = float(m.get("break_dmg", 0.0))


## 코어 (정예 · 보스): 코어가 남아 있으면 받는 피해가 줄고, 스킬로 모두 깨면 격파(행동 불가 · 받는 피해 증가)
var cores_max := 0
var cores := 0
var core_cd := 0.0
var ult_window := 0.0          ## 궁극기 직후: 코어를 2개씩 깸


func setup_enemy(kind: StringName, w: CombatWorld) -> void:
	world = w
	team = Team.ENEMY
	enemy_kind = kind
	var e: Dictionary = EnemyDefs.get_def(kind)
	cores_max = int(e.get("cores", 0))
	cores = cores_max
	display_name = tr(e.name_key)
	element = e.element
	max_hp = e.hp
	hp = max_hp
	base_atk = e.atk
	base_def = e.def
	crit_rate = 5.0
	base_move = e.speed
	base_range = e.range
	attack_interval = e.interval
	radius = e.radius
	color_main = e.color
	color_sub = e.color.darkened(0.4)


# ---------- 상태 ----------

func has_status(s: StringName) -> bool:
	return statuses.has(s)


func add_status(s: StringName, duration: float, extra: Dictionary = {}) -> void:
	var entry: Dictionary = statuses.get(s, {})
	entry["t"] = maxf(duration, entry.get("t", 0.0))
	entry.merge(extra, true)
	statuses[s] = entry


func remove_status(s: StringName) -> void:
	statuses.erase(s)


func _sum(table: Dictionary) -> float:
	var total := 0.0
	for s in statuses:
		total += table.get(s, 0.0)
	return total


func move_speed() -> float:
	if has_status(Status.ROOT) or has_status(Status.BROKEN):
		return 0.0
	return base_move * maxf(0.2, 1.0 + _sum(Status.MOVE))


func attack_speed_mult() -> float:
	var m := 1.0 + _sum(Status.ATTACK_SPEED)
	if kit:
		m += kit.attack_speed_bonus()
	return m


func atk() -> float:
	return base_atk * (1.0 + _sum(Status.ATK))


func def() -> float:
	return base_def * (1.0 + _sum(Status.DEF))


func attack_range() -> float:
	return base_range + (kit.range_bonus() if kit else 0.0)


func effective_crit_rate() -> float:
	return crit_rate + (kit.crit_bonus() if kit else 0.0)


func is_targetable() -> bool:
	return alive and not has_status(Status.STEALTH)


func hp_ratio() -> float:
	return hp / max_hp


# ---------- 피해·회복 ----------

## 실제로 깎인 HP를 돌려줍니다. 보호막이 먼저 흡수합니다.
func take_damage(amount: float) -> float:
	if not alive or has_status(Status.DODGE):
		return 0.0
	if has_status(Status.SHIELD):
		var sh: Dictionary = statuses[Status.SHIELD]
		var absorbed := minf(sh.get("amount", 0.0), amount)
		sh["amount"] = sh.get("amount", 0.0) - absorbed
		amount -= absorbed
		if sh["amount"] <= 0.0:
			remove_status(Status.SHIELD)
	hp -= amount
	if kit:
		kit.on_damaged(amount)
	if hp <= 0.0:
		hp = 0.0
		_die()
	queue_redraw()
	return amount


func heal(amount: float) -> void:
	if not alive:
		return
	hp = minf(max_hp, hp + amount)
	queue_redraw()


func revive(fraction: float) -> void:
	alive = true
	hp = max_hp * fraction
	downed_time = 0.0
	modulate.a = 1.0
	queue_redraw()


func add_contamination(v: float) -> void:
	if team == Team.PLAYER and alive:
		contamination = clampf(contamination + v, 0.0, ULT_COST)


func _die() -> void:
	alive = false
	if world and team == Team.ENEMY:
		world.sfx("enemy_down", -6.0)
	statuses.clear()
	modulate.a = DOWNED_FADE
	died.emit(self)


# ---------- 행동 ----------

func can_use_skill() -> bool:
	return kit != null and kit.can_skill()


## 궁극기: 오염도 100% + 쿨타임 0 (사용자 결정 11/8). 라는 쓰러져 있어도 사용 가능.
func can_use_ult() -> bool:
	if kit == null or contamination < ULT_COST or ult_cd > 0.0:
		return false
	return alive or kit.can_ult_while_downed()


func use_skill(hold: bool = false, aim: Vector2 = Vector2.INF) -> bool:
	if not can_use_skill():
		return false
	var ok := kit.use_skill(hold, _aim_or_default(aim))
	if ok and world:
		world.sfx("skill", -6.0)
	return ok


func use_ult(aim: Vector2 = Vector2.INF) -> bool:
	if not can_use_ult():
		return false
	var ok := kit.use_ult(_aim_or_default(aim))
	if ok:
		ult_window = 2.0
	if ok and world:
		world.sfx("ult", -2.0)
	if ok:
		contamination = 0.0
		ult_cd = data.ult_cooldown
	return ok


func _aim_or_default(aim: Vector2) -> Vector2:
	if aim != Vector2.INF:
		return aim
	if target and target.alive:
		return target.position
	return position + facing * 40.0


func try_basic_attack() -> void:
	if attack_cd > 0.0 or target == null or not target.alive or has_status(Status.BROKEN):
		return
	if position.distance_to(target.position) > attack_range() + target.radius:
		return
	facing = (target.position - position).normalized()
	attack_cd = attack_interval / attack_speed_mult()
	var bonus := kit.basic_bonus_flat() if kit else 0.0
	var dealt: float = world.deal_damage(self, target, basic_mult, {"bonus_flat": bonus, "basic": true})
	world.spawn_fx(&"tracer" if attack_range() > 40 else &"slash", position, {"to": target.position, "color": color_main})
	if dealt > 0.0 and kit:
		kit.on_basic_hit(target)


func dodge(dir: Vector2) -> void:
	if has_status(Status.DODGE) or has_status(Status.ROOT):
		return
	add_status(Status.DODGE, 0.25, {"dir": dir.normalized()})


func tick(delta: float) -> void:
	if not alive:
		downed_time += delta
		if kit:
			kit.tick_downed(delta)
		return
	skill_cd = maxf(0.0, skill_cd - delta)
	ult_cd = maxf(0.0, ult_cd - delta)
	core_cd = maxf(0.0, core_cd - delta)
	ult_window = maxf(0.0, ult_window - delta)
	if cores_max > 0 and cores <= 0 and not has_status(Status.BROKEN):
		cores = cores_max      # 격파가 끝나면 코어 재생
	attack_cd = maxf(0.0, attack_cd - delta)
	for s in statuses.keys():
		statuses[s]["t"] -= delta
		if statuses[s]["t"] <= 0.0:
			statuses.erase(s)
			if kit:
				kit.on_status_ended(s)
	if kit:
		kit.tick(delta)
	if has_status(Status.DODGE):
		world.move_unit(self, statuses[Status.DODGE]["dir"] * 260.0 * delta)
	elif not controlled and brain:
		brain.think(self, delta)
	modulate.a = 0.45 if has_status(Status.STEALTH) else 1.0
	queue_redraw()


func move_dir(dir: Vector2, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	dir = dir.normalized()
	facing = dir
	world.move_unit(self, dir * move_speed() * delta)


func move_toward_point(p: Vector2, delta: float, stop_dist: float = 2.0) -> void:
	if position.distance_to(p) > stop_dist:
		var wp: Vector2 = world.next_waypoint(position, p) if world else p
		move_dir(wp - position, delta)


# ---------- 그리기 ----------
## 아군: 캐릭터 얼굴 토큰(assets/characters/<id>/token.png, 속성색 테두리)
## 적: 종류별 실루엣 (변이체 가시 · 사수 헬멧+총 · 브루트 큰 몸 · 저격수 긴 총 · 방패병 방패 · 추적자 발톱 · 보스 왕관 표식)

static var _tokens := {}

func _token() -> Texture2D:
	if data == null:
		return null
	if not _tokens.has(data.id):
		var path := "res://assets/characters/%s/token.png" % data.id
		_tokens[data.id] = load(path) if ResourceLoader.exists(path) else null
	return _tokens[data.id]


func _draw() -> void:
	var r := radius
	draw_circle(Vector2(0, r * 0.9), r * 0.95, Color(0, 0, 0, 0.35))
	if team == Team.PLAYER:
		var tk := _token()
		var sz := r * 3.0
		if controlled:
			draw_arc(Vector2.ZERO, sz * 0.5 + 2.5, 0, TAU, 24, Color(1, 1, 1, 0.85), 1.0)
		if tk:
			draw_texture_rect(tk, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false)
		else:
			draw_circle(Vector2.ZERO, sz * 0.5, color_main)
		var f := facing.normalized() * (sz * 0.5 + 2.0)
		var side := Vector2(-facing.y, facing.x) * 1.6
		draw_colored_polygon(PackedVector2Array([f + facing * 2.0, f + side, f - side]), color_main)
		_hp_bar(sz * 0.5 + 4.0, Color("#7CFF6B"))
	else:
		_draw_enemy(r)
		_hp_bar(r * 1.3 + 4.0, Color("#E5484D"))
		_draw_cores(r * 1.3 + 9.0)
	if has_status(Status.ROOT):
		draw_arc(Vector2(0, r), r, 0, TAU, 12, Color("#9D7BFF"), 1.0)
	if has_status(Status.BLIND):
		draw_rect(Rect2(-3, -r * 1.6, 6, 1), Color("#FFC83D"))
	if has_status(Status.SHIELD):
		draw_arc(Vector2.ZERO, r * 1.6 + 2, 0, TAU, 20, Color("#FFE08A"), 1.0)


func _hp_bar(above: float, col: Color) -> void:
	var bw := 16.0 if radius < 10 else 26.0
	draw_rect(Rect2(-bw / 2 - 0.5, -above - 2.5, bw + 1, 3), Color(0, 0, 0, 0.75))
	draw_rect(Rect2(-bw / 2, -above - 2, bw * hp_ratio(), 2), col)


func _draw_enemy(r: float) -> void:
	var c := color_main
	var dark := c.darkened(0.5)
	var e: Dictionary = EnemyDefs.get_def(enemy_kind)
	var fx := 1.0 if facing.x >= 0 else -1.0
	var kind := String(enemy_kind)
	if kind.begins_with("boss"):
		draw_circle(Vector2.ZERO, r * 1.25, Color("#2A0E12"))
		draw_circle(Vector2.ZERO, r * 1.05, c)
		draw_arc(Vector2.ZERO, r * 1.25, 0, TAU, 28, Color("#FF4D5E"), 1.2)
		draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.5, -r * 1.35), Vector2(-r * 0.25, -r * 1.75), Vector2(0, -r * 1.4),
			Vector2(r * 0.25, -r * 1.75), Vector2(r * 0.5, -r * 1.35)]), Color("#FFD24A"))
		draw_circle(Vector2(r * 0.35 * fx, -r * 0.2), r * 0.18, Color("#FFEEEE"))
		if e.style == "ranged":
			draw_line(Vector2(0, 0), Vector2(r * 1.8 * fx, -r * 0.1), Color("#D0D4DA"), 2.0)
		return
	match kind:
		"bite_mutant", "mutant_stalker":
			var pts := PackedVector2Array()
			var spikes := 7 if kind == "bite_mutant" else 5
			for i in spikes * 2:
				var a := TAU * i / (spikes * 2) - PI / 2
				var rr := r * (1.2 if i % 2 == 0 else 0.75)
				pts.append(Vector2(cos(a), sin(a)) * rr)
			draw_colored_polygon(pts, dark)
			draw_circle(Vector2.ZERO, r * 0.7, c)
			draw_circle(Vector2(r * 0.3 * fx, -r * 0.15), r * 0.16, Color("#FFF2A8"))
			if kind == "mutant_stalker":
				for k in [-1, 1]:
					draw_line(Vector2(r * 0.6 * fx, r * 0.2 * k), Vector2(r * 1.3 * fx, r * 0.5 * k), Color("#E8D8FF"), 1.0)
		"bite_brute":
			draw_rect(Rect2(-r, -r * 0.9, r * 2, r * 1.9), dark)
			draw_rect(Rect2(-r * 0.8, -r * 0.75, r * 1.6, r * 1.6), c)
			draw_rect(Rect2(-r * 0.45, -r * 1.25, r * 0.9, r * 0.55), c.lightened(0.15))
			draw_rect(Rect2(r * 0.1 * fx - r * 0.12, -r * 1.1, r * 0.24, r * 0.16), Color("#FFEEEE"))
		"bite_shield":
			draw_circle(Vector2.ZERO, r * 0.9, c)
			draw_circle(Vector2(0, -r * 0.6), r * 0.45, c.lightened(0.2))
			var sh := Rect2(r * 0.55 * fx - r * 0.25, -r * 1.1, r * 0.5, r * 2.2)
			draw_rect(sh, Color("#A7B4C2"))
			draw_rect(sh, Color("#2B3540"), false, 1.0)
		_:
			draw_circle(Vector2(0, r * 0.15), r * 0.85, c)
			draw_circle(Vector2(0, -r * 0.55), r * 0.55, dark)
			draw_rect(Rect2(-r * 0.5 + r * 0.15 * fx, -r * 0.62, r * 0.7, r * 0.18), Color("#9AF0FF"))
			var gun := r * (2.4 if kind == "bite_sniper" else 1.5)
			draw_line(Vector2(0, r * 0.2), Vector2(gun * fx, r * 0.05), Color("#D0D4DA"), 1.5)
			if kind == "bite_sniper" and target:
				draw_line(Vector2(gun * fx, r * 0.05), target.position - position, Color(1, 0.3, 0.3, 0.18), 1.0)



## 체력 막대 위 코어 마름모 (주황: 남은 코어 · 어두움: 깨진 코어), 격파 중에는 보라 「BREAK」
func _draw_cores(above: float) -> void:
	if cores_max <= 0:
		return
	if has_status(Status.BROKEN):
		var a := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 90.0)
		draw_string(ThemeDB.fallback_font, Vector2(-11, -above + 1), "BREAK", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.75, 0.55, 1.0, a))
		return
	var w := 5.0
	var x0 := -(cores_max - 1) * w * 0.5
	for i in cores_max:
		var c := Vector2(x0 + i * w, -above)
		var pts := PackedVector2Array([c + Vector2(0, -2.2), c + Vector2(1.8, 0), c + Vector2(0, 2.2), c + Vector2(-1.8, 0)])
		draw_colored_polygon(pts, Color("#FF9A2E") if i < cores else Color(0.25, 0.25, 0.28))
