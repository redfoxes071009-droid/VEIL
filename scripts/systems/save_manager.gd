extends Node
## 게임 진행 저장 (오토로드: SaveManager). 서버 없이 로컬 JSON 하나에 모든 진행을 저장합니다.
## 저장: user://saves/slot_1.json  · 임시 파일에 쓴 뒤 교체 · 직전 파일은 .bak 로 보관
## 불러오기 실패(손상) 시 .bak 으로 복구를 시도합니다. 구조가 바뀌면 SAVE_VERSION 을 올리고 _migrate 에 단계 추가.

signal changed

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://saves/slot_1.json"
const ENERGY_MAX := 240
const ENERGY_REGEN_SEC := 360
const STAGE_ENERGY := 10
const CURRENCIES := ["credit", "crystal", "energy"]

var path := DEFAULT_PATH
var data: Dictionary = {}
var auto_save := true
## 테스트에서 시간을 고정하기 위해 바꿀 수 있습니다.
var clock: Callable = func() -> int: return int(Time.get_unix_time_from_system())


func now() -> int:
	return clock.call()


func has_save() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func is_loaded() -> bool:
	return not data.is_empty()


static func default_data(t: int, uid: String) -> Dictionary:
	var chars := {}
	for id in Progression.ROSTER:
		chars[String(id)] = {"level": Progression.START_LEVEL, "break": 0, "shards": 0}
	return {
		"version": SAVE_VERSION,
		"created": t,
		"player": {"name": "PLAYER", "uid": uid, "level": 1, "exp": 0},
		"currency": {"credit": 50000, "crystal": 0, "energy": 120},
		"energy_t": t,
		"characters": chars,
		"lobby_char": "j",
		"story": {"cleared": [], "read": [], "stars": {}},
		"gacha": {"pity": 0, "total": 0},
		"battlepass": {"xp": 0, "claimed": []},
		"dispatch": {},
		"mail_claimed": [],
		"shop": {"daily_day": -1},
		"missions": {},
		"base": {},
		"tutorial": [],
		"party": {"leader": "j"},
	}


func new_game() -> void:
	var uid := "UID-%010d" % (randi() % 10000000000)
	data = default_data(now(), uid)
	_commit()


func load_game() -> bool:
	for p in [path, path + ".bak"]:
		var d = _read(p)
		if d is Dictionary and _validate(d):
			data = _migrate(d)
			if p != path:
				push_warning("세이브 파일 손상: 백업에서 복구했습니다.")
				save_game()
			_regen_energy()
			changed.emit()
			return true
	data = {}
	return false


func save_game() -> Error:
	if data.is_empty():
		return ERR_UNCONFIGURED
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("세이브 쓰기 실패: %s" % error_string(FileAccess.get_open_error()))
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path)


func delete_save() -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	data = {}


func _read(p: String):
	if not FileAccess.file_exists(p):
		return null
	var text := FileAccess.get_file_as_string(p)
	return JSON.parse_string(text)


func _validate(d: Dictionary) -> bool:
	for k in ["version", "player", "currency", "characters"]:
		if not d.has(k):
			return false
	if not (d.currency is Dictionary and d.characters is Dictionary and d.player is Dictionary):
		return false
	for c in CURRENCIES:
		if not (d.currency.get(c) is float or d.currency.get(c) is int):
			return false
	return int(d.version) >= 1 and int(d.version) <= SAVE_VERSION


## 버전별 변환. 빠진 항목은 기본값으로 채웁니다.
func _migrate(d: Dictionary) -> Dictionary:
	var base := default_data(now(), str(d.player.get("uid", "UID-0000000000")))
	for k in base:
		if not d.has(k):
			d[k] = base[k]
	for id in Progression.ROSTER:
		if not d.characters.has(String(id)):
			d.characters[String(id)] = base.characters[String(id)]
	# 하위 항목 보충 (예전 세이브)
	for k in base:
		if base[k] is Dictionary and d[k] is Dictionary:
			for kk in base[k]:
				if not d[k].has(kk):
					d[k][kk] = base[k][kk]
	d.version = SAVE_VERSION
	return d


func _commit() -> void:
	changed.emit()
	if auto_save:
		save_game()


# ---------- 재화 ----------

func get_currency(c: String) -> int:
	if c == "energy":
		_regen_energy()
	return int(data.currency.get(c, 0))


func add_currency(c: String, amount: int) -> void:
	data.currency[c] = get_currency(c) + amount
	_commit()


func spend(c: String, amount: int) -> bool:
	var before := get_currency(c)
	if before < amount:
		return false
	data.currency[c] = before - amount
	if c == "energy" and before >= ENERGY_MAX:
		data.energy_t = now()  # 가득 찬 상태에서 쓰면 이때부터 회복 시작
	_commit()
	return true


