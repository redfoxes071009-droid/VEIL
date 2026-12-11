extends Node2D
## 전투 씬: 640×360 픽셀 전투 화면을 3배 확대(최근접 필터) + 고해상도 HUD.

const PIXEL_SCALE := 3

var world: CombatWorld
var controller: PlayerController
var hud: BattleHud
var _result: Control
## 배속은 전투 사이에도 유지 (1 또는 2). 자동 전투도 유지.
static var speed := 1
static var auto := false


func _ready() -> void:
	var container := SubViewportContainer.new()
	container.name = "PixelView"
	container.stretch = true
	container.stretch_shrink = PIXEL_SCALE
	container.size = Vector2(1920, 1080)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(container)
	var vp := SubViewport.new()
	vp.name = "World"
	vp.size = Vector2i(640, 360)
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.handle_input_locally = true
	container.add_child(vp)

	world = CombatWorld.new()
	world.name = "CombatWorld"
	vp.add_child(world)
	if SaveManager.is_loaded():
		world.mods = SaveManager.party_mods()
	world.setup_stage(SaveManager.party_levels() if SaveManager.is_loaded() else {}, 0, StageDefs.get_def(SceneManager.battle_stage),
		SaveManager.party_order() if SaveManager.is_loaded() else [])
	for u in world.party:
		if u != world.leader:
			u.auto_skills = SettingsManager.ally_auto_skills
	world.battle_finished.connect(_on_finished)

	controller = PlayerController.new()
	controller.name = "PlayerController"
	add_child(controller)
	controller.setup(world)

	hud = BattleHud.new()
	add_child(hud)
	hud.setup(world)
	hud.auto_btn.pressed.connect(func(): set_auto(not auto))
	hud.speed_btn.pressed.connect(func(): set_speed(2 if speed == 1 else 1))
	set_auto(auto)
	set_speed(speed)
	GameManager.set_state(GameManager.State.PLAYING)
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	(func(): Tutorial.show_once(holder, "battle", "TUT_BATTLE_TITLE", "TUT_BATTLE_BODY", Rect2(), true)).call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and world.state == CombatWorld.State.RUNNING:
		if event.keycode == KEY_T:
			set_auto(not auto)
		elif event.keycode == KEY_X:
			set_speed(2 if speed == 1 else 1)


## 자동 전투: J도 AI가 움직임 (단말 → 출구, 스킬 자동). 동료 스킬도 자동.
func set_auto(on: bool) -> void:
	auto = on
	for u in world.party:
		u.controlled = false
	world.leader.controlled = not on
	for u in world.party:
		u.auto_skills = on or (u != world.leader and SettingsManager.ally_auto_skills)
	hud.auto_btn.text = tr("HUD_AUTO_ON") if on else tr("HUD_AUTO_OFF")
	_mark(hud.auto_btn, on)


func set_speed(v: int) -> void:
	speed = v
	Engine.time_scale = float(v)
	hud.speed_btn.text = "▶▶ x%d" % v if v > 1 else "▶ x1"
	_mark(hud.speed_btn, v > 1)


static func _mark(b: Button, on: bool) -> void:
	b.modulate = Color(1.25, 1.2, 1.5) if on else Color.WHITE


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _on_finished(won: bool) -> void:
	Engine.time_scale = 1.0
	world.sfx("victory" if won else "defeat")
	var stars := world.stars_earned()
	await get_tree().create_timer(0.8).timeout
	var reward := {}
	var code := SceneManager.battle_stage
	if code == OpsDefs.CRISIS and SaveManager.is_loaded():
		# 위기 대응: 이기든 시간이 끝나든 점수를 기록
		var sc := OpsDefs.score(world.boss_damage, won, world.hard_limit - world.elapsed)
		reward = {"crisis_score": sc, "new_best": SaveManager.record_crisis(sc)}
		won = true
	elif won and SaveManager.is_loaded():
		reward = SaveManager.clear_stage(code, stars)
	GameManager.set_state(GameManager.State.TITLE)
	_show_result(won, reward)


