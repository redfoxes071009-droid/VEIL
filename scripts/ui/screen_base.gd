class_name ScreenBase
extends Control
## 로비 하위 화면 공통 틀 — 스토리 맵 · 모집 화면과 같은 머리 부분을 씁니다.
## 배경: 스토리 맵 배경을 흐리게(assets/ui/common/screen_bg.jpg)
## 머리: PSD 아이콘 줄(뒤로 · V 엠블럼 · 메뉴) + 가운데 제목 + 재화 상자 3개(크레딧 · 에너지 · 크리스탈)
## 하위 클래스는 _build_content(content) 를 구현합니다. 본문 영역: (60, 200) ~ (1860, 1050)

const HEADER := preload("res://assets/ui/common/header.png")
const SCREEN_BG := preload("res://assets/ui/common/screen_bg.jpg")
const BOX := {"credit": preload("res://assets/ui/common/box_credit.png"),
	"energy": preload("res://assets/ui/common/box_energy.png"),
	"crystal": preload("res://assets/ui/common/box_crystal.png")}
const BOX_X := {"credit": 1010.0, "energy": 1310.0, "crystal": 1610.0}
const ACCENT := Color("#B8D2FF")
const PURPLE := Color("#7A58B0")
const CARD := Color(0.043, 0.047, 0.059, 0.92)
const CARD_LINE := Color(1, 1, 1, 0.16)
const SettingsPanelScene := preload("res://scenes/ui/settings_panel.tscn")

var title_key := ""
var content: Control
var _cur := {}
var _settings: Control


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new()
	bg.texture = SCREEN_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_build_background()

	var head := TextureRect.new()
	head.texture = HEADER
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	var t := UiStyle.label(title_key, 44, Color("#F2F3F5"), true)
	t.name = "Title"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.size = Vector2(700, 64)
	t.position = Vector2(960 - 350, 92)
	add_child(t)
	for c in BOX:
		var box := TextureRect.new()
		box.texture = BOX[c]
		box.position = Vector2(BOX_X[c], 36)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
		var l := Label.new()
		l.add_theme_font_override("font", UiStyle.FONT_BODY_BOLD)
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(BOX_X[c] + 70, 44)
		l.size = Vector2(160, 36)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_cur[c] = l
		_hot("Plus_" + c, Rect2(BOX_X[c] + 232, 40, 44, 44), _to_shop, "LOBBY_SHOP")
	_hot("BackButton", Rect2(92, 56, 106, 52), go_back, "MENU_BACK")
	_hot("EmblemButton", Rect2(198, 56, 106, 52), func(): SceneManager.change_scene(SceneManager.LOBBY_SCENE), "MENU_TO_LOBBY")
	_hot("MenuButton", Rect2(304, 56, 106, 52), _open_settings, "MENU_SETTINGS")

	content = Control.new()
	content.name = "Content"
	content.position = Vector2(60, 200)
	content.size = Vector2(1800, 850)
	add_child(content)
	_build_content(content)
	SaveManager.changed.connect(_refresh_currency)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(_refresh_currency)
	add_child(timer)
	_refresh_currency()


func _refresh_currency() -> void:
	if not SaveManager.is_loaded() or not is_inside_tree():
		return
	_cur.credit.text = OfflineContent._num(SaveManager.get_currency("credit"))
	_cur.energy.text = "%d / %d" % [SaveManager.get_currency("energy"), SaveManager.ENERGY_MAX]
	_cur.crystal.text = OfflineContent._num(SaveManager.get_currency("crystal"))


func _to_shop() -> void:
	if scene_file_path != SceneManager.SHOP_SCENE:
		SceneManager.change_scene(SceneManager.SHOP_SCENE)


func _build_background() -> void:
	pass


func _build_content(_c: Control) -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _settings:
			return
		go_back()


func go_back() -> void:
	SceneManager.change_scene(SceneManager.LOBBY_SCENE)


func _open_settings() -> void:
	if _settings:
		return
	_settings = SettingsPanelScene.instantiate()
	_settings.closed.connect(func(): _settings = null)
	add_child(_settings)


