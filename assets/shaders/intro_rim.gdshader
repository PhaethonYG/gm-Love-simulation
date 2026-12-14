shader_type canvas_item;
// 人物立绘柔和轮廓光：边缘内侧一圈主题色亮边 + 外侧淡淡的光晕。
// 外光晕需要立绘四周留有透明边距；宽度按贴图像素计算。
uniform vec4 rim_color : source_color = vec4(0.85, 1.0, 0.95, 1.0);
uniform float rim_texels = 7.0;
uniform float rim_strength = 0.0;   // 0 → 关闭，可用 Tween 淡入
uniform float glow_texels = 22.0;
uniform float glow_strength = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float mn = 1.0;
	float glow = 0.0;
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 0.3926991;
		vec2 d = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE;
		mn = min(mn, texture(TEXTURE, UV + d * rim_texels).a);
		glow += texture(TEXTURE, UV + d * glow_texels).a + texture(TEXTURE, UV + d * glow_texels * 0.5).a;
	}
	glow /= 32.0;
	// 内侧亮边：本像素不透明、但附近有透明处；偏向从右上方打来的光
	float rim = c.a * (1.0 - mn);
	c.rgb = mix(c.rgb, rim_color.rgb, clamp(rim * rim_strength * 0.85, 0.0, 1.0));
	c.rgb += rim_color.rgb * rim * rim_strength * 0.15;
	// 外侧光晕
	float halo = glow * (1.0 - c.a) * glow_strength * 0.55;
	c = vec4(mix(rim_color.rgb, c.rgb, c.a), max(c.a, halo));
	COLOR = c * COLOR;
}
