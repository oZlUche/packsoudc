shader_type canvas_item;

// Work in hundredths of a cell, independent of texture resolution.
uniform vec2 cells;
uniform vec2 trim;
uniform bool orbit;
uniform bool satchel;
uniform bool long_case;
uniform bool irregular;
uniform sampler2D footprint : filter_nearest, repeat_disable;

bool occupied(vec2 cell) {
	if (any(lessThan(cell, vec2(0.))) || any(greaterThanEqual(cell, cells))) {
		return false;
	}
	return texture(footprint, (cell + 0.5) / cells).r > 0.5;
}

// Include diagonal holes so the inside corners of L-shaped bags stay square.
float boundary(vec2 point) {
	vec2 cell = floor(point);
	float distance_to_edge = 1.;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 neighbor = cell + vec2(float(x), float(y));
			if (!occupied(neighbor)) {
				vec2 gap = abs(point - neighbor - 0.5) - 0.5;
				distance_to_edge = min(distance_to_edge, max(gap.x, gap.y));
			}
		}
	}
	return distance_to_edge * 100.;
}

void fragment() {
	vec2 size = cells * 100.;
	vec2 edge = min(UV, 1. - UV) * size;
	float margin = min(edge.x, edge.y);
	if (irregular) {
		margin = boundary(UV * cells);
	}
	float pixel = max(length(dFdx(UV * size)), length(dFdy(UV * size)));
	if (margin < 5.) {
		discard;
	}
	vec2 local = irregular ? UV : (UV * size - 5.) / (size - 10.);
	vec2 uv = (trim + local * (size - 2. * trim)) / size;
	vec2 depth = min(uv, 1. - uv) * size;
	vec2 sample_uv = uv;
	if (orbit) {
		vec2 shift = 12. * (1. - smoothstep(vec2(7.), vec2(47.), depth)) * min(depth / 7., vec2(1.));
		sample_uv += sign(.5 - uv) * shift / size;
	} else if (satchel || long_case) {
		// Extend straight edges into the corners, keeping the lower flap curved.
		float side = satchel ? 7. : 11.5;
		float top = satchel ? 6. : 3.;
		float dx = depth.x - side;
		float dy = depth.y - top;
		if (depth.x < (satchel ? 39. : 24.) && dy < (satchel ? 20. : 8.)) {
			if (dx < dy && dx < 8.) {
				sample_uv.y = .55;
			} else {
				sample_uv.x += sign(.5 - uv.x) * (satchel ? 32. : 25.) / size.x;
			}
		}
	}
	vec4 art = texture(TEXTURE, sample_uv);
	float value = dot(art.rgb, vec3(.299, .587, .114));
	vec3 color = mix(art.rgb, vec3(.42,.30,.23), .63 * (1. - smoothstep(.07,.24,value)));
	color = mix(color, vec3(.39,.28,.19), .46 * smoothstep(.35,.8,value));
	float inset = margin - 5.;
	if (orbit) {
		vec3 brass = mix(vec3(.54,.39,.24), vec3(.77,.61,.39), smoothstep(.10,.51,value));
		color = mix(brass, color, smoothstep(5.6,6.8,inset));
		vec2 v = abs(local * size - vec2(size.x * .5, 8.));
		float star = max(v.x,v.y) * .65 + min(v.x,v.y) * 1.8;
		color = mix(color, vec3(.97,.83,.54), 1. - smoothstep(4.3,5.3,star));
	} else {
		vec3 leather = satchel ? vec3(.62,.51,.405) : vec3(.60,.37,.24);
		float band = 1. - smoothstep(3., 5., inset);
		color = mix(color, leather, band * (1. - smoothstep(.2,.39,value)));
		color = mix(leather, color, art.a);
	}
	float line = 1. - smoothstep(.5, 1.5, inset / pixel);
	COLOR = vec4(mix(color, vec3(73.,43.,27.) / 255., line), 1.);
}
