class_name CharacterIntro
extends Control
## 人物首次登场演出：日系角色 PV / 宣传海报风格（所有角色共用分镜、布局与动画）。
##
## 分镜：盖住普通 UI，原场景虚化 + 主题色渐变 → 头部特写 → 闪白 → 上半身特写 → 闪白
##       → 下半身特写 → 斜切转场 → 完整立绘（轮廓光）→ 背景大字 / 装饰线 / 姓名 / 英文名 / 身份
##       依次出现（AnimationPlayer）→ 停在海报画面等玩家点击 → 淡出。
## 角色有成品海报图（assets/intro_cards/<id>.png，或角色数据 intro_card 指定路径）时，最后一幕直接全屏显示该海报；
## 没有时用下面的程序化海报。
## 每个角色只换数据：立绘、intro_theme（主题色）、name / name_en / age / job、intro_quote（代表台词）、
## intro_shots（分镜裁切，可选：[[中心x, 中心y, 裁切宽度], ×3]，立绘原图像素）。
## 操作：分镜中点击 / 空格 / 回车 → 直接跳到海报；海报出现中再点 → 立即完成；海报画面点击 → 继续；
##       Esc 跳过整段。设置：Settings.char_intro 关闭整段，Settings.reduce_flash 把闪白换成柔和的主题色暗转。

signal finished

const SHADER_BACKDROP := preload("res://assets/shaders/intro_backdrop.gdshader")
const SHADER_RIM := preload("res://assets/shaders/intro_rim.gdshader")
const SHADER_SLASH := preload("res://assets/shaders/intro_slash.gdshader")

## 默认分镜（相对立绘宽高的比例）：中心 x、中心 y、裁切宽度
const DEFAULT_SHOTS := [[0.48, 0.11, 0.40], [0.48, 0.29, 0.62], [0.48, 0.46, 0.62]]
const SHOT_TIME := [0.55, 0.50, 0.50]
## 每个分镜的镜头运动：平移（像素）与推进（起始缩放 → 结束缩放）
const SHOT_MOVE := [[Vector2(40, 0), 1.0, 1.08], [Vector2(-44, 0), 1.0, 1.06], [Vector2(0, -30), 1.02, 1.08]]
const SHOT_LABEL := ["FACE", "UPPER", "LOWER"]
const BAND_RATIO := 0.70          ## 特写画幅高度占屏幕高度
const FLASH_PEAK := 0.55          ## 闪白峰值（短促柔和）
const FLASH_PEAK_REDUCED := 0.22  ## 减少闪光：改成主题深色暗转
const FLASH_IN := 0.05
const FLASH_OUT := 0.16
const SLASH_IN := 0.20
const SLASH_OUT := 0.30
const BLUR_PX := 14.0
const CLICK_GUARD := 0.35         ## 海报出现后短暂忽略点击，避免连点直接跳过
const FADE_OUT := 0.3
const REVEAL := "reveal"

## 主题色缺省（角色数据没有 intro_theme 时由 color 推导）
const THEME_KEYS := ["main", "light", "dark", "accent"]

var _id := ""
var _tex: Texture2D
var _shots: Array = []
var _vs := Vector2(1920, 1080)
var _theme := {}
var _reduce_flash := false

var _root: Control          ## 整体容器（淡入 / 淡出）
var _backdrop: ColorRect
var _back_mat: ShaderMaterial
var _band: Control
var _shot: TextureRect
var _shot_tag: Label
var _bars: Array[ColorRect] = []
var _full: TextureRect
var _rim_mat: ShaderMaterial
var _slash: ColorRect
var _slash_mat: ShaderMaterial
var _flash: ColorRect
var _hint: Label
var _ap: AnimationPlayer
var _named := {}            ## 海报元素：名字 → 节点（AnimationPlayer 轨道用）
var _card_tex: Texture2D    ## 成品海报图（有则最后一幕直接显示它）
var _card: TextureRect

var _tw: Tween
var _shot_tw: Tween
var _hint_tw: Tween
var _idle_tw: Tween
var _done := false
var _final := false         ## 已进入海报画面
var _ready_at := 0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 10


