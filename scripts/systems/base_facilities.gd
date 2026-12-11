class_name BaseFacilities
extends RefCounted
## 건설 — 은신처 시설. 시간이 지나면 자원이 쌓이고, 들어가서 수령합니다 (게임을 꺼도 쌓임).
## 참고: 명일방주 기반시설(발전소 · 제조소 · 무역소), 리버스: 1999 황야, 무기미도 관리국 자원 생산.
## 시설마다 캐릭터 1명 배치: 속성이 맞으면 생산 +30%, 맞지 않아도 +10%. 정보실은 배치한 캐릭터의 조각을 만듭니다.
## 최대 12시간분까지 쌓이고, 레벨(1~3)을 올리면 생산량이 늘어납니다.

const CAP_HOURS := 12.0
const MAX_LEVEL := 3
const MATCH_BONUS := 0.3
const ANY_BONUS := 0.1

const FACILITIES := [
	{"id": "power", "name_key": "BASE_POWER", "desc_key": "BASE_POWER_DESC", "res": "energy",
		"per_hour": [6.0, 9.0, 12.0], "element": CharacterData.Element.CONDUCT, "upgrade": [40000, 100000]},
	{"id": "factory", "name_key": "BASE_FACTORY", "desc_key": "BASE_FACTORY_DESC", "res": "credit",
		"per_hour": [3000.0, 4500.0, 6500.0], "element": CharacterData.Element.RADIANCE, "upgrade": [40000, 100000]},
	{"id": "lab", "name_key": "BASE_LAB", "desc_key": "BASE_LAB_DESC", "res": "crystal",
		"per_hour": [4.0, 6.0, 9.0], "element": CharacterData.Element.VOID, "upgrade": [60000, 140000]},
	{"id": "intel", "name_key": "BASE_INTEL", "desc_key": "BASE_INTEL_DESC", "res": "shards",
		"per_hour": [0.25, 0.35, 0.5], "element": -1, "upgrade": [60000, 140000]},
]


static func get_facility(id: String) -> Dictionary:
	for f in FACILITIES:
		if f.id == id:
			return f
	return {}


static func state(save: Node, id: String) -> Dictionary:
	if not save.data.has("base"):
		save.data.base = {}
	if not save.data.base.has(id):
		save.data.base[id] = {"level": 1, "char": "", "t": save.now(), "acc": 0.0}
	return save.data.base[id]


static func total_level(save: Node) -> int:
	var n := 0
	for f in FACILITIES:
		n += int(state(save, f.id).level)
	return n


## 시간당 생산량 (배치 보너스 포함).
static func rate(save: Node, id: String) -> float:
	var f := get_facility(id)
	var s := state(save, id)
	var r: float = f.per_hour[int(s.level) - 1]
	if s.char != "":
		var d := Progression.load_character(StringName(s.char))
		r *= 1.0 + (MATCH_BONUS if int(f.element) == int(d.element) else ANY_BONUS)
	elif id == "intel":
		return 0.0     # 정보실은 배치한 캐릭터가 있어야 작동
	return r


## 지금 쌓인 양 (소수 포함, 12시간 상한).
static func stored(save: Node, id: String) -> float:
	var s := state(save, id)
	var hours := minf(CAP_HOURS, maxf(0.0, float(save.now() - int(s.t)) / 3600.0))
	return float(s.acc) + rate(save, id) * hours


static func stored_cap(save: Node, id: String) -> float:
	return rate(save, id) * CAP_HOURS


## 수령. 받은 정수량을 돌려줍니다 (0이면 받을 것 없음). 소수점 아래는 다음으로 넘깁니다.
static func collect(save: Node, id: String) -> int:
	var s := state(save, id)
	var total := stored(save, id)
	var n := int(floor(total))
	s.acc = total - n
	s.t = save.now()
	if n <= 0:
		save.save_game()
		return 0
	var f := get_facility(id)
	if f.res == "shards":
		save.grant({"shards": {s.char: n}})
	else:
		save.grant({f.res: n})
	Missions.track(save, "base", 1)
	return n


static func collect_all(save: Node) -> Dictionary:
	var out := {}
	for f in FACILITIES:
		var n := collect(save, f.id)
		if n > 0:
			out[f.id] = n
	return out


## 업그레이드. 실패 사유: "max", "credit"
static func upgrade(save: Node, id: String) -> String:
	var s := state(save, id)
	var lv := int(s.level)
	if lv >= MAX_LEVEL:
		return "max"
	var cost: int = get_facility(id).upgrade[lv - 1]
	# 올리기 전 쌓인 것을 먼저 정리해 생산량 변화가 소급되지 않게
	var before := stored(save, id)
	if not save.spend("credit", cost):
		return "credit"
	s.acc = before
	s.t = save.now()
	s.level = lv + 1
	save.save_game()
	save.changed.emit()
	return ""


static func upgrade_cost(save: Node, id: String) -> int:
	var lv := int(state(save, id).level)
	return -1 if lv >= MAX_LEVEL else int(get_facility(id).upgrade[lv - 1])


## 배치 (빈 문자열이면 해제). 다른 시설에 있던 캐릭터는 옮겨 옵니다.
static func assign(save: Node, id: String, char_id: String) -> void:
	var before := stored(save, id)
	for f in FACILITIES:
		var o := state(save, f.id)
		if f.id != id and o.char == char_id and char_id != "":
			o.acc = stored(save, f.id)
			o.t = save.now()
			o.char = ""
	var s := state(save, id)
	s.acc = before
	s.t = save.now()
	s.char = char_id
	save.save_game()
	save.changed.emit()


## 받을 것이 1 이상 쌓인 시설 수 (로비 알림 점).
static func ready_count(save: Node) -> int:
	if not save.is_loaded():
		return 0
	var n := 0
	for f in FACILITIES:
		if stored(save, f.id) >= 1.0:
			n += 1
	return n
