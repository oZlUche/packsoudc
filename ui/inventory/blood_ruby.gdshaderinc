uniform float seconds = -1.0;
// Both switches leave the entry, B2 shading and 3 s loop unchanged.
uniform bool accelerate_center = true;
uniform bool fast_attack = true;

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

// Coordinates are in masters/ruby_sweep.png before trimming.
float edge(vec2 a, vec2 b, vec2 p) {
	vec2 d = normalize(b-a);
	return dot(vec2(-d.y,d.x),p-a);
}

float cut(vec2 p, float w, vec2 a, vec2 b, vec2 c) {
	float dist = min(edge(a,b,p),min(edge(b,c,p),edge(c,a,p)));
	return smoothstep(-w,w,dist);
}

void fragment() {
	vec4 c = texture(TEXTURE,UV);
	vec2 size = 1.0/TEXTURE_PIXEL_SIZE;
	vec2 crop = vec2(877.0,1060.0);
	vec2 extent = round(crop*size.y*0.75/crop.y);
	vec2 p = (UV*size-floor((size-extent)*0.5))/extent*crop+vec2(180.0,107.0);
	float w = 0.53*crop.y/extent.y;
	vec2 a = vec2(271,542), b = vec2(270,440), d = vec2(360,328);
	vec2 e = vec2(482,329), f = vec2(546,384), g = vec2(535,460);
	vec2 n = vec2(649,551), h = vec2(784,391), i = vec2(899,393);
	vec2 j = vec2(973,494), k = vec2(790,471), r = vec2(825,609);
	vec2 s = vec2(949,641), m = vec2(376,700), q = vec2(692,729);
	vec2 t = vec2(578,719), tip = vec2(707,920);
	vec2 rim_a = vec2(208,558), rim_b = vec2(244,405), rim_c = vec2(343,261);
	vec2 rim_d = vec2(636,137), rim_e = vec2(770,350), rim_f = vec2(929,305);
	vec2 rim_g = vec2(1000,427), rim_h = vec2(1026,605), rim_i = vec2(945,780);
	vec2 rim_j = vec2(774,831), rim_k = vec2(766,967), rim_l = vec2(609,1132);
	vec2 rim_m = vec2(473,889), rim_n = vec2(334,836), rim_o = vec2(233,681);
	vec2 rim_p = vec2(475,169), rim_q = vec2(795,177), rim_r = vec2(1029,528);
	vec2 rim_s = vec2(207,492), rim_t = vec2(265,751), rim_u = vec2(995,705);
	vec2 rim_v = vec2(296,329);

	// Common start. The accelerated variants reach the center earlier.
	float phase = seconds < 0.0 ? mod(TIME,3.0) : seconds;
	float travel = (phase-0.90)*940.0*1.5;
	float position = dot(p-vec2(620.0,573.0),vec2(0.84,0.54));
	float rim = 0.80;
	// x holds the unchanged heart shading. y only affects reflections.
	vec2 light = vec2(0.0);
	// Traverse the crown from upper left to lower right. The entries
	// within each group run along the diagonal, from top to bottom.
	vec2 flash;

	flash = group_flash(travel,-390.0);
	light.y += rim*0.53*flash.x*shade(position,-323.45,101.45)*(cut(p,w,rim_c,rim_p,rim_d)
		+cut(p,w,rim_c,rim_d,d));
	light.y += rim*0.46*flash.x*shade(position,-386.21,35.51)*(cut(p,w,rim_c,d,rim_v)
		+cut(p,w,rim_v,d,rim_b));
	light.y += rim*0.79*flash.x*shade(position,-374.36,32.20)*cut(p,w,rim_b,d,b);
	light.y += rim*0.50*flash.x*shade(position,-378.22,28.34)*(cut(p,w,rim_b,b,rim_s)
		+cut(p,w,rim_s,b,rim_a));
	light.y += rim*0.70*flash.x*shade(position,-343.30,33.40)*cut(p,w,rim_a,b,a);

	flash = group_flash(travel,-275.0);
	light.y += rim*0.73*flash.x*shade(position,-244.36,106.34)*(cut(p,w,rim_d,e,d)
		+cut(p,w,rim_d,f,e));
	light += vec2(0.21,0.97*flash.y*shade(position,-263.58,131.16))*(cut(p,w,a,b,g)
		+cut(p,w,b,d,g)
		+cut(p,w,d,e,g)
		+cut(p,w,e,f,g));
	light.y += rim*0.54*flash.x*shade(position,-310.28,43.90)*cut(p,w,rim_a,a,rim_o);

	flash = group_flash(travel,-160.0);
	light += vec2(0.21,0.91*flash.y*shade(position,-143.28,166.62))*cut(p,w,a,g,n);
	light += vec2(0.21,0.75*flash.y*shade(position,-144.60,165.30))*cut(p,w,a,n,m);
	light.y += rim*0.71*flash.x*shade(position,-237.68,101.30)*cut(p,w,rim_o,a,m);
	light.y += rim*0.41*flash.x*shade(position,-169.19,97.57)*(cut(p,w,rim_o,m,rim_n)
		+cut(p,w,rim_o,rim_n,rim_t));

	flash = group_flash(travel,-50.0);
	light.y += rim*0.60*flash.x*shade(position,-92.56,129.44)*(cut(p,w,rim_d,rim_e,f)
		+cut(p,w,f,rim_e,n));
	light += vec2(0.21,0.99*flash.y*shade(position,-94.72,107.20))*cut(p,w,g,f,n);
	light += vec2(0.21,1.04*flash.y*shade(position,6.94,143.32))*cut(p,w,m,n,q);
	light.y += rim*0.53*flash.x*shade(position,-62.48,109.64)*cut(p,w,m,rim_m,rim_n);

	flash = group_flash(travel,60.0);
	light.y += rim*0.42*flash.x*shade(position,-40.45,181.55)*(cut(p,w,rim_d,rim_q,rim_e)
		+cut(p,w,rim_q,rim_f,rim_e));
	light.y += rim*1.05*flash.x*shade(position,19.18,20.30)*cut(p,w,rim_e,h,n);
	light += vec2(0.21,1.00*flash.y*shade(position,156.41,143.93))*(cut(p,w,n,r,q)
		+cut(p,w,q,r,tip));
	light += vec2(0.21,0.98*flash.y*shade(position,149.58,110.88))*cut(p,w,t,q,tip);
	light += vec2(0.21,0.80*flash.y*shade(position,55.88,204.58))*cut(p,w,m,t,tip);
	light.y += rim*0.57*flash.x*shade(position,57.08,203.38)*cut(p,w,m,tip,rim_m);
	light.y += rim*0.44*flash.x*shade(position,80.52,212.10)*cut(p,w,rim_n,rim_m,rim_l);

	flash = group_flash(travel,165.0);
	light.y += rim*0.70*flash.x*shade(position,79.07,73.49)*(cut(p,w,rim_e,rim_f,i)
		+cut(p,w,rim_e,i,h));
	light += vec2(0.21,0.92*flash.y*shade(position,106.95,146.91))*(cut(p,w,n,h,k)
		+cut(p,w,h,i,k)
		+cut(p,w,i,j,k));
	light += vec2(0.21,0.81*flash.y*shade(position,139.40,126.92))*(cut(p,w,n,k,r)
		+cut(p,w,k,j,r));
	light += vec2(0.21,0.86*flash.y*shade(position,255.06,63.42))*cut(p,w,r,s,tip);
	light.y += rim*0.52*flash.x*shade(position,200.08,152.92)*cut(p,w,rim_m,tip,rim_l);

	flash = group_flash(travel,275.0);
	light.y += rim*0.53*flash.x*shade(position,164.12,76.24)*cut(p,w,i,rim_f,rim_g);
	light.y += rim*0.81*flash.x*shade(position,210.46,73.30)*cut(p,w,i,rim_g,j);
	light += vec2(0.21,0.92*flash.y*shade(position,252.86,61.22))*cut(p,w,r,j,s);
	light.y += rim*0.73*flash.x*shade(position,322.18,62.60)*cut(p,w,s,rim_i,rim_j);
	light.y += rim*0.54*flash.x*shade(position,318.48,66.30)*(cut(p,w,rim_j,rim_i,rim_k)
		+cut(p,w,rim_j,rim_k,tip));
	light.y += rim*0.55*flash.x*shade(position,296.16,39.24)*cut(p,w,tip,rim_k,rim_l);

	flash = group_flash(travel,385.0);
	light.y += rim*0.45*flash.x*shade(position,290.27,68.05)*(cut(p,w,rim_g,rim_r,j)
		+cut(p,w,rim_r,rim_h,j));
	light.y += rim*0.71*flash.x*shade(position,308.42,54.56)*cut(p,w,j,rim_h,s);
	light.y += rim*0.44*flash.x*shade(position,356.99,43.91)*(cut(p,w,s,rim_h,rim_u)
		+cut(p,w,s,rim_u,rim_i));
	c.rgb = illuminate(c.rgb,light);
	COLOR = c;
}