## 播放演出；fast=true 时（例如快进中）直接结束
func play(id: String, expr: String = "normal", outfit: String = "", fast := false) -> void:
	_id = id
	_tex = Assets.get_portrait(id, expr, outfit)
	_vs = get_viewport_rect().size
	if _tex == null or fast:
		_finish.call_deferred(true)
		return
	_reduce_flash = Settings.reduce_flash
	_theme = _load_theme()
	_shots = _shot_rects()
	_card_tex = _load_card()
	_build()
	_build_reveal()
	_run()


func skip() -> void:
	_finish(false)


# ---------------------------------------------------------------- 数据

func _load_theme() -> Dictionary:
	var d := Characters.data(_id)
	var raw: Dictionary = d.get("intro_theme", {})
	var base := UIKit.hex(str(d.get("color", "")), Color("#f08fb4"))
	var out := {
		"main": base,
		"light": base.lerp(Color.WHITE, 0.7),
		"dark": base.darkened(0.78),
		"accent": base.lerp(Color.WHITE, 0.9),
	}
	for k in THEME_KEYS:
		if raw.has(k):
			out[k] = UIKit.hex(str(raw[k]), out[k])
	return out


## 分镜裁切框（立绘像素）：[中心, 裁切宽度]
func _shot_rects() -> Array:
	var ts := _tex.get_size()
	var custom: Array = Characters.data(_id).get("intro_shots", [])
	var out: Array = []
	for i in 3:
		var s: Array = DEFAULT_SHOTS[i]
		var c := Vector2(ts.x * float(s[0]), ts.y * float(s[1]))
		var w := ts.x * float(s[2])
		if i < custom.size() and custom[i] is Array and custom[i].size() >= 3:
			c = Vector2(float(custom[i][0]), float(custom[i][1]))
			w = float(custom[i][2])
		out.append([c, w])
	return out


## 成品海报图：先找玩家自定义素材，再找游戏内置素材
func _load_card() -> Texture2D:
	var rel := str(Characters.data(_id).get("intro_card", "intro_cards/" + _id))
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var up := "%s/%s.%s" % [Assets.CUSTOM_ROOT, rel, ext]
		if FileAccess.file_exists(up):
			var img := Image.load_from_file(ProjectSettings.globalize_path(up))
			if img != null and not img.is_empty():
				return ImageTexture.create_from_image(img)
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var rp := "%s/%s.%s" % [Assets.RES_ROOT, rel, ext]
		if ResourceLoader.exists(rp):
			return load(rp) as Texture2D
	return null


# ---------------------------------------------------------------- 构建

