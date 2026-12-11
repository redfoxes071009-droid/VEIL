class_name SigninPopup
extends Control
## 출석 체크 (7일 주기) — 로비에 처음 들어올 때 하루 한 번 뜹니다 (리버스: 1999 · 무기미도 출석 보상).

signal closed

var _row: HBoxContainer
var _btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := ScreenBase.card(ScreenBase.ACCENT, 36)
	panel.name = "Panel"
	add_child(panel)
	var v := UiStyle.vbox(22)
	panel.add_child(v)
	v.add_child(UiStyle.label("SIGNIN_TITLE", 36, Color("#F2F3F5"), true))
	v.add_child(UiStyle.label("SIGNIN_HINT", 16, UiStyle.TEXT_MUTED))
	_row = UiStyle.hbox(12)
	v.add_child(_row)
	var idx := Missions.signin_index(SaveManager)
	for i in Missions.SIGNIN.size():
		var got := i < idx
		var today := i == idx and Missions.signin_available(SaveManager)
		var c := PanelContainer.new()
		c.name = "Day_%d" % (i + 1)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#7786AD", 0.8) if today else Color(0.06, 0.07, 0.09, 0.95)
		sb.border_color = Color.WHITE if today else Color(1, 1, 1, 0.18)
		sb.set_border_width_all(2 if today else 1)
		sb.set_content_margin_all(14)
		c.add_theme_stylebox_override("panel", sb)
		c.custom_minimum_size = Vector2(170, 190)
		var cv := UiStyle.vbox(10)
		cv.add_child(UiStyle.label(tr("SIGNIN_DAY") % (i + 1), 18, Color.WHITE, true))
		cv.add_child(UiStyle.wrap_label(OfflineContent.reward_text(Missions.SIGNIN[i]), 15, 140, Color("#E6E8EB")))
		if got:
			cv.add_child(UiStyle.label("CLAIMED", 16, ScreenBase.ACCENT, true))
		c.add_child(cv)
		c.modulate = Color(1, 1, 1, 0.5) if got else Color.WHITE
		_row.add_child(c)
	var h := UiStyle.hbox(14)
	_btn = ScreenBase.action_button(tr("SIGNIN_CLAIM"), true, 20, 260)
	_btn.name = "ClaimButton"
	_btn.pressed.connect(_claim)
	h.add_child(_btn)
	var close := ScreenBase.action_button(tr("SETTINGS_CLOSE"), false, 18, 160)
	close.name = "CloseButton"
	close.pressed.connect(_close)
	h.add_child(close)
	v.add_child(h)
	panel.reset_size()
	panel.position = ((Vector2(1920, 1080) - panel.size) * 0.5).floor()
	_btn.grab_focus.call_deferred()


## 조각 선택 보상은 돌파 단계가 가장 낮은 캐릭터에게.
static func pick_char() -> StringName:
	var best: StringName = Progression.ROSTER[0]
	var lo := 99
	for id in Progression.ROSTER:
		var b := int(SaveManager.char_state(id).break)
		if b < lo:
			lo = b
			best = id
	return best


func _claim() -> void:
	var r := Missions.signin_claim(SaveManager, pick_char())
	if not r.is_empty():
		_btn.text = OfflineContent.reward_text(r)
		_btn.disabled = true
		var tw := create_tween()
		tw.tween_interval(0.9)
		tw.tween_callback(_close)
	else:
		_close()


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
