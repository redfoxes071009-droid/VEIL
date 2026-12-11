extends "res://tests/test_case.gd"
## 무기미도식 육성 (각인 · 스킬 강화 · 동조 · 신뢰도) · 코어 격파 · 작전(자원 구역 · 위기 대응) 단위 테스트.

const SaveScript := preload("res://scripts/systems/save_manager.gd")
const PATH := "user://test_growth_save.json"

var _t := 2_000_000


func _make() -> Node:
	var s: Node = SaveScript.new()
	s.path = PATH
	s.clock = func() -> int: return _t
	s.delete_save()
	s.new_game()
	return s


func _done(s: Node) -> void:
	s.delete_save()
	s.free()


func test_engram_slots_equip_and_sets() -> void:
	var s := _make()
	var e1 := Growth.add_engram(s, "shadow", 4, "atk_pct")
	check_eq(Growth.equip(s, &"j", 0, e1.uid), "locked", "돌파 0: 각인 칸 잠김")
	s.char_state(&"j").break = 1
	check_eq(Growth.equip(s, &"j", 0, e1.uid), "", "돌파 1: 장착")
	check_eq(Growth.holder(s, e1.uid), "j", "착용자 = J")
	s.char_state(&"ra").break = 1
	Growth.equip(s, &"ra", 1, e1.uid)
	check_eq(Growth.holder(s, e1.uid), "ra", "다른 캐릭터가 끼면 옮겨 감")
	check_eq(Growth.equipped(s, &"j")[0], {}, "J 칸은 비워짐")
	var e2 := Growth.add_engram(s, "shadow", 3, "hp_pct")
	Growth.equip(s, &"ra", 0, e2.uid)
	check_eq(int(Growth.active_sets(s, &"ra").get("shadow", 0)), 2, "그림자 2세트")
	var m := Growth.mods(s, &"ra")
	check(float(m.get("atk_pct", 0.0)) >= 0.08 + Growth.main_value(e1) - 0.0001, "2세트 공격력 + 주 능력치")
	var p0 := Progression.combat_power(Progression.load_character(&"ra"), s.char_level(&"ra"), 1)
	check(Growth.power(s, &"ra") > p0, "각인을 끼면 전투력이 오름")
	_done(s)


func test_engram_level_up_and_exclusive() -> void:
	var s := _make()
	var e := Growth.add_engram(s, "breaker", 5, "atk_pct")
	var v0 := Growth.main_value(e)
	var credit0: int = s.get_currency("credit")
	check_eq(Growth.level_up_engram(s, e.uid), "", "각인 강화")
	check_eq(s.get_currency("credit"), credit0 - 3000 * 1 * 4, "강화 비용 3000 × (Lv+1) × (희귀도-1)")
	check(Growth.main_value(Growth.find_engram(s, e.uid)) > v0, "주 능력치 증가")
	var ex := Growth.grant_exclusive(s, &"phase")
	check_eq(ex.owner_only, "phase", "전용 각인")
	check(Growth.grant_exclusive(s, &"phase").is_empty(), "전용 각인은 한 번만")
	s.char_state(&"j").break = 1
	check_eq(Growth.equip(s, &"j", 0, ex.uid), "owner", "다른 캐릭터 전용 각인은 못 낌")
	_done(s)


func test_skill_up_and_sync() -> void:
	var s := _make()
	s.data.currency.credit = 1_000_000
	s.char_state(&"j").shards = 30
	check_eq(Growth.skill_up(s, &"j"), "", "스킬 Lv2")
	check_eq(Growth.skill_up(s, &"j"), "break", "Lv3 은 돌파 1 필요")
	s.char_state(&"j").break = 1
	check_eq(Growth.skill_up(s, &"j"), "", "돌파 후 Lv3")
	check(float(Growth.mods(s, &"j").get("skill_dmg", 0.0)) > 0.0, "스킬 피해 보너스")
	var sh := int(s.char_state(&"j").shards)
	check_eq(Growth.sync_up(s, &"j"), "", "동조 1")
	check_eq(int(s.char_state(&"j").shards), sh - Growth.SYNC_COST, "동조는 조각 10")
	s.char_state(&"j").shards = 0
	check_eq(Growth.sync_up(s, &"j"), "shards", "조각 부족")
	_done(s)


func test_trust_steps_talks_and_title() -> void:
	var s := _make()
	var c0: int = s.get_currency("crystal")
	Growth.add_trust(s, &"ra", 25)
	check_eq(s.get_currency("crystal"), c0 + 40, "10 · 20% 단계마다 크리스탈 20")
	check(Growth.talk_unlocked(s, &"ra", 0) and not Growth.talk_unlocked(s, &"ra", 1), "20%: 면담 1개")
	Growth.add_trust(s, &"ra", 200)
	check_eq(Growth.trust(s, &"ra"), 100, "신뢰도 최대 100")
	check_eq(Growth.trust_title(s, &"ra"), "TRUST_TITLE_RA", "100%: 칭호")
	check(float(Growth.mods(s, &"ra").get("hp_pct", 0.0)) >= 0.06, "30 · 90% 체력 보너스")
	for id in Progression.ROSTER:
		for i in 5:
			check(TranslationServer.translate("TALK_%s_%d" % [String(id).to_upper(), i + 1]) != "TALK_%s_%d" % [String(id).to_upper(), i + 1], "면담 글: %s %d" % [id, i + 1])
	_done(s)


