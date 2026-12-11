extends ScreenBase
## 임무 — 일일 · 주간 · 업적 탭 + 일일 활동 포인트 상자 (명일방주 · 무기미도의 임무 화면 구성).

const TABS := ["MISSION_TAB_DAILY", "MISSION_TAB_WEEKLY", "MISSION_TAB_ACHIEVE"]
## 임무 옆 「이동」 버튼이 여는 화면
const STORY := "res://scenes/ui/story.tscn"
const CHAR := "res://scenes/ui/character.tscn"
const GACHA := "res://scenes/ui/gacha.tscn"
const BASE := "res://scenes/ui/base.tscn"
const GOTO := {"battle": STORY, "boss": STORY, "sweep": STORY, "gacha": GACHA,
	"levelup": CHAR, "break": CHAR, "dispatch": "res://scenes/ui/dispatch.tscn", "base": BASE,
	"cleared": STORY, "three_star": STORY, "boss_clear": STORY, "player_level": STORY,
	"max_char_level": CHAR, "max_break": CHAR, "pulls": GACHA, "base_level": BASE}

var tab := 0
var _body: VBoxContainer


func _ready() -> void:
	title_key = "LOBBY_MISSION"
	super._ready()


func _build_content(c: Control) -> void:
	_body = UiStyle.vbox(16)
	_body.size = c.size
	c.add_child(_body)
	refresh()


func _select(i: int) -> void:
	tab = i
	refresh()


func current_list() -> Array:
	return [Missions.DAILY, Missions.WEEKLY, Missions.ACHIEVEMENTS][tab]


func refresh() -> void:
	for ch in _body.get_children():
		ch.queue_free()
	var top := UiStyle.hbox(24)
	top.add_child(ScreenBase.tab_row(TABS, tab, _select))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var all := ScreenBase.action_button(tr("MISSION_CLAIM_ALL"), true, 18, 200)
	all.name = "ClaimAll"
	all.pressed.connect(func():
		var n := Missions.claim_all(SaveManager, current_list())
		toast(tr("MISSION_CLAIMED_N") % n if n > 0 else tr("MISSION_NONE"))
		refresh())
	top.add_child(all)
	_body.add_child(top)
	if tab == 0:
		_body.add_child(_points_box())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1800, 600 if tab == 0 else 740)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := UiStyle.vbox(10)
	list.custom_minimum_size = Vector2(1780, 0)
	scroll.add_child(list)
	_body.add_child(scroll)
	var missions: Array = current_list().duplicate()
	# 받을 수 있는 것 → 진행 중 → 받은 것 순서
	missions.sort_custom(func(a, b): return _order(a) < _order(b))
	for m in missions:
		list.add_child(_mission_row(m))


func _order(m: Dictionary) -> int:
	if Missions.is_claimed(SaveManager, m):
		return 2
	return 0 if Missions.is_done(SaveManager, m) else 1


func _mission_row(m: Dictionary) -> Control:
	var done := Missions.is_done(SaveManager, m)
	var claimed := Missions.is_claimed(SaveManager, m)
	var p := ScreenBase.card(ScreenBase.PURPLE if not claimed else Color(1, 1, 1, 0.2), 18)
	p.name = "Mission_" + m.id
	var h := UiStyle.hbox(28)
	var col := UiStyle.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiStyle.label(tr(m.key) % int(m.goal), 22, UiStyle.TEXT_PRIMARY if not claimed else UiStyle.TEXT_MUTED, true))
	var prog := mini(Missions.progress(SaveManager, m), int(m.goal))
	var row := UiStyle.hbox(14)
	row.add_child(UiStyle.bar(float(prog) / float(m.goal), ScreenBase.ACCENT, Vector2(520, 8)))
	row.add_child(UiStyle.label("%d / %d" % [prog, int(m.goal)], 16, UiStyle.TEXT_MUTED))
	col.add_child(row)
	h.add_child(col)
	var rw := UiStyle.vbox(4)
	rw.custom_minimum_size = Vector2(360, 0)
	rw.add_child(UiStyle.label("STAGE_REWARD", 13, UiStyle.TEXT_MUTED))
	var rtxt := OfflineContent.reward_text(m.reward)
	if m.has("points"):
		rtxt += "  ·  " + tr("MISSION_POINTS") % int(m.points)
	rw.add_child(UiStyle.label(rtxt, 17, Color("#E6E8EB"), true))
	h.add_child(rw)
	var key: String = m.get("ev", m.get("stat", ""))
	if not done and GOTO.has(key):
		var go := ScreenBase.action_button(tr("MISSION_GO"), false, 17, 140)
		go.pressed.connect(func(): SceneManager.change_scene(GOTO[key]))
		h.add_child(go)
	var b := ScreenBase.action_button(tr("CLAIMED") if claimed else (tr("CLAIM") if done else tr("MISSION_IN_PROGRESS")), true, 18, 170)
	b.name = "Claim"
	b.disabled = claimed or not done
	b.pressed.connect(func():
		Missions.claim(SaveManager, m)
		toast(tr("DONE"))
		refresh())
	h.add_child(b)
	p.add_child(h)
	return p


## 일일 활동 포인트 막대 + 상자 3개
func _points_box() -> Control:
	var p := ScreenBase.card(ScreenBase.ACCENT, 18)
	p.name = "PointsBox"
	var h := UiStyle.hbox(30)
	var pts := Missions.points(SaveManager)
	var maxp: int = Missions.POINT_CHESTS[-1].points
	var col := UiStyle.vbox(8)
	col.add_child(UiStyle.label(tr("MISSION_ACTIVITY") % pts, 22, UiStyle.TEXT_PRIMARY, true))
	col.add_child(UiStyle.bar(float(pts) / maxp, ScreenBase.ACCENT, Vector2(760, 10)))
	col.add_child(UiStyle.label("MISSION_ACTIVITY_HINT", 14, UiStyle.TEXT_MUTED))
	h.add_child(col)
	for i in Missions.POINT_CHESTS.size():
		var c: Dictionary = Missions.POINT_CHESTS[i]
		var got: bool = i in SaveManager.data.missions.get("chests", [])
		var b := ScreenBase.action_button("%d  ·  %s" % [int(c.points), tr("CLAIMED") if got else OfflineContent.reward_text(c.reward)], pts >= int(c.points) and not got, 15, 250)
		b.name = "Chest_%d" % i
		b.disabled = got or pts < int(c.points)
		b.pressed.connect(func():
			Missions.claim_chest(SaveManager, i)
			toast(tr("DONE"))
			refresh())
		h.add_child(b)
	p.add_child(h)
	return p
