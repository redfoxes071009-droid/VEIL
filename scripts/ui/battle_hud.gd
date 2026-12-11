class_name BattleHud
extends CanvasLayer
## 전투 HUD (Figma 「02 전투 HUD」 4인 확장판). 전투 화면은 픽셀 아트, HUD는 고해상도.

var world: CombatWorld
var _cards := []        ## [{unit, hp, ct, hp_label, ct_label, extra}]
var _slots := []        ## [{unit, kind, label, cover, key}]
var _objective: Label
var _message: PanelContainer
var _message_label: Label
var _prompt: PanelContainer
var _stars: Array[Label] = []
var _boss_panel: Control
var _boss_bar: Control
var _boss_label: Label
var auto_btn: Button
var speed_btn: Button
var _time_label: Label


func setup(w: CombatWorld) -> void:
	world = w
	layer = 5
	_build()
	w.objective_changed.connect(func(k): _objective.text = k)
	w.message.connect(show_message)
	_objective.text = "OBJ_TERMINAL"


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var party := UiStyle.vbox(10)
	party.position = Vector2(32, 32)
	root.add_child(party)
	for u in world.party:
		party.add_child(_party_card(u))

	var obj := UiStyle.panel(Color(UiStyle.BG_BASE, 0.8), UiStyle.ACCENT_VOID, 16)
	var ov := UiStyle.vbox(4)
	ov.add_child(UiStyle.label("HUD_REQUEST", 13, UiStyle.ACCENT_VOID, true))
	_objective = UiStyle.label("", 20)
	ov.add_child(_objective)
	# 별 조건 (명일방주 · 리버스: 1999 스테이지 평가)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(370, 1)
	ov.add_child(sep)
	for key in ["STAR_COND_CLEAR", "STAR_COND_NO_DOWN", "STAR_COND_TIME"]:
		var l := UiStyle.label("", 14, UiStyle.TEXT_MUTED)
		ov.add_child(l)
		_stars.append(l)
	_stars[0].text = "☆ " + tr("STAR_COND_CLEAR")
	_stars[1].text = "★ " + tr("STAR_COND_NO_DOWN")
	_time_label = _stars[2]
	obj.add_child(ov)
	obj.position = Vector2(1480, 32)
	obj.custom_minimum_size = Vector2(408, 0)
	root.add_child(obj)

	# 자동 전투 · 배속 (무기미도 · 리버스: 1999)
	var ctl := UiStyle.hbox(10)
	ctl.position = Vector2(1480, 236)
	auto_btn = ScreenBase.action_button(tr("HUD_AUTO_OFF"), false, 16, 199)
	auto_btn.name = "AutoButton"
	auto_btn.focus_mode = Control.FOCUS_NONE
	ctl.add_child(auto_btn)
	speed_btn = ScreenBase.action_button("x1", false, 16, 199)
	speed_btn.name = "SpeedButton"
	speed_btn.focus_mode = Control.FOCUS_NONE
	ctl.add_child(speed_btn)
	root.add_child(ctl)

	# 보스 체력
	if world.boss:
		_boss_panel = UiStyle.vbox(6)
		_boss_panel.position = Vector2(560, 28)
		_boss_label = UiStyle.label(world.boss.display_name, 22, Color("#FF6B7A"), true)
		_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_label.custom_minimum_size = Vector2(800, 0)
		_boss_panel.add_child(_boss_label)
		_boss_bar = UiStyle.bar(1.0, Color("#E5484D"), Vector2(800, 14))
		_boss_panel.add_child(_boss_bar)
		root.add_child(_boss_panel)

	var bar := UiStyle.panel(Color(UiStyle.BG_BASE, 0.82), UiStyle.LINE_DEFAULT, 14)
	var bh := UiStyle.hbox(30)
	bar.add_child(bh)
	var j := world.leader
	bh.add_child(_slot_group(j.display_name, [[j, "skill", "Q"], [j, "ult", "R"]]))
	var dodge := UiStyle.vbox(6)
	dodge.add_child(UiStyle.label("HUD_DODGE", 13, UiStyle.TEXT_MUTED, true))
	var dk := UiStyle.panel(UiStyle.BG_PANEL, UiStyle.LINE_DEFAULT, 0)
	dk.custom_minimum_size = Vector2(86, 76)
	var dl := UiStyle.label("SPACE", 18)
	dl.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dk.add_child(dl)
	dodge.add_child(dk)
	bh.add_child(dodge)
	for i in 3:
		var a: Unit = world.party[i + 1]
		bh.add_child(_slot_group(a.display_name, [[a, "skill", str(i + 1)], [a, "ult", "⇧" + str(i + 1)]]))
	root.add_child(bar)
	bar.reset_size()
	bar.position = Vector2(960 - bar.size.x / 2, 1080 - 32 - bar.size.y)

	_prompt = UiStyle.panel(Color(UiStyle.BG_BASE, 0.85), UiStyle.STATUS_CONTAMINATION, 10)
	_prompt.add_child(UiStyle.label("HUD_INTERACT", 18))
	_prompt.position = Vector2(860, 720)
	_prompt.hide()
	root.add_child(_prompt)

	_message = UiStyle.panel(Color(UiStyle.BG_PANEL, 0.96), UiStyle.ACCENT_VOID, 24)
	_message_label = UiStyle.wrap_label("", 18, 760)
	_message.add_child(_message_label)
	_message.position = Vector2(560, 300)
	_message.hide()
	root.add_child(_message)