func test_daily_check_scenes_have_text() -> void:
	for sc in DailyCheck.SCENES:
		for suf in ["", "_A", "_B", "_C", "_RG", "_RN"]:
			var k: String = sc[1] + suf
			check(TranslationServer.translate(k) != k, "상태 점검 글: " + k)
		check(int(sc[2]) >= 0 and int(sc[2]) <= 2, "정답 번호 0~2")


func test_core_break() -> void:
	var w := CombatWorld.new()
	w.auto_process = false
	w.setup_stage({}, 7)
	var j := w.leader
	var e := Unit.new()
	e.setup_enemy(&"bite_shield", w)
	e.max_hp = 1000000.0
	e.hp = e.max_hp
	e.position = j.position + Vector2(40, 0)
	w._add_unit(e)
	check_eq(e.cores, 2, "방패병 코어 2")
	var hp0 := e.hp
	w.deal_damage(j, e, 1.0, {"no_crit": true})
	var plain := hp0 - e.hp
	w.deal_damage(j, e, 1.0, {"skill": true, "no_crit": true})
	check_eq(e.cores, 1, "스킬 적중 → 코어 -1")
	e.core_cd = 0.0
	j.ult_window = 2.0
	w.deal_damage(j, e, 1.0, {"skill": true, "no_crit": true})
	check(e.has_status(Status.BROKEN), "코어 0 → 격파")
	check_eq(e.move_speed(), 0.0, "격파 중 이동 불가")
	var hp1 := e.hp
	w.deal_damage(j, e, 1.0, {"no_crit": true})
	check(hp1 - e.hp > plain * 2.0, "격파 중 받는 피해 증가 (코어 보호 0.6 → 격파 1.5)")
	check_eq(w.breaks, 1, "격파 횟수 1")
	w.free()


func test_ops_resource_and_sweep() -> void:
	var s := _make()
	check(OpsDefs.is_ops("RC-1") and OpsDefs.is_ops(OpsDefs.CRISIS) and not OpsDefs.is_ops("1-1"), "작전 코드 구분")
	check(not StageDefs.is_unlocked(s, "RC-1"), "자원 구역 I: 1-3 전엔 잠김")
	for c in ["1-1", "1-2", "1-3"]:
		s.data.story.cleared.append(c)
	s.data.story.read.append("R1-2")
	check(StageDefs.is_unlocked(s, "RC-1") and not StageDefs.is_unlocked(s, "RC-2"), "1-3 후 I 열림, II 잠김")
	var c0: int = s.get_currency("credit")
	var r: Dictionary = s.clear_stage("RC-1", 3)
	check_eq(s.get_currency("credit"), c0 + OpsDefs.CREDIT[0], "보급 창고 I: 크레딧")
	check_eq(StageDefs.stars(s, "RC-1"), 3, "별 기록 (스토리와 따로)")
	check(not ("RC-1" in s.data.story.cleared), "스토리 진행에는 안 들어감")
	check_eq(r.get("first_clear"), false, "첫 클리어 보너스 없음")
	var n0 := Growth.engrams(s).size()
	s.clear_stage("RE-1", 2)
	check(Growth.engrams(s).size() >= n0 + OpsDefs.ENGRAM_ROLLS[0], "각인 저장소: 각인 획득")
	check_eq(s.sweep("RE-1", 1).get("error", ""), "stars", "별 2개는 소탕 불가")
	var who := OpsDefs.shard_target(s)
	var sh := int(s.char_state(who).shards)
	s.clear_stage("RS-1", 3)
	check_eq(int(s.char_state(who).shards), sh + OpsDefs.SHARDS[0], "기억 단편: 오늘의 캐릭터 조각")
	var e0: int = s.get_currency("energy")
	var sw: Dictionary = s.sweep("RC-1", 2)
	check_eq(int(sw.get("credit", 0)), OpsDefs.CREDIT[0] * 2, "소탕 ×2 보상 합산")
	check_eq(s.get_currency("energy"), e0 - 2 * int(StageDefs.get_def("RC-1").energy), "소탕 에너지")
	_done(s)


func test_ops_crisis_weekly() -> void:
	var s := _make()
	check_eq(OpsDefs.score(50000.0, false, 0.0), 5000, "점수 = 피해 ÷ 10")
	check_eq(OpsDefs.score(0.0, true, 30.0), 8000, "처치 +5000 + 남은 초 × 100")
	check(s.record_crisis(9000), "새 최고 기록")
	check(not s.record_crisis(4000), "낮은 점수는 기록 안 됨")
	check(OpsDefs.crisis_claimable(s, 0) and OpsDefs.crisis_claimable(s, 1) and not OpsDefs.crisis_claimable(s, 2), "8000점까지 단계 보상")
	var c0: int = s.get_currency("crystal")
	s.claim_crisis(0)
	check_eq(s.get_currency("crystal"), c0 + 100, "단계 1 보상")
	check(s.claim_crisis(0).is_empty(), "같은 단계는 한 번만")
	_t += 86400 * 7
	check_eq(int(OpsDefs.state(s).best), 0, "다음 주: 점수 초기화")
	check(not OpsDefs.crisis_claimable(s, 0), "다음 주: 보상도 초기화")
	_done(s)
