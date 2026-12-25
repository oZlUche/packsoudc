// 三张方案草图共用：画棋盘、摆道具。图用游戏里的道具图
const ART='../../../assets/items/';
// it: {x,y,w,h,art,rot,cls,badge,text}
function board(w,h,u,items,extra=''){let s=`<div class="board" style="width:${w*u+2}px;height:${h*u+2}px">`;
 for(let y=0;y<h;y++)for(let x=0;x<w;x++)s+=`<div class="cell" style="left:${x*u}px;top:${y*u}px;width:${u}px;height:${u}px"></div>`;
 for(const i of items){const iw=(i.rot?i.h:i.w)*u-8,ih=(i.rot?i.w:i.h)*u-8;
  s+=`<div class="it ${i.cls||''} ${i.text?'plain':''}" style="left:${i.x*u+2}px;top:${i.y*u+2}px;width:${i.w*u-4}px;height:${i.h*u-4}px">${i.art?`<img src="${ART+i.art}.png" style="width:${iw}px;height:${ih}px;transform:translate(-50%,-50%) rotate(${i.rot||0}deg)">`:''}${i.text||''}${i.badge?`<span class="badge">${i.badge}</span>`:''}</div>`}
 return s+extra+'</div>'}
const svg=(w,h,body,st='')=>`<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" style="${st}">${body}</svg>`;
function sheet(title,sub,opts){return `<div class="ui"><header><h1>${title}</h1><small>${sub}</small></header><div class="cols">${opts.map((o,i)=>`<section class="${i?'':'pick'}"><div class="head"><h2>${'ABC'[i]}　${o.name}</h2>${i?'':'<span class="tag">推荐</span>'}</div><div class="stage">${o.stage}</div>${o.eff?`<div class="eff">${o.eff.map(([a,b,c])=>`<div><span>${a}</span><b class="${c||''}">${b}</b></div>`).join('')}</div>`:''}</section>`).join('')}</div></div>`}

/* 天候 */
function rain(){const u=58;let l='';for(let i=0;i<22;i++)l+=`<line x1="${12+i*18.5}" y1="${(i*7)%22}" x2="${6+i*18.5}" y2="${(i*7)%22+20}" stroke="#3f7899" stroke-width="2.5" stroke-linecap="round"/>`;
 return `<div class="row"><div class="chip on"><small>今天</small><b>下雨</b></div><div class="chip"><small>明天</small><b>晴</b></div><div class="chip"><small>后天</small><b>多半刮风</b></div></div><div>${svg(408,46,l)}`+board(7,6,u,[
 {x:0,y:0,w:2,h:3,art:'kite_shield',cls:'good'},{x:2,y:0,w:1,h:1,art:'moonherb_seed',cls:'good',badge:'+1'},{x:3,y:0,w:1,h:6,art:'long_spear',cls:'wet'},{x:4,y:1,w:2,h:3,art:'shortbow',cls:'wet'},
 {x:0,y:3,w:1,h:3,art:'shortsword'},{x:1,y:3,w:1,h:2,art:'knife'},{x:2,y:2,w:1,h:3,art:'battle_axe'},{x:4,y:4,w:3,h:2,art:'leather_armor',cls:'good'}])+'</div>'}
function cloud(){const n=[[50,300],[130,190],[150,380],[235,270],[250,110],[330,350],[345,200],[425,280],[420,90]],e=[[0,1],[0,2],[1,3],[2,3],[1,4],[3,5],[3,6],[4,6],[5,7],[6,7],[6,8],[4,8]];
 let b=`<rect x="1" y="1" width="468" height="448" rx="8" fill="#e9eee6" stroke="#bdcbc3"/>`;
 b+=`<ellipse cx="350" cy="145" rx="112" ry="88" fill="none" stroke="#3f7899" stroke-width="2" stroke-dasharray="7 6"/><ellipse cx="190" cy="330" rx="118" ry="98" fill="#7fa3b8" fill-opacity=".45" stroke="#3f7899" stroke-width="2"/><path d="M255 262 L302 216 m-16 2 l16 -2 l-2 16" fill="none" stroke="#3f7899" stroke-width="4"/>`;
 for(const[a,c]of e)b+=`<line x1="${n[a][0]}" y1="${n[a][1]}" x2="${n[c][0]}" y2="${n[c][1]}" stroke="#9db5a9" stroke-width="2"/>`;
 n.forEach(([x,y],i)=>b+=`<circle cx="${x}" cy="${y}" r="17" fill="${i==0?'#bfe3d3':'#fffefa'}" stroke="${i==0?'#21574e':'#6c8f7d'}" stroke-width="${i==0?4:2}"/>`);
 return svg(470,450,b)+'<div class="row"><small>实圈是现在，虚圈是 3 点倒计时以后</small></div>'}
function chance(){const n=[[50,270],[150,170],[165,350],[275,265],[385,170],[390,350]],e=[[0,1],[0,2],[1,3],[2,3],[3,4],[3,5]];let b=`<rect x="1" y="1" width="468" height="448" rx="8" fill="#e9eee6" stroke="#bdcbc3"/>`;
 for(const[a,c]of e)b+=`<line x1="${n[a][0]}" y1="${n[a][1]}" x2="${n[c][0]}" y2="${n[c][1]}" stroke="#9db5a9" stroke-width="2"/>`;b+=`<path d="M275 265 Q285 160 270 80" stroke="#b67a38" stroke-width="4" stroke-dasharray="9 6" fill="none"/>`;
 n.forEach(([x,y],i)=>b+=`<circle cx="${x}" cy="${y}" r="17" fill="${i==0?'#bfe3d3':'#fffefa'}" stroke="${i==0?'#21574e':'#6c8f7d'}" stroke-width="${i==0?4:2}"/>`);
 b+=`<circle cx="270" cy="66" r="27" fill="#f7ead3" stroke="#b67a38" stroke-width="4"/><path d="M270 50 q-13 17 0 28 q13 -11 0 -28" fill="#3f7899"/><text x="308" y="73" font-size="19" font-weight="650" fill="#794b26">涨水的暗渠</text>`;
 return svg(470,450,b)+'<div class="row"><div class="chip on"><small>今天</small><b>下雨</b></div></div>'}

