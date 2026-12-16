// Study IDs: A = 1, D1 = 4, D2 = 5.
uniform int sweep_mode = 1;
const int WIDE = 1;
const int INNER = 5;

// Signed distance in master pixels. The surface and every facet share this
// same moving reference. Positive distance means the stripe has passed.
vec2 sweep_distance(vec2 point) {
	float x = dot(point-vec2(620.0,573.0),vec2(0.84,0.54));
	if(sweep_mode == WIDE) {
		return vec2((seconds-0.90)*940.0-x,2000.0);
	}
	return (seconds-vec2(0.70,1.10))*3300.0-x;
}

vec2 reflection(vec2 distance_px, vec2 width) {
	return 1.0-smoothstep(vec2(0.0),width,abs(distance_px));
}

float facet_response(vec2 center, float gain) {
	// Peak exactly when the bright axis crosses this painted plane.
	vec2 dist = sweep_distance(center);
	if(sweep_mode == WIDE) {
		return gain*reflection(dist,vec2(132.0)).x;
	}
	vec2 flash = reflection(dist,vec2(216.0));
	// D concentrates the first pass in the center and the next at the rim.
	float rim = smoothstep(99.0,211.5,length(center-vec2(620.0,573.0)));
	return gain*dot(flash,vec2(1.22-1.55*rim,0.34+0.49*rim));
}

vec3 illuminate(vec3 pigment, vec2 point, float light, float heart) {
	float body = smoothstep(0.13,0.32,pigment.r-pigment.g);
	vec2 dist = sweep_distance(point);
	// Both D variants share the same pulse. Only D2 clips the second
	// reflection (including the halo) to the existing heart facets.
	float mask = sweep_mode == INNER ? heart : 1.0;
	vec2 power = vec2(1.0,0.70*mask);
	vec2 widths = vec2(1.0,0.70);
	float core = dot(power,reflection(dist,86.0*widths));
	float halo = dot(power,reflection(dist,172.0*widths));
	// A rose-red glint leaves the broad table translucent and the rim intact.
	float polish = 0.51+0.49*smoothstep(0.39,0.89,pigment.r);
	vec3 lit = pigment+vec3(0.34,0.217,0.144)*clamp(light,-0.38,1.05);
	lit += vec3(0.16,0.088,0.071)*halo*body*polish;
	return mix(lit,vec3(1.0,0.745,0.635),core*0.49*body*polish);
}