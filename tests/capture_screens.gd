extends Node
## 개발용: 주요 화면을 PNG로 저장합니다 (화면이 있는 환경에서 실행).
## 실행: godot res://tests/capture_screens.tscn -- <출력 폴더>
## 실제 저장 파일을 건드리지 않도록 전용 저장 경로를 씁니다.


func _ready() -> void:
	Tutorial.enabled = false
	get_tree().current_scene = null
	_run.call_deferred()


func _shot(dir: String, name: String, wait: float = 0.5) -> void:
	await get_tree().create_timer(wait, true, false, true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir.path_join(name + ".png"))


func _go(path: String) -> void:
	await SceneManager.change_scene(path, 0.0)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0] if args.size() > 0 else OS.get_user_data_dir()
	TranslationServer.set_locale("ko")
	SaveManager.path = "user://capture_save.json"
	SaveManager.delete_save()
	SaveManager.new_game()
	OfflineContent.mail_claim(SaveManager, OfflineContent.MAIL[0])
	await _go(SceneManager.TITLE_SCENE)
	await _shot(dir, "01_title")
	var ts := get_tree().current_scene
	ts.get_node("Menu/Settings").grab_focus()
	await get_tree().create_timer(0.3).timeout
	await _shot(dir, "01b_title_select_settings")
	ts._on_credits()
	await _shot(dir, "01c_title_credits")
	ts._close_credits()
	await _go(SceneManager.LOBBY_SCENE)
	await _shot(dir, "02_lobby")
	await _go(SceneManager.CHARACTER_SCENE)
	await _shot(dir, "03_character_j")
	var cs := get_tree().current_scene
	cs._select_char(2)
	cs._select_tab(3)
	await _shot(dir, "04_character_stage_skill")
	await _go(SceneManager.GACHA_SCENE)
	get_tree().current_scene.find_child("PullTen", true, false).pressed.emit()
	await _shot(dir, "05_gacha")
	await _go(SceneManager.DISPATCH_SCENE)
	await _shot(dir, "06_dispatch")
	# 무기미도식 육성 화면들
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 9:
		Growth.roll_engram(SaveManager, rng, 0.6)
	SaveManager.char_state(&"j").break = 1
	SaveManager.char_state(&"j").shards = 24
	var es := Growth.engrams(SaveManager)
	Growth.equip(SaveManager, &"j", 0, es[0].uid)
	Growth.equip(SaveManager, &"j", 1, es[1].uid)
	Growth.add_trust(SaveManager, &"j", 47)
	await _go(SceneManager.CHARACTER_SCENE)
	cs = get_tree().current_scene
	cs._select_tab(4)
	cs._engram_slot = 2
	cs.refresh()
	await _shot(dir, "04b_character_engram")
	cs._select_tab(2)
	await _shot(dir, "04c_character_sync")
	cs._select_tab(3)
	await _shot(dir, "04d_character_skill_up")
	cs._select_tab(5)
	await _shot(dir, "04e_character_trust")
	await _go(SceneManager.INVENTORY_SCENE)
	await _shot(dir, "06b_inventory")
	for c in ["1-1", "1-2", "1-3", "1-4", "1-5", "2-1", "2-2", "2-3", "2-4", "2-5", "2-6"]:
		SaveManager.data.story.cleared.append(c)
	for c in ["R1-1", "R1-2", "R1-3", "R2-1", "R2-2", "R3-1"]:
		SaveManager.data.story.read.append(c)
	SaveManager.clear_stage("RC-1", 3)
	SaveManager.record_crisis(9400)
	await _go(SceneManager.OPS_SCENE)
	await _shot(dir, "06c_ops_hub")
	var ops := get_tree().current_scene
	ops.mode = "resource"
	ops._rebuild()
	await _shot(dir, "06d_ops_resource")
	ops.mode = "crisis"
	ops._rebuild()
	await _shot(dir, "06e_ops_crisis")
	ops.mode = ""
	var lob_check := DailyCheck.new()
	get_tree().current_scene.add_child(lob_check)
	await _shot(dir, "06f_daily_check")
	lob_check._pick(int(DailyCheck.today_scene()[2]))
	await _shot(dir, "06g_daily_check_answer")
	await _go(SceneManager.STORY_SCENE)
	await _shot(dir, "07_story")
	var story := get_tree().current_scene
	story.find_child("Node_1-1", true, false).pressed.emit()
	await _shot(dir, "07b_story_popup_1-1")
	story.popup.close()
	story.find_child("Node_1-2", true, false).pressed.emit()
	await _shot(dir, "07c_story_popup_locked")
	story.popup.close()
	SceneManager.battle_stage = "1-1"
	await _go(SceneManager.BATTLE_SCENE)
	var w: CombatWorld = get_tree().current_scene.world
	for u in w.party:
		u.controlled = false
		u.auto_skills = true
	w.leader.contamination = 80.0
	await _shot(dir, "08_battle", 7.0)
	await _shot(dir, "09_battle_later", 6.0)
	SaveManager.delete_save()
	get_tree().quit()
