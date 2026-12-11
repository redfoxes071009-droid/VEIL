class_name Growth
extends RefCounted
## 캐릭터 육성 확장 (참고: 무기미도의 낙인 · 스킬 강화 · 족쇄 · 순응도).
## VEIL 설정에 맞춘 이름:
##  - 각인(Engram): 큐브 데이터를 새긴 장비. 캐릭터마다 3칸(1돌파부터), Lv 0~10, 세트 2개/3개 효과.
##    3돌파하면 그 캐릭터 전용 각인을 받습니다.
##  - 스킬 강화: Lv 1~5, 스킬 · 궁극기 피해 +8%/Lv (크레딧 + 조각)
##  - 동조: 같은 캐릭터 조각을 더 써서 1~5단계, 단계마다 능력치 (무기미도의 족쇄처럼 중복 획득의 쓰임새)
##  - 신뢰도: 0~100. 전투 참여 · 일일 상태 점검 · 면담으로 오르고 10%마다 보상, 30/60/90%에 능력치, 100%에 칭호
## 모든 보너스는 mods(save, id) 하나로 모여 전투(Unit.apply_mods)와 전투력에 들어갑니다.

const MAX_ENGRAM_LV := 10
const SLOTS := 3
const SLOT_BREAK := 1            ## 각인 칸이 열리는 돌파 단계 (무기미도: 2승급)
const MAX_SKILL_LV := 5
const MAX_SYNC := 5
const SYNC_COST := 10            ## 동조 1단계당 조각

## 주 능력치 종류와 희귀도별 기본값 (Lv 0). 레벨마다 +10%씩.
const MAIN_STATS := {
	"atk_pct": {"key": "GROW_STAT_ATK", "base": {3: 0.04, 4: 0.06, 5: 0.08}, "pct": true},
	"hp_pct": {"key": "GROW_STAT_HP", "base": {3: 0.05, 4: 0.07, 5: 0.10}, "pct": true},
	"def_pct": {"key": "GROW_STAT_DEF", "base": {3: 0.05, 4: 0.08, 5: 0.11}, "pct": true},
	"crit_rate": {"key": "GROW_STAT_CRIT", "base": {3: 2.0, 4: 3.0, 5: 4.0}, "pct": false},
	"crit_dmg": {"key": "GROW_STAT_CRIT_DMG", "base": {3: 5.0, 4: 8.0, 5: 11.0}, "pct": false},
}

## 세트: 2개 · 3개 효과
const SETS := {
	"shadow": {"name": "ENGRAM_SET_SHADOW", "two": {"atk_pct": 0.08}, "three": {"crit_dmg": 20.0}, "color": "#9D7BFF"},
	"bastion": {"name": "ENGRAM_SET_BASTION", "two": {"hp_pct": 0.10}, "three": {"def_pct": 0.15}, "color": "#F5C518"},
	"overload": {"name": "ENGRAM_SET_OVERLOAD", "two": {"crit_rate": 5.0}, "three": {"skill_dmg": 0.15}, "color": "#29C4E8"},
	"breaker": {"name": "ENGRAM_SET_BREAKER", "two": {"atk_pct": 0.05}, "three": {"break_dmg": 0.25}, "color": "#FF9A2E"},
}

## 전용 각인 (3돌파 보상): 혼자서 세트 3개 효과의 절반 + 큰 주 능력치
const EXCLUSIVE := {
	"j": {"name": "ENGRAM_EX_J", "main": "crit_dmg", "bonus": {"atk_pct": 0.10, "skill_dmg": 0.10}},
	"ra": {"name": "ENGRAM_EX_RA", "main": "hp_pct", "bonus": {"def_pct": 0.12, "hp_pct": 0.08}},
	"stage": {"name": "ENGRAM_EX_STAGE", "main": "atk_pct", "bonus": {"skill_dmg": 0.15}},
	"phase": {"name": "ENGRAM_EX_PHASE", "main": "crit_rate", "bonus": {"atk_pct": 0.08, "break_dmg": 0.15}},
}

## 동조 단계별 보너스 (누적)
const SYNC_BONUS := [
	{"atk_pct": 0.04, "hp_pct": 0.04},
	{"skill_dmg": 0.06},
	{"atk_pct": 0.04, "hp_pct": 0.04},
	{"crit_rate": 4.0},
	{"skill_dmg": 0.10, "break_dmg": 0.10},
]

## 신뢰도 단계 보너스 (그 % 이상이면 적용, 누적)
const TRUST_BONUS := {30: {"hp_pct": 0.03}, 60: {"atk_pct": 0.03}, 90: {"hp_pct": 0.03, "atk_pct": 0.03}}
const TRUST_BATTLE := 1          ## 전투 승리 1회당 (출전 캐릭터)


# ======================================================== 상태

