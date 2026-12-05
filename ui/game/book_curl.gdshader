// 433（作者 12-05「图片和文字做成书页一样的略微弯曲」）：事件书左页插图、右页文字跟着书页的弧度弯。
// 挂在 CanvasGroup 上：屏幕纹理里只有这一组（插图 + 文字列）画出来的东西，书页底图不在里面、不跟着动。
// 弧度量自书页图（assets/ui/event/event_book.png）：页高在离书脊 d 处缩成 1 - 0.13·e^(-d/86)，
// 外缘再缩 0.025·e^(-o/71)（o = 离外缘），以页中线为轴上下往里收 —— 上面几行往书脊方向下弯，下面几行上弯。
// 只往里收（从离中线更远处取色），从不放大，内容不被拉伸到框外。
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D group_tex : hint_screen_texture, repeat_disable, filter_linear;
// 都是面板坐标（书页图左上 = 面板 (-40, -34)）
uniform float spine_x = 680.0;
uniform float center_y = 383.0;
uniform float outer_left = -14.0;
uniform float outer_right = 1333.0;
uniform float gutter_depth = 0.13;
uniform float gutter_reach = 86.0;
uniform float edge_depth = 0.025;
uniform float edge_reach = 71.0;
// 靠书脊那一截压暗（纸页本身的阴影在底图里，这里只给插图和字补上）
uniform float shade_depth = 0.22;
uniform float shade_reach = 48.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

float page_scale(float x) {
	float d = abs(x - spine_x);
	float o = x < spine_x ? x - outer_left : outer_right - x;
	return 1.0 - gutter_depth * exp(-d / gutter_reach) - edge_depth * exp(-max(o, 0.0) / edge_reach);
}

void fragment() {
	float s = page_scale(local.x);
	float src_y = center_y + (local.y - center_y) / s;
	// 面板坐标的位移换成屏幕 UV：组是轴对齐的，按屏幕导数折算
	float per_y = dFdy(SCREEN_UV.y) / dFdy(local.y);
	vec2 uv = vec2(SCREEN_UV.x, SCREEN_UV.y + (src_y - local.y) * per_y);
	vec4 c = textureLod(group_tex, uv, 0.0);
	if (uv.y < 0.0 || uv.y > 1.0) {
		c = vec4(0.0);
	}
	if (c.a > 0.0001) {
		c.rgb /= c.a;     // 组纹理是预乘的
	}
	float d = abs(local.x - spine_x);
	c.rgb *= 1.0 - shade_depth * exp(-d / shade_reach);
	COLOR = c;
}
