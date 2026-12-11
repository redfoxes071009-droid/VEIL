extends ScreenBase
## 작전 — 메인 스토리 · 자원 구역 · 위기 대응으로 가는 허브 (무기미도의 「작전」 화면).
## mode: "" 허브 · "resource" 자원 구역 · "crisis" 위기 대응

const STORY_BG := preload("res://assets/ui/story_map/story_bg.jpg")

static var mode := ""
static var zone := "RC"

var _box: Control


func _ready() -> void:
	title_key = "OPS_TITLE"
	super._ready()


func go_back() -> void:
	if mode != "":
		mode = ""
		_rebuild()
	else:
		SceneManager.change_scene(SceneManager.LOBBY_SCENE)


func _build_content(c: Control) -> void:
	_box = c
	_rebuild()


func _rebuild() -> void:
	for ch in _box.get_children():
		ch.queue_free()
	match mode:
		"resource":
			_build_resource()
		"crisis":
			_build_crisis()
		_:
			_build_hub()


# ---------------------------------------------------------------- 허브

func _build_hub() -> void:
	var h := UiStyle.hbox(30)
	h.name = "Hub"
	_box.add_child(h)
	var cleared := StageDefs.cleared_count(SaveManager)
	var total := StageDefs.battle_count()
	h.add_child(_hub_card("HubStory", "01", "OPS_STORY", "OPS_STORY_DESC", tr("OPS_STORY_PROGRESS") % [cleared, total],
		ScreenBase.ACCENT, true, func(): SceneManager.change_scene(SceneManager.STORY_SCENE)))
	var res_open := StageDefs.is_unlocked(SaveManager, "RC-1")
	h.add_child(_hub_card("HubResource", "02", "OPS_RESOURCE", "OPS_RESOURCE_DESC",
		tr("OPS_TODAY_SHARD") % Progression.load_character(OpsDefs.shard_target(SaveManager)).display_name if res_open else tr("OPS_LOCKED") % "1-3",
		Color("#F5C518"), res_open, func():
			mode = "resource"
			_rebuild()))
	var cr_open := StageDefs.is_unlocked(SaveManager, OpsDefs.CRISIS)
	var o := OpsDefs.state(SaveManager)
	var claim := 0
	for i in OpsDefs.CRISIS_TIERS.size():
		if OpsDefs.crisis_claimable(SaveManager, i):
			claim += 1
	var cr_line := (tr("OPS_WEEK_BEST") % OfflineContent._num(int(o.best))) if cr_open else tr("OPS_LOCKED") % "2-6"
	if claim > 0:
		cr_line += "   ·   " + tr("OPS_CLAIMABLE") % claim
	h.add_child(_hub_card("HubCrisis", "03", "OPS_CRISIS", "OPS_CRISIS_DESC", cr_line, Color("#E5484D"), cr_open, func():
		mode = "crisis"
		_rebuild()))


func _hub_card(nm: String, num: String, title: String, desc: String, status: String, col: Color, open: bool, cb: Callable) -> Control:
	var b := Button.new()
	b.name = nm
	b.custom_minimum_size = Vector2(580, 820)
	b.clip_contents = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = ScreenBase.CARD
	sb.border_color = Color(col, 0.55)
	sb.set_border_width_all(2)
	sb.border_width_top = 6
	var hv := sb.duplicate()
	hv.border_color = col
	hv.bg_color = Color(0.07, 0.08, 0.1, 0.95)
	b.add_theme_stylebox_override("normal", sb)
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, hv)
	b.add_theme_stylebox_override("disabled", sb)
	# 위쪽 그림 띠: 메인 스토리는 스토리 맵 배경, 나머지는 색 띠 + 문양
	var art := Control.new()
	art.position = Vector2(2, 6)
	art.size = Vector2(576, 400)
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	if nm == "HubStory":
		var at := AtlasTexture.new()
		at.atlas = STORY_BG
		at.region = Rect2(560, 180, 800, 556)
		var t := UiStyle.texture(at, Vector2(576, 400), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(t)
	else:
		var g := _Glyph.new()
		g.kind = nm
		g.col = col
		g.size = art.size
		art.add_child(g)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.0 if open else 0.55)
	shade.size = Vector2(580, 820)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(shade)
	var v := UiStyle.vbox(12)
	v.position = Vector2(36, 430)
	v.size = Vector2(510, 360)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var n := UiStyle.label(num, 64, Color(col, 0.9), true)
	n.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	v.add_child(n)
	v.add_child(UiStyle.label(title, 36, Color("#F2F3F5"), true))
	v.add_child(UiStyle.wrap_label(desc, 17, 510, Color("#C9CDD2")))
	var s := UiStyle.label(status, 18, col if open else UiStyle.TEXT_MUTED, true)
	s.name = "Status"
	v.add_child(s)
	for c in v.get_children():
		if c is Control:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.disabled = not open
	b.pressed.connect(cb)
	return b


