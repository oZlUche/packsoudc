// Both switches leave the entry, B2 shading and 3 s loop unchanged.
uniform bool accelerate_center = false;
uniform bool fast_attack = false;

// Return the outer and heart responses for a diagonal group. The clock
// is elapsed time in 1.5x sweep units (1410 master pixels per second).
vec2 group_flash(float clock_px, float offset) {
	float peak = offset;
	float half_width = 168.0;
	if(accelerate_center) {
		// Shape the arrival time, not the brightness. Its slope is the
		// local time scale, so the band also passes a face more quickly.
		// Outside the heart the slope returns to one, with no second pass.
		float t = clamp((offset+280.0)/560.0,0.0,1.0);
		peak -= 180.0*smoothstep(0.0,1.0,t);
		half_width *= 1.0-(180.0/560.0)*6.0*t*(1.0-t);
	}
	float elapsed = clock_px-peak;
	vec2 widths = vec2(half_width);
	if(fast_attack) {
		// Keep the peak and total duration. Only heart faces use 30:70.
		widths.y *= elapsed < 0.0 ? 0.6 : 1.4;
	}
	return 1.0-smoothstep(vec2(0.0),widths,vec2(abs(elapsed)));
}

// All triangles in a painted facet share one slope. Both parameters are
// measured on the (0.84,0.54) axis relative to (620,573) in master pixels.
// center = area-weighted mean of projected triangle centroids.
// radius = max absolute vertex distance from center along the same axis.
// Centering here keeps the mean gain of each face unchanged before clipping.
float shade(float position, float center, float radius) {
	return 1.0+0.20*clamp((center-position)/radius,-1.0,1.0);
}

vec3 illuminate(vec3 pigment, vec2 light) {
	float body = smoothstep(0.13,0.32,pigment.r-pigment.g);
	vec3 lit = pigment+vec3(0.34,0.217,0.144)*clamp(light.x,-0.38,1.05);
	return lit+vec3(0.37,0.306,0.215)*min(light.y,1.05)*body;
}
