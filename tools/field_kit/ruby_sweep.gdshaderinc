// A is the previous continuous pass. Both alternatives light entire faces.
uniform int sweep_mode = 1;
const int WIDE = 1;
const int TIGHT = 6;

float axis(vec2 point) {
	return dot(point-vec2(620.0,573.0),vec2(0.84,0.54));
}

float reflection(float distance_px, float half_width) {
	return 1.0-smoothstep(0.0,half_width,abs(distance_px));
}

// One clock per diagonal group, independent of a fragment's position.
// Only the time spent handing off light to neighboring groups changes.
float group_flash(float distance_px, float offset) {
	return reflection(distance_px-offset,sweep_mode == TIGHT ? 112.0 : 168.0);
}

vec3 illuminate(vec3 pigment, vec2 point, vec2 light, float travel) {
	float body = smoothstep(0.13,0.32,pigment.r-pigment.g);
	vec3 lit = pigment+vec3(0.34,0.217,0.144)*clamp(light.x,-0.38,1.05);
	if(sweep_mode != WIDE) {
		// Red glass preserves its painted shading even on a lit facet.
		return lit+vec3(0.37,0.306,0.215)*min(light.y,1.05)*body;
	}
	float dist = travel-axis(point);
	float core = reflection(dist,86.0);
	float halo = reflection(dist,172.0);
	float polish = 0.51+0.49*smoothstep(0.39,0.89,pigment.r);
	lit += vec3(0.16,0.088,0.071)*halo*body*polish;
	return mix(lit,vec3(1.0,0.745,0.635),core*0.49*body*polish);
}
