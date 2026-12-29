shader_type canvas_item;
#include "res://ui/game/carve/steles.gdshaderinc"

void fragment() {
	vec3 shift = stele_shift()/1600.;
	vec3 share = stele_share(UV*vec2(1600.,900.));
	vec4 sum = vec4(0.);
	for (int i = 0; i < 3; i++) {
		vec4 c = texture(TEXTURE,UV+vec2(shift[i],0.));
		c.a *= stele_in(UV.x+shift[i]);
		sum += vec4(c.rgb*c.a,c.a)*share[i];
	}
	COLOR = vec4(sum.rgb/max(sum.a,.001),sum.a);
}
