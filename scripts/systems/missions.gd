class_name Missions
extends RefCounted
## 임무 (일일 · 주간 · 업적) 와 출석 체크. 서버 없이 로컬 날짜로 초기화합니다.
## 참고: 명일방주 일일/주간 임무, 리버스: 1999 일일 활동 · 출석, 무기미도 감시 임무.
## 진행은 track(save, 사건, 횟수)로 쌓고, 보상은 claim 계열 함수로 받습니다.
## 사건: login · battle · boss · sweep · gacha · levelup · break · dispatch · base · shop

const DAILY := [
	{"id": "d_login", "ev": "login", "goal": 1, "key": "MISSION_D_LOGIN", "points": 20, "reward": {"credit": 5000}},
	{"id": "d_battle", "ev": "battle", "goal": 3, "key": "MISSION_D_BATTLE", "points": 20, "reward": {"credit": 10000}},
	{"id": "d_levelup", "ev": "levelup", "goal": 1, "key": "MISSION_D_LEVELUP", "points": 20, "reward": {"credit": 5000}},
	{"id": "d_gacha", "ev": "gacha", "goal": 1, "key": "MISSION_D_GACHA", "points": 20, "reward": {"energy": 30}},
	{"id": "d_base", "ev": "base", "goal": 1, "key": "MISSION_D_BASE", "points": 20, "reward": {"credit": 5000}},
	{"id": "d_dispatch", "ev": "dispatch", "goal": 1, "key": "MISSION_D_DISPATCH", "points": 20, "reward": {"crystal": 20}},
]
const WEEKLY := [
	{"id": "w_battle", "ev": "battle", "goal": 20, "key": "MISSION_W_BATTLE", "reward": {"crystal": 200}},
	{"id": "w_boss", "ev": "boss", "goal": 2, "key": "MISSION_W_BOSS", "reward": {"crystal": 160}},
	{"id": "w_sweep", "ev": "sweep", "goal": 10, "key": "MISSION_W_SWEEP", "reward": {"energy": 120}},
	{"id": "w_gacha", "ev": "gacha", "goal": 10, "key": "MISSION_W_GACHA", "reward": {"credit": 50000}},
	{"id": "w_dispatch", "ev": "dispatch", "goal": 5, "key": "MISSION_W_DISPATCH", "reward": {"crystal": 120}},
]
## 업적: 저장 상태에서 바로 계산 (stat 종류는 _stat 참고)
const ACHIEVEMENTS := [
	{"id": "a_clear5", "stat": "cleared", "goal": 5, "key": "MISSION_A_CLEAR", "reward": {"crystal": 200}},
	{"id": "a_clear15", "stat": "cleared", "goal": 15, "key": "MISSION_A_CLEAR", "reward": {"crystal": 300}},
	{"id": "a_clear30", "stat": "cleared", "goal": 30, "key": "MISSION_A_CLEAR", "reward": {"crystal": 500}},
	{"id": "a_star3_10", "stat": "three_star", "goal": 10, "key": "MISSION_A_STAR", "reward": {"crystal": 300}},
	{"id": "a_boss4", "stat": "boss_clear", "goal": 4, "key": "MISSION_A_BOSS", "reward": {"crystal": 400}},
	{"id": "a_plv10", "stat": "player_level", "goal": 10, "key": "MISSION_A_PLAYER_LV", "reward": {"crystal": 200}},
	{"id": "a_plv20", "stat": "player_level", "goal": 20, "key": "MISSION_A_PLAYER_LV", "reward": {"crystal": 400}},
	{"id": "a_lv60", "stat": "max_char_level", "goal": 60, "key": "MISSION_A_CHAR_LV", "reward": {"crystal": 200}},
	{"id": "a_break", "stat": "max_break", "goal": 1, "key": "MISSION_A_BREAK", "reward": {"crystal": 300}},
	{"id": "a_pull50", "stat": "pulls", "goal": 50, "key": "MISSION_A_PULLS", "reward": {"crystal": 300}},
	{"id": "a_base3", "stat": "base_level", "goal": 6, "key": "MISSION_A_BASE", "reward": {"crystal": 300}},
]
## 일일 활동 포인트 보상 (명일방주 · 무기미도의 활동도 상자)
const POINT_CHESTS := [
	{"points": 40, "reward": {"credit": 10000}},
	{"points": 80, "reward": {"crystal": 60, "energy": 30}},
	{"points": 120, "reward": {"crystal": 100}},
]
## 출석 7일 주기
const SIGNIN := [
	{"crystal": 100}, {"credit": 20000}, {"energy": 60}, {"crystal": 150},
	{"shards_pick": 5}, {"credit": 40000}, {"crystal": 300},
]


static func _st(save: Node) -> Dictionary:
	if not save.data.has("missions"):
		save.data.missions = {}
	var m: Dictionary = save.data.missions
	for k in ["daily", "weekly"]:
		if not m.has(k):
			m[k] = {}
	for k in ["claimed_d", "claimed_w", "claimed_a", "chests"]:
		if not m.has(k):
			m[k] = []
	for k in ["day", "week"]:
		if not m.has(k):
			m[k] = -1
	if not m.has("signin"):
		m.signin = {"count": 0, "last": -1}
	_reset_if_needed(save, m)
	return m


