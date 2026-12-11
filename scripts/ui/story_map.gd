extends Control
## 스토리 맵 — Photoshop 「VEIL_스토리맵_UI.psd」의 모양을 그대로 쓰되, 지도는 가로로 끊김 없이 이어집니다.
## 고정 UI(상단 바 · 재화 · 진행 엠블럼 · 배너): assets/ui/story_map/story_hud.png (PSD 고정 UI에서 지도 부분만 뺀 것)
## 노드: PSD 노드에서 글자만 지운 틀(tpl_main / tpl_sub / tpl_record / tpl_boss) 위에 코드를 글자로 그립니다.
## 지도: 마우스 휠 · 끌기 · 방향키 · 장막 좌우 버튼으로 스크롤. 노드 위치는 StageDefs.STAGES 의 x · row.

const DIR := "res://assets/ui/story_map/"
const SettingsPanelScene := preload("res://scenes/ui/settings_panel.tscn")
const ROW_Y := [568.0, 450.0]          ## 아래 줄(메인 · 기록) · 위 줄(서브)
const NODE_SIZE := Vector2(212, 82)
const LINE := Color(1, 1, 1, 0.82)
const LOCKED := Color(0.5, 0.5, 0.55)
const HOVER := Color(1.18, 1.18, 1.22)
const STAR_ON := Color("#FFD24A")
const STAR_OFF := Color(1, 1, 1, 0.22)
const BG_PARALLAX := 0.04

var layout: Dictionary
var node_buttons := {}       ## code -> TextureButton
var popup: StagePopup
var scroll := 0.0            ## 지도 왼쪽 끝이 화면 왼쪽에서 얼마나 밀렸는지 (0 ~ MAP_WIDTH-1920)
var _target := 0.0
var _map: Control
var _bg: TextureRect
var _energy: Label
var _crystal: Label
var _progress: Label
var _total: Label
var _part: Label
var _bar: Control
var _settings: Control
var _drag := false
var _drag_moved := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	GameManager.set_state(GameManager.State.TITLE)
	layout = JSON.parse_string(FileAccess.get_file_as_string(DIR + "story_layout.json"))
	_build()
	refresh()
	var focus_code := next_stage()
	scroll_to_stage(focus_code, true)
	var b: Control = node_buttons.get(focus_code)
	if b:
		b.grab_focus.call_deferred()
	(func(): Tutorial.show_once(self, "story", "TUT_STORY_TITLE", "TUT_STORY_BODY")).call_deferred()


func max_scroll() -> float:
	return maxf(0.0, StageDefs.MAP_WIDTH - 1920.0)


## 처음 열 때 보여 줄 노드: 아직 끝내지 않은 첫 번째 아래 줄 노드 (모두 끝났으면 마지막).
static func next_stage() -> String:
	var last := ""
	for code in StageDefs.STAGES:
		if int(StageDefs.STAGES[code].row) != 0:
			continue
		last = code
		if StageDefs.is_unlocked(SaveManager, code) and not StageDefs.is_cleared(SaveManager, code):
			return code
	return last


func scroll_to_stage(code: String, instant := false) -> void:
	if code == "" or not StageDefs.STAGES.has(code):
		return
	var x: float = StageDefs.STAGES[code].x
	set_scroll(x + NODE_SIZE.x * 0.5 - 960.0, instant)


func set_scroll(v: float, instant := false) -> void:
	_target = clampf(v, 0.0, max_scroll())
	if instant:
		scroll = _target
		_apply_scroll()


func _process(delta: float) -> void:
	if absf(_target - scroll) > 0.5:
		scroll = lerpf(scroll, _target, 1.0 - exp(-delta * 12.0))
		_apply_scroll()
	elif scroll != _target:
		scroll = _target
		_apply_scroll()


