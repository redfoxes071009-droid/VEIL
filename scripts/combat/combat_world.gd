class_name CombatWorld
extends Node2D
## 전투 화면 (640×360 픽셀 좌표). 유닛·피해 계산·지형·목표(단말·출구)를 관리합니다.
## 실제 게임에서는 _physics_process 가, 테스트에서는 simulate() 를 직접 호출해 진행합니다.

signal battle_finished(won: bool)
signal message(text_key: String)
signal objective_changed(text_key: String)

const SIZE := Vector2(640, 360)
const DEF_K := 1000.0            ## 방어 공식: 피해 × K / (K + 방어력)
const MISS_CHANCE := 0.5         ## 실명 시 빗나감 확률
const RESIST_DOWN_MULT := 1.2
const CONTAM_BASIC := 3.0
const CONTAM_SKILL := 5.0
const CONTAM_HIT := 3.0
const CONTAM_HIT_TANK := 6.0
const INTERACT_DIST := 22.0

enum State { RUNNING, WON, LOST }

var state := State.RUNNING
var auto_process := true
var units: Array[Unit] = []
var leader: Unit
var party: Array[Unit] = []      ## [J, 라, 스테이지, 페이즈]
var obstacles: Array[Rect2] = []
var terminal_pos := Vector2(430, 80)
var terminal_done := false
var exit_rect := Rect2(606, 150, 26, 60)
var rng := RandomNumberGenerator.new()
var boss: Unit                   ## 보스 스테이지의 보스 (HUD 체력 막대)
var elapsed := 0.0               ## 전투 경과 시간 (별 조건)
var hard_limit := 0.0            ## 0보다 크면 이 시간이 지나면 전투 종료 (위기 대응)
var boss_damage := 0.0           ## 보스에게 준 피해 합 (위기 대응 점수)
var breaks := 0                  ## 이번 전투에서 격파한 횟수
## 캐릭터별 육성 보너스 (Growth.mods). setup_stage 전에 넣으면 적용됩니다.
var mods := {}
var _astar: AStarGrid2D
const CELL := 8.0
const PATH_MARGIN := 7.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	if auto_process and state == State.RUNNING and not get_tree().paused:
		simulate(delta)


## 기본 스테이지(프롤로그 1-1) 구성. levels: {id: 레벨}
## 기본 배치(1-1): 1구역 변이체 3 + 사수 1, 2구역(단말) 브루트 1 + 사수 2
const DEFAULT_ENEMIES := [["bite_mutant", 270, 150], ["bite_mutant", 285, 200], ["bite_mutant", 300, 175],
	["bite_gunner", 330, 120], ["bite_brute", 470, 110], ["bite_gunner", 520, 70], ["bite_gunner", 510, 200]]


func setup_stage(levels: Dictionary, seed_value: int = 0, stage: Dictionary = {}, order_in: Array = []) -> void:
	rng.seed = seed_value if seed_value != 0 else randi()
	hard_limit = float(stage.get("hard_limit", 0.0))
	apply_map(int(stage.get("map", 0)))
	var spawn := Vector2(140, 180)   # 왼쪽 HUD 카드에 가리지 않게
	var order: Array[StringName] = [&"j", &"ra", &"stage", &"phase"]
	if order_in.size() == 4:
		order.assign(order_in)
	for i in order.size():
		var d := Progression.load_character(order[i])
		var u := Unit.new()
		u.setup_character(d, levels.get(order[i], Progression.START_LEVEL), self)
		u.apply_mods(mods.get(String(order[i]), {}))
		u.position = spawn + [Vector2(0, 0), Vector2(16, -14), Vector2(-14, 16), Vector2(-10, -18)][i]
		if i == 0:
			u.controlled = true
			leader = u
		u.brain = UnitBrain.for_ally(maxi(0, i - 1))
		_add_unit(u)
		party.append(u)
	var mult: float = stage.get("enemy_mult", 1.0)
	var list: Array = stage.get("enemies", DEFAULT_ENEMIES)
	for e in list:
		var u := _spawn_enemy(StringName(e[0]), Vector2(e[1], e[2]))
		if EnemyDefs.get_def(u.enemy_kind).get("boss", false):
			boss = u
		if mult != 1.0:
			u.max_hp = u.max_hp * mult
			u.hp = u.max_hp
			u.base_atk = u.base_atk * mult
	objective_changed.emit("OBJ_TERMINAL")


