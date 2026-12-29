shader_type canvas_item;

// 每个屏幕像素分四处取样，保留细笔画和阴刻的亮边。按覆盖率混合透明边缘。
vec4 ink(sampler2D glyph, vec2 uv) {
	vec4 c = texture(glyph, uv, -1.3);
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	vec2 x = dFdx(UV) * .24;
	vec2 y = dFdy(UV) * .24;
	vec4 col = .25 * (ink(TEXTURE, UV-x-y) + ink(TEXTURE, UV+x-y)
		+ ink(TEXTURE, UV-x+y) + ink(TEXTURE, UV+x+y));
	col.rgb /= max(col.a, .0001);
	col.rgb += .20 * max(vec3(0.), vec3(.86,.835,.80) - col.rgb);
	COLOR = col;
}
