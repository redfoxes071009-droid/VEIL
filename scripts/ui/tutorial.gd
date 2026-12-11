class_name Tutorial
extends Control
## 처음 한 번만 뜨는 안내 (로비 · 스토리 맵 · 편성 · 전투 · 건설). 본 안내는 저장(data.tutorial)에 남습니다.
## highlight: 강조할 화면 영역 (전역 좌표). 주변을 어둡게 하고 그 부분만 밝게 둡니다.

signal closed

## 테스트 · 화면 캡처에서 끄기 위한 값
static var enabled := true

var id := ""
var hole := Rect2()
var pause_game := false
var _panel: PanelContainer


static func show_once(host: Node, tut_id: String, title_key: String, body_key: String, highlight: Rect2 = Rect2(), pause: bool = false) -> Tutorial:
	if not enabled or not SaveManager.is_loaded():
		return null
	var seen: Array = SaveManager.data.get("tutorial", [])
	if tut_id in seen:
		return null
	var t := Tutorial.new()
	t.id = tut_id
	t.hole = highlight
	t.pause_game = pause
	t.name = "Tutorial"
	t._build(title_key, body_key)
	host.add_child(t)
	return t


func _build(title_key: String, body_key: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 50
	_panel = ScreenBase.card(ScreenBase.ACCENT, 30)
	var v := UiStyle.vbox(14)
	v.add_child(UiStyle.label("TUT_TAG", 14, ScreenBase.ACCENT, true))
	v.add_child(UiStyle.label(title_key, 30, Color("#F2F3F5"), true))
	v.add_child(UiStyle.wrap_label(body_key, 18, 640, Color("#D6DADF")))
	var ok := ScreenBase.action_button(tr("TUT_OK"), true, 19, 200)
	ok.name = "TutorialOk"
	ok.pressed.connect(close)
	v.add_child(ok)
	_panel.add_child(v)
	add_child(_panel)
	ok.grab_focus.call_deferred()


func _ready() -> void:
	if pause_game:
		get_tree().paused = true
	_panel.reset_size()
	var vp := get_viewport_rect().size
	var p := (vp - _panel.size) * 0.5
	if hole.has_area():
		# 강조 영역과 겹치지 않는 쪽에 창을 둠
		p.x = hole.end.x + 40 if hole.get_center().x < vp.x * 0.5 else hole.position.x - _panel.size.x - 40
		p.y = clampf(hole.get_center().y - _panel.size.y * 0.5, 40, vp.y - _panel.size.y - 40)
		p.x = clampf(p.x, 40, vp.x - _panel.size.x - 40)
	_panel.position = p.floor()


func _draw() -> void:
	var vp := get_viewport_rect().size
	var c := Color(0, 0, 0, 0.62)
	if not hole.has_area():
		draw_rect(Rect2(Vector2.ZERO, vp), c)
		return
	var h := hole.grow(8)
	draw_rect(Rect2(0, 0, vp.x, h.position.y), c)
	draw_rect(Rect2(0, h.end.y, vp.x, vp.y - h.end.y), c)
	draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), c)
	draw_rect(Rect2(h.end.x, h.position.y, vp.x - h.end.x, h.size.y), c)
	draw_rect(h, ScreenBase.ACCENT, false, 3.0)


func close() -> void:
	if SaveManager.is_loaded():
		if not SaveManager.data.has("tutorial"):
			SaveManager.data.tutorial = []
		if not id in SaveManager.data.tutorial:
			SaveManager.data.tutorial.append(id)
		SaveManager.save_game()
	if pause_game:
		get_tree().paused = false
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