func _show_result(won: bool, reward: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_result = Control.new()
	_result.name = "Result"
	_result.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_result)
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.78)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result.add_child(scrim)
	var p := ScreenBase.card(ScreenBase.ACCENT if won else Color("#E5484D"), 44)
	p.custom_minimum_size = Vector2(820, 0)
	_result.add_child(p)
	var col := UiStyle.vbox(18)
	p.add_child(col)
	var code := SceneManager.battle_stage
	col.add_child(UiStyle.label("FILE / •  " + code, 16, Color("#C9CDD2")))
	col.add_child(UiStyle.label("OPS_CRISIS_END" if reward.has("crisis_score") else ("RESULT_WIN" if won else "RESULT_LOSE"), 56, Color("#F2F3F5"), true))
	if reward.has("crisis_score"):
		var sl := UiStyle.label(tr("OPS_SCORE") % OfflineContent._num(int(reward.crisis_score)), 44, Color("#FFD24A"), true)
		sl.name = "Score"
		col.add_child(sl)
		col.add_child(UiStyle.label(tr("OPS_SCORE_BEST") % OfflineContent._num(int(OpsDefs.state(SaveManager).best)), 18, ScreenBase.ACCENT if reward.new_best else UiStyle.TEXT_MUTED, true))
		col.add_child(UiStyle.label(tr("OPS_SCORE_HINT"), 15, UiStyle.TEXT_MUTED))
	elif won:
		var n := int(reward.get("stars", 1))
		var st := UiStyle.label("★".repeat(n) + "☆".repeat(3 - n), 44, Color("#FFD24A"), true)
		st.name = "Stars"
		col.add_child(st)
		var conds := UiStyle.vbox(4)
		var ok := [true, not world.any_ally_down(), world.elapsed <= world.time_limit()]
		var keys := [tr("STAR_COND_CLEAR"), tr("STAR_COND_NO_DOWN"), tr("STAR_COND_TIME") % int(world.time_limit())]
		for i in 3:
			conds.add_child(UiStyle.label(("★ " if ok[i] else "☆ ") + keys[i], 15, UiStyle.TEXT_PRIMARY if ok[i] else UiStyle.TEXT_MUTED))
		col.add_child(conds)
		var r := reward.duplicate()
		r.erase("first_clear")
		r.erase("stars")
		col.add_child(UiStyle.label(OfflineContent.reward_text(r), 20, Color("#E6E8EB"), true))
		var extra := "%s +%d · %s +%d · %s %d:%02d" % [tr("RESULT_PLAYER_EXP"), int(r.get("player_exp", 0)), tr("RESULT_BP_XP"), int(r.get("bp_xp", 0)),
			tr("RESULT_TIME"), int(world.elapsed) / 60, int(world.elapsed) % 60]
		col.add_child(UiStyle.label(extra, 16, UiStyle.TEXT_MUTED))
		if reward.get("first_clear", false):
			col.add_child(UiStyle.label("RESULT_FIRST_CLEAR", 16, ScreenBase.ACCENT, true))
		if n == 3 and not reward.has("crisis_score"):
			col.add_child(UiStyle.label("RESULT_SWEEP_OPEN", 15, ScreenBase.ACCENT))
	else:
		col.add_child(UiStyle.label("RESULT_LOSE_HINT", 18, UiStyle.TEXT_MUTED))
	var row := UiStyle.hbox(16)
	var ops := OpsDefs.is_ops(code)
	var lobby := ScreenBase.action_button(tr("OPS_BACK" if ops else "RESULT_TO_STORY"), true, 20, 260)
	lobby.name = "ToStory"
	lobby.pressed.connect(func(): SceneManager.change_scene(SceneManager.OPS_SCENE if ops else SceneManager.STORY_SCENE))
	row.add_child(lobby)
	var retry := ScreenBase.action_button(tr("RESULT_RETRY"), false, 20, 220)
	retry.name = "Retry"
	retry.pressed.connect(func():
		if SaveManager.start_stage(SceneManager.battle_stage):
			SceneManager.change_scene(SceneManager.BATTLE_SCENE)
		else:
			retry.text = tr("ERR_ENERGY"))
	row.add_child(retry)
	col.add_child(row)
	p.reset_size()
	p.position = ((Vector2(1920, 1080) - p.size) * 0.5).floor()
	lobby.grab_focus()
