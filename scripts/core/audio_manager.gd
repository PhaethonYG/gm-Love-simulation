extends Node
## 音频管理：BGM（淡入淡出、循环）、音效、角色语音。资源缺失时静默跳过。

var bgm_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var sfx_players: Array = []
var current_bgm := ""
var _bgm_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["BGM", "SFX", "Voice"]:
		_ensure_bus(bus)
	bgm_player = _make_player("BGM")
	bgm_player.finished.connect(_on_bgm_finished)
	voice_player = _make_player("Voice")
	for i in 6:
		sfx_players.append(_make_player("SFX"))
	Settings.changed.connect(apply_volumes)
	apply_volumes()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func apply_volumes() -> void:
	_set_volume("Master", Settings.master_volume)
	_set_volume("BGM", Settings.bgm_volume)
	_set_volume("SFX", Settings.sfx_volume)
	_set_volume("Voice", Settings.voice_volume)


func _set_volume(bus: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))


func play_bgm(id: String, fade := 1.0) -> void:
	if id == current_bgm and bgm_player.playing:
		return
	current_bgm = id
	var s := Assets.get_audio("bgm", id)
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if s == null:
		bgm_player.stop()
		return
	bgm_player.stream = s
	bgm_player.volume_db = -30.0
	bgm_player.play()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(bgm_player, "volume_db", 0.0, fade)


func stop_bgm(fade := 0.8) -> void:
	current_bgm = ""
	if not bgm_player.playing:
		return
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(bgm_player, "volume_db", -40.0, fade)
	_bgm_tween.tween_callback(bgm_player.stop)


func _on_bgm_finished() -> void:
	if current_bgm != "" and bgm_player.stream != null:
		bgm_player.play()


func play_sfx(id: String) -> void:
	var s := Assets.get_audio("sfx", id)
	if s == null:
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = s
			p.play()
			return
	sfx_players[0].stream = s
	sfx_players[0].play()


## 播放语音；返回是否找到资源。
func play_voice(id: String) -> bool:
	voice_player.stop()
	var s := Assets.get_audio("voice", id)
	if s == null:
		return false
	voice_player.stream = s
	voice_player.play()
	return true


func stop_voice() -> void:
	voice_player.stop()


func voice_playing() -> bool:
	return voice_player.playing
