// 三栏：哪一场、场面、战记。「看看这一场」不另开窗，三样数直接画在同一副棋盘上
const state={fight:+(query.get('fight')??2),view:query.get('view')||'play',side:'all',kind:null,only:null};
toolbar([fights.map((f,i)=>['fight',i,`${f.name} · ${f.win?'胜':'败'}`])]);
let t=+(query.get('t')??0),playing=false,speed=1;
const f=()=>fights[state.fight];
if(!query.has('t'))t=f().dur;
const VIEWS=[['play','回放'],['power','出力'],['wait','等耐力']];
const KINDS=[['damage','伤害'],['status','状态'],['dot','跳伤'],['fade','消失'],['reaction','反应'],['heal','治疗'],['other','其他']];
const kindOf=k=>KINDS.some(x=>x[0]===k)?k:'other';
const cell=()=>Math.min(48,...f().boards.map(b=>Math.floor(Math.min(338/b.size[0],290/b.size[1]))));
function half(s){
 const g=f(),power=perItem(g,t,s),most=Math.max(1,...Object.values(power)),wait=waits(g,t,s),long=Math.max(.1,...Object.values(wait));
 const look=uid=>{
  const cls=(state.only===uid?'picked ':'');
  if(state.view==='play')return {veil:t>=g.dur?0:veilOf(g,t,uid),cls};
  if(state.view==='power')return power[uid]?{fill:power[uid]/most,tag:power[uid],cls}:{cls:cls+'dim'};
  return wait[uid]>.05?{fill:wait[uid]/long,tag:wait[uid].toFixed(1)+' 秒',cls}:{cls:cls+'dim'};
 };
 return `<section class="half">${plate(g,s)}${bars(g,t,s)}${chips(g,t,s)}<div class="place">${boardHtml(g.boards[s],g.defs,{cell:cell(),look,side:s})}</div></section>`;
}
// 两边生命各一条线，点哪里就跳到那一刻
function graph(){
 const g=f(),line=s=>{let y=86,out=`M0 6`;y=6;for(const r of g.res){if(r[1]!==s||r[2]!=='hp')continue;const x=r[0]/g.dur*1000;out+=`H${x.toFixed(1)}`;y=86-80*r[3]/g.max[s][0];out+=`V${y.toFixed(1)}`}return out+'H1000'};
 return `<div class="graph-wrap" data-timeline><svg class="graph" viewBox="0 0 1000 92" preserveAspectRatio="none" aria-label="两边的生命"><path d="${line(1)}" fill="none" stroke="#b8574a" stroke-width="2.5" vector-effect="non-scaling-stroke"/><path d="${line(0)}" fill="none" stroke="#45856b" stroke-width="2.5" vector-effect="non-scaling-stroke"/></svg><u style="left:${t/g.dur*100}%"></u></div>`;
}
const passes=l=>(state.side==='all'||l[2]===+state.side)&&(!state.kind||kindOf(l[1])===state.kind)&&(!state.only||l[3]===state.only);
function story(){
 const g=f(),all=g.lines.filter(l=>l[1]!=='report'),rows=all.filter(passes);
 let cur=-1;rows.forEach((l,i)=>{if(l[0]<=t+.001)cur=i});
 const has=new Set(all.map(l=>kindOf(l[1])));
 const b=(k,v,n,on)=>`<button data-filter="${k}" data-value="${v}" class="${on?'active':''}">${n}</button>`;
 return `<section class="panel story"><div class="facts">${g.facts.map((x,i)=>`<button data-fact="${i}">${factText(g,x)}</button>`).join('')}</div>
 <div class="filters">${b('side','all','两方',state.side==='all')}${b('side','0','我',state.side==='0')}${b('side','1','对手',state.side==='1')}</div>
 <div class="filters">${KINDS.filter(k=>has.has(k[0])).map(([k,n])=>b('kind',k,n,state.kind===k)).join('')}${state.only?`<button data-filter="only" data-value="" class="active">${nameOf(g,state.only)}　×</button>`:''}</div>
 <div class="log scroll" data-log>${rows.map((l,i)=>`<p data-at="${l[0]}" class="${i===cur?'at':l[0]>t?'later':''}"><time>${l[0].toFixed(1)}</time><span>${l[4]}</span></p>`).join('')}</div></section>`;
}
function render(){
 markToolbar(state);
 const g=f(),over=t>=g.dur;
 draw(`<header><h1>本局回放</h1><span></span><div class="line end"><button data-say="关闭" aria-label="关闭">×</button></div></header>
 <article class="book"><section class="panel list scroll">${fights.map((x,i)=>`<button data-set="fight" data-value="${i}" class="${i===state.fight?'active':''}">${pic(face(x,1),44)}<strong>${x.name}</strong><small>第 ${x.step} 步 <b class="${x.win?'good':'bad'}">${x.win?'胜':'败'}</b> ${x.dur} 秒</small></button>`).join('')}</section>
 <section class="panel show"><div class="views">${VIEWS.map(([k,n])=>`<button data-view="${k}" class="${state.view===k?'active':''}">${n}</button>`).join('')}</div><div class="both">${half(0)}${half(1)}</div>${graph()}
 <div class="line"><button data-play>${over?'重播':playing?'暂停':'播放'}</button>${timeline(g,t)}<span class="num">${t.toFixed(1)} / ${g.dur} 秒</span><button data-speed data-tip="倍速">${speed}×</button></div></section>${story()}</article>`);
 const l=app.querySelector('[data-log]'),at=l?.querySelector('.at');if(at)l.scrollTop=at.offsetTop-l.offsetTop-l.clientHeight/2;
}
document.addEventListener('click',e=>{
 const p=e.target.closest('[data-at]');if(p){t=+p.dataset.at;playing=false;render();return}
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.set){state.fight=+d.value;state.only=null;state.kind=null;t=f().dur;playing=false;render()}
 else if(d.view){state.view=d.view;render()}
 else if(d.filter==='side'){state.side=d.value;render()}
 else if(d.filter==='kind'){state.kind=state.kind===d.value?null:d.value;render()}
 else if(d.filter==='only'){state.only=null;render()}
 else if(d.uid){const u=+d.uid;state.only=state.only===u?null:u;render()}
 else if(d.fact){const x=f().facts[d.fact];t=x[3];state.only=x[1];playing=false;render()}
 else if('play' in d){if(t>=f().dur){t=0;playing=true;state.view='play'}else playing=!playing;render()}
 else if('speed' in d){speed=speed===4?1:speed*2;render()}
});
bindTimeline(f,v=>{t=v;playing=false;render()});
setInterval(()=>{if(!playing||modal)return;t=Math.min(f().dur,t+.1*speed);if(t>=f().dur)playing=false;render()},100);
render();fit();
