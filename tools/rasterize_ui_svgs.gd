extends SceneTree
## 把 assets/ui/title/src 下的 SVG 栅格化为 PNG（设计稿 800×478 → 1920×1080，约 2.25 倍；图标按 4.5 倍渲染）。
## 用法：godot --headless --path . -s tools/rasterize_ui_svgs.gd

## 每个界面一个目录：<目录>/src/*.svg → <目录>/*.png
const DIRS := ["res://assets/ui/title", "res://assets/ui/game", "res://assets/ui/save", "res://assets/ui/map"]
## 图标按 2 倍分辨率渲染（显示时缩回 2.25 倍），保证高分屏清晰
const SCALES := {"corner_frame": 2.4}
const DEFAULT_SCALE := 4.5


func _init() -> void:
	for d in DIRS:
		_render_dir(d + "/src", d)
	quit()


func _render_dir(SRC: String, DST: String) -> void:
	var dir := DirAccess.open(ProjectSettings.globalize_path(SRC))
	if dir == null:
		return
	for f in dir.get_files():
		if f.get_extension() != "svg":
			continue
		var svg := FileAccess.get_file_as_string(ProjectSettings.globalize_path(SRC.path_join(f)))
		var base := f.get_basename()
		var img := Image.new()
		var err := img.load_svg_from_string(svg, SCALES.get(base, DEFAULT_SCALE))
		if err != OK:
			printerr("失败: ", f)
			continue
		img.save_png(ProjectSettings.globalize_path(DST.path_join(base + ".png")))
		print("%s -> %dx%d" % [f, img.get_width(), img.get_height()])