func _apply_scroll() -> void:
	if _map == null:
		return
	_map.position.x = -roundf(scroll)
	_bg.position.x = -roundf(scroll * BG_PARALLAX)
	var center := scroll + 960.0
	var part := StageDefs.part_at(center)
	if _part.text != part:
		_part.text = part
		_progress_refresh()
	_bar.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if popup.visible:
			popup.close()
		elif _settings:
			pass
		else:
			SceneManager.change_scene(SceneManager.LOBBY_SCENE)
	elif not popup.visible and event is InputEventKey and event.pressed:
		if event.keycode == KEY_PAGEDOWN:
			_jump_part(1)
		elif event.keycode == KEY_PAGEUP:
			_jump_part(-1)


## 지도 위 빈 곳: 휠 · 끌기로 스크롤.
func _map_input(event: InputEvent) -> void:
	if popup.visible:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			set_scroll(_target + 180.0)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			set_scroll(_target - 180.0)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_drag = event.pressed
			_drag_moved = 0.0
	elif event is InputEventMouseMotion and _drag:
		_drag_moved += absf(event.relative.x)
		set_scroll(_target - event.relative.x, true)
	elif event is InputEventPanGesture:
		set_scroll(_target + event.delta.x * 40.0)


func _tex(name: String) -> Texture2D:
	return load(DIR + name)


func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1])


func _build() -> void:
	_bg = TextureRect.new()
	_bg.texture = _tex("story_bg.jpg")
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.size = Vector2(1920 + max_scroll() * BG_PARALLAX + 4, 1080 * (1.0 + max_scroll() * BG_PARALLAX / 1920.0))
	_bg.position.y = -(_bg.size.y - 1080) * 0.5
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	# 스크롤되는 지도
	_map = Control.new()
	_map.name = "Map"
	_map.size = Vector2(StageDefs.MAP_WIDTH, 1080)
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.gui_input.connect(_map_input)
	add_child(_map)
	var lines := MapLines.new()
	lines.name = "Lines"
	lines.size = _map.size
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(lines)
	for z in StageDefs.ZONES:
		_zone_label(z)

	for code in StageDefs.STAGES:
		_map.add_child(_make_node(code))

	# 고정 UI
	var hud := TextureRect.new()
	hud.texture = _tex("story_hud.png")
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var t: Dictionary = layout.texts
	_energy = _place_text(t["에너지"], UiStyle.FONT_BODY_BOLD)
	_crystal = _place_text(t["크리스탈"], UiStyle.FONT_BODY_BOLD)
	_progress = _place_text(t["진행 수"], UiStyle.FONT_DISPLAY_BOLD)
	_total = _place_text(t["전체 수"], UiStyle.FONT_DISPLAY_SEMIBOLD)
	_part = _place_text({"pos": [1007, 147], "size": 50, "color": "#F2F3F5", "justify": "left", "text": "P1"}, UiStyle.FONT_DISPLAY_BOLD)
	_part.name = "PartLabel"

	_bar = PartBar.new()
	_bar.name = "PartBar"
	_bar.owner_map = self
	_bar.position = Vector2(760, 1028)
	_bar.size = Vector2(400, 24)
	add_child(_bar)

	var h: Dictionary = layout.hotspots
	var icons := _rect(h["아이콘 / 뒤로 · 엠블럼 · 메뉴"])
	var third := icons.size.x / 3.0
	_hotspot("BackButton", Rect2(icons.position, Vector2(third, icons.size.y)), func(): SceneManager.change_scene(SceneManager.LOBBY_SCENE), "MENU_TO_LOBBY")
	_hotspot("EmblemButton", Rect2(icons.position + Vector2(third, 0), Vector2(third, icons.size.y)), func(): SceneManager.change_scene(SceneManager.LOBBY_SCENE), "MENU_TO_LOBBY")
	_hotspot("MenuButton", Rect2(icons.position + Vector2(third * 2, 0), Vector2(third, icons.size.y)), _open_settings, "MENU_SETTINGS")
	var arrows := _rect(h["좌우 버튼"])
	_hotspot("PrevChapter", Rect2(arrows.position, Vector2(84, arrows.size.y)), _jump_part.bind(-1), "STORY_PREV_CHAPTER")
	_hotspot("NextChapter", Rect2(arrows.end.x - 84, arrows.position.y, 84, arrows.size.y), _jump_part.bind(1), "STORY_NEXT_CHAPTER")
	_hotspot("EventBanner", _rect(h["배너 바탕"]), func(): SceneManager.change_scene(SceneManager.EVENT_SCENE), "LOBBY_EVENT")
	_hotspot("EnergyPlus", _rect(h["에너지 / + 버튼"]), func(): SceneManager.change_scene(SceneManager.SHOP_SCENE), "SHOP_ENERGY")
	_hotspot("CrystalPlus", _rect(h["크리스탈 / + 버튼"]), func(): SceneManager.change_scene(SceneManager.SHOP_SCENE), "LOBBY_SHOP")

	popup = StagePopup.new()
	popup.name = "StagePopup"
	add_child(popup)
	popup.closed.connect(refresh)
	SaveManager.changed.connect(refresh)


