// 侵蚀雾（作者 11-30「让侵蚀像雾气一样逐渐覆盖缩圈」）：每个点一个份量（0 = 没侵蚀，1 = 侵蚀了），
// 屏幕上每一像素按「离哪几个点最近」软插值出浓度 —— 雾的边就落在侵蚀点和没侵蚀点的中线上，
// 噪声把采样位置推来推去（边缘起伏、慢慢飘），浓度里再叠一层飘的噪声（雾有厚有薄）。
// pts[i] = (屏幕 x, 屏幕 y, 侵蚀份量, 预警份量)
shader_type canvas_item;

const int MAX_PTS = 160;
uniform int count = 0;
uniform vec4 pts[MAX_PTS];
// 软插值的尺度（像素）：大 = 边缘宽而虚
uniform float sigma = 60.0;
// 雾只画在纸上（屏幕坐标 x, y, w, h），出了纸羽化掉
uniform vec4 clip = vec4(0.0, 0.0, 99999.0, 99999.0);
uniform sampler2D noise : repeat_enable, filter_linear;
uniform vec4 fog_color : source_color = vec4(0.85, 0.85, 0.82, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float max_alpha = 0.7;
uniform float rim = 0.0;
uniform float noise_scale = 260.0;
uniform float warp = 36.0;
uniform float drift = 0.012;
uniform float grain = 0.5;
uniform float warn_alpha = 0.35;

varying vec2 lp;

void vertex() {
	lp = VERTEX;
}

float n2(vec2 p) {
	return texture(noise, p).r;
}

void fragment() {
	float t = TIME;
	vec2 p = lp;
	vec2 q = vec2(n2(p / (noise_scale * 1.6) + vec2(t * drift, 0.0)), n2(p / (noise_scale * 1.6) + vec2(0.37, 0.61 - t * drift * 0.8))) - 0.5;
	vec2 pw = p + q * warp * 2.0;
	float dmin = 1e20;
	for (int i = 0; i < count; i++) {
		vec2 d = pw - pts[i].xy;
		dmin = min(dmin, dot(d, d));
	}
	float s2 = sigma * sigma;
	float sw = 0.0;
	float se = 0.0;
	float sn = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 d = pw - pts[i].xy;
		float w = exp(-(dot(d, d) - dmin) / s2);
		sw += w;
		se += w * pts[i].z;
		sn += w * pts[i].w;
	}
	float e = sw > 0.0 ? se / sw : 0.0;
	float wn = sw > 0.0 ? sn / sw : 0.0;
	// 雾自己的厚薄：三层不同尺度、往不同方向飘的噪声，拉开对比 —— 一团一团的，不是一层平涂
	float body = n2(p / (noise_scale * 2.4) + vec2(-t * drift * 1.3, t * drift * 0.5)) * 0.55
		+ n2(p / (noise_scale * 1.1) + vec2(t * drift * 2.1, -t * drift)) * 0.3
		+ n2(p / (noise_scale * 0.5) + vec2(t * drift * 3.0, t * drift * 1.7)) * 0.15;
	body = smoothstep(0.28, 0.72, body);
	float dens = e + (body - 0.5) * grain * 0.5;
	float a = smoothstep(0.36, 0.64, dens) * mix(1.0 - grain, 1.0, body) * max_alpha;
	// 预警那一档：薄薄的雾丝探进来，一呼一吸
	float breath = 0.55 + 0.45 * sin(t * 2.2);
	a = max(a, smoothstep(0.3, 0.8, wn * (0.4 + body)) * warn_alpha * breath);
	vec3 c = fog_color.rgb * mix(0.86, 1.12, body);
	// 雾的边（rim）：浓度刚过一半那一窄带描一道
	float r = rim * (1.0 - smoothstep(0.0, 0.09, abs(dens - 0.5)));
	c = mix(c, rim_color.rgb, clamp(r, 0.0, 1.0));
	a = max(a, r * rim_color.a);
	// 出了纸羽化
	vec2 lo = p - clip.xy;
	vec2 hi = clip.xy + clip.zw - p;
	float inside = smoothstep(0.0, 18.0, min(min(lo.x, lo.y), min(hi.x, hi.y)));
	COLOR = vec4(c, a * inside);
}