## 에너지는 6분마다 1씩, 최대 240까지 자동 회복합니다.
func _regen_energy() -> void:
	if data.is_empty():
		return
	var e := int(data.currency.energy)
	var t := now()
	if e >= ENERGY_MAX:
		data.energy_t = t
		return
	var gained := (t - int(data.energy_t)) / ENERGY_REGEN_SEC
	if gained > 0:
		data.currency.energy = mini(ENERGY_MAX, e + gained)
		data.energy_t = int(data.energy_t) + gained * ENERGY_REGEN_SEC


func grant(reward: Dictionary) -> void:
	for k in reward:
		if k in CURRENCIES:
			data.currency[k] = get_currency(k) + int(reward[k])
		elif k == "shards":
			for id in reward.shards:
				add_shards(StringName(id), int(reward.shards[id]), false)
		elif k == "player_exp":
			_add_player_exp(int(reward[k]))
		elif k == "bp_xp":
			data.battlepass.xp = int(data.battlepass.xp) + int(reward[k])
	_commit()


func _add_player_exp(v: int) -> void:
	var p: Dictionary = data.player
	p.exp = int(p.exp) + v
	while int(p.exp) >= Progression.player_exp_to_next(int(p.level)):
		p.exp = int(p.exp) - Progression.player_exp_to_next(int(p.level))
		p.level = int(p.level) + 1


# ---------- 파티 ----------

## 지휘(직접 조작) 캐릭터.
func party_leader() -> StringName:
	var id := StringName(str(data.get("party", {}).get("leader", "j")))
	return id if id in Progression.ROSTER else Progression.ROSTER[0]


func set_party_leader(id: StringName) -> void:
	data.party = {"leader": String(id)}
	_commit()


## 전투 배치 순서: 지휘 캐릭터가 맨 앞, 나머지는 원래 순서.
func party_order() -> Array[StringName]:
	var lead := party_leader()
	var out: Array[StringName] = [lead]
	for id in Progression.ROSTER:
		if id != lead:
			out.append(id)
	return out


# ---------- 캐릭터 ----------

func char_state(id: StringName) -> Dictionary:
	return data.characters[String(id)]


func char_level(id: StringName) -> int:
	return int(char_state(id).level)


func party_levels() -> Dictionary:
	var out := {}
	for id in Progression.ROSTER:
		out[id] = char_level(id)
	return out


func party_mods() -> Dictionary:
	var out := {}
	for id in Progression.ROSTER:
		out[String(id)] = Growth.mods(self, id)
	return out


func add_shards(id: StringName, n: int, commit: bool = true) -> void:
	var s := char_state(id)
	s.shards = int(s.shards) + n
	if commit:
		_commit()


## 레벨업 1회. 실패 사유: "max", "cap", "credit"
func level_up(id: StringName) -> String:
	var s := char_state(id)
	var lv := int(s.level)
	if lv >= Progression.MAX_LEVEL:
		return "max"
	if lv >= Progression.level_cap(int(s.break)):
		return "cap"
	if not spend("credit", Progression.level_up_cost(lv)):
		return "credit"
	s.level = lv + 1
	Missions.track(self, "levelup", 1)
	_commit()
	return ""


## 돌파. 실패 사유: "max", "level", "shards"
func break_through(id: StringName) -> String:
	var s := char_state(id)
	var b := int(s.break)
	if b >= Progression.MAX_BREAK:
		return "max"
	if int(s.level) < Progression.level_cap(b):
		return "level"
	var cost := Progression.break_cost(b)
	if int(s.shards) < cost:
		return "shards"
	s.shards = int(s.shards) - cost
	s.break = b + 1
	Missions.track(self, "break", 1)
	if s.break >= Progression.MAX_BREAK:
		Growth.grant_exclusive(self, id)
	_commit()
	return ""


# ---------- 스토리 ----------

func start_stage(stage_id: String) -> bool:
	return spend("energy", int(StageDefs.get_def(stage_id).get("energy", STAGE_ENERGY)))


## 전투 클리어. stars: 이번 전투의 별 (1~3, 최고 기록만 남김)
func clear_stage(stage_id: String, stars: int = 1) -> Dictionary:
	if OpsDefs.is_ops(stage_id):
		return clear_ops(stage_id, stars)
	var first: bool = not (stage_id in data.story.cleared)
	var reward := stage_reward(stage_id)
	if first:
		data.story.cleared.append(stage_id)
		reward.crystal += 160
		if StageDefs.is_boss(stage_id):
			reward["shards"] = {String(Progression.ROSTER[randi() % Progression.ROSTER.size()]): 5}
	var best := int(data.story.stars.get(stage_id, 0))
	if stars > best:
		data.story.stars[stage_id] = clampi(stars, 1, 3)
	# 출전 캐릭터 신뢰도 + 각인 드롭 (보스는 확정)
	for id in Progression.ROSTER:
		Growth.add_trust(self, id, Growth.TRUST_BATTLE)
	var d := StageDefs.get_def(stage_id)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if StageDefs.is_boss(stage_id) or rng.randf() < 0.35:
		var e := Growth.roll_engram(self, rng, clampf((float(d.get("rec_level", 30)) - 30.0) / 50.0, 0.0, 1.0))
		reward["engram"] = e.uid
	grant(reward)
	Missions.track(self, "battle", 1)
	if StageDefs.is_boss(stage_id):
		Missions.track(self, "boss", 1)
	reward["first_clear"] = first
	reward["stars"] = stars
	return reward


