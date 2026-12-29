shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://ui/game/carve/rock.gdshaderinc"

varying vec3 axis;
void vertex(){axis=(MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz;}
void fragment(){
 vec3 n=normalize(axis);
 float lit=dot(n,normalize(vec3(-.57,.8,.87)));
 vec3 albedo=rock(UV*vec2(1600.,900.));
 vec3 c=albedo-.085+.225*(lit-.45);
 if(UV2.x>.5){
   c=albedo; c+=vec3(.33*(lit-.648)-.042);
 }else{
   c+=.053*(fract(sin(dot(floor(UV*850.),vec2(13.13,71.2)))*3321.1)-.5);
 }
 ALBEDO=c;
}
