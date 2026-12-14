shader_type canvas_item;
// 人物登场海报背景：读取下层画面（原场景）做虚化，再叠加角色主题色斜向渐变。
// 不直接压黑：场景以低对比度透出，左下角加深一点保证姓名区可读。
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float blur = 0.0;         // 虚化半径（屏幕像素）
uniform float tint = 0.0;         // 0 = 原画面，1 = 完整海报色调（用于淡入）
uniform float tint_amount = 0.62; // 主题色覆盖强度
uniform vec4 c_dark : source_color = vec4(0.07, 0.2, 0.23, 1.0);
uniform vec4 c_main : source_color = vec4(0.16, 0.65, 0.6, 1.0);
uniform vec4 c_light : source_color = vec4(0.72, 0.95, 0.89, 1.0);

vec3 sample_blur(vec2 uv, vec2 px) {
	float lod = log2(max(blur, 1.0) * 0.5);
	vec3 acc = textureLod(screen_tex, uv, lod).rgb * 2.0;
	float w = 2.0;
	for (int r = 1; r <= 3; r++) {
		float rad = float(r) / 3.0;
		for (int i = 0; i < 10; i++) {
			float a = float(i) * 0.6283185 + float(r) * 0.37;
			vec2 o = vec2(cos(a), sin(a)) * px * rad;
			float k = 1.0 - rad * 0.5;
			acc += textureLod(screen_tex, uv + o, lod).rgb * k;
			w += k;
		}
	}
	return acc / w;
}

void fragment() {
	vec3 scene = sample_blur(SCREEN_UV, SCREEN_PIXEL_SIZE * blur);
	// 去一点饱和，避免场景颜色和主题色打架
	float l = dot(scene, vec3(0.299, 0.587, 0.114));
	vec3 soft = mix(scene, vec3(l), 0.35);
	// 左下 → 右上 斜向渐变：深色 → 主题色 → 浅色
	float g = clamp(UV.x * 0.62 + (1.0 - UV.y) * 0.38, 0.0, 1.0);
	vec3 grad = mix(c_dark.rgb, c_main.rgb, smoothstep(0.05, 0.62, g));
	grad = mix(grad, c_light.rgb, smoothstep(0.62, 1.05, g) * 0.75);
	// 柔光式混合：保留场景明暗起伏，颜色交给主题色
	vec3 lit = grad * (0.72 + soft * 0.56);
	vec3 col = mix(soft, lit, tint_amount);
	col = mix(col, grad, 0.28);
	// 姓名区（左下）加深，右上留亮
	float v = smoothstep(1.05, 0.15, distance(UV * vec2(1.25, 1.0), vec2(0.0, 1.0)));
	col = mix(col, c_dark.rgb * 0.82, v * 0.55);
	// 四周轻微暗角
	float vig = smoothstep(0.95, 0.35, distance(UV, vec2(0.5)));
	col *= mix(0.86, 1.0, vig);
	COLOR = vec4(mix(scene, col, tint), 1.0);
}