func _party_card(u: Unit) -> PanelContainer:
	var p := UiStyle.panel(Color(UiStyle.BG_BASE, 0.8), UiStyle.LINE_DEFAULT, 10)
	var h := UiStyle.hbox(12)
	var por := UiStyle.texture(u.data.portrait, Vector2(60, 60))
	h.add_child(por)
	var col := UiStyle.vbox(3)
	var nm := UiStyle.hbox(8)
	nm.add_child(UiStyle.label(u.display_name, 18, UiStyle.TEXT_PRIMARY, true))
	nm.add_child(UiStyle.label(tr(u.data.role_key()) + " · Lv." + str(u.level), 12, UiStyle.TEXT_MUTED))
	col.add_child(nm)
	var hp := UiStyle.bar(1.0, UiStyle.STATUS_HP, Vector2(250, 8))
	var hpl := UiStyle.label("", 12, UiStyle.TEXT_MUTED)
	col.add_child(hp)
	col.add_child(hpl)
	var ct := UiStyle.bar(0.0, UiStyle.STATUS_CONTAMINATION, Vector2(250, 5))
	col.add_child(ct)
	var extra := UiStyle.label("", 12, u.color_main)
	col.add_child(extra)
	h.add_child(col)
	p.add_child(h)
	_cards.append({"unit": u, "hp": hp, "ct": ct, "hp_label": hpl, "extra": extra, "panel": p, "por": por})
	return p


func _slot_group(title: String, slots: Array) -> VBoxContainer:
	var v := UiStyle.vbox(6)
	v.add_child(UiStyle.label(title, 13, UiStyle.TEXT_MUTED, true))
	var row := UiStyle.hbox(8)
	for s in slots:
		var u: Unit = s[0]
		var box := Panel.new()
		box.custom_minimum_size = Vector2(76, 76)
		box.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.BG_PANEL, UiStyle.LINE_DEFAULT, 4, 0))
		box.tooltip_text = u.data.skill_name if s[1] == "skill" else u.data.ult_name
		# 스킬 칸: 캐릭터 얼굴 토큰 (궁극기는 속성 아이콘 위에 작은 토큰)
		if s[1] == "skill":
			var tok := TextureRect.new()
			var tp := "res://assets/characters/%s/token.png" % u.data.id
			tok.texture = load(tp) if ResourceLoader.exists(tp) else null
			tok.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tok.position = Vector2(16, 8)
			tok.size = Vector2(44, 44)
			box.add_child(tok)
		else:
			var el := ElementIcon.make(int(u.data.element), 44)
			el.position = Vector2(16, 8)
			box.add_child(el)
		var cover := ColorRect.new()
		cover.color = Color(0, 0, 0, 0.6)
		cover.position = Vector2.ZERO
		cover.size = Vector2(76, 76)
		box.add_child(cover)
		var cd := UiStyle.label("", 18)
		cd.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
		cd.position = Vector2(0, 18)
		cd.size = Vector2(76, 30)
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(cd)
		var key := UiStyle.label(s[2], 14)
		key.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
		key.position = Vector2(6, 52)
		box.add_child(key)
		row.add_child(box)
		_slots.append({"unit": u, "kind": s[1], "label": cd, "cover": cover, "box": box})
	v.add_child(row)
	return v


