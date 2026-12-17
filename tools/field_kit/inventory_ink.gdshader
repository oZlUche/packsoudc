shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Work in sRGB in the Compatibility renderer. Radii are in grid units.
uniform float cell_px = 60.0;
const vec3 INK = vec3(0.205, 0.111, 0.073);
const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	COLOR = src;
	if (src.a > 0.28) {
		vec2 step_uv = TEXTURE_PIXEL_SIZE * (cell_px / 60.0);
		float y = dot(src.rgb, LUMA);
		vec3 sum = src.rgb * 1.5;
		float total = 1.5;
		float edge = 0.0;
		float line = 0.0;
		float light = 0.0;
		// Respect silhouettes, engraved lines and adjacent materials while
		// grouping short strokes into larger planes.
		for (int i = 0; i < 8; i++) {
			float angle = float(i) * 0.78539816;
			vec2 dir = vec2(cos(angle), sin(angle));
			vec2 offset = dir * step_uv;
			vec4 near_px = texture(TEXTURE, UV + offset * 1.68);
			vec4 far_px = texture(TEXTURE, UV + offset * 3.25);
			float outside = 1.0 - smoothstep(0.24, 0.87, near_px.a);
			edge = max(edge, outside);
			float delta = dot(near_px.rgb, LUMA) - y;
			line += delta * near_px.a;
			light -= (dir.x + dir.y) * (1.0 - far_px.a);
			float w = near_px.a * (1.0 - smoothstep(0.13, 0.36, length(near_px.rgb-src.rgb)*0.58));
			float v = far_px.a * w * (1.0 - smoothstep(0.1,0.27,length(far_px.rgb-src.rgb)*0.58));
			sum += near_px.rgb*w + far_px.rgb*v;
			total += w + v;
		}
		vec3 paint = sum / total;
		// Broad value groups suppress grain without blurring silhouettes.
		// Prefer a low-variance neighbourhood over individual bright flecks.
		vec3 planes = vec3(0.0);
		float weights = 0.0;
		for (int q=0; q<4; q++) {
			vec2 sign_dir = vec2(q%2==0 ? 1.0:-1.0, q<2 ? 1.0:-1.0);
			vec3 avg = vec3(0.0);
			float second = 0.0;
			for (int j=0; j<9; j++) {
				vec2 d = vec2(float(j%3),float(j/3))*1.55;
				vec4 tap = texture(TEXTURE,UV+sign_dir*d*step_uv);
				vec3 sample_color = mix(src.rgb,tap.rgb,smoothstep(0.3,0.9,tap.a));
				avg += sample_color;
				second += dot(sample_color,sample_color);
			}
			avg /= 9.0;
			float variance = max(0.0,second/9.0-dot(avg,avg));
			float weight = 1.0/(0.006+variance);
			planes += avg*weight;
			weights += weight;
		}
		vec3 grouped = planes / weights;
		paint = mix(paint,grouped,0.62*(1.0-smoothstep(0.15,0.40,length(grouped-src.rgb))));
		float value = dot(paint, LUMA);
		// Rounded transitions between shade families; leave a trace of brushwork.
		float t = value * 7.0;
		float level = (floor(t) + smoothstep(0.26,0.74,fract(t))) / 7.0;
		float tone = mix(value,level,0.48);
		tone += 0.027 * smoothstep(0.13,0.37,value) - 0.074 * smoothstep(0.6,1.0,value);
		vec3 fill = (paint-vec3(value))*1.04 + vec3(tone);
		fill += 0.045 * (src.rgb-paint);
		fill += clamp(light * 0.022,-0.05,0.055);
		// Secondary strokes follow dark valleys. Primary line is always inside
		// the original alpha, including any holes in irregular equipment.
		float inner = smoothstep(0.06,0.24,line/8.0) * (1.0-smoothstep(0.20,0.52,y));
		fill = mix(fill,INK,inner*0.68);
		fill = mix(fill,INK,0.74*(1.0-smoothstep(0.055,0.19,y)));
		fill = mix(fill,INK,edge * 0.94);
		COLOR = vec4(clamp(fill,vec3(0.0),vec3(1.0)),src.a);
	}
}
