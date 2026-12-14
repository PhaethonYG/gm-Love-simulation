extends Node
## 资源管理：按约定路径查找图片/音频/视频，资源缺失时返回 null，由 UI 绘制占位素材。
##
## 查找顺序：
##   1. 映射表 data/assets/asset_map.json 与 user://custom_assets/asset_map.json
##   2. user://custom_assets/<分类>/...（外部 AI 生成素材的导入目录，无需重新导出游戏）
##   3. res://assets/<分类>/...
##
## 音频另有 data/assets/audio_manifest.json：第三方授权素材清单（文件、音量补偿、授权信息）。
## 清单中的文件存在时优先使用；不存在（例如公开仓库里未包含的不可再分发素材）时回退到上面的查找顺序，
## 最终回退到 assets/audio/ 下的程序合成占位音频。

const IMG_EXT := ["png", "jpg", "jpeg", "webp"]
const AUDIO_EXT := ["ogg", "wav", "mp3"]
const VIDEO_EXT := ["ogv"]
const CUSTOM_ROOT := "user://custom_assets"
const RES_ROOT := "res://assets"

var asset_map: Dictionary = {}
var audio_manifest: Dictionary = {}   ## "bgm/<id>" / "sfx/<id>" -> 清单条目
var _cache: Dictionary = {}
var _gain: Dictionary = {}


func _ready() -> void:
	for sub in ["backgrounds", "characters", "cg", "videos", "items", "audio/bgm", "audio/sfx", "audio/voice"]:
		DirAccess.make_dir_recursive_absolute(CUSTOM_ROOT + "/" + sub)
	reload()


func reload() -> void:
	_cache.clear()
	_gain.clear()
	asset_map = {}
	audio_manifest = {}
	var am = DataDB.read_json("res://data/assets/audio_manifest.json")
	if am is Dictionary:
		for e in am.get("tracks", []):
			if e is Dictionary:
				audio_manifest["%s/%s" % [e.get("kind", ""), e.get("id", "")]] = e
				# aliases：数据里沿用的旧 id（如 romance、park）也使用这条素材
				for a in e.get("aliases", []):
					audio_manifest["%s/%s" % [e.get("kind", ""), a]] = e
	for p in ["res://data/assets/asset_map.json", CUSTOM_ROOT + "/asset_map.json"]:
		var d = DataDB.read_json(p)
		if d is Dictionary:
			for cat in d:
				if cat.begins_with("_"):
					continue
				if not asset_map.has(cat):
					asset_map[cat] = {}
				if d[cat] is Dictionary:
					asset_map[cat].merge(d[cat], true)


func custom_dir_global() -> String:
	return ProjectSettings.globalize_path(CUSTOM_ROOT)


# ---------------------------------------------------------------- 图片

func get_background(id: String) -> Texture2D:
	return _image("backgrounds", id, ["backgrounds/" + id])


## 立绘：characters/<角色>/<服装>/<表情>.png，缺失时逐级回退。
func get_portrait(char_id: String, expr: String = "normal", outfit: String = "default") -> Texture2D:
	if expr == "":
		expr = "normal"
	if outfit == "":
		outfit = "default"
	var key := "%s/%s/%s" % [char_id, outfit, expr]
	var cands := [
		"characters/%s/%s/%s" % [char_id, outfit, expr],
		"characters/%s/default/%s" % [char_id, expr],
		"characters/%s/%s" % [char_id, expr],
		"characters/%s/%s/normal" % [char_id, outfit],
		"characters/%s/default/normal" % char_id,
		"characters/%s/normal" % char_id,
	]
	var tex := _image("characters", key, cands)
	if tex == null:
		tex = _any_image_in(["characters/%s/%s" % [char_id, outfit], "characters/%s/default" % char_id, "characters/" + char_id])
		_cache["img:characters:" + key] = tex
	return tex


## 目录里任意一张图片（按文件名排序取第一张）：允许直接把立绘丢进角色目录，不必按约定命名。
## 导出后 res:// 里只剩 .import/.remap，去掉后缀再加载。
func _any_image_in(rel_dirs: Array) -> Texture2D:
	for rel in rel_dirs:
		for root in [CUSTOM_ROOT, RES_ROOT]:
			var dir := "%s/%s" % [root, rel]
			if not DirAccess.dir_exists_absolute(dir):
				continue
			var files := Array(DirAccess.get_files_at(dir))
			files.sort()
			for f in files:
				var name := str(f).trim_suffix(".import").trim_suffix(".remap")
				if IMG_EXT.has(name.get_extension().to_lower()):
					var tex := _load_texture("%s/%s" % [dir, name])
					if tex != null:
						return tex
	return null


