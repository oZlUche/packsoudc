// 433 方案：插图「印」在书页上 —— 正片叠底到纸上（纸纹从图里透出来），四边不规则地淡进纸里。
// 插图自己的纸底色先换成白（叠底后就是书页本身的纸色），所以画师照常画在纸色底上就行。
shader_type canvas_item;
render_mode blend_mul;

uniform vec3 paper = vec3(0.909, 0.859, 0.745);
uniform float fade = 0.04;

void fragment() {
	vec3 ink = clamp(texture(TEXTURE, UV).rgb / paper, 0.0, 1.0);
	vec2 e = min(UV, 1.0 - UV);
	float wob = 0.0025 * sin(UV.y * 23.0) + 0.002 * sin(UV.x * 19.0 + 1.3) + 0.0015 * sin((UV.x + UV.y) * 53.0);
	float m = smoothstep(0.0, fade, min(e.x, e.y) + wob);
	COLOR = vec4(mix(vec3(1.0), ink, m), 1.0);
}
