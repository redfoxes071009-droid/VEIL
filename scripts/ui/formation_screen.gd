extends ScreenBase
## 파티 편성 — 출격 전 화면 (Photoshop 「VEIL_파티편성_UI.psd」 레이아웃: 세로 일러스트 카드 4장 + 아래 그라데이션 + 속성 아이콘).
## 카드를 누르면 그 캐릭터가 「지휘」(직접 조작)가 됩니다. 나머지 셋은 AI가 함께 싸웁니다.

const CARD_SIZE := Vector2(400, 560)

var _cards: HBoxContainer
var _info: Label
var _start: Button


func _ready() -> void:
	title_key = "FORM_TITLE"
	super._ready()


func go_back() -> void:
	SceneManager.change_scene(SceneManager.STORY_SCENE)


func _build_content(c: Control) -> void:
	var code := SceneManager.battle_stage
	var d := StageDefs.get_def(code)
	var v := UiStyle.vbox(18)
	c.add_child(v)
	# 스테이지 줄
	var head := UiStyle.hbox(16)
	head.add_child(ScreenBase.tag(tr(StageDefs.type_key(code)), Color("#C0304A") if StageDefs.is_boss(code) else ScreenBase.PURPLE))
	head.add_child(UiStyle.label(d.get("title_key", code), 26, Color("#F2F3F5"), true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	_info = UiStyle.label("", 18, Color("#C9CDD2"))
	head.add_child(_info)
	v.add_child(head)
	_cards = UiStyle.hbox(22)
	v.add_child(_cards)
	# 아래 줄: 파티 속성 · 안내 · 버튼
	var bottom := UiStyle.hbox(20)
	var party := ScreenBase.card(Color("#7786AD"), 14)
	var ph := UiStyle.hbox(10)
	ph.add_child(UiStyle.label("FORM_PARTY_ELEMENTS", 16, UiStyle.TEXT_MUTED, true))
	var seen := []
	for id in Progression.ROSTER:
		var el := int(Progression.load_character(id).element)
		if not el in seen:
			seen.append(el)
			ph.add_child(ElementIcon.make(el, 34))
	party.add_child(ph)
	bottom.add_child(party)
	var hint := UiStyle.wrap_label("FORM_HINT", 15, 760, UiStyle.TEXT_MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(hint)
	var cancel := ScreenBase.action_button(tr("SETTINGS_CLOSE"), false, 19, 160)
	cancel.pressed.connect(go_back)
	bottom.add_child(cancel)
	_start = ScreenBase.action_button(tr("STORY_START") % int(d.get("energy", 10)), true, 21, 320)
	_start.name = "Deploy"
	_start.pressed.connect(deploy)
	bottom.add_child(_start)
	v.add_child(bottom)
	refresh()
	_start.grab_focus.call_deferred()
	(func(): Tutorial.show_once(self, "formation", "TUT_FORM_TITLE", "TUT_FORM_BODY", _cards.get_global_rect())).call_deferred()


func refresh() -> void:
	for ch in _cards.get_children():
		ch.queue_free()
	var leader := SaveManager.party_leader()
	var total := 0
	for id in SaveManager.party_order():
		_cards.add_child(_card(id, id == leader))
		var s := SaveManager.char_state(id)
		total += Progression.combat_power(Progression.load_character(id), int(s.level), int(s.break))
	var d := StageDefs.get_def(SceneManager.battle_stage)
	_info.text = tr("FORM_POWER") % [OfflineContent._num(total), int(d.get("rec_level", 1))]


func _card(id: StringName, leader: bool) -> Control:
	var d := Progression.load_character(id)
	var s := SaveManager.char_state(id)
	var b := Button.new()
	b.name = "Card_%s" % id
	b.custom_minimum_size = CARD_SIZE
	b.clip_contents = true
	b.tooltip_text = tr("FORM_SET_LEADER")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color.WHITE if leader else Color(1, 1, 1, 0.18)
	sb.set_border_width_all(3 if leader else 1)
	var hv := sb.duplicate()
	hv.border_color = ScreenBase.ACCENT
	hv.set_border_width_all(3)
	b.add_theme_stylebox_override("normal", sb)
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, hv)
	b.pressed.connect(func():
		SaveManager.set_party_leader(id)
		refresh())
	var art := UiStyle.texture(d.illust, CARD_SIZE)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	# 아래에서 위로, 글자가 있는 곳까지만 그라데이션 (PSD 「grad_bottom」)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.92))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 64
	var grad := TextureRect.new()
	grad.texture = gt
	grad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grad.stretch_mode = TextureRect.STRETCH_SCALE
	grad.position = Vector2(0, CARD_SIZE.y - 250)
	grad.size = Vector2(CARD_SIZE.x, 250)
	grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(grad)
	var v := UiStyle.vbox(4)
	v.position = Vector2(22, CARD_SIZE.y - 168)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(UiStyle.label(d.epithet, 15, Color("#C9CDD2")))
	var nm := UiStyle.hbox(10)
	nm.add_child(UiStyle.label(d.display_name, 36, Color.WHITE, true))
	nm.add_child(ElementIcon.make(int(d.element), 34))
	v.add_child(nm)
	v.add_child(UiStyle.label("Lv.%d  ·  %s  ·  %s" % [int(s.level), tr(d.role_key()), UiStyle.stars(d.rank)], 16, Color("#E6E8EB")))
	v.add_child(UiStyle.label(tr("FORM_CARD_POWER") % OfflineContent._num(Progression.combat_power(d, int(s.level), int(s.break))), 15, ScreenBase.ACCENT))
	for ch in v.get_children():
		ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	if leader:
		var t := ScreenBase.tag(tr("FORM_LEADER"), ScreenBase.PURPLE)
		t.position = Vector2(16, 16)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
	return b


func deploy() -> void:
	var code := SceneManager.battle_stage
	if not StageDefs.is_unlocked(SaveManager, code):
		return
	if not SaveManager.start_stage(code):
		toast(tr("ERR_ENERGY"))
		return
	SceneManager.change_scene(SceneManager.BATTLE_SCENE)