func _spawn_enemy(kind: StringName, p: Vector2) -> Unit:
	var e := Unit.new()
	e.setup_enemy(kind, self)
	e.position = p
	e.brain = UnitBrain.for_enemy()
	_add_unit(e)
	return e


## 전투 맵 배치 (StageDefs.MAPS): 장애물 · 단말 · 출구, 길찾기 격자.
func apply_map(index: int) -> void:
	_map_index = clampi(index, 0, StageDefs.MAPS.size() - 1)
	_floor = null
	var m: Dictionary = StageDefs.MAPS[clampi(index, 0, StageDefs.MAPS.size() - 1)]
	obstacles.clear()
	for o in m.obstacles:
		obstacles.append(Rect2(o[0], o[1], o[2], o[3]))
	terminal_pos = Vector2(m.terminal[0], m.terminal[1])
	exit_rect = Rect2(m.exit[0], m.exit[1], m.exit[2], m.exit[3])
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, int(SIZE.x / CELL), int(SIZE.y / CELL))
	_astar.cell_size = Vector2(CELL, CELL)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for r in obstacles:
		var g := r.grow(PATH_MARGIN)
		for cx in range(int(g.position.x / CELL), int(ceil(g.end.x / CELL))):
			for cy in range(int(g.position.y / CELL), int(ceil(g.end.y / CELL))):
				if _astar.is_in_boundsv(Vector2i(cx, cy)):
					_astar.set_point_solid(Vector2i(cx, cy))


## 장애물에 막히면 길찾기로 다음 경유점을, 아니면 목표를 그대로 돌려줍니다.
func next_waypoint(from: Vector2, to: Vector2) -> Vector2:
	if _astar == null or _segment_clear(from, to):
		return to
	var a := _free_cell_near(from)
	var b := _free_cell_near(to)
	if a.x < 0 or b.x < 0:
		return to
	var path := _astar.get_point_path(a, b)
	if path.is_empty():
		return to
	# 경로 위에서 지금 위치에서 곧게 보이는 가장 먼 점으로 (지그재그 · 벽 앞 왕복 방지)
	var half := Vector2(CELL, CELL) * 0.5
	var best: Vector2 = path[0] + half
	for i in range(path.size()):
		var wp: Vector2 = path[i] + half
		if _segment_clear(from, wp):
			best = wp
		elif i > 0:
			break
	return best


## 막힌 칸이면 실제 위치에서 가장 가까운 빈 칸 (반경 4칸 안, 없으면 (-1, -1)).
func _free_cell_near(p: Vector2) -> Vector2i:
	var c := _cell(p)
	if not _astar.is_point_solid(c):
		return c
	var best := Vector2i(-1, -1)
	var bd := INF
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var n := c + Vector2i(dx, dy)
			if _astar.is_in_boundsv(n) and not _astar.is_point_solid(n):
				var d := (Vector2(n) * CELL + Vector2(CELL, CELL) * 0.5).distance_squared_to(p)
				if d < bd:
					bd = d
					best = n
	return best


func _cell(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / CELL), 0, int(SIZE.x / CELL) - 1), clampi(int(p.y / CELL), 0, int(SIZE.y / CELL) - 1))


func _segment_clear(a: Vector2, b: Vector2) -> bool:
	for r in obstacles:
		# 여유 폭(margin) 안에 서 있으면 실제 벽 크기로만 검사 (벽 옆에서 빠져나갈 수 있게)
		var g := r.grow(PATH_MARGIN - 2)
		if g.has_point(a):
			g = r.grow(1)
			if g.has_point(a):
				continue
		if g.has_point(b):
			return false
		var c1 := g.position
		var c2 := Vector2(g.end.x, g.position.y)
		var c3 := g.end
		var c4 := Vector2(g.position.x, g.end.y)
		if Geometry2D.segment_intersects_segment(a, b, c1, c2) != null or Geometry2D.segment_intersects_segment(a, b, c2, c3) != null \
				or Geometry2D.segment_intersects_segment(a, b, c3, c4) != null or Geometry2D.segment_intersects_segment(a, b, c4, c1) != null:
			return false
	return true


func _add_unit(u: Unit) -> void:
	units.append(u)
	add_child(u)
	u.died.connect(_on_unit_died)


