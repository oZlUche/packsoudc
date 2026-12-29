// 三块碑的原图收成一块或两块：两侧往中间移，在碑与碑之间的边上接起来。x 用 1600 宽的舞台坐标。
uniform int steles = 3;
// 从这个高度往下是还没凿开的整块石料（只有开场动画用）
uniform float whole = 2000.;
const float STEP = 443.;

// 左、中、右三段各取原图哪里：x 加上这个数
vec3 stele_shift(){
 return steles == 2 ? vec3(-STEP*.5,0.,STEP*.5) : steles == 1 ? vec3(-STEP,0.,STEP) : vec3(0.);
}
// 三段各占多少。接缝贴着石碑的边，露出背景的地方切齐；下面整片岩石里再慢慢融过去
vec3 stele_share(vec2 p){
 if (steles == 3) return vec3(0.,1.,0.);
 float soft = mix(2.,45.,max(smoothstep(690.,760.,p.y),smoothstep(whole,whole+60.,p.y+60.)));
 // 碑脚往外撇，接缝跟着往外走，两边岩石的棱线才接得上
 float foot = smoothstep(625.,680.,p.y)*28.;
 float a = steles == 2 ? 833.-foot : 616.-foot;
 float b = steles == 2 ? a : 986.+foot;
 float left = 1.-smoothstep(-soft,soft,p.x-a);
 float right = smoothstep(-soft,soft,p.x-b);
 return vec3(left,max(0.,1.-left-right),right);
}
// 移过以后落到画外的不画（底图会循环取）
float stele_in(float u){
 return step(0.,u)*step(u,1.);
}