## 자원 구역 · 위기 대응 클리어 (별만 기록, 첫 클리어 보너스 없음)
func clear_ops(code: String, stars: int) -> Dictionary:
	var o := OpsDefs.state(self)
	if code == OpsDefs.CRISIS:
		return {"stars": stars}
	if stars > int(o.stars.get(code, 0)):
		o.stars[code] = clampi(stars, 1, 3)
	for id in Progression.ROSTER:
		Growth.add_trust(self, id, Growth.TRUST_BATTLE)
	var r := _grant_ops(OpsDefs.reward(self, code))
	Missions.track(self, "battle", 1)
	r["stars"] = stars
	r["first_clear"] = false
	return r


## 위기 대응 점수 기록 (주간 최고만). 새 최고면 true
func record_crisis(score: int) -> bool:
	var o := OpsDefs.state(self)
	Missions.track(self, "battle", 1)
	if score > int(o.best):
		o.best = score
		save_game()
		return true
	return false


## 위기 대응 점수 단계 보상 받기
func claim_crisis(i: int) -> Dictionary:
	if not OpsDefs.crisis_claimable(self, i):
		return {}
	OpsDefs.state(self).claimed.append(i)
	return _grant_ops(OpsDefs.CRISIS_TIERS[i][1].duplicate(true))


## engram_rolls 를 실제 각인으로 굴리고 나머지를 지급. 받은 각인 uid 들은 "engrams" 로
func _grant_ops(r: Dictionary) -> Dictionary:
	var out := r.duplicate(true)
	var n := int(out.get("engram_rolls", 0))
	var q: float = out.get("engram_quality", 0.5)
	out.erase("engram_rolls")
	out.erase("engram_quality")
	if n > 0:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var uids := []
		for i in n:
			uids.append(Growth.roll_engram(self, rng, q).uid)
		out["engrams"] = uids
	grant(out)
	return out


static func _merge_reward(into: Dictionary, r: Dictionary) -> void:
	for k in r:
		if r[k] is int or r[k] is float:
			into[k] = into.get(k, 0) + r[k]
		elif r[k] is Array:
			into[k] = into.get(k, []) + r[k]
		elif r[k] is Dictionary:
			var sub: Dictionary = into.get(k, {})
			for k2 in r[k]:
				sub[k2] = int(sub.get(k2, 0)) + int(r[k][k2])
			into[k] = sub


## 스테이지 기본 보상 (첫 클리어 보너스 제외).
static func stage_reward(stage_id: String) -> Dictionary:
	var m: float = StageDefs.get_def(stage_id).get("reward_mult", 1.0)
	return {"credit": int(12000 * m), "player_exp": int(300 * m), "bp_xp": int(60 * m), "crystal": int(30 * m)}


## 별 3개로 클리어한 스테이지를 전투 없이 반복 (명일방주 · 무기미도의 소탕). 실패 사유: "stars", "energy"
func sweep(stage_id: String, times: int) -> Dictionary:
	if StageDefs.stars(self, stage_id) < 3:
		return {"error": "stars"}
	if stage_id == OpsDefs.CRISIS:
		return {"error": "stars"}
	if OpsDefs.is_ops(stage_id):
		if not spend("energy", int(StageDefs.get_def(stage_id).energy) * times):
			return {"error": "energy"}
		var all := {}
		for i in times:
			_merge_reward(all, _grant_ops(OpsDefs.reward(self, stage_id)))
		Missions.track(self, "battle", times)
		Missions.track(self, "sweep", times)
		return all
	var cost := int(StageDefs.get_def(stage_id).get("energy", STAGE_ENERGY)) * times
	if not spend("energy", cost):
		return {"error": "energy"}
	var one := stage_reward(stage_id)
	var total := {}
	for k in one:
		total[k] = int(one[k]) * times
	grant(total)
	Missions.track(self, "battle", times)
	Missions.track(self, "sweep", times)
	return total


## 기록 재생 노드 열람. 처음 열람하면 크리스탈 50.
func read_record(code: String) -> bool:
	if StageDefs.is_battle(code) or not StageDefs.is_unlocked(self, code):
		return false
	if code in data.story.read:
		return false
	data.story.read.append(code)
	grant({"crystal": 50})
	return true