/* 错峰 */
function line(name,t,miss,col,y){let b=`<text x="0" y="${y+6}" font-size="16" fill="#334e42">${name}</text><line x1="72" x2="470" y1="${y}" y2="${y}" stroke="#d3ddd4" stroke-width="2"/>`;const X=v=>72+v*398/25;
 for(const v of miss)b+=`<path d="M${X(v)-5} ${y-5} l10 10 m0 -10 l-10 10" stroke="#a2502d" stroke-width="2.5"/>`;for(const v of t)b+=`<circle cx="${X(v)}" cy="${y}" r="${col?8:4}" fill="${col||'#7d9c8d'}"/>`;return b}
function keep(){const d=TL;return `<div style="position:relative">`+board(5,7,46,[{x:0,y:0,w:1,h:7,art:'siege_spear',cls:'hot',badge:'留'},{x:2,y:0,w:1,h:2,art:'knife'},{x:3,y:0,w:1,h:2,art:'knife'},{x:2,y:3,w:2,h:2,art:'round_shield'}])+`<div class="menu" style="left:58px;top:236px;width:158px"><div class="on">为它留力</div><div>旋转</div></div></div>`+
 svg(472,180,`<text x="0" y="16" font-size="17" font-weight="650" fill="#203a36">现在</text>`+line('破城矛',d.b[2],d.bm[2],'#b67a38',40)+line('匕首 ×2',d.b[0].concat(d.b[1]),[],'',68)+`<text x="0" y="112" font-size="17" font-weight="650" fill="#203a36">留力以后</text>`+line('破城矛',d.p[2],d.pm[2],'#b67a38',136)+line('匕首 ×2',d.p[0].concat(d.p[1]),[],'',164))}
function rack(){const u=58;return board(5,6,u,[{x:0,y:0,w:1,h:3,art:'shortsword',cls:'hot',badge:'1'},{x:1,y:0,w:1,h:3,art:'battle_axe',cls:'hot',badge:'2'},{x:2,y:0,w:3,h:5,art:'warhammer',cls:'hot',badge:'3'}])+svg(330,64,`<path d="M20 14 H300 q16 0 16 16 q0 16 -16 16 H36" fill="none" stroke="#b67a38" stroke-width="4"/><path d="M48 34 L34 46 L48 58" fill="none" stroke="#b67a38" stroke-width="4"/>`)}
function auto(){return `<div class="row"><div class="chip"><b>耐力调配</b><small>科技</small></div><div class="big">→</div><div class="chip on"><b>自动</b></div></div>`+board(5,7,50,[{x:0,y:0,w:1,h:7,art:'siege_spear',cls:'hot',badge:'自动'},{x:2,y:0,w:1,h:2,art:'knife'},{x:3,y:0,w:1,h:2,art:'knife'},{x:2,y:3,w:2,h:2,art:'round_shield'}])}

/* 换柄 */
const seg=(x,y,b)=>({x,y,w:1,h:1,text:'柄',cls:'hot side',badge:b});
function ext(){return board(7,8,56,[{x:0,y:0,w:1,h:6,art:'long_spear',cls:'hot'},seg(0,6,'+20%'),seg(0,7,'+20%'),{x:2,y:0,w:2,h:3,art:'kite_shield'},{x:4,y:0,w:3,h:2,art:'leather_armor'},{x:2,y:4,w:1,h:3,art:'shortsword'},{x:5,y:4,w:1,h:1,art:'bandage'},{x:4,y:4,w:1,h:1,text:'柄'}])}
function fold(){const u=50;return `<div class="row" style="gap:18px">`+board(3,6,u,[{x:1,y:0,w:1,h:6,art:'long_spear',cls:'hot'}])+`<div class="big">⇄</div>`+`<div class="board" style="width:${3*u+2}px;height:${3*u+2}px">`+Array.from({length:9},(_,i)=>`<div class="cell" style="left:${i%3*u}px;top:${(i/3|0)*u}px;width:${u}px;height:${u}px"></div>`).join('')+[0,1].map(k=>`<div class="it hot" style="left:${k*u+2}px;top:2px;width:${u-4}px;height:${3*u-4}px;overflow:hidden"><img src="${ART}long_spear.png" style="left:0;top:${k?-3*u:0}px;width:${u-8}px;height:${6*u-8}px"></div>`).join('')+'</div></div>'}
function split(){const u=54;const head=`<div class="it hot" style="left:2px;top:2px;width:${u-4}px;height:${2*u-4}px;overflow:hidden"><img src="${ART}long_spear.png" style="left:0;top:0;width:${u-8}px;height:${6*u-8}px"></div>`;
 return board(5,4,u,[{x:1,y:1,w:4,h:1,text:'木柄',cls:'good'}],head)+`<div class="row"><div class="chip on"><b>木柄</b><small>出手快</small></div><div class="chip"><b>铁柄</b><small>打得重</small></div><div class="chip"><b>骨柄</b><small>带流血</small></div></div>`}
