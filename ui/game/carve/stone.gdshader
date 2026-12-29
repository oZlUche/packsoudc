shader_type spatial;
render_mode unshaded,cull_disabled;
uniform float t;
uniform sampler2D crown_map : filter_nearest, repeat_disable;
uniform sampler2D foot_map : filter_nearest, repeat_disable;
uniform sampler2D release_map : filter_nearest, repeat_disable;
varying vec3 pos;
varying vec4 cuts;
#include "res://ui/game/carve/rock.gdshaderinc"
float box(vec2 p,vec2 size,float r){
 vec2 a=abs(p)-size;return max(max(a.x,a.y),(a.x+a.y+r)*.707);
}
float rib(float x,float w){return exp(-x*x/(w*w));}
void vertex(){
 vec2 p=UV*vec2(1600,900);
 float x=p.x,y=p.y;
 float slot=abs(abs(x-800.)-222.);
 float shoulder=abs(x-800.);
 float side=clamp((x-800.)/195.,-1.,1.);
 float g=noise2(p*.012)*.88+noise2(p*.05)*.12-.5;
 float line=368.+22.*sin(x*.013)+14.*sin(x*.029)+42.*g;
 float upper=1.-smoothstep(line-10.,line+24.,y);
 float patch=noise2(p*.011+g*1.6);
 float second=smoothstep(.0,.105,t-1.785-.097*patch-.09*g);
 float cut=smoothstep(.0,.085,t-.586-.12*patch-.078*g-.03*side);
 float first=max(upper*cut,second);
 float neck=1.-smoothstep(475.,655.,y-54.*g);
 float chisel=1.-smoothstep(6.,65.,slot+g*26.-16.*(1.-smoothstep(130.,395.,y)));
 float rough=max(chisel,smoothstep(632.,733.,shoulder+g*53.));
 float v=first*neck*rough;
 float extra=max(1.-smoothstep(32.,62.,slot+8.*g),smoothstep(608.,639.,shoulder+12.*g));
 float deep=second*neck*extra;
 float z=-v*(86.+7.*g)-deep*88.;
 float foot=smoothstep(570.,702.,y+42.*g+19.*sin(.013*x));
 z-=cut*upper*19.;
 z-=second*foot*(16.+4.*g);
 z-=second*(8.+10.*g)*smoothstep(552.,724.,y);
 VERTEX.z=z;
 pos=vec3(p,z);
 cuts=vec4(first,second,v,max(foot*second,cut*(1.-second)*4.*upper*(1.-upper)));
}
// 凹槽比三角网格还窄。在碑面坐标内连续采样，斜角处也用同一条槽线。
float carving(vec2 p, float first, float second){
 float d=box(p,vec2(154.,197.),13.);
 float head=box(p+vec2(0.,197.),vec2(58.,19.),12.);
 float rim=min(d,head);
 float face=max(d,-head-7.);
 float initial=-3.*rib(d,4.);
 float finished=2.6*(1.-smoothstep(-4.,0.,head))
   -4.3*rib(rim,2.1)-2.3*rib(d+8.,1.75)*smoothstep(0.,6.,head)
   -5.*(1.-smoothstep(-16.,-9.,face));
 return first*mix(initial,finished,second);
}
void fragment(){
 vec2 p=pos.xy;
 float x=p.x,y=p.y;
 float side=abs(x-800.);
 float slot=abs(side-222.);
 float dx=x-800.-443.*clamp(round((x-800.)/443.),-1.,1.);
 float outer=box(p-vec2(800.,496.5),vec2(757.,390.5),26.);
 float d=box(vec2(dx,y-373.),vec2(154.,197.),13.);
 float head=box(vec2(dx,y-176.),vec2(58.,19.),12.);
 float rim=min(d,head);
 vec2 a=vec2(x*.62,y+.41*x);
 float n=noise2(a*.005)*.55+noise2(a*.015)*.3+noise2(a*.044)*.1+noise2(a*.12)*.05;
 float m=noise2(p*.035)*.72+noise2(p*.12)*.28-.5;
 vec3 c=rock(p);
 float first=cuts.x, second=cuts.y, v=cuts.z;
 vec2 uv_map=p/vec2(1600.,900.);
 vec2 release_at=vec2(texture(release_map,uv_map).r,texture(foot_map,uv_map).r);
 float edge=max(outer,106.+first*(7.+m*11.)-y);
 float coverage=1.;
 vec3 top=texture(crown_map,vec2(p.x/1600.,.5)).rgb;
 if(y<145. && y>top.r-1.5 && top.g>0. && t>=top.g){
   coverage=smoothstep(-.95,.95,y-top.r);
   if(coverage<=0.)discard;
 }else if(release_at.r>0. && t>=release_at.r)discard;
 if(edge>0.)discard;
 vec3 norm=normalize(cross(dFdx(pos),dFdy(pos)));
 if(norm.z<0.)norm=-norm;
 vec2 local=vec2(dx,y-373.);
 vec2 step_x=vec2(.65,0.);
 vec2 slope=vec2(
   carving(local+step_x,first,second)-carving(local-step_x,first,second),
   carving(local+step_x.yx,first,second)-carving(local-step_x.yx,first,second))/(2.*step_x.x);
 norm=normalize(norm+vec3(-slope,0.));
 float light=dot(norm,normalize(vec3(-.57,-.8,.87)));
 c+=clamp((light-.663)*.26,-.33,.115)-v*.15;
 c+=(1.-smoothstep(1.,13.,-edge))*((y<130.||x<70.)?.085:-.132);
 c-=.1*(1.-smoothstep(0.,3.5,-edge));
 // 铭牌覆盖原来的上边线，内槽在铭牌两侧收住。
 float initial=first*(1.-second);
 c-=initial*.045*rib(d,1.9)+second*(.165*rib(rim,1.12)+.095*rib(d+8.,1.05)*smoothstep(0.,6.,head));
 vec2 ch=vec2(x+y*.36,y-x*.42);
 float chip=(floor(noise2(ch*vec2(.014,.045))*6.)/6.-.4);
 vec2 uv=vec2(x+y*.42,y-x*.46);
 vec2 grid=uv/mix(vec2(53.,24.),vec2(149.,68.),cuts.w)+vec2(n*1.1,m*.35);
 vec2 cell=floor(grid);
 vec2 q=fract(grid);
 float plane=hash(cell+step(1.,q.x+q.y)*25.)-.5;
 float rough=max(v,cuts.w*.77);
 float strike=step(.49,hash(cell+8.))*step(.27,1.-abs(q.x-.5)*1.57-abs(q.y-.5)*1.68);
 c+=rough*(.153*plane+.084*chip+strike*(1.-cuts.w)*(q.y<.46?-.096:.068));
 c+=initial*rib(d,10.)*(plane*.11+.054*chip);
 c-=initial*.057*rib(d,1.35);
 c+=initial*.064*rib(d-2.6,1.25);
 c=mix(c,vec3(.864,.840,.807),second*.72*(1.-smoothstep(-10.,-5.,head)));
 // The only removable parts in the second cut are the web, the shoulder waste and the foot.
 float blank=box(vec2(dx,y-369.),vec2(175.,218.),17.);
 if(blank>0.){
   if(y<155. && top.b>0.){
     float trim=top.r+(155.-top.r)*smoothstep(top.b-.033,top.b+.033,t);
     if(t>top.b-.033) coverage=min(coverage,smoothstep(-.95,.95,y-trim));
     if(t>=top.b+.033) discard;
   }else{
   if(release_at.g>0. && t>=release_at.g) discard;
   if(release_at.g==0. && second>.94 && t>1.99+.075*m+.067*hash(floor(p/vec2(180.,155.)))) discard;
   }
 }
 if(t>=3.20) discard;
 ALBEDO=c;
 ALPHA=coverage;
}
