// RAIN-SNOW-01：雨丝、雪片的位置都在这里算。网格只建一次（SkyFall），每帧只改 now。
// 顶点 = 这一滴的 x、y（0 到 1），UV = 它的哪个角，颜色 r = 远近、g = 摆动的相位。
shader_type canvas_item;

uniform bool raining = false;
uniform float now = 0.0;
uniform vec2 span = vec2(1400.0, 840.0);
uniform float margin = 60.0;
uniform float speed = 70.0;
uniform vec4 ink : source_color = vec4(1.0);
uniform vec4 edge : source_color = vec4(0.0);

const float SLANT = 0.18;
const float LENGTH = 34.0;
const float HALF_WIDTH = 0.8;
const float RADIUS = 5.4;
// 四角往外多留一点，边缘才能柔着收
const float SOFT = 1.0;

varying vec2 at;
varying float radius;

void vertex() {
	float near = 0.5 + 0.5 * COLOR.r;
	float fall = now * speed * near;
	float y = mod(VERTEX.y * span.y + fall, span.y);
	if (raining) {
		vec2 dir = vec2(-SLANT, 1.0);
		float x = mod(VERTEX.x * span.x - fall * SLANT, span.x);
		at = vec2(UV.x * (HALF_WIDTH + SOFT), 0.0);
		vec2 side = normalize(vec2(dir.y, -dir.x));
		VERTEX = vec2(x, y) - margin + dir * LENGTH * near * (UV.y * 0.5 + 0.5) + side * at.x;
	} else {
		float x = mod(VERTEX.x * span.x + sin(now * 0.9 + COLOR.g * TAU) * 16.0 - fall * 0.25, span.x);
		radius = RADIUS * near;
		at = UV * (radius + 1.0 + SOFT);
		VERTEX = vec2(x, y) - margin + at;
	}
}

void fragment() {
	if (raining) {
		COLOR = vec4(ink.rgb, ink.a * (1.0 - smoothstep(HALF_WIDTH - 0.5, HALF_WIDTH + SOFT, abs(at.x))));
	} else {
		float d = length(at);
		float white = ink.a * (1.0 - smoothstep(radius - 0.5, radius + 0.5, d));
		float dark = edge.a * (1.0 - smoothstep(radius + 0.5, radius + 1.5, d)) * (1.0 - white);
		float all = white + dark;
		COLOR = vec4((ink.rgb * white + edge.rgb * dark) / max(all, 0.001), all);
	}
}
