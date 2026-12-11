extends Node
## 소리 (오토로드: AudioManager). 효과음 · 배경음은 게임 안에서 직접 합성해 만든 원본 소리입니다 (assets/audio/).
## - 버튼 · 눌리는 영역을 누르면 자동으로 클릭음
## - 화면이 바뀌면 배경음: 전투 화면은 전투곡, 그 외(타이틀 · 로비 · 메뉴)는 메뉴곡. 바뀔 때 부드럽게 교차
## 음량은 설정의 「전체 음량」(Master 버스)을 따릅니다.

const SFX_DIR := "res://assets/audio/sfx/"
const BGM := {"menu": "res://assets/audio/bgm/bgm_menu.ogg", "battle": "res://assets/audio/bgm/bgm_battle.ogg"}
const MUSIC_DB := -9.0
const SFX_POOL := 8

var _music: AudioStreamPlayer
var _music_key := ""
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _cache := {}
var _last := {}           ## 같은 소리 연타 제한


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	_music.finished.connect(func(): _music.play())
	add_child(_music)
	for i in SFX_POOL:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	get_tree().node_added.connect(_on_node_added)
	var sm := get_node_or_null("/root/SceneManager")
	if sm:
		sm.scene_change_finished.connect(_on_scene)
	_on_scene.call_deferred("")


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("no_click"):
		n.pressed.connect(func(): play("ui_click", -6.0))


func _on_scene(_path: String) -> void:
	var s := get_tree().current_scene
	var key := "battle" if s and s.scene_file_path == "res://scenes/maps/battle.tscn" else "menu"
	play_music(key)


func play_music(key: String) -> void:
	if key == _music_key or not BGM.has(key):
		return
	_music_key = key
	var stream: AudioStream = load(BGM[key])
	if _music.playing:
		var tw := create_tween()
		tw.tween_property(_music, "volume_db", -40.0, 0.35)
		tw.tween_callback(func():
			_music.stream = stream
			_music.play()
			_music.volume_db = -40.0)
		tw.tween_property(_music, "volume_db", MUSIC_DB, 0.6)
	else:
		_music.stream = stream
		_music.volume_db = MUSIC_DB
		_music.play()


## 효과음. min_gap: 같은 소리를 이 간격(초)보다 자주 내지 않음.
func play(name: String, db: float = 0.0, min_gap: float = 0.04) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name, -1.0)) < min_gap:
		return
	_last[name] = now
	if not _cache.has(name):
		var path := SFX_DIR + name + ".wav"
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	if _cache[name] == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _cache[name]
	p.volume_db = db
	p.play()
