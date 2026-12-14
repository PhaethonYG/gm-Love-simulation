extends Node
## 音频管理：BGM（交叉淡入淡出、循环、按曲目音量补偿）、环境音、音效、角色语音。
## 资源缺失时静默跳过。曲目查找与授权素材清单见 AssetManager.get_audio / data/assets/audio_manifest.json。

const BGM_DB_FLOOR := -40.0

var bgm_players: Array = []      ## 两个播放器轮流使用，做交叉淡化
var bgm_player: AudioStreamPlayer  ## 当前（正在淡入或播放中）的 BGM 播放器
var amb_player: AudioStreamPlayer
var voice_player: AudioStreamPlayer
var sfx_players: Array = []
var current_bgm := ""
var current_ambience := ""
var _bgm_tweens: Dictionary = {}
var _amb_tween: Tween
var _sfx_last: Dictionary = {}   ## 同一音效的最短间隔，避免一帧内叠加


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["BGM", "SFX", "Voice"]:
		_ensure_bus(bus)
	for i in 2:
		var p := _make_player("BGM")
		p.finished.connect(_on_bgm_finished.bind(p))
		bgm_players.append(p)
	bgm_player = bgm_players[0]
	amb_player = _make_player("SFX")
	amb_player.finished.connect(func():
		if current_ambience != "" and amb_player.stream != null:
			amb_player.play())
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


## OGG / MP3 用流自带的循环；WAV 占位音频在 finished 时重新播放
static func _set_loop(s: AudioStream) -> void:
	if s is AudioStreamOggVorbis or s is AudioStreamMP3:
		s.set("loop", true)


func play_bgm(id: String, fade := 1.2) -> void:
	if id == "":
		stop_bgm(fade)
		return
	var s := Assets.get_audio("bgm", id)
	# 同一首曲子（包括不同 id 指向同一文件）正在播放：不从头重播
	if s != null and bgm_player.stream == s and bgm_player.playing and current_bgm != "":
		current_bgm = id
		return
	if id == current_bgm and bgm_player.playing:
		return
	current_bgm = id
	var old := bgm_player
	if s == null:
		_fade_player(old, BGM_DB_FLOOR, fade, true)
		return
	_set_loop(s)
	var nxt: AudioStreamPlayer = bgm_players[1] if old == bgm_players[0] else bgm_players[0]
	if old.playing:
		_fade_player(old, BGM_DB_FLOOR, fade, true)
	nxt.stream = s
	nxt.volume_db = BGM_DB_FLOOR
	nxt.play()
	bgm_player = nxt
	_fade_player(nxt, Assets.audio_gain("bgm", id), fade, false)


func stop_bgm(fade := 0.8) -> void:
	current_bgm = ""
	for p in bgm_players:
		if p.playing:
			_fade_player(p, BGM_DB_FLOOR, fade, true)


func _fade_player(p: AudioStreamPlayer, to_db: float, dur: float, stop_after: bool) -> void:
	var t: Tween = _bgm_tweens.get(p)
	if t and t.is_valid():
		t.kill()
	t = create_tween()
	t.tween_property(p, "volume_db", to_db, maxf(dur, 0.01))
	if stop_after:
		t.tween_callback(p.stop)
	_bgm_tweens[p] = t


func _on_bgm_finished(p: AudioStreamPlayer) -> void:
	if p == bgm_player and current_bgm != "" and p.stream != null:
		p.play()


## 环境音（咖啡馆、街道、雨声……）：循环播放，切换时淡入淡出
func play_ambience(id: String, fade := 1.5) -> void:
	if id == current_ambience and (amb_player.playing or id == ""):
		return
	current_ambience = id
	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	var s := Assets.get_audio("sfx", id) if id != "" else null
	_amb_tween = create_tween()
	if amb_player.playing:
		_amb_tween.tween_property(amb_player, "volume_db", BGM_DB_FLOOR, fade * 0.5)
		_amb_tween.tween_callback(amb_player.stop)
	if s == null:
		return
	_set_loop(s)
	_amb_tween.tween_callback(func():
		amb_player.stream = s
		amb_player.volume_db = BGM_DB_FLOOR
		amb_player.play())
	_amb_tween.tween_property(amb_player, "volume_db", Assets.audio_gain("sfx", id), fade)


func stop_ambience(fade := 1.0) -> void:
	play_ambience("", fade)


func play_sfx(id: String) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_sfx_last.get(id, -1000)) < 60:
		return
	_sfx_last[id] = now
	var s := Assets.get_audio("sfx", id)
	if s == null:
		return
	var gain := Assets.audio_gain("sfx", id)
	for p in sfx_players:
		if not p.playing:
			p.stream = s
			p.volume_db = gain
			p.play()
			return
	sfx_players[0].stream = s
	sfx_players[0].volume_db = gain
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
