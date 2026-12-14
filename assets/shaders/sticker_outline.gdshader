shader_type canvas_item;
// 地标悬停白边（设计稿「城市地图 · 白日地标悬停组件」状态=悬停）。
// width_texels = 0 时不描边；按贴图像素计算，与显示缩放无关。
uniform float width_texels = 0.0;
uniform float gray = 0.0;   // 1 = 未解锁，转为灰度
uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(c.rgb, vec3(l * 0.8 + 0.06), gray);
	if (width_texels > 0.0) {
		float a = 0.0;
		for (int i = 0; i < 24; i++) {
			float ang = float(i) * 6.2831853 / 24.0;
			vec2 d = vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE * width_texels;
			a = max(a, texture(TEXTURE, UV + d).a);
			a = max(a, texture(TEXTURE, UV + d * 0.5).a);
		}
		a = smoothstep(0.1, 0.6, a);
		vec4 o = vec4(outline_color.rgb, outline_color.a * a);
		c = vec4(mix(o.rgb, c.rgb, c.a), max(c.a, o.a));
	}
	COLOR = c * COLOR;
}