func simulate(delta: float) -> void:
	if state != State.RUNNING:
		return
	elapsed += delta
	if hard_limit > 0.0 and elapsed >= hard_limit:
		message.emit("MSG_TIME_UP")
		_finish(false)
		return
	for u in units:
		u.tick(delta)
	_separate()
	if leader and leader.alive and terminal_done and exit_rect.has_point(leader.position):
		_finish(true)


## 별 조건 제한 시간 (초): 보스 240, 그 외 150
func time_limit() -> float:
	return 240.0 if boss else 150.0


func any_ally_down() -> bool:
	for u in party:
		if not u.alive:
			return true
	return false


## 이번 전투의 별 (승리했을 때): 1 클리어 + 1 아무도 쓰러지지 않음 + 1 제한 시간 안
func stars_earned() -> int:
	if state != State.WON:
		return 0
	return 1 + (0 if any_ally_down() else 1) + (1 if elapsed <= time_limit() else 0)


signal leader_changed(new_leader: Unit)

## 지휘 중인 캐릭터가 쓰러지면 살아 있는 다음 캐릭터가 지휘를 넘겨받습니다 (전원 쓰러지면 패배).
func _on_unit_died(u: Unit) -> void:
	if u.team != Unit.Team.PLAYER:
		return
	var next: Unit = null
	for a in party:
		if a.alive:
			next = a
			break
	if next == null:
		message.emit("MSG_PARTY_DOWN")
		_finish(false)
		return
	if u == leader:
		var was_controlled := u.controlled
		u.controlled = false
		leader = next
		next.controlled = was_controlled
		message.emit("MSG_LEADER_DOWN")
		leader_changed.emit(next)


func _finish(won: bool) -> void:
	if state != State.RUNNING:
		return
	state = State.WON if won else State.LOST
	battle_finished.emit(won)


# ---------- 조회 ----------

func allies() -> Array[Unit]:
	return party


func enemies() -> Array[Unit]:
	var out: Array[Unit] = []
	for u in units:
		if u.team == Unit.Team.ENEMY and u.alive:
			out.append(u)
	return out


func enemies_in_radius(p: Vector2, r: float) -> Array[Unit]:
	var out: Array[Unit] = []
	for e in enemies():
		if e.position.distance_to(p) <= r + e.radius:
			out.append(e)
	return out


func enemies_near_segment(a: Vector2, b: Vector2, half_width: float) -> Array[Unit]:
	var out: Array[Unit] = []
	for e in enemies():
		var q := Geometry2D.get_closest_point_to_segment(e.position, a, b)
		if q.distance_to(e.position) <= half_width + e.radius:
			out.append(e)
	return out


func nearest_enemy(u: Unit, max_dist: float) -> Unit:
	return nearest_enemy_to_point(u.position, max_dist)


func nearest_enemy_to_point(p: Vector2, max_dist: float) -> Unit:
	var best: Unit = null
	var bd := max_dist
	for e in enemies():
		var d := e.position.distance_to(p)
		if d <= bd:
			bd = d
			best = e
	return best


func nearest_targetable_player(p: Vector2, max_dist: float) -> Unit:
	var best: Unit = null
	var bd := max_dist
	for a in party:
		if a.is_targetable():
			var d := a.position.distance_to(p)
			if d <= bd:
				bd = d
				best = a
	return best


# ---------- 피해 ----------