static func week_of(day: int) -> int:
	return (day + 3) / 7   # 1970-01-01(목) 기준, 월요일에 바뀜


static func _reset_if_needed(save: Node, m: Dictionary) -> void:
	var d := OfflineContent.today(save)
	if int(m.day) != d:
		m.day = d
		m.daily = {}
		m.claimed_d = []
		m.chests = []
	var w := week_of(d)
	if int(m.week) != w:
		m.week = w
		m.weekly = {}
		m.claimed_w = []


static func track(save: Node, ev: String, n: int = 1) -> void:
	if not save.is_loaded():
		return
	var m := _st(save)
	m.daily[ev] = int(m.daily.get(ev, 0)) + n
	m.weekly[ev] = int(m.weekly.get(ev, 0)) + n
	if save.auto_save:
		save.save_game()


# ---------- 진행 조회 ----------

static func progress(save: Node, mission: Dictionary) -> int:
	var m := _st(save)
	if mission.has("stat"):
		return _stat(save, mission.stat)
	var table: Dictionary = m.daily if mission.id.begins_with("d_") else m.weekly
	return int(table.get(mission.ev, 0))


static func _stat(save: Node, stat: String) -> int:
	var d: Dictionary = save.data
	match stat:
		"cleared":
			return d.story.cleared.size()
		"three_star":
			var n := 0
			for k in d.story.get("stars", {}):
				if int(d.story.stars[k]) >= 3:
					n += 1
			return n
		"boss_clear":
			var n := 0
			for c in d.story.cleared:
				if StageDefs.is_boss(c):
					n += 1
			return n
		"player_level":
			return int(d.player.level)
		"max_char_level":
			var best := 0
			for id in d.characters:
				best = maxi(best, int(d.characters[id].level))
			return best
		"max_break":
			var best := 0
			for id in d.characters:
				best = maxi(best, int(d.characters[id].break))
			return best
		"pulls":
			return int(d.gacha.total)
		"base_level":
			return BaseFacilities.total_level(save)
	return 0


static func _claimed_list(m: Dictionary, mission: Dictionary) -> Array:
	if mission.id.begins_with("d_"):
		return m.claimed_d
	if mission.id.begins_with("w_"):
		return m.claimed_w
	return m.claimed_a


static func is_claimed(save: Node, mission: Dictionary) -> bool:
	return mission.id in _claimed_list(_st(save), mission)


static func is_done(save: Node, mission: Dictionary) -> bool:
	return progress(save, mission) >= int(mission.goal)


## 받기. 실패 사유: "claimed", "not_done"
static func claim(save: Node, mission: Dictionary) -> String:
	var m := _st(save)
	if is_claimed(save, mission):
		return "claimed"
	if not is_done(save, mission):
		return "not_done"
	_claimed_list(m, mission).append(mission.id)
	save.grant(mission.reward)
	return ""


## 받을 수 있는 것 모두 받기. 받은 개수를 돌려줍니다.
static func claim_all(save: Node, list: Array) -> int:
	var n := 0
	for mission in list:
		if claim(save, mission) == "":
			n += 1
	return n


static func points(save: Node) -> int:
	var p := 0
	var m := _st(save)
	for mission in DAILY:
		if mission.id in m.claimed_d:
			p += int(mission.points)
	return p


static func claim_chest(save: Node, i: int) -> String:
	var m := _st(save)
	if i in m.chests:
		return "claimed"
	if points(save) < int(POINT_CHESTS[i].points):
		return "not_done"
	m.chests.append(i)
	save.grant(POINT_CHESTS[i].reward)
	return ""


## 받을 수 있는 임무 수 (로비 알림 점).
static func claimable_count(save: Node) -> int:
	if not save.is_loaded():
		return 0
	var n := 0
	for list in [DAILY, WEEKLY, ACHIEVEMENTS]:
		for mission in list:
			if is_done(save, mission) and not is_claimed(save, mission):
				n += 1
	for i in POINT_CHESTS.size():
		if not i in _st(save).chests and points(save) >= int(POINT_CHESTS[i].points):
			n += 1
	return n


# ---------- 출석 ----------

static func signin_available(save: Node) -> bool:
	return int(_st(save).signin.last) != OfflineContent.today(save)


## 오늘 출석 (7일 주기). 받은 보상을 돌려줍니다 (이미 받았으면 빈 사전).
static func signin_claim(save: Node, pick: StringName = &"j") -> Dictionary:
	var m := _st(save)
	if not signin_available(save):
		return {}
	var idx := int(m.signin.count) % SIGNIN.size()
	var reward: Dictionary = SIGNIN[idx].duplicate(true)
	if reward.has("shards_pick"):
		reward = {"shards": {String(pick): int(reward.shards_pick)}}
	m.signin.count = int(m.signin.count) + 1
	m.signin.last = OfflineContent.today(save)
	m.daily["login"] = int(m.daily.get("login", 0)) + 1
	m.weekly["login"] = int(m.weekly.get("login", 0)) + 1
	save.grant(reward)
	return reward


## 지금 주기에서 받은 날 수 (0~7).
static func signin_index(save: Node) -> int:
	var c := int(_st(save).signin.count)
	var idx := c % SIGNIN.size()
	if idx == 0 and c > 0 and not signin_available(save):
		return SIGNIN.size()
	return idx
