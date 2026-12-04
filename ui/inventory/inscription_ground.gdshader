shader_type canvas_item;
uniform sampler2D marks : filter_linear, repeat_disable;
uniform vec4 paper : source_color;
uniform vec2 tile;
uniform vec2 panel_size;
uniform float title_end;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	// The frame paintings use a common opaque ink for the interior.
	vec3 ink = vec3(23., 26., 32.) / 255.;
	float body = (1. - smoothstep(.003, .035, distance(art.rgb, ink))) * step(title_end, UV.y);
	vec2 extent = vec2(160., 120.) * min(1., panel_size.y / 250.);
	vec2 local = (point - panel_size + vec2(12., 13.)) / extent + 1.;
	vec2 edge = smoothstep(vec2(0.), vec2(.15), local) * (1. - smoothstep(vec2(.95), vec2(1.), local));
	float motif = texture(marks, (tile + clamp(local, vec2(.004), vec2(.996))) / 4.).r * edge.x * edge.y;
	vec3 ground = mix(paper.rgb, vec3(.73,.65,.52), motif * .28);
	// Group the painted values into broad, warm pigment bands.
	float light = dot(art.rgb, vec3(.299, .587, .114));
	float band = floor(light * 12. + .5) / 12.;
	vec3 pigment = art.rgb * vec3(1.035, .997, .935) + (band - light) * .75;
	float painted = smoothstep(.16, .40, light);
	COLOR = vec4(mix(mix(art.rgb, pigment, painted), ground, body), art.a);
}