func _make_node(code: String) -> TextureButton:
	var d := StageDefs.get_def(code)
	var b := TextureButton.new()
	b.name = "Node_" + code
	var tpl := "tpl_record.png" if d.type == "record" else ("tpl_boss.png" if StageDefs.is_boss(code) else ("tpl_sub.png" if d.type == "sub" else "tpl_main.png"))
	b.texture_normal = _tex(tpl)
	b.position = Vector2(float(d.x), ROW_Y[int(d.row)])
	b.size = NODE_SIZE
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = tr(d.title_key)
	b.mouse_entered.connect(_hover.bind(b, true))
	b.mouse_exited.connect(_hover.bind(b, false))
	b.focus_entered.connect(_hover.bind(b, true))
	b.focus_entered.connect(_ensure_visible.bind(b))
	b.focus_exited.connect(_hover.bind(b, false))
	b.pressed.connect(func():
		if _drag_moved < 8.0:
			open_stage(code))
	b.gui_input.connect(_map_input)

	var lab := Label.new()
	lab.name = "Code"
	lab.text = code
	lab.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	lab.add_theme_font_size_override("font_size", 40)
	lab.add_theme_color_override("font_color", Color.WHITE)
	lab.position = Vector2(83, 70 - UiStyle.FONT_DISPLAY_BOLD.get_ascent(40))
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lab)

	var badge := TextureRect.new()
	badge.name = "Badge"
	badge.position = Vector2(187, -11)
	badge.size = Vector2(34, 38)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(badge)

	var done := UiStyle.label("STORY_DONE_TAG", 13, Color("#E6E8EB"), true)
	done.name = "DoneTag"
	done.position = Vector2(82, -22)
	done.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(done)

	var stars := Label.new()
	stars.name = "Stars"
	stars.position = Vector2(120, 84)
	stars.add_theme_font_size_override("font_size", 16)
	stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(stars)
	node_buttons[code] = b
	return b


func _zone_label(z: Array) -> void:
	var x: float = z[0]
	var v := Control.new()
	v.position = Vector2(x + 30, 284)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.add_child(v)
	var head := UiStyle.hbox(8)
	head.add_child(UiStyle.label("STORY_TIME", 13, Color("#C9CDD2")))
	var tag := UiStyle.label("▣  " + tr("STORY_ZONE_TAG"), 9, Color("#8A9099"))
	head.add_child(tag)
	v.add_child(head)
	var time := Label.new()
	time.text = z[1]
	time.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	time.add_theme_font_size_override("font_size", 40)
	time.add_theme_color_override("font_color", Color("#F2F3F5"))
	time.position = Vector2(-2, 14)
	v.add_child(time)
	var place := UiStyle.label(z[2], 13, Color("#C9CDD2"))
	place.position = Vector2(0, 72)
	v.add_child(place)


## PSD 글자 레이어 정보(기준선 위치 · 크기 · 색 · 정렬)대로 Label 을 놓습니다.
func _place_text(info: Dictionary, font: Font) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	var sz := int(info.size)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", Color(info.color))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ascent := font.get_ascent(sz)
	var width := 260.0
	var x: float = info.pos[0]
	match info.justify:
		"center":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			x -= width / 2.0
		"right":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			x -= width
	l.position = Vector2(x, float(info.pos[1]) - ascent)
	l.size = Vector2(width, font.get_height(sz))
	l.text = info.text
	add_child(l)
	return l


