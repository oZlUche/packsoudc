// All four studies use the same pigment, facet geometry and one diagonal glint.
uniform int sweep_mode = 1;

// The slash travels from upper left to lower right, crossing the heart at 0.9 s.
// All timing is relative to that crossing, in the coordinates of the ruby master.
float crossing(vec2 offset) {
	return dot(offset,vec2(0.84,0.54))/940.0;
}

float envelope(float t, float rise, float decay) {
	return smoothstep(-rise,0.0,t)*(1.0-smoothstep(0.0,decay,t));
}

float facet_response(vec2 center, float gain) {
	float t = seconds-0.9;
	float projected = crossing(center);
	if(sweep_mode == 1) {
		// A: each plane reflects as soon as the stripe reaches its centroid.
		return gain*envelope(t-projected,0.068,0.19);
	}
	float radius = clamp(length(center)/225.0,0.0,1.0);
	if(sweep_mode == 2) {
		// B: the outer planes catch first and dim first, leaving a bright core.
		float peak = 0.162-0.130*radius;
		return (0.42+0.65*gain)*envelope(t-peak,0.13,0.29-0.135*radius);
	}
	// C: one sweep, two responses. The weaker reflection runs back toward the top.
	float first = envelope(t+0.042-0.19*projected,0.086,0.142);
	float echo = envelope(t-0.218+0.20*projected,0.078,0.185);
	if(sweep_mode == 3) {
		return (0.36+0.69*gain)*first+(1.15-0.45*gain)*echo;
	}
	// D: darken the outer faces as the two chambers draw together, then
	// return the light to the outer faces. Only the reflected area changes.
	float late = 0.048*clamp(center.y/180.0,-1.0,1.0);
	float squeeze = envelope(t+0.04-late,0.125,0.145);
	float release = envelope(t-0.165-late,0.105,0.235);
	float rim = smoothstep(0.44,0.94,radius);
	return gain*((1.22-1.55*rim)*squeeze+(0.34+0.49*rim)*release);
}

vec3 illuminate(vec3 pigment, vec2 point, float light) {
	// Keep the painted contour and the contact shadow free of reflections.
	float body = smoothstep(0.13,0.32,pigment.r-pigment.g);
	float distance_to_ray = abs(crossing(point-vec2(597.0,557.0))-(seconds-0.9));
	float core = 1.0-smoothstep(0.0,0.057,distance_to_ray);
	float halo = 1.0-smoothstep(0.0,0.141,distance_to_ray);
	// A rose-red glint leaves the broad table translucent and the rim intact.
	float polish = 0.51+0.49*smoothstep(0.39,0.89,pigment.r);
	vec3 lit = pigment+vec3(0.34,0.217,0.144)*clamp(light,-0.38,1.05);
	lit += vec3(0.16,0.088,0.071)*halo*body*polish;
	return mix(lit,vec3(1.0,0.745,0.635),core*0.49*body*polish);
}