func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1. 原场景副本（不透明，整块盖住下面的普通游戏 UI），再由背景 Shader 读屏虚化 + 上色
	_root.add_child(_scene_copy())
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_mat = ShaderMaterial.new()
	_back_mat.shader = SHADER_BACKDROP
	_back_mat.set_shader_parameter("c_dark", _theme.dark)
	_back_mat.set_shader_parameter("c_main", _theme.main)
	_back_mat.set_shader_parameter("c_light", _theme.light)
	_back_mat.set_shader_parameter("blur", 0.0)
	_back_mat.set_shader_parameter("tint", 0.0)
	_backdrop.material = _back_mat
	_root.add_child(_backdrop)

	# 2. 海报后层装饰：背景大字、斜切色块、圆环、细线
	_build_poster_back()

	# 3. 完整立绘：接近全屏高度、偏右，带柔和轮廓光
	_full = TextureRect.new()
	_full.name = "Full"
	_full.texture = _tex
	_full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_full.stretch_mode = TextureRect.STRETCH_SCALE
	_full.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := _tex.get_size()
	var fh := roundf(_vs.y * 0.98)
	var fw := roundf(fh * ts.x / ts.y)
	_full.size = Vector2(fw, fh)
	_full.position = Vector2(roundf(_vs.x * 0.665 - fw / 2.0), _vs.y - fh)
	_full.pivot_offset = Vector2(fw / 2.0, fh)
	_rim_mat = ShaderMaterial.new()
	_rim_mat.shader = SHADER_RIM
	_rim_mat.set_shader_parameter("rim_color", _theme.accent)
	_rim_mat.set_shader_parameter("rim_texels", maxf(3.0, ts.y / 160.0))
	_rim_mat.set_shader_parameter("glow_texels", maxf(8.0, ts.y / 48.0))
	_full.material = _rim_mat
	_full.visible = false
	_root.add_child(_full)

	# 4. 海报前层：姓名区（不使用矩形卡片）、四角取景框
	_build_poster_front()

	# 4'. 成品海报图：铺满画面，盖住程序化海报
	if _card_tex != null:
		_card = TextureRect.new()
		_card.name = "Card"
		_card.texture = _card_tex
		_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_card.size = _vs
		_card.pivot_offset = _vs / 2.0
		_card.visible = false
		_root.add_child(_card)

	# 5. 特写画幅：上下黑边 + 中间特写
	_build_band()

	# 6. 斜切转场、闪白、提示
	_slash = ColorRect.new()
	_slash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slash_mat = ShaderMaterial.new()
	_slash_mat.shader = SHADER_SLASH
	_slash_mat.set_shader_parameter("c_main", _theme.main)
	_slash_mat.set_shader_parameter("c_dark", _theme.dark)
	_slash_mat.set_shader_parameter("c_edge", _theme.accent)
	_slash_mat.set_shader_parameter("cover_in", 0.0)
	_slash_mat.set_shader_parameter("cover_out", 0.0)
	_slash.material = _slash_mat
	_root.add_child(_slash)

	_flash = ColorRect.new()
	_flash.color = Color(_theme.dark, 0.0) if _reduce_flash else Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

	_hint = TitleStyle.text("SKIP  ·  ESC", TitleStyle.mono(1.2), 8, Color(_theme.accent, 0.8))
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.size = Vector2(480, 40)
	_hint.position = Vector2(_vs.x - 480 - _vs.x * 0.045, _vs.y - _vs.y * 0.075)
	_hint.modulate.a = 0.0
	_shadow(_hint, 0.6, 4)
	_root.add_child(_hint)

	_ap = AnimationPlayer.new()
	_ap.name = "AP"
	add_child(_ap)


## 复制当前场景背景（最上层可见的 BackgroundView），不带天气粒子；找不到时用主题深色
func _scene_copy() -> Control:
	var src := _find_background(get_tree().root)
	if src == null:
		var cr := ColorRect.new()
		cr.color = _theme.dark
		cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return cr
	var bv := BackgroundView.new()
	bv.set_background(src.bg_id)
	bv.tex_rect.texture = src.tex_rect.texture
	bv.tex_rect.visible = src.tex_rect.visible
	bv.tint_rect.color = src.tint_rect.color
	bv.weather_fx.visible = false
	return bv


func _find_background(n: Node) -> BackgroundView:
	var found: BackgroundView = null
	for ch in n.get_children():
		if ch == self:
			continue
		if ch is BackgroundView and (ch as BackgroundView).is_visible_in_tree():
			found = ch
		var deeper := _find_background(ch)
		if deeper != null:
			found = deeper
	return found


func _build_band() -> void:
	var bh := roundf(_vs.y * BAND_RATIO)
	var top := roundf((_vs.y - bh) / 2.0)
	_band = Control.new()
	_band.clip_contents = true
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.position = Vector2(0, top)
	_band.size = Vector2(_vs.x, bh)
	_band.visible = false
	_root.add_child(_band)
	var shade := ColorRect.new()
	shade.color = Color(_theme.dark, 0.25)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(shade)
	_shot = TextureRect.new()
	_shot.texture = _tex
	_shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shot.stretch_mode = TextureRect.STRETCH_SCALE
	_shot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(_shot)
	_shot_tag = TitleStyle.text("", TitleStyle.mono(2.0), 8, Color(_theme.accent, 0.9))
	_shot_tag.position = Vector2(_vs.x * 0.045, bh - 64)
	_band.add_child(_shot_tag)
	# 上下电影黑边（主题深色），各带一条主题色细线
	for i in 2:
		var bar := ColorRect.new()
		bar.color = _theme.dark.darkened(0.35)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size = Vector2(_vs.x, top + 1)
		bar.position = Vector2(0, 0 if i == 0 else top + bh - 1)
		bar.visible = false
		var ln := ColorRect.new()
		ln.color = Color(_theme.main, 0.9)
		ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ln.size = Vector2(_vs.x, 2)
		ln.position = Vector2(0, top - 1 if i == 0 else 0)
		bar.add_child(ln)
		_root.add_child(bar)
		_bars.append(bar)