func _hotspot(nm: String, r: Rect2, cb: Callable, tip: String) -> void:
	var b := Button.new()
	b.name = nm
	b.flat = true
	b.position = r.position
	b.size = r.size
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, empty)
	b.pressed.connect(cb)
	add_child(b)


func _hover(b: TextureButton, on: bool) -> void:
	var code := String(b.name).trim_prefix("Node_")
	var base := Color.WHITE if StageDefs.is_unlocked(SaveManager, code) else LOCKED
	b.self_modulate = base * (HOVER if on else Color.WHITE)


## 키보드로 노드를 옮겨 다닐 때 화면 밖이면 따라 스크롤.
func _ensure_visible(b: Control) -> void:
	var x := b.position.x
	if x - scroll < 140.0 or x + NODE_SIZE.x - scroll > 1780.0:
		set_scroll(x + NODE_SIZE.x * 0.5 - 960.0)


func _jump_part(dir: int) -> void:
	var names: Array = []
	for p in StageDefs.PARTS:
		names.append(p[0])
	var i := names.find(StageDefs.part_at(scroll + 960.0))
	var j := clampi(i + dir, 0, names.size() - 1)
	if j == i:
		_toast("STORY_CHAPTER_LOCKED" if dir > 0 else "STORY_FIRST_PART")
		return
	set_scroll(StageDefs.part_start(names[j]) - 40.0)


func refresh() -> void:
	if not SaveManager.is_loaded():
		return
	_energy.text = "%d / %d" % [SaveManager.get_currency("energy"), SaveManager.ENERGY_MAX]
	_crystal.text = OfflineContent._num(SaveManager.get_currency("crystal"))
	_progress_refresh()
	for code in node_buttons:
		var b: TextureButton = node_buttons[code]
		var unlocked := StageDefs.is_unlocked(SaveManager, code)
		var battle := StageDefs.is_battle(code)
		var cleared := StageDefs.is_cleared(SaveManager, code)
		b.self_modulate = Color.WHITE if unlocked else LOCKED
		b.get_node("Code").modulate = Color.WHITE if unlocked else Color(1, 1, 1, 0.55)
		var badge: TextureRect = b.get_node("Badge")
		badge.visible = battle
		badge.texture = _tex("badge_rank.png" if unlocked else "badge_lock.png")
		b.get_node("DoneTag").visible = not battle and cleared
		var stars: Label = b.get_node("Stars")
		stars.visible = battle and cleared
		if stars.visible:
			var n := StageDefs.stars(SaveManager, code)
			stars.text = "★".repeat(n) + "☆".repeat(3 - n)
			stars.add_theme_color_override("font_color", STAR_ON)
	_map.get_node("Lines").queue_redraw()


func _progress_refresh() -> void:
	if not SaveManager.is_loaded():
		return
	var part := StageDefs.part_at(scroll + 960.0)
	_progress.text = str(StageDefs.cleared_count(SaveManager, part))
	_total.text = "/%d" % StageDefs.battle_count(part)


func open_stage(code: String) -> void:
	popup.open(code)


