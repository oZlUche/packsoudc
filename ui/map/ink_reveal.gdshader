// 180：墨晕开的一片 —— 以 center 为圆心、半径 radius（像素，节点本地坐标）以内显出来，边缘按噪声起伏、羽化 softness。
// 开局第三页的地图预览（MapPreview）整块挂它：底图与圈只在晕开的那片里看得见，外面露出纸。
// invert = 反过来：圆里透明、圆外显出来 —— 入局转场盖在地图屏上的那张纸（MapScreen），圆越化越大、纸退出屏外。
// 作者 12-05：预览框跟着这张图的路线框架走 —— rect_half 不是零时化开的是一块圆角矩形（半宽高 = rect_half × radius ÷ rect_ref），
// 格阵（沙漏）这类方框架的图用它；同心环照旧圆
shader_type canvas_item;

uniform vec2 center = vec2(0.0);
uniform float radius = 0.0;
uniform float softness = 24.0;
uniform sampler2D noise : repeat_enable, filter_linear;
// 噪声把边缘推进 / 拉回多少（× radius）
uniform float noise_amp = 0.12;
// 噪声纹理的平铺尺度（像素一格）与随时间的漂移
uniform float noise_scale = 256.0;
uniform float drift_speed = 0.02;
uniform bool invert = false;
uniform vec2 rect_half = vec2(0.0);
uniform float rect_ref = 1.0;
uniform float rect_corner = 18.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * COLOR;
	float inside = 0.0;
	if (radius > 0.0) {
		float n = texture(noise, local_pos / noise_scale + vec2(TIME * drift_speed)).r;
		float edge = radius * (1.0 + (n - 0.5) * noise_amp * 2.0);
		if (rect_half.x > 0.0 && rect_half.y > 0.0) {
			vec2 half_now = rect_half * radius / max(rect_ref, 0.001);
			float cr = min(rect_corner, min(half_now.x, half_now.y));
			vec2 q = abs(local_pos - center) - half_now + vec2(cr);
			float sd = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - cr;
			sd -= (n - 0.5) * noise_amp * min(half_now.x, half_now.y);
			inside = 1.0 - smoothstep(-softness, softness, sd);
		} else {
			float d = length(local_pos - center);
			inside = 1.0 - smoothstep(edge - softness, edge + softness, d);
		}
	}
	COLOR.a *= invert ? 1.0 - inside : inside;
}
