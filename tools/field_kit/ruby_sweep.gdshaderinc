// Modes A, C and D retain their original study IDs.
uniform int sweep_mode = 1;
const int WIDE = 1;
const int ECHO = 3;

// Signed distance in master pixels. The surface and every facet share this
// same moving reference. Positive distance means the stripe has passed.
vec2 sweep_distance(vec2 point) {
	float x = dot(point-vec2(620.0,573.0),vec2(0.84,0.54));
	if(sweep_mode == WIDE) {
		return vec2((seconds-0.90)*940.0-x,2000.0);
	}
	// The second pass follows the original response: reverse in C, forward in D.
	float back = sweep_mode == ECHO ? -x : x;
	return vec2((seconds-0.70)*3300.0-x,(seconds-1.10)*3300.0-back);
}

vec2 reflection(vec2 distance_px, float width) {
	return 1.0-smoothstep(vec2(0.0),vec2(width),abs(distance_px));
}

float facet_response(vec2 center, float gain) {
	// Peak exactly when the bright axis crosses this painted plane.
	vec2 dist = sweep_distance(center);
	if(sweep_mode == WIDE) {
		return gain*reflection(dist,132.0).x;
	}
	vec2 flash = reflection(dist,216.0);
	if(sweep_mode == ECHO) {
		return dot(flash,vec2(0.36+0.69*gain,1.15-0.45*gain));
	}
	// D concentrates the first pass in the center and the next at the rim.
	float rim = smoothstep(99.0,211.5,length(center-vec2(620.0,573.0)));
	return gain*dot(flash,vec2(1.22-1.55*rim,0.34+0.49*rim));
}

vec3 illuminate(vec3 pigment, vec2 point, float light) {
	float body = smoothstep(0.13,0.32,pigment.r-pigment.g);
	vec2 dist = sweep_distance(point);
	vec2 power = vec2(1.0,sweep_mode == ECHO ? 0.67 : 0.87);
	float core = dot(power,reflection(dist,sweep_mode == WIDE ? 86.0 : 68.0));
	float halo = dot(power,reflection(dist,sweep_mode == WIDE ? 172.0 : 145.0));
	// A rose-red glint leaves the broad table translucent and the rim intact.
	float polish = 0.51+0.49*smoothstep(0.39,0.89,pigment.r);
	vec3 lit = pigment+vec3(0.34,0.217,0.144)*clamp(light,-0.38,1.05);
	lit += vec3(0.16,0.088,0.071)*halo*body*polish;
	return mix(lit,vec3(1.0,0.745,0.635),core*0.49*body*polish);
}