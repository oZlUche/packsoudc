// Reference and variants share B2's timing curve and 168 px half-width.
uniform float sweep_speed = 1.0;
uniform bool refined = false;

float group_flash(float distance_px, float offset) {
	return 1.0-smoothstep(0.0,168.0,abs(distance_px-offset));
}

// All triangles in a painted facet share one slope. Both parameters are
// measured on the (0.84,0.54) axis relative to (620,573) in master pixels.
// center = area-weighted mean of projected triangle centroids.
// radius = max absolute vertex distance from center along the same axis.
// Centering here keeps the mean gain of each face unchanged before clipping.
float shade(float position, float center, float radius) {
	return refined ? 1.0+0.20*clamp((center-position)/radius,-1.0,1.0) : 1.0;
}

vec3 illuminate(vec3 pigment, vec2 light) {
	float body = smoothstep(0.13,0.32,pigment.r-pigment.g);
	vec3 lit = pigment+vec3(0.34,0.217,0.144)*clamp(light.x,-0.38,1.05);
	return lit+vec3(0.37,0.306,0.215)*min(light.y,1.05)*body;
}