## opts: bonus_flat, ignore_def, no_crit, no_contam, skill, basic
func deal_damage(src: Unit, dst: Unit, mult: float, opts: Dictionary = {}) -> float:
	if dst == null or not dst.alive or not src.alive and src.team == Unit.Team.ENEMY:
		return 0.0
	if src.has_status(Status.BLIND) and rng.randf() < MISS_CHANCE:
		spawn_fx(&"text", dst.position + Vector2(0, -14), {"text": "MISS", "color": Color("#B0B8C0")})
		return 0.0
	var raw: float = src.atk() * mult + opts.get("bonus_flat", 0.0)
	var defense := 0.0 if opts.get("ignore_def", false) else dst.def()
	var dmg := raw * DEF_K / (DEF_K + maxf(0.0, defense))
	if src.kit:
		dmg *= src.kit.damage_mult(src.element)
	if dst.has_status(Status.RESIST_DOWN):
		dmg *= RESIST_DOWN_MULT
	var crit := false
	if not opts.get("no_crit", false) and rng.randf() * 100.0 < src.effective_crit_rate():
		crit = true
		dmg *= 1.0 + src.crit_dmg / 100.0
	dmg *= rng.randf_range(0.95, 1.05)
	if src.team == Unit.Team.PLAYER and opts.get("skill", false):
		dmg *= 1.0 + src.skill_dmg
	if dst.cores_max > 0:
		dmg *= _core_hit(src, dst, opts)
		if dst.has_status(Status.BROKEN):
			dmg *= 1.0 + src.break_dmg
	var dealt := dst.take_damage(dmg)
	if dst == boss and src and src.team == Unit.Team.PLAYER:
		boss_damage += maxf(dealt, 0.0)
	if dealt <= 0.0:
		return 0.0
	if src.team == Unit.Team.PLAYER and not opts.get("no_contam", false):
		src.add_contamination(CONTAM_SKILL if opts.get("skill", false) else CONTAM_BASIC)
	if dst.team == Unit.Team.PLAYER:
		var tank := dst.data and dst.data.role == CharacterData.Role.TANK
		dst.add_contamination(CONTAM_HIT_TANK if tank else CONTAM_HIT)
	if dst.brain and dst.brain.is_enemy:
		dst.brain.wake(dst)
	var col := CharacterData.element_color(src.element) if src.team == Unit.Team.PLAYER else Color("#FF6B6B")
	sfx("hit", -10.0 if not crit else -5.0, 0.07)
	spawn_fx(&"text", dst.position + Vector2(rng.randf_range(-4, 4), -14),
		{"text": str(int(dealt)) + ("!" if crit else ""), "color": col, "size": 9 if crit else 7})
	return dealt


# ---------- 코어 격파 ----------
const CORE_ARMOR := 0.6        ## 코어가 남아 있을 때 받는 피해 배율
const BREAK_TAKEN := 1.5       ## 격파 중 받는 피해 배율
const BREAK_TIME := 5.0
const BREAK_TIME_BOSS := 4.0

## 스킬(궁극기 포함) 피해가 코어를 깹니다. 같은 적은 0.5초에 한 번. 피해 배율을 돌려줍니다.
func _core_hit(src: Unit, dst: Unit, opts: Dictionary) -> float:
	if dst.has_status(Status.BROKEN):
		return BREAK_TAKEN
	if dst.cores > 0 and opts.get("skill", false) and src.team == Unit.Team.PLAYER and dst.core_cd <= 0.0:
		var n := 2 if src.ult_window > 0.0 else 1
		dst.cores = maxi(0, dst.cores - n)
		dst.core_cd = 0.5
		spawn_fx(&"text", dst.position + Vector2(0, -24), {"text": "CORE -%d" % n, "color": Color("#FF9A2E"), "size": 7})
		if dst.cores <= 0:
			var boss_unit: bool = EnemyDefs.get_def(dst.enemy_kind).get("boss", false)
			dst.add_status(Status.BROKEN, BREAK_TIME_BOSS if boss_unit else BREAK_TIME)
			spawn_fx(&"burst", dst.position, {"radius": dst.radius * 2.5, "color": Color("#B98CFF")})
			spawn_fx(&"text", dst.position + Vector2(0, -30), {"text": "BREAK!", "color": Color("#C9A2FF"), "size": 10})
			message.emit("MSG_CORE_BREAK")
			sfx("ult", -10.0)
			breaks += 1
			return BREAK_TAKEN
	return CORE_ARMOR if dst.cores > 0 else 1.0


# ---------- 이동·지형 ----------

func move_unit(u: Unit, delta_vec: Vector2) -> void:
	var p := u.position + delta_vec
	p.x = clampf(p.x, u.radius, SIZE.x - u.radius)
	p.y = clampf(p.y, u.radius + 8, SIZE.y - u.radius)
	var blockers := obstacles.duplicate()
	if not terminal_done:
		blockers.append(exit_rect)
	for r in blockers:
		p = _push_out(p, u.radius, r)
	u.position = p