## 海报后层：背景大字、斜切色块、几何圆环、细线（都在立绘后面）
func _build_poster_back() -> void:
	var d := Characters.data(_id)
	var en := str(d.get("name_en", _id)).to_upper()
	var W := _vs.x
	var H := _vs.y

	# 右侧大块斜切浅色色块
	_add_poly("SlabR", PackedVector2Array([Vector2(W * 0.60, 0), Vector2(W, 0), Vector2(W, H), Vector2(W * 0.40, H)]),
		Color(_theme.light, 0.10))
	# 立绘后的斜向光带（两粗一细）
	_add_poly("Stripe1", _slant(W * 0.47, W * 0.033, 0.36), Color(_theme.light, 0.55))
	_add_poly("Stripe2", _slant(W * 0.53, W * 0.008, 0.36), Color(_theme.light, 0.65))
	_add_poly("Stripe3", _slant(W * 0.86, W * 0.06, 0.36), Color(_theme.main, 0.22))

	# 背景大字：低透明度、超大号、倾斜的英文名（按空格分行）
	var big := TitleStyle.text(en.replace(" ", "\n"), _skewed(TitleStyle.medium(1.0), 0.18), 118, Color(1, 1, 1, 0.09))
	big.name = "BigEN"
	big.add_theme_constant_override("line_spacing", -int(H * 0.06))
	big.position = Vector2(W * 0.04, H * 0.10)
	_add_named(big)

	# 立绘背后的圆环（缓慢旋转）
	var ring := RingDeco.new()
	ring.name = "Ring"
	var r := H * 0.38
	ring.size = Vector2(r, r) * 2.0
	ring.position = Vector2(W * 0.665 - r, H * 0.44 - r)
	ring.pivot_offset = ring.size / 2.0
	ring.color = _theme.accent
	_add_named(ring)

	# 斜向细线组
	var lines := LinesDeco.new()
	lines.name = "Lines"
	lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lines.color = _theme.accent
	_add_named(lines)


## 海报前层：姓名区、取景框、提示
func _build_poster_front() -> void:
	var d := Characters.data(_id)
	var W := _vs.x
	var H := _vs.y
	var x0 := roundf(W * 0.055)

	# 姓名区背后的斜切主题色块（细长、半透明，不是矩形卡片）
	_add_poly("NameSlash", PackedVector2Array([Vector2(0, H * 0.585), Vector2(W * 0.40, H * 0.535),
		Vector2(W * 0.37, H * 0.565), Vector2(0, H * 0.610)]), Color(_theme.main, 0.55))

	var frame := FrameDeco.new()
	frame.name = "Frame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.color = Color(_theme.accent, 0.85)
	_add_named(frame)

	var tag := TitleStyle.text("FIRST  ENCOUNTER   /   %02d" % int(d.get("order", 1)),
		TitleStyle.mono(2.6), 7.5, Color(_theme.accent, 0.85))
	tag.name = "Tag"
	tag.position = Vector2(x0, H * 0.615)
	_add_named(tag)

	var cn := TitleStyle.text(str(d.get("name", DataDB.char_name(_id))), TitleStyle.serif(2.0), 66, _theme.light)
	cn.name = "CN"
	_shadow(cn, 0.55, 10)
	cn.position = Vector2(x0 - 6, H * 0.645)
	_add_named(cn)

	var en := TitleStyle.text(str(d.get("name_en", "")).to_upper(), _skewed(TitleStyle.medium(3.2), 0.2), 16, _theme.light)
	en.name = "EN"
	_shadow(en, 0.4, 4)
	_add_named(en)   # 先入树再量尺寸（字体主题缓存在入树后才生效）
	var cn_w := cn.get_combined_minimum_size().x
	var cn_h := cn.get_combined_minimum_size().y
	var en_h := en.get_combined_minimum_size().y
	en.position = Vector2(cn.position.x + cn_w + W * 0.022, cn.position.y + cn_h * 0.80 - en_h)

	var line := ColorRect.new()
	line.name = "Divider"
	line.color = Color(_theme.accent, 0.85)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.size = Vector2(maxf(W * 0.30, en.position.x + en.get_combined_minimum_size().x - x0), 2)
	line.position = Vector2(x0, cn.position.y + cn_h + H * 0.006)
	_add_named(line)
	var dot := ColorRect.new()
	dot.color = _theme.main
	dot.size = Vector2(10, 10)
	dot.position = Vector2(line.size.x - 5, -4)
	dot.rotation = PI / 4.0
	dot.pivot_offset = Vector2(5, 5)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(dot)

	var parts: PackedStringArray = []
	if int(d.get("age", 0)) > 0:
		parts.append("%d 岁" % int(d["age"]))
	if str(d.get("job", "")) != "":
		parts.append(str(d["job"]))
	var info := TitleStyle.text("  /  ".join(parts), TitleStyle.medium(0.6), 10, Color(1, 1, 1, 0.94))
	info.name = "Info"
	_shadow(info, 0.4, 3)
	info.position = Vector2(x0 + 2, line.position.y + H * 0.018)
	_add_named(info)

	var q := str(d.get("intro_quote", ""))
	var quote := TitleStyle.text("「%s」" % q if q != "" else "", _skewed(TitleStyle.regular(0.6), 0.14), 10.5, Color(_theme.accent, 0.95))
	quote.name = "Quote"
	_shadow(quote, 0.35, 3)
	quote.position = Vector2(x0 - 10, info.position.y + H * 0.065)
	_add_named(quote)


