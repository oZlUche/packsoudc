shader_type canvas_item;
#include "res://ui/game/carve/rock.gdshaderinc"
#include "res://ui/game/carve/steles.gdshaderinc"

vec4 stone_at(sampler2D art, vec2 at) {
	vec2 uv = at;
	uv.y -= .051 * min(clamp((uv.y-.17)/.39,0.,1.), clamp((.9-uv.y)/.24,0.,1.));
	vec4 stone = texture(art,uv);
	vec2 p = (at-.5)*vec2(1695.4,922.3)+vec2(799.5,504.35);
	vec3 ref = mix(vec3(.864,.840,.807),vec3(.747,.754,.78),smoothstep(635.,870.,p.y));
	vec3 relief = (stone.rgb*vec3(1.,.996,.98)+.055)*.91-.055-ref;
	return vec4(rock(p)+relief*.91,smoothstep(.35,.88,stone.a));
}

void fragment() {
	if (steles == 3) {
		COLOR = stone_at(TEXTURE,UV);
	} else {
		vec3 shift = stele_shift()/1695.4;
		vec3 share = stele_share((UV-.5)*vec2(1695.4,922.3)+vec2(799.5,504.35));
		vec4 sum = vec4(0.);
		for (int i = 0; i < 3; i++) {
			vec4 c = stone_at(TEXTURE,UV+vec2(shift[i],0.));
			c.a *= stele_in(UV.x+shift[i]);
			sum += vec4(c.rgb*c.a,c.a)*share[i];
		}
		COLOR = vec4(sum.rgb/max(sum.a,.001),sum.a);
	}
}
