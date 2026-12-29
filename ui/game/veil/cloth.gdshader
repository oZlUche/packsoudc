shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float gather_amount = 0.;
uniform float side;
uniform float grip;
uniform float tension;
varying float shade;
void vertex(){
 float v=UV.y;
 float u=UV.x;
 float d=(v-.503)*2.;
 float w=abs(d);
 float dt=seconds-.235-side*.012;
 float t=dt-.13*d*d-.08*max(d,0.);
 float p=smoothstep(0.,1.54,t);
 float sway=sin(3.141593*p);
 float tail=max(0.,dt-1.58);
 float swing=sin(12.*tail)*exp(-4.3*tail)*smoothstep(0.,.11,tail);
 float outer=128.+53.*smoothstep(.75,.92,-d)+17.*smoothstep(.82,1.,d);
 float width=874.-outer;
 // Cord limits the waist. The free ends retain their fan and lag the pull.
 float fan=172.*pow(max(-d,0.),1.43)+83.*pow(max(d,0.),1.32);
 float waist=exp(-d*d*4.8);
 float inner=mix(874.,264.+fan-73.*w,p);
 inner+=waist*(grip-mix(874.,264.,smoothstep(0.,1.54,dt)));
 inner+=p*30.*w*(1.-w)-49.*swing*pow(max(d,0.),1.6);
 // Keep the return of the cord touching the moving edge as the slack lifts.
 float contact=471.+191.*pow(1.-smoothstep(0.,1.18,dt),1.2);
 float at_cord=1.-smoothstep(12.,164.,abs(61.+801.*v-contact));
 inner=mix(inner,grip,at_cord);
 float span=inner-outer;
 float pressure=clamp(1.-span/width,0.,1.);
 float pull=sin(v*6.28318)*sway;
 float billow=sin(9.*v-7.*seconds+side*.4)*sway;
 float phase0=.75*sin(4.*v+side)*p+1.35*pull+.44*billow+1.7*tension*waist;
 float theta=43.9823*u+phase0+.44*sin(12.56637*u+v*3.+side*.55);
 float start=phase0+.44*sin(v*3.+side*.55);
 float bend=min(1.,pressure*1.95);
 float ax=width/43.9823;
 float amp=ax*bend*(.72-.33*pressure);
 amp=min(amp,span*.028);
 float x=outer+span*u +amp*(sin(theta)-sin(start));
 x+=(1.-at_cord)*sway*d*d*u*(10.*billow+side*6.);
 float z=-ax*1.31*bend*cos(theta);
 float y=61.+801.*v;
 y+=smoothstep(.0,.48,v)*(sway*(4.*sin(12.*u+11.*v-6.*seconds)+3.*billow)+z*.085);
 y-=pow(v,3.)*u*(28.*sway+10.*sin(6.*u+3.*seconds)*sway+13.*p+22.*swing);
 y+=sin(3.14159*v)*u*(sway*(8.+6.*side)+3.*sin(theta)*bend);
 // Cloth wrinkles radiate above and below the tightening cord.
 y+=tension*waist*(u-.5)*23.;
 float dx=span/width+amp/ax*cos(theta);
 float dz=1.31*bend*sin(theta);
 float facing=dx*inversesqrt(max(.001,dx*dx+dz*dz));
 shade=1.+bend*(.22*cos(theta)-.12*side*sin(theta)+.17*(facing-1.)-.04);
 shade*=1.-.21*smoothstep(.988,1.,u)*bend;
 float f=clamp((x-119.)/max(1.,grip-119.),0.,1.);
 float rope=450.+(contact-450.)*f+(5.+97.*pow(max(0.,1.-tension),1.5))*4.*f*(1.-f);
 shade*=1.-(.18+.14*tension)*exp(-pow(abs(y-rope-6.)/13.,2.));
 x=mix(x,36.,gather_amount);
 VERTEX=vec2(side>0.?1747.-x:x,y);
 UV=vec2((side>0.?1747.-outer-width*u:outer+width*u)/1747.,(61.+798.*v)/900.);
}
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
