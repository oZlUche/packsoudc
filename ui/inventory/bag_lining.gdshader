shader_type canvas_item;

uniform float cell;
varying vec2 board_position;
uniform vec2 size_px;
uniform float margin;

void vertex() {
	board_position = VERTEX;
}

float grain(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z) - .5;
}

float nap(vec2 p) {
	vec2 a = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	float top = mix(grain(a), grain(a + vec2(1., 0.)), f.x);
	float bottom = mix(grain(a + vec2(0., 1.)), grain(a + vec2(1., 1.)), f.x);
	return mix(top, bottom, f.y);
}

void fragment() {
	vec2 p = board_position;
	vec2 edge = min(p, size_px - p);
	float depth = min(edge.x, edge.y);
	if (depth < 0.) {
		float along = edge.x < edge.y ? p.y : p.x;
		float thread = 1. - smoothstep(.35, 1., abs(depth + margin * .5));
		thread *= step(mod(along, 9.), 5.);
		COLOR.rgb *= mix(vec3(.45,.28,.18), vec3(.86,.71,.5), thread);
	} else {
		vec2 q = vec2(p.x * .8 - p.y * .6, p.x * .6 + p.y * .8);
		float texture_value = grain(floor(p)) * .047 + nap(q * vec2(.82, .32)) * .043
			+ nap(p * .12) * .024 + nap(p * .029) * .024;
		vec2 line = abs(fract(p / cell + .5) - .5) * cell;
		float seam = 1. - smoothstep(.1, 1., min(line.x, line.y));
		vec3 suede = vec3(213., 198., 174.) / 255. * .945 + texture_value;
		COLOR.rgb *= mix(suede, vec3(.31, .22, .15), seam * .32);
	}
}
