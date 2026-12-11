class_name DailyCheck
extends Control
## 일일 상태 점검 — 하루 한 번 로비에서, 캐릭터 한 명의 상황에 어떻게 반응할지 고릅니다 (무기미도의 일일 감정 체크).
## 알맞은 반응: 신뢰도 +5 · 크리스탈 30, 다른 반응: 신뢰도 +2 · 크리스탈 30

signal closed

## [캐릭터, 상황 키, 정답 번호(0~2)] — 선택지 키는 상황 키 + "_A" / "_B" / "_C"
const SCENES := [
	["j", "CHECK_J_1", 1], ["j", "CHECK_J_2", 0],
	["ra", "CHECK_RA_1", 2], ["ra", "CHECK_RA_2", 1],
	["stage", "CHECK_STAGE_1", 0], ["stage", "CHECK_STAGE_2", 2],
	["phase", "CHECK_PHASE_1", 1], ["phase", "CHECK_PHASE_2", 0],
]
const GOOD := 5
const OK := 2

var scene: Array
var _v: VBoxContainer


static func available() -> bool:
	return SaveManager.is_loaded() and int(SaveManager.data.get("daily_check", -1)) != OfflineContent.today(SaveManager)


## 오늘의 상황 (날짜로 정해져 하루 동안 같음)
static func today_scene() -> Array:
	return SCENES[OfflineContent.today(SaveManager) % SCENES.size()]


## 반응 고르기. 오른 신뢰도를 돌려줍니다 (이미 했으면 0).
static func answer(choice: int) -> int:
	if not available():
		return 0
	var sc := today_scene()
	var n := GOOD if choice == int(sc[2]) else OK
	SaveManager.data.daily_check = OfflineContent.today(SaveManager)
	Growth.add_trust(SaveManager, StringName(sc[0]), n)
	SaveManager.grant({"crystal": 30})
	return n


func _ready() -> void:
	scene = today_scene()
	position = Vector2.ZERO
	size = Vector2(1920, 1080)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.size = size
	add_child(dim)
	var d := Progression.load_character(StringName(scene[0]))
	var panel := ScreenBase.card(Color("#FF6B9A"), 32)
	panel.name = "Panel"
	add_child(panel)
	var h := UiStyle.hbox(28)
	panel.add_child(h)
	var art := UiStyle.texture(d.portrait, Vector2(260, 260))
	h.add_child(art)
	_v = UiStyle.vbox(14)
	h.add_child(_v)
	_v.add_child(UiStyle.label("CHECK_TAG", 14, Color("#FF6B9A"), true))
	_v.add_child(UiStyle.label(tr("CHECK_TITLE") % d.display_name, 30, Color("#F2F3F5"), true))
	_v.add_child(UiStyle.wrap_label(scene[1], 18, 760, Color("#D6DADF")))
	for i in 3:
		var b := ScreenBase.action_button(tr("%s_%s" % [scene[1], ["A", "B", "C"][i]]), false, 17, 760)
		b.name = "Choice_%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_pick.bind(i))
		_v.add_child(b)
	panel.reset_size()
	panel.position = ((Vector2(1920, 1080) - panel.size) * 0.5).floor()


func _pick(i: int) -> void:
	var n := answer(i)
	for c in _v.get_children():
		if c is Button:
			c.disabled = true
	var good := n == GOOD
	_v.add_child(UiStyle.wrap_label(tr("%s_R%s" % [scene[1], "G" if good else "N"]), 17, 760, Color("#FFD24A") if good else Color("#C9CDD2")))
	_v.add_child(UiStyle.label(tr("CHECK_RESULT") % [n], 16, Color("#FF6B9A"), true))
	var ok := ScreenBase.action_button(tr("TUT_OK"), true, 18, 200)
	ok.name = "CheckOk"
	ok.pressed.connect(_close)
	_v.add_child(ok)
	ok.grab_focus.call_deferred()


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close()
