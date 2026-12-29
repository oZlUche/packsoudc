shader_type canvas_item;
#include "res://ui/game/carve/rock.gdshaderinc"
#include "res://ui/game/carve/steles.gdshaderinc"

vec2 art_uv(vec2 uv) {
	uv.y -= .051 * min(clamp((uv.y-.17)/.39,0.,1.), clamp((.9-uv.y)/.24,0.,1.));
	return uv;
}

// 底图要在 fragment 里取色再传进来：把 TEXTURE 交给函数，引擎会报错
vec4 stone_at(vec4 stone, vec2 at) {
	vec2 p = (at-.5)*vec2(1695.4,922.3)+vec2(799.5,504.35);
	vec3 ref = mix(vec3(.864,.840,.807),vec3(.747,.754,.78),smoothstep(635.,870.,p.y));
	vec3 relief = (stone.rgb*vec3(1.,.996,.98)+.055)*.91-.055-ref;
	return vec4(rock(p)+relief*.91,smoothstep(.35,.88,stone.a));
}

void fragment() {
	if (steles == 3) {
		COLOR = stone_at(texture(TEXTURE,art_uv(UV)),UV);
	} else {
		vec3 shift = stele_shift()/1695.4;
		vec3 share = stele_share((UV-.5)*vec2(1695.4,922.3)+vec2(799.5,504.35));
		vec4 sum = vec4(0.);
		for (int i = 0; i < 3; i++) {
			vec2 at = UV+vec2(shift[i],0.);
			vec4 c = stone_at(texture(TEXTURE,art_uv(at)),at);
			c.a *= stele_in(UV.x+shift[i]);
			sum += vec4(c.rgb*c.a,c.a)*share[i];
		}
		COLOR = vec4(sum.rgb/max(sum.a,.001),sum.a);
	}
}