static func _cs(save: Node, id: StringName) -> Dictionary:
	var s: Dictionary = save.char_state(id)
	for k in [["skill_lv", 1], ["sync", 0], ["trust", 0], ["talks", []], ["equip", ["", "", ""]]]:
		if not s.has(k[0]):
			s[k[0]] = k[1].duplicate() if k[1] is Array else k[1]
	return s


static func engrams(save: Node) -> Array:
	if not save.data.has("engrams"):
		save.data.engrams = []
	return save.data.engrams


static func find_engram(save: Node, uid: String) -> Dictionary:
	for e in engrams(save):
		if e.uid == uid:
			return e
	return {}


## 각인 하나를 새로 만들어 창고에 넣습니다.
static func add_engram(save: Node, set_id: String, rarity: int, main: String, owner_only: String = "") -> Dictionary:
	var list := engrams(save)
	var n := int(save.data.get("engram_seq", 0)) + 1
	save.data.engram_seq = n
	var e := {"uid": "e%d" % n, "set": set_id, "rarity": rarity, "main": main, "lv": 0, "owner_only": owner_only}
	list.append(e)
	return e


## 무작위 각인 (스테이지 보상). quality 0~1: 높을수록 5성 확률 ↑
static func roll_engram(save: Node, rng: RandomNumberGenerator, quality: float) -> Dictionary:
	var sets := SETS.keys()
	var mains := MAIN_STATS.keys()
	var r := rng.randf()
	var rarity := 5 if r < 0.08 + 0.22 * quality else (4 if r < 0.45 + 0.25 * quality else 3)
	return add_engram(save, sets[rng.randi() % sets.size()], rarity, mains[rng.randi() % mains.size()])


static func main_value(e: Dictionary) -> float:
	if e.get("owner_only", "") != "":
		return float(MAIN_STATS[e.main].base[5]) * 1.5 * (1.0 + 0.1 * int(e.lv))
	return float(MAIN_STATS[e.main].base[int(e.rarity)]) * (1.0 + 0.1 * int(e.lv))


static func main_text(e: Dictionary) -> String:
	var v := main_value(e)
	var info: Dictionary = MAIN_STATS[e.main]
	return "%s +%s" % [TranslationServer.translate(info.key), ("%.1f%%" % (v * 100.0)) if info.pct else ("%.1f" % v)]


static func engram_name(e: Dictionary) -> String:
	if e.get("owner_only", "") != "":
		return TranslationServer.translate(EXCLUSIVE[e.owner_only].name)
	return TranslationServer.translate(SETS[e.set].name)


static func level_cost(e: Dictionary) -> int:
	return 3000 * (int(e.lv) + 1) * (int(e.rarity) - 1)


## 각인 강화. 실패: "max", "credit"
static func level_up_engram(save: Node, uid: String) -> String:
	var e := find_engram(save, uid)
	if e.is_empty() or int(e.lv) >= MAX_ENGRAM_LV:
		return "max"
	if not save.spend("credit", level_cost(e)):
		return "credit"
	e.lv = int(e.lv) + 1
	save.save_game()
	save.changed.emit()
	return ""


static func slots_open(save: Node, id: StringName) -> bool:
	return int(save.char_state(id).break) >= SLOT_BREAK


## 누가 이 각인을 끼고 있는지 (없으면 "")
static func holder(save: Node, uid: String) -> String:
	for id in Progression.ROSTER:
		if uid in _cs(save, id).equip:
			return String(id)
	return ""


## 장착 (uid "" = 빼기). 다른 캐릭터가 끼고 있던 것은 옮겨 옵니다. 실패: "locked", "owner"
static func equip(save: Node, id: StringName, slot: int, uid: String) -> String:
	if not slots_open(save, id):
		return "locked"
	if uid != "":
		var e := find_engram(save, uid)
		if e.is_empty():
			return "owner"
		if e.get("owner_only", "") != "" and e.owner_only != String(id):
			return "owner"
		var h := holder(save, uid)
		if h != "":
			var hs := _cs(save, StringName(h))
			hs.equip[hs.equip.find(uid)] = ""
	_cs(save, id).equip[slot] = uid
	save.save_game()
	save.changed.emit()
	return ""


static func equipped(save: Node, id: StringName) -> Array:
	var out := []
	for uid in _cs(save, id).equip:
		out.append(find_engram(save, uid) if uid != "" else {})
	return out


## 3돌파 달성 시 전용 각인 지급 (한 번만)
static func grant_exclusive(save: Node, id: StringName) -> Dictionary:
	for e in engrams(save):
		if e.get("owner_only", "") == String(id):
			return {}
	var ex: Dictionary = EXCLUSIVE[String(id)]
	return add_engram(save, "", 5, ex.main, String(id))


# ======================================================== 스킬 · 동조

static func skill_cost(lv: int) -> Dictionary:
	return {"credit": 20000 * lv, "shards": 2 * lv}