func get_cg(id: String) -> Texture2D:
	return _image("cg", id, ["cg/" + id])


func get_item_icon(id: String) -> Texture2D:
	return _image("items", id, ["items/" + id])


func _image(category: String, key: String, rel_candidates: Array) -> Texture2D:
	var ck := "img:%s:%s" % [category, key]
	if _cache.has(ck):
		return _cache[ck]
	var tex: Texture2D = null
	var mapped = asset_map.get(category, {}).get(key, null)
	if mapped is String:
		tex = _load_texture(mapped)
	if tex == null:
		for rel in rel_candidates:
			for root in [CUSTOM_ROOT, RES_ROOT]:
				for ext in IMG_EXT:
					tex = _load_texture("%s/%s.%s" % [root, rel, ext])
					if tex != null:
						break
				if tex != null:
					break
			if tex != null:
				break
	_cache[ck] = tex
	return tex


func _load_texture(p: String) -> Texture2D:
	if p.begins_with("res://"):
		if ResourceLoader.exists(p):
			var r = load(p)
			if r is Texture2D:
				return r
		return null
	if FileAccess.file_exists(p):
		var img := Image.load_from_file(p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


# ---------------------------------------------------------------- 音频 / 视频

## kind: bgm / sfx / voice；voice 的 id 形如 "xiaoyu/xy_v01"
func get_audio(kind: String, id: String, _depth := 0) -> AudioStream:
	if id == "" or _depth > 4:
		return null
	var ck := "audio:%s:%s" % [kind, id]
	if _cache.has(ck):
		return _cache[ck]
	var stream: AudioStream = null
	var gain := 0.0
	var entry: Dictionary = audio_manifest.get("%s/%s" % [kind, id], {})
	if not entry.is_empty():
		stream = _load_audio(str(entry.get("file", "")))
		if stream != null:
			gain = float(entry.get("gain_db", 0.0))
	var mapped = asset_map.get(kind, {}).get(id, null)
	if stream == null and mapped is String:
		if str(mapped).contains("://"):
			stream = _load_audio(mapped)
		else:
			# 别名：指向同类的另一个 id（如 romance -> confession）
			stream = get_audio(kind, str(mapped), _depth + 1)
			gain = audio_gain(kind, str(mapped))
	if stream == null:
		for root in [CUSTOM_ROOT, RES_ROOT]:
			for ext in AUDIO_EXT:
				stream = _load_audio("%s/audio/%s/%s.%s" % [root, kind, id, ext])
				if stream != null:
					break
			if stream != null:
				break
	_cache[ck] = stream
	_gain[ck] = gain
	return stream


## 曲目的音量补偿（dB，来自音频清单的响度统一结果）；占位音频为 0
func audio_gain(kind: String, id: String) -> float:
	var ck := "audio:%s:%s" % [kind, id]
	if not _cache.has(ck):
		get_audio(kind, id)
	return float(_gain.get(ck, 0.0))


func _load_audio(p: String) -> AudioStream:
	if p.begins_with("res://"):
		if ResourceLoader.exists(p):
			var r = load(p)
			if r is AudioStream:
				return r
		return null
	if not FileAccess.file_exists(p):
		return null
	match p.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(p)
		"wav":
			return AudioStreamWAV.load_from_file(p)
		"mp3":
			var s := AudioStreamMP3.new()
			s.data = FileAccess.get_file_as_bytes(p)
			return s
	return null


func get_video(id: String) -> VideoStream:
	if id == "":
		return null
	var mapped = asset_map.get("videos", {}).get(id, null)
	var cands: Array = []
	if mapped is String:
		cands.append(mapped)
	for root in [CUSTOM_ROOT, RES_ROOT]:
		for ext in VIDEO_EXT:
			cands.append("%s/videos/%s.%s" % [root, id, ext])
	for p in cands:
		if p.begins_with("res://"):
			if ResourceLoader.exists(p):
				var r = load(p)
				if r is VideoStream:
					return r
		elif FileAccess.file_exists(p):
			var v := VideoStreamTheora.new()
			v.file = p
			return v
	return null
