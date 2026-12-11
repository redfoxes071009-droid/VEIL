class_name UnitBrain
extends RefCounted
## 유닛 AI. 아군(역할별)과 적(BITE) 공통 진입점: think(unit, delta).

const FOLLOW_DIST := 26.0
const ALLY_AGGRO := 170.0
const ENEMY_WAKE := 120.0
const ENEMY_LEASH := 260.0

var is_enemy := false
var awake := false
var _offset := Vector2.ZERO
var _repick := 0.0


static func for_ally(slot: int) -> UnitBrain:
	var b := UnitBrain.new()
	b._offset = [Vector2(-18, -14), Vector2(-22, 14), Vector2(-34, 0)][slot % 3]
	return b


static func for_enemy() -> UnitBrain:
	var b := UnitBrain.new()
	b.is_enemy = true
	return b


func think(u: Unit, delta: float) -> void:
	if is_enemy:
		_think_enemy(u, delta)
	else:
		_think_ally(u, delta)


# ---------- 아군 ----------

func _think_ally(u: Unit, delta: float) -> void:
	var w := u.world
	var leader: Unit = w.leader
	_repick -= delta
	if _repick <= 0.0 or u.target == null or not u.target.alive:
		_repick = 0.5
		var anchor: Vector2 = leader.position if leader and leader.alive else u.position
		u.target = w.nearest_enemy_to_point(anchor, ALLY_AGGRO)
	if u.target == null:
		if u == leader:
			_advance_objective(u, delta)
		elif leader and leader.alive:
			u.move_toward_point(leader.position + _offset, delta, 6.0)
		return
	var d := u.position.distance_to(u.target.position)
	var want := u.attack_range() + u.target.radius - 2.0
	if u.data.range_type == CharacterData.AttackRange.RANGED:
		if d > want:
			u.move_toward_point(u.target.position, delta)
		elif d < want * 0.5:
			u.move_dir(u.position - u.target.position, delta)
	elif d > want:
		u.move_toward_point(u.target.position, delta)
	u.try_basic_attack()
	if u.auto_skills or (u == leader and not u.controlled):
		if u.can_use_ult() and u.kit.ai_wants_ult():
			u.use_ult()
		elif u.can_use_skill() and u.kit.ai_wants_skill():
			u.use_skill(false)


## 리더를 AI로 돌릴 때(자동 전투·테스트): 단말 → 출구 순서로 이동.
func _advance_objective(u: Unit, delta: float) -> void:
	var w := u.world
	if not w.terminal_done:
		if w.can_interact(u):
			w.interact(u)
		else:
			_path_to(u, w.terminal_pos + Vector2(0, 14), delta)
	else:
		_path_to(u, w.exit_rect.get_center(), delta)


## 목표로 이동 (길찾기는 CombatWorld 가 담당).
func _path_to(u: Unit, goal: Vector2, delta: float) -> void:
	u.move_toward_point(goal, delta)   # 장애물은 CombatWorld.next_waypoint(격자 길찾기)가 돌아갑니다


# ---------- 적 (BITE) ----------

func _think_enemy(u: Unit, delta: float) -> void:
	var w := u.world
	if u.has_status(Status.BROKEN):
		return
	if not awake:
		if w.nearest_targetable_player(u.position, ENEMY_WAKE) != null:
			wake(u)
		return
	_repick -= delta
	if _repick <= 0.0 or u.target == null or not u.target.is_targetable():
		_repick = 0.6
		u.target = w.nearest_targetable_player(u.position, ENEMY_LEASH)
	if u.target == null:
		return
	var e: Dictionary = EnemyDefs.get_def(u.enemy_kind)
	var d := u.position.distance_to(u.target.position)
	if e.style == "ranged":
		var keep: float = e.keep_distance
		if d > u.attack_range():
			u.move_toward_point(u.target.position, delta)
		elif d < keep * 0.7:
			u.move_dir(u.position - u.target.position, delta)
	elif d > u.attack_range() + u.target.radius - 1.0:
		u.move_toward_point(u.target.position, delta)
	u.try_basic_attack()
	if e.has("slam"):
		_boss_slam(u, e.slam, delta)


## 보스 광역기: 일정 간격으로 범위를 예고(붉은 원)한 뒤 그 안의 아군에게 피해.
var _slam_t := 4.0
var _slam_wind := -1.0
var _slam_at := Vector2.ZERO

func _boss_slam(u: Unit, s: Dictionary, delta: float) -> void:
	var w := u.world
	if _slam_wind >= 0.0:
		_slam_wind -= delta
		if _slam_wind < 0.0:
			for a in w.party:
				if a.is_targetable() and a.position.distance_to(_slam_at) <= float(s.radius) + a.radius:
					w.deal_damage(u, a, float(s.mult), {"skill": true})
			w.spawn_fx(&"burst", _slam_at, {"radius": float(s.radius), "color": Color("#FF4D5E")})
		return
	_slam_t -= delta
	if _slam_t <= 0.0 and u.target:
		_slam_t = float(s.interval)
		_slam_wind = float(s.windup)
		_slam_at = u.target.position if s.get("ranged", false) else u.position
		w.spawn_fx(&"ring", _slam_at, {"radius": float(s.radius) * 0.5, "color": Color("#FF4D5E")})
		w.sfx("warn", -4.0)
		w.spawn_fx(&"warn", _slam_at, {"radius": float(s.radius), "color": Color("#FF4D5E"), "life": float(s.windup)})


## 같은 무리의 적을 함께 깨웁니다.
func wake(u: Unit) -> void:
	if awake:
		return
	awake = true
	for other in u.world.enemies_in_radius(u.position, 90.0):
		if other.brain and not other.brain.awake:
			other.brain.wake(other)
