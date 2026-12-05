shader_type canvas_item;
uniform sampler2D marks : filter_linear, repeat_disable;
uniform vec4 paper : source_color;
uniform vec2 tile;
uniform vec2 panel_size;
// Distance (px) from the panel bottom to the watermark's base: keeps it off the buttons.
uniform float motif_lift = 0.;
uniform sampler2D interiors : filter_linear, repeat_disable;
uniform vec2 mask_origin;
uniform vec4 side_sampling;
uniform float repeat_length;
// Horizontal repeats: source start, source end, period, drawn count (texels).
uniform vec4 top_fold;
uniform vec4 foot_fold;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

float fold(float p, vec4 s) {
	if (s.w > 0. && p > s.x && p < s.y) {
		return s.x + mod((p - s.x) / (s.y - s.x) * s.w * s.z, s.z);
	}
	return p;
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	// Rails repeat whole periods sideways; each side folds its own art.
	vec4 rails = pixel.y < side_sampling.x ? top_fold : (pixel.y >= side_sampling.y ? foot_fold : vec4(0.));
	if (rails.w > 0.) {
		float width = 1. / TEXTURE_PIXEL_SIZE.x;
		pixel.x = fold(pixel.x, rails);
		pixel.x = width - fold(width - pixel.x, rails);
	}
	float first = side_sampling.x;
	float last = side_sampling.y;
	float added = side_sampling.w;
	if (pixel.y > first && pixel.y < last) {
		// Header and foot keep their original UVs. Insert whole repeats in a tall
		// rail; omit whole periods from the middle when the window is short.
		float position = first + (pixel.y - first) * (last - first + added) / (last - first);
		float join = added < 0. ? (first + last + added) * .5 : side_sampling.z;
		if (position > join) {
			position = position < join + added
				? join + mod(position - join, repeat_length) : position - added;
		}
		pixel.y = position;
	}
	vec4 art = texture(TEXTURE, pixel * TEXTURE_PIXEL_SIZE);
	float body = texture(interiors, (mask_origin + pixel) / vec2(textureSize(interiors, 0))).r;
	vec2 extent = vec2(160., 120.) * min(1., panel_size.y / 250.);
	vec2 local = (point - panel_size + vec2(12., 13. + motif_lift)) / extent + 1.;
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