func _hot(nm: String, r: Rect2, cb: Callable, tip: String) -> LobbyHotspot:
	var h := LobbyHotspot.new()
	h.name = nm
	h.setup([[r.position.x, r.position.y], [r.end.x, r.position.y], [r.end.x, r.end.y], [r.position.x, r.end.y]])
	h.tooltip_text = tip
	h.pressed.connect(cb)
	add_child(h)
	return h


## 하단에 잠깐 뜨는 안내 문구.
func toast(text: String) -> void:
	var p := UiStyle.panel(Color(0.04, 0.05, 0.07, 0.95), ACCENT, 14)
	p.add_child(UiStyle.label(text, 18))
	add_child(p)
	p.reset_size()
	p.position = Vector2(960 - p.size.x / 2, 980)
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


# ---------------------------------------------------------------- 공통 부품 (모든 하위 화면이 같은 모양)

## 카드: 어두운 반투명 바탕 + 얇은 테두리 + 왼쪽 강조 막대 (스토리 맵 노드 모양)
static func card(accent: Color = PURPLE, margin: int = 22) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD
	sb.border_color = CARD_LINE
	sb.set_border_width_all(1)
	sb.border_width_left = 5
	sb.border_color = CARD_LINE
	sb.set_content_margin_all(margin)
	sb.content_margin_left = margin + 6
	p.add_theme_stylebox_override("panel", sb)
	p.draw.connect(func(): p.draw_rect(Rect2(0, 0, 5, p.size.y), accent))
	return p


## 버튼: 주(보라 채움) · 보조(어두운 바탕 + 테두리). 이야기 맵 「출격」 버튼과 같은 모양.
static func action_button(text: String, primary: bool = true, size: int = 18, min_w: float = 160) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 52)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_font_override("font", UiStyle.FONT_BODY_BOLD)
	var bg := PURPLE if primary else Color(0.06, 0.07, 0.09, 0.95)
	var n := UiStyle.box(bg, Color(0, 0, 0, 0) if primary else Color(1, 1, 1, 0.3), 0, 10)
	n.set_border_width_all(0 if primary else 1)
	var h := n.duplicate()
	h.bg_color = bg.lightened(0.15)
	h.border_color = Color.WHITE
	h.set_border_width_all(1)
	var dis := n.duplicate()
	dis.bg_color = Color(0.16, 0.17, 0.2, 0.9)
	dis.set_border_width_all(0)
	b.add_theme_stylebox_override("normal", n)
	for s in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(s, h)
	b.add_theme_stylebox_override("disabled", dis)
	for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(s, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color("#7D848C"))
	return b


## 작은 태그 (스토리 정보 창의 「메인」 태그 모양)
static func tag(text: String, color: Color = PURPLE) -> PanelContainer:
	var p := UiStyle.panel(color, Color(0, 0, 0, 0), 6)
	p.add_child(UiStyle.label(text, 13, Color.WHITE, true))
	return p


## 탭 줄 (캐릭터 정보 화면의 특성/상세 정보 버튼과 같은 색: 선택 #7786AD 80% · 비선택 30%)
static func tab_row(keys: Array, selected: int, cb: Callable, w: float = 220) -> HBoxContainer:
	var h := UiStyle.hbox(0)
	for i in keys.size():
		var b := Button.new()
		b.name = "Tab_%d" % i
		b.text = keys[i]
		b.custom_minimum_size = Vector2(w, 52)
		b.add_theme_font_override("font", UiStyle.FONT_BODY_BOLD)
		b.add_theme_font_size_override("font_size", 19)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#7786AD", 0.8 if i == selected else 0.3)
		var hv := sb.duplicate()
		hv.bg_color = Color("#7786AD", 0.9 if i == selected else 0.5)
		b.add_theme_stylebox_override("normal", sb)
		for s in ["hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(s, hv)
		for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(s, Color.WHITE)
		b.pressed.connect(cb.bind(i))
		h.add_child(b)
	return h
