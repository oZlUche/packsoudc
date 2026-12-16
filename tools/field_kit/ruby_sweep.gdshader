shader_type canvas_item;

uniform float seconds;

#include "res://tools/field_kit/ruby_sweep.gdshaderinc"

// The shared boundaries below refer to masters/ruby_sweep.png before trimming.
// Smooth both sides of each cut by half a sample. The UVs never move.
float edge(vec2 a, vec2 b, vec2 p) {
	vec2 d = normalize(b-a);
	return dot(vec2(-d.y,d.x),p-a);
}

// Return lighting and coverage together, using the same cuts for the inner pass.
vec2 plane(vec2 p, float w, vec2 a, vec2 b, vec2 c, vec2 center, float gain) {
	float dist = min(edge(a,b,p),min(edge(b,c,p),edge(c,a,p)));
	float cover = smoothstep(-w,w,dist);
	return vec2(cover*(0.21+facet_response(center,gain)),cover);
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
	vec2 tip = vec2(707,920), t = vec2(578,719);
	vec2 left = vec2(407,420), right = vec2(831,447);
	vec2 light =
		plane(p,w,a,b,g,left,0.90)+plane(p,w,b,d,g,left,0.90)
		+plane(p,w,d,e,g,left,0.90)+plane(p,w,e,f,g,left,0.90)
		+plane(p,w,g,f,n,vec2(578,465),0.91)
		+plane(p,w,a,g,n,vec2(485,514),0.64)
		+plane(p,w,n,h,k,right,1.0)+plane(p,w,h,i,k,right,1.0)
		+plane(p,w,i,j,k,right,1.0)
		+plane(p,w,n,k,r,vec2(750,536),0.76)
		+plane(p,w,k,j,r,vec2(750,536),0.76)
		+plane(p,w,r,j,s,vec2(917,585),0.83)
		+plane(p,w,a,n,m,vec2(432,608),0.88)
		+plane(p,w,m,n,q,vec2(571,650),1.04)
		+plane(p,w,n,r,q,vec2(731,695),0.99)
		+plane(p,w,q,r,tip,vec2(731,695),0.99)
		+plane(p,w,r,s,tip,vec2(828,712),0.79)
		+plane(p,w,m,t,tip,vec2(550,778),0.67)
		+plane(p,w,t,q,tip,vec2(659,788),0.94);
	c.rgb = illuminate(c.rgb,p,light.x,clamp(light.y,0.0,1.0));
	COLOR = c;
}
