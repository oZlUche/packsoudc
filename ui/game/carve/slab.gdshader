shader_type canvas_item;
#include "res://ui/game/carve/rock.gdshaderinc"

void fragment() {
	vec2 uv = UV;
	uv.y -= .051 * min(clamp((uv.y-.17)/.39,0.,1.), clamp((.9-uv.y)/.24,0.,1.));
	vec4 stone = texture(TEXTURE,uv);
	vec2 p = (UV-.5)*vec2(1695.4,922.3)+vec2(799.5,504.35);
	vec3 ref = mix(vec3(.864,.840,.807),vec3(.747,.754,.78),smoothstep(635.,870.,p.y));
	vec3 relief = (stone.rgb*vec3(1.,.996,.98)+.055)*.91-.055-ref;
	COLOR = vec4(rock(p)+relief*.91,smoothstep(.35,.88,stone.a));
}
