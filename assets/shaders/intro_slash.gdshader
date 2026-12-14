shader_type canvas_item;
// 斜切转场：主题色斜带从左扫入盖住画面（cover_in 0→1），换画面后再从左扫出（cover_out 0→1）。
// 斜带内有两层色阶条纹，两条边缘带白色细亮线。
uniform float cover_in = 0.0;
uniform float cover_out = 0.0;
uniform float slope = 0.42;
uniform vec4 c_main : source_color = vec4(0.16, 0.65, 0.6, 1.0);
uniform vec4 c_dark : source_color = vec4(0.07, 0.2, 0.23, 1.0);
uniform vec4 c_edge : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	// d：沿斜向的进度坐标（0 = 左侧，1 = 右侧），覆盖整个画面需要两端留余量
	float d = (UV.x + (1.0 - UV.y) * slope) / (1.0 + slope);
	float p_in = cover_in * 1.08 - 0.04;
	float p_out = cover_out * 1.08 - 0.04;
	float on = step(d, p_in) * step(p_out, d);
	float stripe = step(0.5, fract(d * 7.0));
	vec3 col = mix(c_main.rgb, mix(c_main.rgb, c_dark.rgb, 0.35), stripe * 0.6);
	float e = 0.0035;
	float edge = (1.0 - smoothstep(0.0, e, abs(d - p_in))) * step(0.001, cover_in) * step(cover_in, 0.999)
		+ (1.0 - smoothstep(0.0, e, abs(d - p_out))) * step(0.001, cover_out) * step(cover_out, 0.999);
	col = mix(col, c_edge.rgb, clamp(edge, 0.0, 1.0));
	COLOR = vec4(col, max(on, clamp(edge, 0.0, 1.0)));
}
