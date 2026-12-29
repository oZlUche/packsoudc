shader_type canvas_item;
uniform float gain = 0.91;
uniform float strength = 1.35;
float oct(vec2 p,vec2 b,float c){
 vec2 q=abs(p)-b;
 return max(max(q.x,q.y),(q.x+q.y+c)*.7071);
}
float ridge(float x,float w){return exp(-x*x/(w*w));}
float height_at(vec2 p){
 float d=oct(p,vec2(172.,225.),21.);
 float b=oct(p+vec2(0.,219.),vec2(67.,21.),13.);
 float wall=min(d,b);
 float inside=max(d+18.,-b+1.);
 float h=4.2*(1.-smoothstep(-6.,1.,wall))-4.6*(1.-smoothstep(-5.,2.,inside));
 h+=(1.3*ridge(wall+8.,1.9)-.8*ridge(wall+11.,1.))*smoothstep(-6.,4.,b);
 h+=1.6*(1.-smoothstep(-4.,2.,b));
 vec2 a=abs(p);
 h+=1.6*max(0.,1.-(abs(a.x-156.)+abs(a.y-209.))/8.);
 h-=1.4*max(0.,1.-(abs(a.x-46.)+abs(p.y+219.))/5.);
 return h;
}
void fragment(){
 vec2 p=UV*vec2(374.,494.)-vec2(187.,252.);
 vec2 dx=vec2(1.,0.),dy=dx.yx;
 float d=oct(p,vec2(172.,225.),21.);
 float b=oct(p+vec2(0.,219.),vec2(67.,21.),13.);
 float wall=min(d,b);
 float inside=max(d+18.,-b+1.);
 vec2 slope=vec2(height_at(p+dx)-height_at(p-dx),height_at(p+dy)-height_at(p-dy))*.5;
 vec3 normal=normalize(vec3(-slope,1.));
 float l=dot(normal,normalize(vec3(-.55,-.77,1.)));
 float occ=.073*ridge(wall-1.,3.)+.082*ridge(inside+5.,6.)+.035*ridge(b-2.,3.);
 float grain=fract(sin(dot(floor(p),vec2(13.13,77.4)))*4337.1);
 float shade=.36*(l-.727)-occ+.012*(grain-.5);
 vec3 stone=vec3(.945,.922,.892)+min(shade,0.)*strength*vec3(1.,.98,.93)+max(shade,0.)*vec3(.55,.65,.72);
 COLOR=vec4((stone+0.055)*gain-0.055,(1.-smoothstep(0.,5.,wall))*smoothstep(-2.,0.,inside));
}