## 자원 구역 · 위기 대응 카드의 문양 (그림 자산이 없어 코드로 그림)
class _Glyph extends Control:
	var kind := ""
	var col := Color.WHITE

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(col, 0.08))
		for i in 14:
			var x := -200.0 + i * 70.0
			draw_line(Vector2(x, size.y), Vector2(x + 260, 0), Color(col, 0.07), 18.0)
		var c := size * 0.5
		if kind == "HubResource":
			for i in 3:
				var r := Rect2(c + Vector2(-150 + i * 105, -60 + (i % 2) * 40), Vector2(90, 90))
				draw_rect(r, Color(col, 0.25 + i * 0.15))
				draw_rect(r, col, false, 3.0)
		else:
			var pts := PackedVector2Array([c + Vector2(0, -110), c + Vector2(110, 0), c + Vector2(0, 110), c + Vector2(-110, 0), c + Vector2(0, -110)])
			draw_polyline(pts, col, 5.0)
			for i in 3:
				var d := c + Vector2(-60 + i * 60, 0)
				draw_colored_polygon(PackedVector2Array([d + Vector2(0, -20), d + Vector2(20, 0), d + Vector2(0, 20), d + Vector2(-20, 0)]), Color("#FF9A2E"))


# ---------------------------------------------------------------- 자원 구역

func _build_resource() -> void:
	var h := UiStyle.hbox(30)
	h.name = "Resource"
	_box.add_child(h)
	var left := UiStyle.vbox(16)
	h.add_child(left)
	for z in OpsDefs.ZONES:
		var zd: Dictionary = OpsDefs.ZONES[z]
		var col := Color(zd.color)
		var b := ScreenBase.action_button(tr(zd.name), z == zone, 22, 420)
		b.name = "Zone_" + z
		b.custom_minimum_size = Vector2(420, 120)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(col, 0.28) if z == zone else ScreenBase.CARD
		sb.border_color = col
		sb.border_width_left = 8
		sb.set_content_margin_all(20)
		b.add_theme_stylebox_override("normal", sb)
		var hv := sb.duplicate()
		hv.bg_color = Color(col, 0.35)
		for st in ["hover", "focus", "pressed"]:
			b.add_theme_stylebox_override(st, hv)
		b.pressed.connect(func():
			zone = z
			_rebuild())
		left.add_child(b)
	var info := ScreenBase.card(Color(OpsDefs.ZONES[zone].color), 20)
	info.custom_minimum_size = Vector2(420, 0)
	var iv := UiStyle.vbox(8)
	iv.add_child(UiStyle.wrap_label(OpsDefs.ZONES[zone].desc, 16, 380, Color("#D6DADF")))
	if zone == "RS":
		iv.add_child(UiStyle.label(tr("OPS_TODAY_SHARD") % Progression.load_character(OpsDefs.shard_target(SaveManager)).display_name, 17, Color("#29C4E8"), true))
	iv.add_child(UiStyle.wrap_label("OPS_SWEEP_HINT", 14, 380, UiStyle.TEXT_MUTED))
	info.add_child(iv)
	left.add_child(info)

	var right := UiStyle.vbox(14)
	right.name = "Tiers"
	h.add_child(right)
	for code in OpsDefs.codes(zone):
		right.add_child(_tier_row(code))


func _tier_row(code: String) -> Control:
	var d := StageDefs.get_def(code)
	var t := OpsDefs.tier(code)
	var open := StageDefs.is_unlocked(SaveManager, code)
	var stars := StageDefs.stars(SaveManager, code)
	var col := Color(OpsDefs.ZONES[zone].color)
	var p := ScreenBase.card(col if open else Color(1, 1, 1, 0.2), 18)
	p.name = "Tier_" + code
	p.custom_minimum_size = Vector2(1330, 180)
	var h := UiStyle.hbox(26)
	p.add_child(h)
	var lv := UiStyle.label(["I", "II", "III", "IV"][t], 64, col if open else UiStyle.TEXT_MUTED, true)
	lv.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	lv.custom_minimum_size = Vector2(120, 0)
	h.add_child(lv)
	var v := UiStyle.vbox(6)
	v.custom_minimum_size = Vector2(620, 0)
	v.add_child(UiStyle.label("%s  %s" % [tr(OpsDefs.ZONES[zone].name), ["I", "II", "III", "IV"][t]], 22, Color("#F2F3F5"), true))
	v.add_child(UiStyle.label(tr("OPS_TIER_INFO") % [int(d.rec_level), int(d.energy)], 15, UiStyle.TEXT_MUTED))
	v.add_child(UiStyle.label(tr("OPS_REWARD") % OfflineContent.reward_text(OpsDefs.reward(SaveManager, code)), 16, Color("#E6E8EB")))
	h.add_child(v)
	if not open:
		h.add_child(UiStyle.label(tr("OPS_LOCKED") % d.unlock[0], 18, UiStyle.TEXT_MUTED, true))
		return p
	h.add_child(UiStyle.label("★".repeat(stars) + "☆".repeat(3 - stars), 30, Color("#FFD24A"), true))
	var bv := UiStyle.vbox(8)
	var go := ScreenBase.action_button(tr("OPS_DEPLOY"), true, 18, 200)
	go.name = "Deploy"
	go.pressed.connect(func(): _deploy(code))
	bv.add_child(go)
	var sw := ScreenBase.action_button(tr("STAGE_SWEEP") % 1, false, 16, 200)
	sw.name = "Sweep"
	sw.disabled = stars < 3
	sw.pressed.connect(func():
		var r := SaveManager.sweep(code, 1)
		toast(tr({"stars": "STAGE_SWEEP_LOCKED", "energy": "ERR_ENERGY"}.get(r.get("error", ""), "")) if r.has("error") else tr("STAGE_SWEEP_DONE") % [1, OfflineContent.reward_text(r)]))
	bv.add_child(sw)
	h.add_child(bv)
	return p