## 스킬 강화. 실패: "max", "break"(돌파 부족: Lv n+1 은 돌파 n-1 이상), "credit", "shards"
static func skill_up(save: Node, id: StringName) -> String:
	var s := _cs(save, id)
	var lv := int(s.skill_lv)
	if lv >= MAX_SKILL_LV:
		return "max"
	if int(s.break) < lv - 1:
		return "break"
	var c := skill_cost(lv)
	if int(s.shards) < int(c.shards):
		return "shards"
	if not save.spend("credit", int(c.credit)):
		return "credit"
	s.shards = int(s.shards) - int(c.shards)
	s.skill_lv = lv + 1
	save.save_game()
	save.changed.emit()
	return ""


## 동조. 실패: "max", "shards"
static func sync_up(save: Node, id: StringName) -> String:
	var s := _cs(save, id)
	if int(s.sync) >= MAX_SYNC:
		return "max"
	if int(s.shards) < SYNC_COST:
		return "shards"
	s.shards = int(s.shards) - SYNC_COST
	s.sync = int(s.sync) + 1
	save.save_game()
	save.changed.emit()
	return ""


# ======================================================== 신뢰도

static func trust(save: Node, id: StringName) -> int:
	return int(_cs(save, id).trust)


## 신뢰도 올리기 (최대 100). 새로 넘은 10% 단계마다 보상 크리스탈 20, 100%면 칭호.
static func add_trust(save: Node, id: StringName, n: int) -> Array:
	var s := _cs(save, id)
	var before := int(s.trust)
	var after := mini(100, before + n)
	s.trust = after
	var crossed := []
	for step in range(10, 101, 10):
		if before < step and after >= step:
			crossed.append(step)
	if not crossed.is_empty():
		save.grant({"crystal": 20 * crossed.size()})
	return crossed


static func trust_title(save: Node, id: StringName) -> String:
	return "TRUST_TITLE_%s" % String(id).to_upper() if trust(save, id) >= 100 else ""


## 면담 기록: 신뢰도 단계(20/40/60/80/100)마다 하나씩 열립니다.
static func talk_unlocked(save: Node, id: StringName, i: int) -> bool:
	return trust(save, id) >= (i + 1) * 20


# ======================================================== 합산

static func _add(m: Dictionary, b: Dictionary) -> void:
	for k in b:
		m[k] = float(m.get(k, 0.0)) + float(b[k])


## 이 캐릭터의 모든 육성 보너스. 키: atk_pct hp_pct def_pct crit_rate crit_dmg skill_dmg break_dmg
static func mods(save: Node, id: StringName) -> Dictionary:
	var m := {}
	if not save.is_loaded():
		return m
	var s := _cs(save, id)
	# 각인
	var counts := {}
	if slots_open(save, id):
		for e in equipped(save, id):
			if e.is_empty():
				continue
			_add(m, {e.main: main_value(e)})
			if e.get("owner_only", "") != "":
				_add(m, EXCLUSIVE[e.owner_only].bonus)
			else:
				counts[e.set] = int(counts.get(e.set, 0)) + 1
	for set_id in counts:
		if counts[set_id] >= 2:
			_add(m, SETS[set_id].two)
		if counts[set_id] >= 3:
			_add(m, SETS[set_id].three)
	# 스킬
	_add(m, {"skill_dmg": 0.08 * (int(s.skill_lv) - 1)})
	# 동조
	for i in int(s.sync):
		_add(m, SYNC_BONUS[i])
	# 신뢰도
	for step in TRUST_BONUS:
		if int(s.trust) >= step:
			_add(m, TRUST_BONUS[step])
	return m


static func active_sets(save: Node, id: StringName) -> Dictionary:
	var counts := {}
	for e in equipped(save, id):
		if not e.is_empty() and e.get("owner_only", "") == "":
			counts[e.set] = int(counts.get(e.set, 0)) + 1
	return counts


## 보너스를 반영한 능력치 (표시 · 전투력 계산용)
static func stats_with(save: Node, d: CharacterData, lv: int) -> Dictionary:
	var st := Progression.stats_at(d, lv)
	var m := mods(save, d.id)
	st.hp *= 1.0 + float(m.get("hp_pct", 0.0))
	st.atk *= 1.0 + float(m.get("atk_pct", 0.0))
	st.def *= 1.0 + float(m.get("def_pct", 0.0))
	st.crit_rate += float(m.get("crit_rate", 0.0))
	st.crit_dmg += float(m.get("crit_dmg", 0.0))
	return st


static func power(save: Node, id: StringName) -> int:
	var d := Progression.load_character(id)
	var s: Dictionary = save.char_state(id)
	var st := stats_with(save, d, int(s.level))
	var m := mods(save, id)
	var p: float = st.hp * 0.3 + st.atk * 0.45 + st.def * 0.12 + st.crit_rate * 12.0 + st.crit_dmg * 3.0
	p *= 1.0 + 0.05 * int(s.break) + float(m.get("skill_dmg", 0.0)) * 0.5
	return int(p)
