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
 vec3 fabric=texture(TEXTURE,vec2(x/1747.,(61.+(pos.y-61.)*.92)/900.)).rgb;
 float l=clamp((fabric.r*.6+fabric.g*.4-.17)*1.45,0.,1.);
 vec3 cloth=mix(dark.rgb,base.rgb,min(1.,l*1.72));
 cloth=mix(cloth,light.rgb,max(0.,l-.58)*2.38);
 vec2 center=(pos-vec2(873.5,422.))/423.+.5;
 float mask=stamp(center);
 float edge=stamp(center-vec2(.004,.008));
 vec3 gold=thread.rgb*(.775+.33*l);
 vec3 c=mix(cloth*(1.-edge*.46),gold,mask);
 c*=.54+.46*smoothstep(.3,4.,dist);
 COLOR=vec4(c*max(.38,shade),1.);
}
