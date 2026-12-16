shader_type canvas_item;

uniform float seconds;

#include "res://tools/field_kit/ruby_sweep.gdshaderinc"

// Coordinates are in masters/ruby_sweep.png before trimming.
float edge(vec2 a, vec2 b, vec2 p) {
	vec2 d = normalize(b-a);
	return dot(vec2(-d.y,d.x),p-a);
}

float cut(vec2 p, float w, vec2 a, vec2 b, vec2 c) {
	float dist = min(edge(a,b,p),min(edge(b,c,p),edge(c,a,p)));
	return smoothstep(-w,w,dist);
}

// x preserves the painted heart and A's original response. y carries
// the grouped reflection. All triangles of one face share one timing.
vec2 heart(float travel, vec2 center, float gain, float flash) {
	float response = sweep_mode == WIDE ? gain*reflection(travel-axis(center),132.0) : 0.0;
	return vec2(0.21+response,flash);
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

	float travel = (seconds-0.90)*940.0;
	vec2 light = vec2(0.0);
	// Traverse the crown from upper left to lower right. The entries
	// within each group run along the diagonal, from top to bottom.
	float flash;

	flash = group_flash(travel,-390.0);
	light.y += 0.53*flash*(cut(p,w,rim_c,rim_p,rim_d)
		+cut(p,w,rim_c,rim_d,d));
	light.y += 0.46*flash*(cut(p,w,rim_c,d,rim_v)
		+cut(p,w,rim_v,d,rim_b));
	light.y += 0.79*flash*cut(p,w,rim_b,d,b);
	light.y += 0.50*flash*(cut(p,w,rim_b,b,rim_s)
		+cut(p,w,rim_s,b,rim_a));
	light.y += 0.70*flash*cut(p,w,rim_a,b,a);

	flash = group_flash(travel,-275.0);
	light.y += 0.73*flash*(cut(p,w,rim_d,e,d)
		+cut(p,w,rim_d,f,e));
	light += heart(travel,vec2(407,420),0.90,0.97*flash)*(cut(p,w,a,b,g)
		+cut(p,w,b,d,g)
		+cut(p,w,d,e,g)
		+cut(p,w,e,f,g));
	light.y += 0.54*flash*cut(p,w,rim_a,a,rim_o);

	flash = group_flash(travel,-160.0);
	light += heart(travel,vec2(485,514),0.64,0.91*flash)*cut(p,w,a,g,n);
	light += heart(travel,vec2(432,608),0.88,0.75*flash)*cut(p,w,a,n,m);
	light.y += 0.71*flash*cut(p,w,rim_o,a,m);
	light.y += 0.41*flash*(cut(p,w,rim_o,m,rim_n)
		+cut(p,w,rim_o,rim_n,rim_t));

	flash = group_flash(travel,-50.0);
	light.y += 0.60*flash*(cut(p,w,rim_d,rim_e,f)
		+cut(p,w,f,rim_e,n));
	light += heart(travel,vec2(578,465),0.91,0.99*flash)*cut(p,w,g,f,n);
	light += heart(travel,vec2(571,650),1.04,1.04*flash)*cut(p,w,m,n,q);
	light.y += 0.53*flash*cut(p,w,m,rim_m,rim_n);

	flash = group_flash(travel,60.0);
	light.y += 0.42*flash*(cut(p,w,rim_d,rim_q,rim_e)
		+cut(p,w,rim_q,rim_f,rim_e));
	light.y += 1.05*flash*cut(p,w,rim_e,h,n);
	light += heart(travel,vec2(731,695),0.99,1.00*flash)*(cut(p,w,n,r,q)
		+cut(p,w,q,r,tip));
	light += heart(travel,vec2(659,788),0.94,0.98*flash)*cut(p,w,t,q,tip);
	light += heart(travel,vec2(550,778),0.67,0.80*flash)*cut(p,w,m,t,tip);
	light.y += 0.57*flash*cut(p,w,m,tip,rim_m);
	light.y += 0.44*flash*cut(p,w,rim_n,rim_m,rim_l);

	flash = group_flash(travel,165.0);
	light.y += 0.70*flash*(cut(p,w,rim_e,rim_f,i)
		+cut(p,w,rim_e,i,h));
	light += heart(travel,vec2(831,447),1.00,0.92*flash)*(cut(p,w,n,h,k)
		+cut(p,w,h,i,k)
		+cut(p,w,i,j,k));
	light += heart(travel,vec2(750,536),0.76,0.81*flash)*(cut(p,w,n,k,r)
		+cut(p,w,k,j,r));
	light += heart(travel,vec2(828,712),0.79,0.86*flash)*cut(p,w,r,s,tip);
	light.y += 0.52*flash*cut(p,w,rim_m,tip,rim_l);

	flash = group_flash(travel,275.0);
	light.y += 0.53*flash*cut(p,w,i,rim_f,rim_g);
	light.y += 0.81*flash*cut(p,w,i,rim_g,j);
	light += heart(travel,vec2(917,585),0.83,0.92*flash)*cut(p,w,r,j,s);
	light.y += 0.73*flash*cut(p,w,s,rim_i,rim_j);
	light.y += 0.54*flash*(cut(p,w,rim_j,rim_i,rim_k)
		+cut(p,w,rim_j,rim_k,tip));
	light.y += 0.55*flash*cut(p,w,tip,rim_k,rim_l);

	flash = group_flash(travel,385.0);
	light.y += 0.45*flash*(cut(p,w,rim_g,rim_r,j)
		+cut(p,w,rim_r,rim_h,j));
	light.y += 0.71*flash*cut(p,w,j,rim_h,s);
	light.y += 0.44*flash*(cut(p,w,s,rim_h,rim_u)
		+cut(p,w,s,rim_u,rim_i));
	c.rgb = illuminate(c.rgb,p,light,travel);
	COLOR = c;
}
