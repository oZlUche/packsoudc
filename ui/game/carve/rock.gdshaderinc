float hash(vec2 p){
 vec3 q=fract(p.xyx*.1031);q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise2(vec2 p){
 vec2 a=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(hash(a),hash(a+vec2(1,0)),u.x),mix(hash(a+vec2(0,1)),hash(a+1.),u.x),u.y);
}
vec3 rock(vec2 p){
 vec2 a=vec2(p.x*.62,p.y+.41*p.x);
 float n=noise2(a*.005)*.55+noise2(a*.015)*.3+noise2(a*.044)*.1+noise2(a*.12)*.05;
 float dust=(.5-hash(floor(p)))*.014;
 vec2 b=vec2(p.x-.41*p.y,p.y+.41*p.x);
 float w=noise2(b/vec2(161.,64.)+n*.85)*.68+noise2(b/vec2(72.,29.)+n*.5)*.32;
 float facet=floor(w*6.)/6.+.08;
 float brush=noise2(b/vec2(27.,2.8));
 float cool=.45*p.y/900.+.09*p.x/1600.+.75*(facet-.44)+.26*(w-.5);
 return mix(vec3(.93,.897,.848),vec3(.73,.756,.794),cool)+.025*(brush-.5)+dust*.52;
}
