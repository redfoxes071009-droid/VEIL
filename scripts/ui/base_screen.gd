extends ScreenBase
## 건설 — 은신처 시설 4곳 (발전소 · 제작소 · 연구실 · 정보실). BaseFacilities 참고.

var _grid: HBoxContainer
var _cards := {}


func _ready() -> void:
	title_key = "LOBBY_CONSTRUCTION"
	super._ready()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_tick)
	add_child(t)
	(func(): Tutorial.show_once(self, "base", "TUT_BASE_TITLE", "TUT_BASE_BODY")).call_deferred()


func _build_content(c: Control) -> void:
	var v := UiStyle.vbox(18)
	c.add_child(v)
	var top := UiStyle.hbox(20)
	top.add_child(UiStyle.wrap_label("BASE_HINT", 17, 1340, UiStyle.TEXT_MUTED))
	var all := ScreenBase.action_button(tr("BASE_COLLECT_ALL"), true, 18, 220)
	all.name = "CollectAll"
	all.pressed.connect(func():
		var got := BaseFacilities.collect_all(SaveManager)
		toast(tr("BASE_COLLECTED_N") % got.size() if not got.is_empty() else tr("BASE_NOTHING"))
		refresh())
	top.add_child(all)
	v.add_child(top)
	_grid = UiStyle.hbox(20)
	v.add_child(_grid)
	refresh()


func refresh() -> void:
	for ch in _grid.get_children():
		ch.queue_free()
	_cards.clear()
	for f in BaseFacilities.FACILITIES:
		_grid.add_child(_facility_card(f))
	_tick()


func _facility_card(f: Dictionary) -> Control:
	var s := BaseFacilities.state(SaveManager, f.id)
	var p := ScreenBase.card(_res_color(f.res), 20)
	p.name = "Facility_" + f.id
	p.custom_minimum_size = Vector2(435, 700)
	var v := UiStyle.vbox(12)
	var head := UiStyle.hbox(10)
	head.add_child(UiStyle.label(f.name_key, 26, UiStyle.TEXT_PRIMARY, true))
	head.add_child(ScreenBase.tag("Lv.%d / %d" % [int(s.level), BaseFacilities.MAX_LEVEL], Color("#7786AD")))
	v.add_child(head)
	v.add_child(UiStyle.wrap_label(f.desc_key, 15, 380, UiStyle.TEXT_MUTED))
	var rate := BaseFacilities.rate(SaveManager, f.id)
	var unit := _res_name(f, s)
	v.add_child(UiStyle.label(tr("BASE_RATE") % [_fmt(rate), unit], 18, Color("#E6E8EB"), true))
	var stored_l := UiStyle.label("", 30, Color.WHITE, true)
	stored_l.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	v.add_child(stored_l)
	var bar := UiStyle.bar(0.0, _res_color(f.res), Vector2(380, 8))
	v.add_child(bar)
	_cards[f.id] = {"label": stored_l, "bar": bar}

	# 배치 캐릭터: 초상 4개 중 선택 (다시 누르면 해제)
	v.add_child(UiStyle.label("BASE_ASSIGN", 15, UiStyle.TEXT_MUTED))
	var row := UiStyle.hbox(8)
	for id in Progression.ROSTER:
		var d := Progression.load_character(id)
		var b := Button.new()
		b.name = "Assign_%s" % id
		b.icon = d.portrait
		b.expand_icon = true
		b.custom_minimum_size = Vector2(86, 86)
		b.tooltip_text = d.display_name
		var on: bool = s.char == String(id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0, 0, 0, 0.4)
		sb.border_color = Color.WHITE if on else Color(1, 1, 1, 0.15)
		sb.set_border_width_all(3 if on else 1)
		sb.set_content_margin_all(3)
		var hv := sb.duplicate()
		hv.border_color = ScreenBase.ACCENT
		b.add_theme_stylebox_override("normal", sb)
		for st in ["hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(st, hv)
		b.modulate = Color.WHITE if on or s.char == "" else Color(1, 1, 1, 0.55)
		var fid: String = f.id
		b.pressed.connect(func():
			BaseFacilities.assign(SaveManager, fid, "" if on else String(id))
			refresh())
		row.add_child(b)
	v.add_child(row)
	var bonus := "BASE_NO_CHAR"
	if s.char != "":
		var d := Progression.load_character(StringName(s.char))
		bonus = tr("BASE_BONUS_MATCH") if int(f.element) == int(d.element) else tr("BASE_BONUS_ANY")
	elif f.id == "intel":
		bonus = "BASE_INTEL_NEED"
	v.add_child(UiStyle.wrap_label(bonus, 15, 380, ScreenBase.ACCENT))

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(sp)
	var collect := ScreenBase.action_button(tr("BASE_COLLECT"), true, 18, 380)
	collect.name = "Collect"
	var fid2: String = f.id
	collect.pressed.connect(func():
		var n := BaseFacilities.collect(SaveManager, fid2)
		toast(tr("BASE_GOT") % [_fmt(n), _res_name(f, BaseFacilities.state(SaveManager, fid2))] if n > 0 else tr("BASE_NOTHING"))
		refresh())
	v.add_child(collect)
	var cost := BaseFacilities.upgrade_cost(SaveManager, f.id)
	var up := ScreenBase.action_button(tr("BASE_MAX") if cost < 0 else tr("BASE_UPGRADE") % OfflineContent._num(cost), false, 17, 380)
	up.name = "Upgrade"
	up.disabled = cost < 0
	up.pressed.connect(func():
		var r := BaseFacilities.upgrade(SaveManager, fid2)
		toast(tr("DONE") if r == "" else tr("ERR_CREDIT"))
		refresh())
	v.add_child(up)
	p.add_child(v)
	_cards[f.id]["fac"] = f
	return p


func _tick() -> void:
	for id in _cards:
		var c: Dictionary = _cards[id]
		var st := BaseFacilities.stored(SaveManager, id)
		var cap := BaseFacilities.stored_cap(SaveManager, id)
		c.label.text = "%s / %s" % [_fmt(st), _fmt(cap)]
		UiStyle.set_bar(c.bar, st / cap if cap > 0 else 0.0)


func _build_background() -> void:
	pass


func _res_name(f: Dictionary, s: Dictionary) -> String:
	if f.res == "shards":
		return "%s %s" % [Progression.load_character(StringName(s.char)).display_name if s.char != "" else "", tr("CUR_SHARD")]
	return tr({"energy": "CUR_ENERGY", "credit": "CUR_CREDIT", "crystal": "CUR_CRYSTAL"}[f.res])


static func _res_color(res: String) -> Color:
	return {"energy": Color("#3FE0FF"), "credit": Color("#FFC83D"), "crystal": Color("#FF7A3D"), "shards": Color("#B8D2FF")}[res]


static func _fmt(v: float) -> String:
	if v >= 100.0:
		return OfflineContent._num(int(floor(v)))
	return "%.1f" % v if v != floor(v) else str(int(v))