static func _push_out(p: Vector2, r: float, rect: Rect2) -> Vector2:
	var q := Vector2(clampf(p.x, rect.position.x, rect.end.x), clampf(p.y, rect.position.y, rect.end.y))
	var d := p - q
	if d.length_squared() >= r * r:
		return p
	if d == Vector2.ZERO:
		# 사각형 안쪽: 가장 가까운 변으로 밀어냄
		var left := p.x - rect.position.x
		var right := rect.end.x - p.x
		var top := p.y - rect.position.y
		var bottom := rect.end.y - p.y
		var m := minf(minf(left, right), minf(top, bottom))
		if m == left: return Vector2(rect.position.x - r, p.y)
		if m == right: return Vector2(rect.end.x + r, p.y)
		if m == top: return Vector2(p.x, rect.position.y - r)
		return Vector2(p.x, rect.end.y + r)
	return q + d.normalized() * r


func _separate() -> void:
	for i in units.size():
		var a := units[i]
		if not a.alive:
			continue
		for j in range(i + 1, units.size()):
			var b := units[j]
			if not b.alive:
				continue
			var d := b.position - a.position
			var min_d := a.radius + b.radius
			var l := d.length()
			if l < min_d and l > 0.01:
				var push := d / l * (min_d - l) * 0.5
				move_unit(a, -push)
				move_unit(b, push)


# ---------- 상호작용 ----------

func can_interact(u: Unit) -> bool:
	return not terminal_done and u.alive and u.position.distance_to(terminal_pos) <= INTERACT_DIST


func interact(u: Unit) -> bool:
	if not can_interact(u):
		return false
	terminal_done = true
	sfx("terminal")
	message.emit("MSG_TERMINAL")
	objective_changed.emit("OBJ_EXIT")
	queue_redraw()
	return true


## 효과음 (AudioManager 가 없으면 조용히 넘어감 — 테스트용 단독 실행 포함)
func sfx(name: String, db: float = 0.0, gap: float = 0.05) -> void:
	if is_inside_tree() and has_node("/root/AudioManager"):
		get_node("/root/AudioManager").play(name, db, gap)


func spawn_fx(kind: StringName, pos: Vector2, params: Dictionary) -> void:
	if not is_inside_tree():
		return
	var fx := CombatFx.new()
	fx.kind = kind
	fx.params = params
	fx.position = pos
	fx.z_index = 10
	add_child(fx)


var _floor: Texture2D
var _map_index := 0

func _draw() -> void:
	if _floor == null:
		_floor = load("res://assets/battle/floor_%d.png" % _map_index)
	draw_texture(_floor, Vector2.ZERO)
	for r in obstacles:
		draw_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.35))
		draw_rect(r, Color("#2A333E"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y - 5)), Color("#3A4552"))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2)), Color("#55626F"))
		draw_rect(r, Color("#151B22"), false, 1.0)
		if r.size.x >= 40:
			var x := r.position.x + 4
			while x < r.end.x - 8:
				draw_colored_polygon(PackedVector2Array([Vector2(x, r.end.y - 4), Vector2(x + 4, r.end.y - 4), Vector2(x + 7, r.end.y - 1), Vector2(x + 3, r.end.y - 1)]), Color("#6B5A1C"))
				x += 9
	var tc := Color("#B6FF3B") if not terminal_done else Color("#4A5560")
	var t0 := terminal_pos
	if not terminal_done:
		draw_circle(t0, 14, Color(tc, 0.08))
		draw_circle(t0, 9, Color(tc, 0.10))
	draw_rect(Rect2(t0 - Vector2(7, 9), Vector2(14, 16)), Color("#1C242D"))
	draw_rect(Rect2(t0 - Vector2(7, 9), Vector2(14, 16)), Color("#0A0E12"), false, 1.0)
	draw_rect(Rect2(t0 - Vector2(5, 7), Vector2(10, 6)), tc)
	draw_rect(Rect2(t0 + Vector2(-5, 1), Vector2(10, 1)), Color(tc, 0.6))
	draw_rect(Rect2(t0 + Vector2(-5, 3), Vector2(6, 1)), Color(tc, 0.4))
	var ec := Color("#3FE0C8") if terminal_done else Color("#E5484D")
	draw_rect(exit_rect, Color(ec, 0.12 if terminal_done else 0.08))
	draw_rect(exit_rect, ec, false, 1.0)
	var mid := exit_rect.get_center()
	for k in 3:
		var ax := mid.x - 6 + k * 5
		draw_polyline(PackedVector2Array([Vector2(ax, mid.y - 4), Vector2(ax + 3, mid.y), Vector2(ax, mid.y + 4)]), Color(ec, 0.5 + 0.15 * k), 1.0)
