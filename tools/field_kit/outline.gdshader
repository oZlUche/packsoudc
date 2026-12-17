shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Offline, on the finished art. Never change coverage or contact shadows.
uniform float cell_px = 60.0;
const vec3 INK = vec3(0.19, 0.095, 0.055);
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	COLOR = src;
	if (src.a > 0.25) {
		vec2 pixel = TEXTURE_PIXEL_SIZE * (cell_px / 60.0);
		float edge = 0.0;
		float thin = 0.0;
		float seam = 0.0;
		float y = dot(src.rgb, LUMA);
		for (int i = 0; i < 8; i++) {
			float angle = float(i) * 0.39269908;
			vec2 d = vec2(cos(angle), sin(angle)) * pixel;
			vec2 coverage = smoothstep(vec2(0.20), vec2(0.92), vec2(
				texture(TEXTURE, UV + 2.26*d).a,
				texture(TEXTURE, UV - 2.26*d).a));
			edge = max(edge, 1.0-min(coverage.x,coverage.y));
			// A narrow shaft or bowstring must keep its light core.
			vec2 outer = vec2(texture(TEXTURE, UV + 3.1*d).a,
				texture(TEXTURE, UV - 3.1*d).a);
			thin = max(thin, 1.0-smoothstep(0.18,0.98,max(outer.x,outer.y)));
			vec4 a = texture(TEXTURE, UV + d);
			vec4 b = texture(TEXTURE, UV - d);
			float low = min(dot(a.rgb,LUMA),dot(b.rgb,LUMA));
			seam = max(seam, min(a.a,b.a) * (1.0-smoothstep(0.16,0.31,low))
					* smoothstep(0.055,0.26,y-low));
		}
		float width = max(edge * 0.94, seam * 0.34) * (1.0-0.86*thin);
		COLOR.rgb = mix(src.rgb, min(src.rgb, INK), width);
	}
}
