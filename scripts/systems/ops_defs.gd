class_name OpsDefs
extends RefCounted
## 작전 허브의 메인 스토리 밖 전투 (무기미도의 「자원 구역」 · 「위기 대응」을 VEIL에 맞게).
##   자원 구역: 보급 창고(크레딧) · 각인 저장소(각인) · 기억 단편(오늘의 캐릭터 조각), 난이도 I~IV, 별 3개면 소탕
##   위기 대응: 주간 보스. 120초 안에 보스에게 준 피해 + 처치 보너스로 점수, 주간 최고 점수 단계별 보상
## 맵 · 적 배치는 메인 스토리 스테이지의 것을 다시 씁니다 (벽 위치에 맞는 배치).

const ZONES := {
	"RC": {"name": "OPS_ZONE_CREDIT", "desc": "OPS_ZONE_CREDIT_DESC", "from": "2-1", "color": "#F5C518"},
	"RE": {"name": "OPS_ZONE_ENGRAM", "desc": "OPS_ZONE_ENGRAM_DESC", "from": "2-3", "color": "#9D7BFF"},
	"RS": {"name": "OPS_ZONE_SHARD", "desc": "OPS_ZONE_SHARD_DESC", "from": "2-2", "color": "#29C4E8"},
}
## 난이도 I~IV: [먼저 깨야 할 스토리, 권장 레벨, 적 배율, 에너지]
const TIERS := [["1-3", 30, 1.1, 10], ["1-5", 45, 1.7, 14], ["2-6", 60, 2.4, 18], ["3-6", 80, 3.3, 22]]
const CREDIT := [40000, 80000, 130000, 200000]
const ENGRAM_ROLLS := [1, 2, 2, 3]
const ENGRAM_QUALITY := [0.1, 0.35, 0.6, 0.9]
const SHARDS := [3, 5, 7, 10]

const CRISIS := "W-1"
const CRISIS_LIMIT := 120.0
## 주간 점수 단계: [점수, 보상]
const CRISIS_TIERS := [
	[3000, {"crystal": 100, "credit": 50000}],
	[8000, {"crystal": 150, "credit": 80000}],
	[15000, {"crystal": 200, "engram_rolls": 1}],
	[25000, {"crystal": 300, "engram_rolls": 2}],
]

static var _cache := {}


static func is_ops(code: String) -> bool:
	return code == CRISIS or (code.length() == 4 and ZONES.has(code.substr(0, 2)) and code[2] == "-")


static func codes(zone: String) -> Array:
	return ["%s-1" % zone, "%s-2" % zone, "%s-3" % zone, "%s-4" % zone]


static func tier(code: String) -> int:
	return int(code.substr(3)) - 1


static func get_def(code: String) -> Dictionary:
	if _cache.has(code):
		return _cache[code]
	var d := {}
	if code == CRISIS:
		var src: Dictionary = StageDefs.STAGES["3-6"]
		d = {"type": "crisis", "title_key": "OPS_CRISIS", "desc_key": "OPS_CRISIS_DESC", "unlock": ["2-6"], "energy": 20,
			"rec_level": 70, "enemy_mult": 4.5, "reward_mult": 0.0, "map": 3, "boss": true, "hard_limit": CRISIS_LIMIT,
			"enemies": src.enemies}
	elif is_ops(code):
		var z: String = code.substr(0, 2)
		var t: Array = TIERS[tier(code)]
		var src: Dictionary = StageDefs.STAGES[ZONES[z].from]
		d = {"type": "resource", "zone": z, "title_key": ZONES[z].name, "desc_key": ZONES[z].desc, "unlock": [t[0]],
			"energy": t[3], "rec_level": t[1], "enemy_mult": t[2], "reward_mult": 0.0, "map": src.map, "enemies": src.enemies}
	_cache[code] = d
	return d


## 기억 단편 구역에서 오늘 조각을 주는 캐릭터 (날마다 바뀜)
static func shard_target(save: Node) -> StringName:
	return Progression.ROSTER[OfflineContent.today(save) % Progression.ROSTER.size()]


static func week(save: Node) -> int:
	return OfflineContent.today(save) / 7


## 저장 데이터 (없으면 만듦): {stars:{}, week, best, claimed:[]} — 주가 바뀌면 점수 · 수령 초기화
static func state(save: Node) -> Dictionary:
	if not save.data.has("ops"):
		save.data["ops"] = {"stars": {}, "week": -1, "best": 0, "claimed": []}
	var o: Dictionary = save.data.ops
	if int(o.get("week", -1)) != week(save):
		o.week = week(save)
		o.best = 0
		o.claimed = []
	return o


static func stars(save: Node, code: String) -> int:
	return int(state(save).stars.get(code, 0))


## 한 판 보상 (각인은 engram_rolls 로 · 실제 굴림은 SaveManager.clear_ops)
static func reward(save: Node, code: String) -> Dictionary:
	var d := get_def(code)
	var t := tier(code)
	var r := {"player_exp": 200 + 100 * t, "bp_xp": 40 + 20 * t}
	match String(d.get("zone", "")):
		"RC":
			r["credit"] = CREDIT[t]
		"RE":
			r["credit"] = 10000 * (t + 1)
			r["engram_rolls"] = ENGRAM_ROLLS[t]
			r["engram_quality"] = ENGRAM_QUALITY[t]
		"RS":
			r["credit"] = 10000 * (t + 1)
			r["shards"] = {String(shard_target(save)): SHARDS[t]}
	return r


## 위기 대응 점수: 보스에게 준 피해 / 10 + 처치하면 5000 + 남은 초 × 100
static func score(boss_damage: float, won: bool, remaining: float) -> int:
	return int(boss_damage / 10.0) + (5000 + int(maxf(remaining, 0.0) * 100.0) if won else 0)


static func crisis_claimable(save: Node, i: int) -> bool:
	var o := state(save)
	return int(o.best) >= int(CRISIS_TIERS[i][0]) and not (i in o.claimed)