func _add_poly(n: String, pts: PackedVector2Array, col: Color) -> Polygon2D:
	var p := Polygon2D.new()
	p.name = n
	p.polygon = pts
	p.color = col
	var holder := Control.new()      ## Control 包一层，保证与其它海报元素同一绘制层次与动画方式
	holder.name = n
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.name = "Poly"
	holder.add_child(p)
	_add_named(holder)
	return p


## 从屏幕底部到顶部的斜向平行四边形条带：x_bottom 为底边左端，lean 为水平偏移 / 屏幕宽
func _slant(x_bottom: float, w: float, lean: float) -> PackedVector2Array:
	var dx := _vs.x * lean
	return PackedVector2Array([Vector2(x_bottom, _vs.y), Vector2(x_bottom + w, _vs.y),
		Vector2(x_bottom + w + dx, 0), Vector2(x_bottom + dx, 0)])


func _add_named(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.modulate.a = 0.0
	_root.add_child(c)
	_named[str(c.name)] = c


func _skewed(fv: FontVariation, k: float) -> FontVariation:
	fv.variation_transform = Transform2D(Vector2(1, 0), Vector2(-k, 1), Vector2.ZERO)
	return fv


func _shadow(l: Label, a: float, blur: int) -> void:
	l.add_theme_color_override("font_shadow_color", Color(_theme.dark.darkened(0.3), a))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", blur)


# ---------------------------------------------------------------- 海报出场（AnimationPlayer）

## 背景大字 → 色块 / 圆环 / 细线 → 取景框 → 标签 → 中文名 → 英文名 → 分隔线 → 身份 → 台词 → 提示
func _build_reveal() -> void:
	var a := Animation.new()
	a.length = 1.6
	# [节点, 开始, 时长, 位移（从偏移处回到原位）]
	var steps := [
		["SlabR", 0.00, 0.45, Vector2(160, 0)],
		["Stripe1", 0.02, 0.40, Vector2(-220, 0)],
		["Stripe2", 0.06, 0.40, Vector2(-260, 0)],
		["Stripe3", 0.08, 0.45, Vector2(220, 0)],
		["BigEN", 0.05, 0.70, Vector2(-140, 0)],
		["Ring", 0.10, 0.60, Vector2.ZERO],
		["Lines", 0.18, 0.50, Vector2(0, 60)],
		["Frame", 0.20, 0.40, Vector2.ZERO],
		["NameSlash", 0.25, 0.35, Vector2(-500, 0)],
		["Tag", 0.38, 0.35, Vector2(-40, 0)],
		["CN", 0.45, 0.45, Vector2(0, 46)],
		["EN", 0.62, 0.40, Vector2(60, 0)],
		["Info", 0.88, 0.35, Vector2(0, 20)],
		["Quote", 1.02, 0.40, Vector2(-30, 0)],
	]
	for s in steps:
		var node: Control = _named[s[0]]
		var t0: float = s[1]
		var dur: float = s[2]
		var off: Vector2 = s[3]
		var ta := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(ta, NodePath("Root/%s:modulate:a" % s[0]))
		a.track_insert_key(ta, 0.0, 0.0)
		a.track_insert_key(ta, t0, 0.0)
		a.track_insert_key(ta, t0 + dur * 0.6, 1.0)
		if off != Vector2.ZERO:
			var tp := a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(tp, NodePath("Root/%s:position" % s[0]))
			a.track_insert_key(tp, 0.0, node.position + off)
			a.track_insert_key(tp, t0, node.position + off, 0.25)   # 0.25：强缓出
			a.track_insert_key(tp, t0 + dur, node.position)
	# 圆环：放大落定
	var rs := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(rs, NodePath("Root/Ring:scale"))
	a.track_insert_key(rs, 0.0, Vector2.ONE * 0.8)
	a.track_insert_key(rs, 0.10, Vector2.ONE * 0.8, 0.25)
	a.track_insert_key(rs, 0.70, Vector2.ONE)
	# 分隔线：从左向右拉出
	var dv: Control = _named["Divider"]
	var da := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(da, NodePath("Root/Divider:modulate:a"))
	a.track_insert_key(da, 0.0, 0.0)
	a.track_insert_key(da, 0.70, 0.0)
	a.track_insert_key(da, 0.72, 1.0)
	var dw := a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(dw, NodePath("Root/Divider:size"))
	a.track_insert_key(dw, 0.0, Vector2(0, dv.size.y))
	a.track_insert_key(dw, 0.70, Vector2(0, dv.size.y), 0.3)
	a.track_insert_key(dw, 1.10, dv.size)
	# 卡片音效与提示
	var am := a.add_track(Animation.TYPE_METHOD)
	a.track_set_path(am, NodePath("."))
	a.track_insert_key(am, 0.40, {"method": "_sfx", "args": ["intro_card"]})
	a.track_insert_key(am, 1.30, {"method": "_show_continue", "args": []})
	var lib := AnimationLibrary.new()
	lib.add_animation(REVEAL, a)
	_ap.add_animation_library("", lib)
	_ap.root_node = NodePath("..")


func _sfx(id: String) -> void:
	AudioManager.play_sfx(id)


# ---------------------------------------------------------------- 时间轴（Tween）

func _run() -> void:
	_tw = create_tween()
	# 1. 盖住普通 UI：场景虚化 + 主题色渐变淡入
	_tw.tween_method(_set_back.bind("tint"), 0.0, 1.0, 0.3).set_trans(Tween.TRANS_SINE)
	_tw.parallel().tween_method(_set_back.bind("blur"), 0.0, BLUR_PX, 0.3)
	_tw.parallel().tween_property(_hint, "modulate:a", 1.0, 0.4)
	# 2. 头部特写（直接切入）
	_tw.tween_callback(_show_shot.bind(0))
	_tw.tween_interval(SHOT_TIME[0])
	# 3-6. 闪白 → 上半身、闪白 → 下半身
	for i in [1, 2]:
		_flash_to(_show_shot.bind(i))
		_tw.tween_interval(SHOT_TIME[i] - FLASH_OUT)
	# 7. 斜切转场到完整立绘
	_tw.tween_callback(_sfx.bind("intro_swish"))
	_tw.tween_method(_set_slash.bind("cover_in"), 0.0, 1.0, SLASH_IN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_tw.tween_callback(_show_full)
	_tw.tween_method(_set_slash.bind("cover_out"), 0.0, 1.0, SLASH_OUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tw.parallel().tween_callback(_enter_final).set_delay(0.06)


func _set_back(v: float, key: String) -> void:
	_back_mat.set_shader_parameter(key, v)


func _set_slash(v: float, key: String) -> void:
	_slash_mat.set_shader_parameter(key, v)


func _set_rim(v: float) -> void:
	_rim_mat.set_shader_parameter("rim_strength", v)
	_rim_mat.set_shader_parameter("glow_strength", v)


func _flash_to(switch: Callable) -> void:
	var peak := FLASH_PEAK_REDUCED if _reduce_flash else FLASH_PEAK
	_tw.tween_callback(_sfx.bind("intro_swish"))
	_tw.tween_property(_flash, "color:a", peak, FLASH_IN).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(switch)
	_tw.tween_property(_flash, "color:a", 0.0, FLASH_OUT).set_ease(Tween.EASE_IN)


## 切到第 i 个分镜：按裁切宽度把立绘放大到画幅宽，焦点对准画幅中心，再做轻微平移与推进
func _show_shot(i: int) -> void:
	_band.visible = true
	for b in _bars:
		b.visible = true
	_shot_tag.text = "CUT %02d  —  %s" % [i + 1, SHOT_LABEL[i]]
	var c: Vector2 = _shots[i][0]
	var w: float = _shots[i][1]
	var k := _band.size.x / w
	_shot.size = _tex.get_size() * k
	_shot.pivot_offset = c * k
	var base := _band.size / 2.0 - c * k
	var mv: Array = SHOT_MOVE[i]
	var pan: Vector2 = mv[0]
	_shot.position = base - pan / 2.0
	_shot.scale = Vector2.ONE * float(mv[1])
	if _shot_tw and _shot_tw.is_valid():
		_shot_tw.kill()
	_shot_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var dur: float = SHOT_TIME[i] + FLASH_IN + FLASH_OUT
	_shot_tw.tween_property(_shot, "position", base + pan / 2.0, dur)
	_shot_tw.tween_property(_shot, "scale", Vector2.ONE * float(mv[2]), dur)


func _show_full() -> void:
	if _shot_tw and _shot_tw.is_valid():
		_shot_tw.kill()
	_band.visible = false
	for b in _bars:
		b.visible = false
	if _card != null:
		# 成品海报：轻微推近落定
		_full.visible = false
		_card.visible = true
		_card.scale = Vector2.ONE * 1.05
		create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(_card, "scale", Vector2.ONE, 0.7)
		return
	_full.visible = true
	_full.scale = Vector2.ONE * 1.06
	_full.modulate.a = 1.0
	_set_rim(0.0)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_full, "scale", Vector2.ONE, 0.6)
	tw.tween_method(_set_rim, 0.0, 1.0, 0.8).set_delay(0.2)
	tw.chain().tween_callback(_idle)


## 海报定格后的微动：立绘轻微上下浮动
func _idle() -> void:
	if _idle_tw and _idle_tw.is_valid():
		return
	var y := _full.position.y
	_idle_tw = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tw.tween_property(_full, "position:y", y - 6.0, 1.8)
	_idle_tw.tween_property(_full, "position:y", y, 1.8)


## 进入海报画面：播放 AnimationPlayer 出场动画
func _enter_final() -> void:
	if _final:
		return
	_final = true
	_ready_at = Time.get_ticks_msec() + int(CLICK_GUARD * 1000)
	_hint.modulate.a = 0.0
	if _card != null:
		_sfx("intro_card")   # 成品海报自带「CLICK TO CONTINUE」，不再叠加提示
		return
	_ap.play(REVEAL)


func _show_continue() -> void:
	_hint.text = "CLICK TO CONTINUE  ›"
	if _hint_tw and _hint_tw.is_valid():
		_hint_tw.kill()
	_hint.modulate.a = 0.0
	_hint_tw = create_tween()
	_hint_tw.tween_property(_hint, "modulate:a", 1.0, 0.3)
	_hint_tw.tween_callback(func():
		_hint_tw = create_tween().set_loops()
		_hint_tw.tween_property(_hint, "modulate:a", 0.4, 0.9).set_trans(Tween.TRANS_SINE)
		_hint_tw.tween_property(_hint, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE))


## 分镜中点击：停止分镜，直接切到完整海报画面
func _jump_to_final() -> void:
	if _tw and _tw.is_valid():
		_tw.kill()
	_set_back(1.0, "tint")
	_set_back(BLUR_PX, "blur")
	_set_slash(0.0, "cover_in")
	_set_slash(0.0, "cover_out")
	_flash.color.a = 0.0
	_show_full()
	_full.scale = Vector2.ONE
	if _card != null:
		_card.scale = Vector2.ONE
	_enter_final()
	_complete_reveal()


## 出场动画直接跳到结尾
func _complete_reveal() -> void:
	if _card != null:
		_ready_at = Time.get_ticks_msec() + int(CLICK_GUARD * 1000)
		return
	if _ap.assigned_animation == REVEAL:
		_ap.seek(_ap.current_animation_length, true)
		_ap.stop(true)
	if _hint.text != "CLICK TO CONTINUE  ›":
		_show_continue()
	_ready_at = Time.get_ticks_msec() + int(CLICK_GUARD * 1000)


func _continue() -> void:
	if Time.get_ticks_msec() < _ready_at:
		return
	if _done:
		return
	_done = true
	_kill_tweens()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	tw.tween_callback(func():
		finished.emit()
		queue_free())


## 玩家操作：分镜中 → 跳到海报；海报出场中 → 立即完成；海报画面 → 继续剧情
func _advance() -> void:
	if _done:
		return
	if not _final:
		_jump_to_final()
	elif _ap.is_playing():
		_complete_reveal()
	else:
		_continue()


# ---------------------------------------------------------------- 结束 / 跳过

func _kill_tweens() -> void:
	for t in [_tw, _shot_tw, _hint_tw, _idle_tw]:
		if t and t.is_valid():
			t.kill()


func _finish(immediate: bool) -> void:
	if _done:
		return
	_done = true
	_kill_tweens()
	if _ap:
		_ap.stop()
	if immediate or modulate.a <= 0.01:
		finished.emit()
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(func():
		finished.emit()
		queue_free())


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_advance()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			skip()
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- 装饰图形

## 立绘背后的几何圆环：外圈细线 + 内圈虚线 + 两段亮弧，缓慢旋转
class RingDeco extends Control:
	var color := Color.WHITE

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween().set_loops()
		tw.tween_property(self, "rotation", TAU, 60.0).from(0.0)

	func _draw() -> void:
		var c := size / 2.0
		var r := size.x / 2.0
		draw_arc(c, r, 0, TAU, 160, Color(color, 0.22), 2.0, true)
		var n := 72
		for i in n:
			if i % 2 == 0:
				var a0 := TAU * i / n
				draw_arc(c, r * 0.9, a0, a0 + TAU / n * 0.6, 4, Color(color, 0.28), 2.0, true)
		draw_arc(c, r * 1.04, -0.5, 0.35, 40, Color(color, 0.55), 3.0, true)
		draw_arc(c, r * 1.04, PI - 0.2, PI + 0.25, 30, Color(color, 0.35), 3.0, true)
		draw_arc(c, r * 0.62, 0, TAU, 120, Color(color, 0.08), 1.0, true)


## 斜向细线组与小几何点缀
class LinesDeco extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		var W := size.x
		var H := size.y
		var lean := W * 0.36
		for spec in [[0.30, 0.10], [0.335, 0.22], [0.92, 0.18], [0.96, 0.10]]:
			var x: float = W * float(spec[0])
			draw_line(Vector2(x, H), Vector2(x + lean, 0), Color(color, float(spec[1])), 1.5, true)
		# 右上角小几何：三角与十字
		var p := Vector2(W * 0.90, H * 0.16)
		draw_colored_polygon(PackedVector2Array([p, p + Vector2(26, 0), p + Vector2(13, -22)]), Color(color, 0.35))
		var q := Vector2(W * 0.47, H * 0.12)
		draw_line(q - Vector2(10, 0), q + Vector2(10, 0), Color(color, 0.5), 2.0)
		draw_line(q - Vector2(0, 10), q + Vector2(0, 10), Color(color, 0.5), 2.0)
		for k in 5:
			draw_circle(Vector2(W * 0.38 + k * 18.0, H * 0.94), 2.5, Color(color, 0.45))


## 四角取景框
class FrameDeco extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		var m := Vector2(size.x * 0.022, size.y * 0.035)
		var L := size.y * 0.04
		var w := 3.0
		for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			var p := Vector2(lerpf(m.x, size.x - m.x, corner.x), lerpf(m.y, size.y - m.y, corner.y))
			var sx := 1.0 if corner.x == 0 else -1.0
			var sy := 1.0 if corner.y == 0 else -1.0
			draw_line(p, p + Vector2(L * sx, 0), color, w)
			draw_line(p, p + Vector2(0, L * sy), color, w)
