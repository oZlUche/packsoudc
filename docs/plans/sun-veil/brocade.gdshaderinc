uniform sampler2D emblem : filter_linear_mipmap;
uniform vec4 dark : source_color;
uniform vec4 base : source_color;
uniform vec4 light : source_color;
uniform vec4 thread : source_color;

float stamp(vec2 st){
 if(any(greaterThan(abs(st-.5),vec2(.495)))) return 0.;
 return texture(emblem,st).a;
}
void fragment(){
 vec2 pos=UV*vec2(1747.,900.);
 float dist=abs(pos.x-873.5);
 float x=abs(mod(dist+364.,728.)-364.)+267.;
 vec3 fabric=texture(TEXTURE,vec2(x/1747.,UV.y)).rgb;
 float l=clamp((fabric.r*.6+fabric.g*.4-.17)*1.45,0.,1.);
 vec3 cloth=mix(dark.rgb,base.rgb,min(1.,l*1.72));
 cloth=mix(cloth,light.rgb,max(0.,l-.58)*2.38);
 float grain=fract(sin(dot(floor(pos),vec2(12.9898,78.233)))*43758.5453);
 vec2 center=(pos-vec2(873.5,422.))/423.+.5;
 vec2 small=vec2((dist-680.)/88.+.5,mod((pos.y-455.)/202.+.5,1.)*2.35-.675);
 float mask=max(stamp(center),stamp(small));
 float edge=max(stamp(center-vec2(.004,.008)),stamp(small-vec2(.01,.02)));
 vec3 gold=thread.rgb*(.73+.33*l+.09*grain);
 vec3 c=mix(cloth*(1.-edge*.46),gold,mask);
 if(pos.y>799.) c=mix(c,texture(TEXTURE,UV).rgb*thread.rgb*vec3(1.,1.16,1.35),smoothstep(799.,810.,pos.y));
 c*=.54+.46*smoothstep(.3,4.,dist);
 COLOR=vec4(c*max(.38,shade),1.);
}