func _toast(key: String) -> void:
	var p := UiStyle.panel(Color(UiStyle.BG_PANEL_RAISED, 0.95), Color("#7A58B0"), 14)
	p.add_child(UiStyle.label(key, 18))
	add_child(p)
	p.reset_size()
	p.position = Vector2(960 - p.size.x / 2, 960)
	var tw := create_tween()
	tw.tween_interval(1.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


func _open_settings() -> void:
	if _settings:
		return
	_settings = SettingsPanelScene.instantiate()
	_settings.closed.connect(func(): _settings = null)
	add_child(_settings)


## 노드 사이 연결선 · 지역 구분 점선 (PSD 선 스타일: 흰 선 + 끝 동그라미).
class MapLines:
	extends Control

	func _draw() -> void:
		var st: Dictionary = StageDefs.STAGES
		for z in StageDefs.ZONES:
			var x: float = z[0]
			var y := 258.0
			while y < 960.0:
				draw_line(Vector2(x, y), Vector2(x, y + 6), Color(1, 1, 1, 0.28), 1.0)
				y += 11.0
		# 아래 줄: 이웃 노드끼리
		var lower: Array = []
		for code in st:
			if int(st[code].row) == 0:
				lower.append(code)
		lower.sort_custom(func(a, b): return st[a].x < st[b].x)
		var y0 := 609.0
		for i in range(1, lower.size()):
			var a: float = st[lower[i - 1]].x + 210.0
			var b: float = st[lower[i]].x - 5.0
			_seg(Vector2(a, y0), Vector2(b, y0), _done(lower[i - 1]))
		# 위 줄: 서브 의뢰 — 앞 서브 또는 아래 줄 노드에서 갈라짐
		var y1 := 491.0
		for code in st:
			var d: Dictionary = st[code]
			if int(d.row) != 1:
				continue
			var x0: float = d.x
			var from_sub := ""
			for req in d.unlock:
				if st.has(req) and int(st[req].row) == 1:
					from_sub = req
			if from_sub != "":
				_seg(Vector2(st[from_sub].x + 210.0, y1), Vector2(x0 - 5.0, y1), _done(from_sub))
				continue
			var drop := _drop_x(d, lower)
			var cleared: bool = d.unlock.is_empty() or _done(d.unlock[0])
			draw_line(Vector2(drop, y1), Vector2(drop, 568.0), Color(LINE, 0.82 if cleared else 0.3), 2.0)
			if drop < x0:
				_seg(Vector2(drop, y1), Vector2(x0 - 5.0, y1), cleared)
			else:
				_seg(Vector2(drop, y1), Vector2(x0 + 212.0, y1), cleared, false)
				draw_line(Vector2(x0 + 212.0, y1), Vector2(drop, y1), Color(LINE, 0.82 if cleared else 0.3), 2.0)

	func _drop_x(d: Dictionary, lower: Array) -> float:
		var st: Dictionary = StageDefs.STAGES
		for req in d.unlock:
			if st.has(req) and int(st[req].row) == 0:
				return st[req].x + 106.0
		var best := 457.0
		var bd := INF
		for code in lower:
			var cx: float = st[code].x + 106.0
			if absf(cx - d.x) < bd:
				bd = absf(cx - d.x)
				best = cx
		return best

	func _done(code: String) -> bool:
		return StageDefs.is_cleared(SaveManager, code)

	func _seg(a: Vector2, b: Vector2, lit: bool, dot := true) -> void:
		var c := Color(LINE, 0.82 if lit else 0.3)
		draw_line(a, b, c, 2.0)
		if dot:
			draw_circle(b, 4.5, Color("#0B0C0F"))
			draw_arc(b, 4.5, 0, TAU, 16, c, 1.6, true)


## 화면 아래 파트 막대: 지금 보고 있는 구간과 파트 경계를 표시, 눌러서 이동.
class PartBar:
	extends Control
	var owner_map: Control

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var k := clampf(event.position.x / size.x, 0.0, 1.0)
			owner_map.set_scroll(k * StageDefs.MAP_WIDTH - 960.0)
			accept_event()

	func _draw() -> void:
		var w := size.x
		var mw: float = StageDefs.MAP_WIDTH
		draw_rect(Rect2(0, 10, w, 3), Color(1, 1, 1, 0.16))
		for p in StageDefs.PARTS:
			var x: float = p[1] / mw * w
			draw_rect(Rect2(x, 6, 1, 11), Color(1, 1, 1, 0.4))
			draw_string(UiStyle.FONT_DISPLAY_SEMIBOLD, Vector2(x + 5, 5), p[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.55))
		var s: float = owner_map.scroll
		draw_rect(Rect2(s / mw * w, 9, 1920.0 / mw * w, 5), Color("#B8D2FF"))