func _deploy(code: String) -> void:
	if SaveManager.get_currency("energy") < int(StageDefs.get_def(code).energy):
		toast(tr("ERR_ENERGY"))
		return
	SceneManager.battle_stage = code
	SceneManager.change_scene(SceneManager.FORMATION_SCENE)


# ---------------------------------------------------------------- 위기 대응

func _build_crisis() -> void:
	var o := OpsDefs.state(SaveManager)
	var h := UiStyle.hbox(30)
	h.name = "Crisis"
	_box.add_child(h)
	var main := ScreenBase.card(Color("#E5484D"), 30)
	main.custom_minimum_size = Vector2(900, 820)
	var v := UiStyle.vbox(16)
	main.add_child(v)
	v.add_child(UiStyle.label("OPS_CRISIS_TAG", 15, Color("#E5484D"), true))
	var boss_name := tr(EnemyDefs.get_def(&"boss_director").name_key)
	v.add_child(UiStyle.label(boss_name, 44, Color("#F2F3F5"), true))
	v.add_child(UiStyle.wrap_label("OPS_CRISIS_RULE", 17, 820, Color("#D6DADF")))
	var g := _Glyph.new()
	g.kind = "HubCrisis"
	g.col = Color("#E5484D")
	g.custom_minimum_size = Vector2(820, 300)
	g.size = Vector2(820, 300)
	v.add_child(g)
	var best := UiStyle.label(tr("OPS_WEEK_BEST") % OfflineContent._num(int(o.best)), 30, Color("#FFD24A"), true)
	best.name = "Best"
	v.add_child(best)
	var d := StageDefs.get_def(OpsDefs.CRISIS)
	v.add_child(UiStyle.label(tr("OPS_TIER_INFO") % [int(d.rec_level), int(d.energy)], 16, UiStyle.TEXT_MUTED))
	var go := ScreenBase.action_button(tr("OPS_DEPLOY"), true, 22, 280)
	go.name = "Deploy"
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.pressed.connect(func(): _deploy(OpsDefs.CRISIS))
	v.add_child(go)
	h.add_child(main)

	var right := UiStyle.vbox(14)
	right.name = "Tiers"
	h.add_child(right)
	right.add_child(UiStyle.label("OPS_CRISIS_REWARDS", 22, Color("#F2F3F5"), true))
	for i in OpsDefs.CRISIS_TIERS.size():
		var tier: Array = OpsDefs.CRISIS_TIERS[i]
		var reached := int(o.best) >= int(tier[0])
		var got: bool = i in o.claimed
		var p := ScreenBase.card(Color("#FFD24A") if reached else Color(1, 1, 1, 0.2), 18)
		p.custom_minimum_size = Vector2(840, 150)
		var row := UiStyle.hbox(20)
		p.add_child(row)
		var rv := UiStyle.vbox(6)
		rv.custom_minimum_size = Vector2(560, 0)
		rv.add_child(UiStyle.label(tr("OPS_SCORE_TIER") % OfflineContent._num(int(tier[0])), 21, Color("#F2F3F5"), true))
		rv.add_child(UiStyle.label(OfflineContent.reward_text(tier[1]), 16, Color("#E6E8EB")))
		rv.add_child(UiStyle.bar(minf(1.0, float(o.best) / float(tier[0])), Color("#FFD24A"), Vector2(540, 8)))
		row.add_child(rv)
		var b := ScreenBase.action_button(tr("OPS_CLAIMED") if got else tr("CLAIM"), reached and not got, 17, 200)
		b.name = "Claim_%d" % i
		b.disabled = got or not reached
		b.pressed.connect(func():
			var r := SaveManager.claim_crisis(i)
			if not r.is_empty():
				toast(OfflineContent.reward_text(r))
			_rebuild())
		row.add_child(b)
		right.add_child(p)
	right.add_child(UiStyle.wrap_label("OPS_WEEK_RESET", 14, 820, UiStyle.TEXT_MUTED))
