extends ScreenBase
## 창고 — 보유 재화 · 캐릭터 조각 · 계정 정보 (명일방주 창고 · 무기미도 가방).

func _ready() -> void:
	title_key = "LOBBY_INVENTORY"
	super._ready()


func _build_content(c: Control) -> void:
	var v := UiStyle.vbox(22)
	c.add_child(v)
	# 계정
	var acc := ScreenBase.card(ScreenBase.ACCENT, 22)
	acc.name = "Account"
	var p: Dictionary = SaveManager.data.player
	var need := Progression.player_exp_to_next(int(p.level))
	var ah := UiStyle.hbox(40)
	var col := UiStyle.vbox(8)
	col.add_child(UiStyle.label("%s   Lv.%d" % [p.name, int(p.level)], 28, UiStyle.TEXT_PRIMARY, true))
	col.add_child(UiStyle.label(str(p.uid).replace("UID-", "UID · "), 15, UiStyle.TEXT_MUTED))
	ah.add_child(col)
	var ex := UiStyle.vbox(8)
	ex.add_child(UiStyle.label(tr("INV_EXP") % [int(p.exp), need], 17, Color("#E6E8EB")))
	ex.add_child(UiStyle.bar(float(p.exp) / need, ScreenBase.ACCENT, Vector2(600, 10)))
	ah.add_child(ex)
	var stats := UiStyle.vbox(6)
	stats.add_child(UiStyle.label(tr("INV_CLEARED") % [StageDefs.cleared_count(SaveManager), StageDefs.battle_count()], 16, UiStyle.TEXT_MUTED))
	stats.add_child(UiStyle.label(tr("INV_PULLS") % int(SaveManager.data.gacha.total), 16, UiStyle.TEXT_MUTED))
	ah.add_child(stats)
	acc.add_child(ah)
	v.add_child(acc)

	v.add_child(UiStyle.label("INV_ITEMS", 20, UiStyle.TEXT_PRIMARY, true))
	var grid := GridContainer.new()
	grid.name = "Items"
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	v.add_child(grid)
	for c2 in ["credit", "crystal", "energy"]:
		var icon: Texture2D = ScreenBase.BOX[c2]
		grid.add_child(_item(tr({"credit": "CUR_CREDIT", "crystal": "CUR_CRYSTAL", "energy": "CUR_ENERGY"}[c2]),
			OfflineContent._num(SaveManager.get_currency(c2)), null, icon, {"credit": "INV_CREDIT_DESC", "crystal": "INV_CRYSTAL_DESC", "energy": "INV_ENERGY_DESC"}[c2]))
	for id in Progression.ROSTER:
		var d := Progression.load_character(id)
		var s := SaveManager.char_state(id)
		grid.add_child(_item("%s %s" % [d.display_name, tr("CUR_SHARD")], str(int(s.shards)), d.portrait, null, "INV_SHARD_DESC"))

	# 각인 (무기미도의 낙인) — 희귀도 · 레벨 순 칩 목록
	var list: Array = Growth.engrams(SaveManager).duplicate()
	list.sort_custom(func(a, b): return int(a.rarity) * 100 + int(a.lv) > int(b.rarity) * 100 + int(b.lv))
	v.add_child(UiStyle.label(tr("ENGRAM") + "   " + tr("ENGRAM_COUNT") % list.size(), 20, UiStyle.TEXT_PRIMARY, true))
	if list.is_empty():
		v.add_child(UiStyle.label("ENGRAM_NONE", 15, UiStyle.TEXT_MUTED))
		return
	var eg := GridContainer.new()
	eg.name = "Engrams"
	eg.columns = 6
	eg.add_theme_constant_override("h_separation", 10)
	eg.add_theme_constant_override("v_separation", 10)
	v.add_child(eg)
	for e in list.slice(0, 18):
		var ecol := Color(Growth.SETS[e.set].color) if e.get("owner_only", "") == "" else Color("#FF6B7A")
		var chip := ScreenBase.card(ecol, 10)
		chip.custom_minimum_size = Vector2(272, 0)
		var h := Growth.holder(SaveManager, e.uid)
		var who := "" if h == "" else "\n" + tr("ENGRAM_WORN_BY") % Progression.load_character(StringName(h)).display_name
		chip.add_child(UiStyle.label("%s %s  Lv.%d\n%s%s" % ["★".repeat(int(e.rarity)), Growth.engram_name(e), int(e.lv), Growth.main_text(e), who], 13, Color("#E6E8EB")))
		eg.add_child(chip)
	if list.size() > 18:
		v.add_child(UiStyle.label("+%d" % (list.size() - 18), 14, UiStyle.TEXT_MUTED))


func _item(title: String, amount: String, portrait: Texture2D, box: Texture2D, desc_key: String) -> Control:
	var p := ScreenBase.card(ScreenBase.PURPLE, 14)
	p.custom_minimum_size = Vector2(238, 300)
	p.tooltip_text = tr(desc_key)
	var v := UiStyle.vbox(8)
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(200, 150)
	if portrait:
		var t := UiStyle.texture(portrait, Vector2(200, 150))
		pic.add_child(t)
	elif box:
		# 재화 상자 그림의 아이콘 부분만 크게
		var at := AtlasTexture.new()
		at.atlas = box
		at.region = Rect2(6, 2, 52, 48)
		var t := UiStyle.texture(at, Vector2(120, 110), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
		t.position = Vector2(40, 20)
		pic.add_child(t)
	v.add_child(pic)
	v.add_child(UiStyle.label(title, 17, UiStyle.TEXT_MUTED))
	var a := UiStyle.label(amount, 30, Color.WHITE, true)
	a.add_theme_font_override("font", UiStyle.FONT_DISPLAY_BOLD)
	v.add_child(a)
	p.add_child(v)
	return p