func _process(_delta: float) -> void:
	if world == null:
		return
	for c in _cards:
		var u: Unit = c.unit
		UiStyle.set_bar(c.hp, u.hp_ratio())
		UiStyle.set_bar(c.ct, u.contamination / Unit.ULT_COST)
		c.hp_label.text = "%d / %d   %s %d%%" % [int(u.hp), int(u.max_hp), tr("HUD_CONTAM"), int(u.contamination)]
		var g: Dictionary = u.kit.extra_gauge()
		var st := []
		for s in u.statuses:
			if Status.LABEL_KEYS.has(s):
				st.append(tr(Status.LABEL_KEYS[s]))
		var line := ("%s %d/%d" % [tr(g.label_key), int(g.value), int(g.max)]) if not g.is_empty() else ""
		if not st.is_empty():
			line += ("  " if line != "" else "") + " · ".join(st)
		c.extra.text = line
		c.panel.modulate = Color(1, 1, 1, 1.0 if u.alive else 0.45)
	for s in _slots:
		var u: Unit = s.unit
		var ready := false
		var text := ""
		if s.kind == "skill":
			ready = u.alive and u.skill_cd <= 0.0
			text = "" if u.skill_cd <= 0.0 else "%.1f" % u.skill_cd
		else:
			ready = u.can_use_ult()
			if u.ult_cd > 0.0:
				text = "%.1f" % u.ult_cd
			elif u.contamination < Unit.ULT_COST:
				text = "%d%%" % int(u.contamination)
		s.label.text = text
		s.cover.visible = not ready
		var border := UiStyle.STATUS_CONTAMINATION if s.kind == "ult" and ready else UiStyle.LINE_DEFAULT
		var sb: StyleBoxFlat = s.box.get_theme_stylebox("panel")
		sb.border_color = border
		sb.set_border_width_all(2 if border != UiStyle.LINE_DEFAULT else 1)
	_prompt.visible = world.can_interact(world.leader) and world.leader.controlled
	var left := world.time_limit() - world.elapsed
	_time_label.text = ("★ " if left >= 0.0 else "☆ ") + tr("STAR_COND_TIME") % maxi(0, int(ceil(left)))
	_time_label.add_theme_color_override("font_color", UiStyle.TEXT_PRIMARY if left >= 0.0 else UiStyle.TEXT_MUTED)
	var down := world.any_ally_down()
	_stars[1].text = ("☆ " if down else "★ ") + tr("STAR_COND_NO_DOWN")
	_stars[1].add_theme_color_override("font_color", UiStyle.TEXT_MUTED if down else UiStyle.TEXT_PRIMARY)
	if _boss_bar and world.boss:
		UiStyle.set_bar(_boss_bar, world.boss.hp_ratio())
		var b := world.boss
		var core_txt := "BREAK" if b.has_status(Status.BROKEN) else "◆".repeat(b.cores) + "◇".repeat(b.cores_max - b.cores)
		_boss_label.text = "%s   %d%%   %s" % [b.display_name, int(ceil(b.hp_ratio() * 100.0)), core_txt]


func show_message(key: String) -> void:
	_message_label.text = key
	_message.reset_size()
	_message.position = Vector2(960 - _message.size.x / 2, 330)
	_message.show()
	_message.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(_message, "modulate:a", 0.0, 0.5)
	tw.tween_callback(_message.hide)
