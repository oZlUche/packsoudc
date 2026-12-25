// 照真打出来的记录算某一刻的样子，战斗页和回放页共用
const last=(rows,t,test)=>{let got=null;for(const r of rows){if(r[0]>t)break;if(test(r))got=r}return got};
const TYPE={bleed:'流血',poison:'中毒',physical:'物理'};
const nameOf=(f,uid)=>{for(const b of f.boards){const it=b.items.find(i=>i[0]===uid);if(it)return f.defs[it[1]][0]}return ''};
const now=(f,t,side,key)=>{const r=last(f.res,t,r=>r[1]===side&&r[2]===key);return r?r[3]:f.max[side][key==='hp'?0:1]};
function statusAt(f,t,side){const m={};for(const r of f.status){if(r[0]>t)break;if(r[1]===side)m[r[2]]=r[3]}return Object.entries(m).filter(([,n])=>n>0)}
// 谁打出了多少：[名字, 数, uid]，从多到少。side = 打人的一方
function dealt(f,t,side){
 const m=new Map();
 for(const [at,hurt,uid,n,type] of f.dmg){if(at>t)break;if(hurt===side||n<=0)continue;const k=uid||type;m.set(k,(m.get(k)||0)+n)}
 const byName=new Map();
 for(const [k,n] of m){const name=typeof k==='number'?nameOf(f,k):TYPE[k]||k;const r=byName.get(name)||[name,0,[]];r[1]+=n;if(typeof k==='number')r[2].push(k);byName.set(name,r)}
 return [...byName.values()].sort((a,b)=>b[1]-a[1]);
}
const perItem=(f,t,side)=>{const m={};for(const [at,hurt,uid,n] of f.dmg){if(at>t)break;if(hurt!==side&&uid)m[uid]=(m[uid]||0)+n}return m};
// 一件东西等耐力等了多久
function waits(f,t,side){
 const from={},sum={};
 const ev=[...f.miss.map(r=>[r[0],r[1],r[2],0]),...f.fire.map(r=>[r[0],r[1],r[2],1])].sort((a,b)=>a[0]-b[0]);
 for(const [at,s,uid,fired] of ev){if(at>t)break;if(s!==side)continue;if(!fired)from[uid]??=at;else if(from[uid]!=null){sum[uid]=(sum[uid]||0)+at-from[uid];delete from[uid]}}
 for(const u in from)sum[u]=(sum[u]||0)+t-from[u];
 return sum;
}
function veilOf(f,t,uid){
 const r=last(f.fire,t,r=>r[2]===uid&&r[3]>0);if(!r)return 0;
 return Math.max(0,Math.min(1,(r[3]-t)/(r[3]-r[0]||1)));
}
const sum=rows=>rows.reduce((a,r)=>a+r[1],0);
const pct=(n,all)=>all?(n/all*100).toFixed(1)+'%':'0%';
const factText=(f,[kind,uid,n])=>kind==='block'?`${nameOf(f,uid)}的【格挡】实际挡下 ${n} 点伤害`:`${nameOf(f,uid)}耐力不够，错过了 ${n} 次出手`;
const face=(f,side)=>side?`portraits/enemies/relief/${f.foe}`:'portraits/characters/andreus';
const who=(f,side)=>side?f.name:'安德烈乌斯';
function plate(f,side,extra=''){return `<div class="plate">${pic(face(f,side),46)}<div><h2>${who(f,side)}</h2></div><i></i>${extra}</div>`}
function bars(f,t,side){
 const hp=now(f,t,side,'hp'),st=now(f,t,side,'stamina'),[mh,ms]=f.max[side];
 const hit=f.dmg.filter(d=>d[1]===side&&d[0]<=t&&d[0]>t-.45&&d[3]>0).slice(-3).map(d=>`−${d[3]}`).join('　');
 return `<div class="bar hp"><span style="width:${hp/mh*100}%"></span><b>${hp} / ${mh}</b><em>${t>0&&t<f.dur?hit:''}</em></div><div class="bar st"><span style="width:${st/ms*100}%"></span><b>${st} / ${ms}</b></div>`;
}
function chips(f,t,side){
 const own=f.block[side]?`<span class="chip" data-tip="格挡 ${f.block[side]}">${pic('ui/effects/axis_block_pos',24)}${f.block[side]}</span>`:'';
 return `<div class="chips">${own}${statusAt(f,t,side).map(([id,n])=>`<span class="chip" data-tip="${TYPE[id]} ${n} 层">${pic('ui/effects/'+id,24)}${n}</span>`).join('')}</div>`;
}
// 时间轴：朝上是我方打出的，朝下是挨的
function timeline(f,t){
 const top=Math.max(...f.dmg.map(d=>d[3]),1);
 const ticks=f.dmg.filter(d=>d[3]>0).map(d=>`<u class="${d[1]?'mine':'foe'} ${d[0]<=t?'':'ahead'}" style="left:${d[0]/f.dur*100}%;height:${4+12*d[3]/top}px"></u>`).join('');
 return `<div class="timeline" data-timeline role="slider" aria-label="时间轴" aria-valuemin="0" aria-valuemax="${f.dur}" aria-valuenow="${t.toFixed(1)}" tabindex="0">${ticks}<span class="done" style="width:${t/f.dur*100}%"></span><span class="knob" style="left:${t/f.dur*100}%"></span></div>`;
}
function bindTimeline(get,set){
 let on=false;
 const go=e=>{const el=app.querySelector('[data-timeline]');if(!el)return;const r=el.getBoundingClientRect();set(Math.max(0,Math.min(1,(e.clientX-r.left)/r.width))*get().dur)};
 app.addEventListener('pointerdown',e=>{if(e.target.closest('[data-timeline]')){on=true;go(e);e.preventDefault()}});
 addEventListener('pointermove',e=>{if(on)go(e)});addEventListener('pointerup',()=>on=false);
}
