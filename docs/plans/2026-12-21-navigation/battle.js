// 战前、战斗中、打完，三种状态共用一副骨架：两边的铭牌、两条、棋盘始终在同一处
const state={scene:query.get('scene')||'before',layout:query.get('layout')||'mid'};
toolbar([[['layout','mid','A · 数据在中间'],['layout','rail','B · 数据在右侧']],[['scene','before','战前'],['scene','many','战前 · 动作多'],['scene','fight','战斗中'],['scene','win','打赢'],['scene','lose','打输']]]);
let f,t,playing,speed=1,picked=null;
const SCENES={before:[2,0],many:[2,0],fight:[2,5.4],win:[2,99],lose:[3,99]};
function enter(){const [i,at]=SCENES[state.scene];f=fights[i];t=Math.min(at,f.dur);playing=false;picked=null;modal=null;render()}
const before=()=>state.scene==='before'||state.scene==='many';
// 两边用同一个格子大小，按大的那块棋盘定
const cell=()=>Math.min(60,...f.boards.map(b=>Math.floor(Math.min(478/b.size[0],372/b.size[1]))));
const loot=[['rope_coil','麻绳卷'],['whetstone','磨刀石']];
function side(s){
 const over=t>=f.dur&&!before(),down=over&&(f.win?s===1:s===0);
 const look=uid=>({veil:before()?0:down?0:veilOf(f,t,uid)});
 const bark=over&&s===1?`<span class="speech">${f.win?'吱…………':'哼。'}</span>`:'';
 const stats=s===0?['耐力 −10.9 / 秒','DPS 40.7','负重 40 / 48']:['耐力 −17 / 秒','DPS 37.2','特殊能力 无'];
 const more=before()&&s===1?`<button data-say="详细" data-text="棋盘上每个图标的说明，和现在【详细】展开的是同一段字。">详细</button>`:bark;
 return `<section class="panel side ${down?'down':''}">${plate(f,s,more)}${bars(f,before()?-1:t,s)}
 ${before()?`<div class="stats">${stats.map(x=>`<span>${x}</span>`).join('')}</div>`:chips(f,t,s)}
 <div class="field">${boardHtml(f.boards[s],f.defs,{cell:cell(),look,side:s})}</div></section>`;
}
const ground=()=>`<small>地上</small><div class="ground">${loot.map(([id,n])=>`<span data-tip="${n}">${pic('items/'+id,36)}</span>`).join('')}</div>`;
const first=(rows,test)=>rows.find(test);
function guess(){
 const mine=first(f.fire,r=>r[1]===0),foe=first(f.fire,r=>r[1]===1),hurt=first(f.dmg,r=>r[1]===0&&r[3]>0),short=first(f.miss,r=>r[1]===0&&r[0]<=4);
 const row=(n,r,x='')=>`<dt>${n}</dt><dd>${r?r[0].toFixed(1)+' 秒'+x:'前 4 秒未见'}</dd>`;
 return `<section class="panel"><h3>前 4 秒 · 估算</h3><dl class="guess">${row('敌方首动',foe)}${row('我方首动',mine)}${row('首次缺耐',short)}${row('首次掉血',hurt,`　<span class="bad">扣 ${hurt[3]}</span>`)}</dl></section>`;
}
// 动作按「打」「不打」分两组，右边只写代价和次数
const ACTS={before:[['打',[['偷袭','剩 3 次']]]],many:[['打',[['偷袭','剩 3 次'],['抢先一步','随机应变 1'],['假退迎战',''],['偷取 45%','随机应变 1'],['烟雾弹','1 个']]],['不打',[['逃跑 60%','随机应变 1'],['抛包脱身','逃生袋']]]]};
function acts(){
 return `<section class="panel"><h3>动作</h3><div class="acts scroll">${ACTS[state.scene].map(([name,list])=>`${state.scene==='many'?`<h4>${name}</h4>`:''}${list.map(([n,c])=>`<button data-act="${n}" class="${picked===n?'active':''}">${n}<small>${c}</small></button>`).join('')}`).join('')}</div></section>`;
}
function meter(){
 const rows=dealt(f,t,0),all=sum(rows);
 return `<section class="panel"><h3>伤害统计<i></i><b>${all}</b><small>每秒 ${(all/Math.max(t,.1)).toFixed(1)}</small></h3><div class="meter">${rows.slice(0,5).map(([n,v])=>`<div><span>${n}</span><b>${v}</b><small>${pct(v,all)}</small><s style="--p:${pct(v,all)}"></s></div>`).join('')||'<small>还没有造成伤害</small>'}</div></section>`;
}
function log(){
 const rows=f.lines.filter(l=>l[0]<=t&&l[1]!=='report').slice(-40);
 return `<section class="panel"><h3>战记</h3><div class="log scroll" data-log>${rows.map(l=>`<p><time>${l[0].toFixed(1)}</time><span>${l[4]}</span></p>`).join('')}</div></section>`;
}
function deck(){
 if(before())return `<section class="panel deck calm"><div class="line"><button data-say="退回" data-text="退回上一个点，这一场留着。">退回</button><span style="width:14px"></span>${ground()}<i></i><button class="primary" data-start>${picked?picked.replace(/ \d+%/,'')+' · ':''}开战</button></div></section>`;
 const over=t>=f.dur;
 return `<section class="panel deck"><div class="line"><button data-play>${over?'重播':playing?'暂停':'播放'}</button>${timeline(f,t)}<span class="num">${t.toFixed(1)} / ${f.dur} 秒</span><button data-speed data-tip="倍速">${speed}×</button><button data-skip ${over?'disabled':''}>跳过</button></div>
 <div class="line"><div class="facts">${over?f.facts.map((x,i)=>`<button data-fact="${i}" data-tip="点一下，在战记里看这几下">${factText(f,x)}</button>`).join(''):''}</div><i></i>${over?`<a class="btn" href="replay.html?fight=${fights.indexOf(f)}">回放</a><button class="primary" data-say="继续" data-text="${f.win?'去战利品。':'这一局结束，去结算。'}">继续</button>`:''}</div></section>`;
}
function render(){
 markToolbar(state);
 const b=before();
 draw(hud({life:state.scene==='lose'?0:3,level:4})+`<article class="duel at-${state.layout}">${side(0)}<div class="mid">${b?guess()+acts():meter()+log()}</div>${side(1)}${deck()}</article>`);
 const l=app.querySelector('[data-log]');if(l)l.scrollTop=l.scrollHeight;
}
document.addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.set){state[d.set]=d.value;d.set==='scene'?enter():render()}
 else if(d.act){picked=picked===d.act?null:d.act;render()}
 else if('start' in d){state.scene='fight';enter();t=0;playing=true;render()}
 else if('play' in d){if(t>=f.dur){t=0;playing=true}else playing=!playing;render()}
 else if('speed' in d){speed=speed===4?1:speed*2;render()}
 else if('skip' in d){t=f.dur;playing=false;render()}
 else if(d.fact){t=f.facts[d.fact][3];playing=false;render()}
});
bindTimeline(()=>f,v=>{t=v;playing=false;render()});
setInterval(()=>{if(!playing||modal)return;t=Math.min(f.dur,t+.1*speed);if(t>=f.dur)playing=false;render()},100);
enter();fit();
