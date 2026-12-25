// 战前、战斗中、打完，三种状态共用一副骨架：两边的铭牌、两条、棋盘始终在同一处
const state={scene:query.get('scene')||'before',flag:query.get('flag')||'off',axis:query.get('axis')||'off',report:query.get('report')||'on',verdict:query.get('verdict')||'on'};
toolbar([[['scene','before','战前'],['scene','many','战前 · 动作多'],['scene','big','战前 · 对手棋盘更大'],['scene','fight','战斗中'],['scene','win','打赢'],['scene','lose','打输']],[['flag','off','开战 · 不用旗'],['flag','on','用旗'],['axis','on','中轴线 · 开'],['axis','off','关']],[['report','on','打完放大 · 开'],['report','off','关'],['verdict','on','评价 · 开'],['verdict','off','关']]]);
let f,t,playing,speed=1;
// 战报：null 收着，'grow' 正在向两边展开，'open' 已展开
let report=null,growing=0;
const SCENES={before:[2,0],many:[2,0],big:[3,0],fight:[2,5.4],win:[2,99],lose:[3,99]};
function enter(){const [i,at]=SCENES[state.scene];f=fights[i];t=Math.min(at,f.dur);playing=false;modal=null;report=null;clearTimeout(growing);if(t>=f.dur&&!before())finish();else render()}
// 打完先停一下，看清最后一击，再从中间那一栏向两边展开
function finish(){t=f.dur;playing=false;report=null;render();clearTimeout(growing);if(state.report==='on')growing=setTimeout(()=>{report='grow';render();growing=setTimeout(()=>{report='open'},500)},650)}
function jump(at){clearTimeout(growing);t=at;playing=false;report=null;render()}
const before=()=>['before','many','big'].includes(state.scene);
// 两边用同一个格子大小，按大的那块棋盘定
const cell=()=>Math.min(60,...f.boards.map(b=>Math.floor(Math.min(478/b.size[0],372/b.size[1]))));
const loot=[['rope_coil','麻绳卷'],['whetstone','磨刀石']];
function side(s){
 const over=t>=f.dur&&!before(),down=over&&(f.win?s===1:s===0);
 const look=uid=>({veil:before()?0:down?0:veilOf(f,t,uid)});
 const bark=s===1&&!before()?said():'';
 const stats=s===0?['耐力 −10.9 / 秒','DPS 40.7','负重 40 / 48']:state.scene==='big'?['耐力 −9.4 / 秒','DPS 28.8','特殊能力 无']:['耐力 −17 / 秒','DPS 37.2','特殊能力 无'];
 return `<section class="panel side ${down?'down':''}">${plate(f,s,bark)}${bars(f,before()?-1:t,s)}
 ${before()?`<div class="stats">${stats.map(x=>`<span>${x}</span>`).join('')}${s?'<button data-say="详细" data-text="棋盘上每个图标的说明，和现在【详细】展开的是同一段字。">详细</button>':''}</div>`:chips(f,t,s)}${before()?'':floats(s)}
 <div class="field">${boardHtml(f.boards[s],f.defs,{cell:cell(),look,side:s})}</div></section>`;
}
const ground=()=>`<div class="ground">${loot.map(([id,n])=>`<span data-tip="${n}">${pic('items/'+id,36)}</span>`).join('')}</div>`;
// 气泡贴着对手的铭牌，在名字右边。战报展开后跟到战报上的铭牌
const said=()=>t>=f.dur?`<span class="speech">${f.win?'吱…………':'哼。'}</span>`:f.foe==='tusk_boar'&&t>4.9&&t<7.5?'<span class="speech">呼哧……呼哧……</span>':'';
const first=(rows,test)=>rows.find(test);
function guess(){
 const mine=first(f.fire,r=>r[1]===0),foe=first(f.fire,r=>r[1]===1),hurt=first(f.dmg,r=>r[1]===0&&r[3]>0),short=first(f.miss,r=>r[1]===0&&r[0]<=4);
 const row=(n,r,x='')=>`<dt>${n}</dt><dd>${r?r[0].toFixed(1)+' 秒'+x:'前 4 秒未见'}</dd>`;
 return `<section class="panel"><h3>前 4 秒 · 估算</h3><dl class="guess">${row('敌方首动',foe)}${row('我方首动',mine)}${row('首次缺耐',short)}${row('首次掉血',hurt,`　<span class="bad">扣 ${hurt[3]}</span>`)}</dl></section>`;
}
// 动作按按下去的后果分三处：不打了在左，开打在正中，先准备、不开打的在右。◆ 是要耗一次随机应变
const ACTS={
 before:{away:['退回'],go:['偷袭 ×3'],prep:[]},
 many:{away:['逃跑 60%◆','趁乱脱身 35%','抛包脱身','用烟雾弹 ×1'],go:['偷袭◆','抢先一步◆','假退迎战'],prep:['偷取 45%◆','借明','让手','急救包 ×2'],pool:'3 / 3'}};
ACTS.big=ACTS.before;
const key=(n,cls='')=>`<button data-act="${n.replace('◆','')}" class="${cls}">${n.replace('◆','')}${n.includes('◆')?'<em>◆</em>':''}</button>`;
const starts=()=>ACTS[state.scene].go;
function opening(){
 const a=ACTS[state.scene];
 return `${guess()}<section class="panel"><h3>地上</h3>${ground()}</section><section class="panel starts">${a.pool?`<p><em>◆</em>随机应变<b>${a.pool}</b></p>`:''}${a.go.map(n=>key(n)).join('')}</section>`;
}
function readyDeck(){
 const a=ACTS[state.scene];
 const go=state.flag==='on'?`<button class="flagkey" data-start aria-label="开战"><img src="${A}ui/battle/fight.png" alt="开战"></button>`:'<button class="primary" data-start>开战</button>';
 return `<div class="split"><section class="panel">${a.away.map(n=>key(n)).join('')}</section><div class="go">${go}</div><section class="panel ${a.prep.length?'':'bare'}">${a.prep.map(n=>key(n)).join('')}</section></div>`;
}
function meter(){
 const rows=dealt(f,t,0),all=sum(rows);
 return `<section class="panel"><h3>伤害统计<i></i><b>${all}</b><small>每秒 ${(all/Math.max(t,.1)).toFixed(1)}</small></h3><div class="meter">${rows.slice(0,5).map(([n,v])=>`<div><span>${n}</span><b>${v}</b><small>${pct(v,all)}</small><s style="--p:${pct(v,all)}"></s></div>`).join('')||'<small>还没有造成伤害</small>'}</div></section>`;
}
function log(){
 const rows=f.lines.filter(l=>l[0]<=t&&l[1]!=='report').slice(-40);
 return `<section class="panel"><h3>战记</h3><div class="log scroll" data-log>${rows.map(l=>`<p><time>${l[0].toFixed(1)}</time><span>${l[4]}</span></p>`).join('')}</div></section>`;
}
// 浮动数字：和游戏一样落在挨打那一边的面板里，横向错开，往上飘着淡掉
function floats(s){
 if(t>=f.dur&&report)return '';
 return f.dmg.filter(d=>d[1]===s&&d[3]>0&&d[0]<=t&&d[0]>t-1.2).slice(-6).map((d,i)=>{const age=(t-d[0])/1.2;return `<span class="float ${d[4]}" style="left:${60+(d[0]*97+i*83)%370}px;top:${96-age*42}px;opacity:${Math.min(1,(1-age)*1.4).toFixed(2)};font-size:${d[3]>=10?25:19}px">−${d[3]}</span>`}).join('');
}
// 简短评价：只照这一场的数说，好话在前，最多两句。可以单独关掉
function verdict(){
 const [mh]=f.max[0],hp=now(f,f.dur,0,'hp'),left=now(f,f.dur,1,'hp')/f.max[1][0],rows=dealt(f,f.dur,0),top=rows[0],share=top?top[1]/sum(rows):0,out=[];
 if(f.win){
  if(hp===mh)out.push('毫发无伤。');else if(hp/mh<=.1)out.push('险胜。');else if(f.dur<=5)out.push('干净利落。');
 }else if(left<=.2)out.push('就差一口气。');
 if(share>=.5)out.push(`${top[0]}挑了大梁。`);
 const w=waits(f,f.dur,0),slow=Object.entries(w).sort((a,b)=>b[1]-a[1])[0];
 if(slow&&slow[1]>=1)out.push(`${nameOf(f,+slow[0])}老在等耐力。`);
 if(!f.win&&left>.5)out.push('差距不小。');
 return out.slice(0,2).join('');
}
// 一边一张明细，正好盖在那一边的棋盘上
function detail(s){
 const rows=dealt(f,f.dur,s),all=sum(rows),w=waits(f,f.dur,s),shots={};
 for(const [at,side,uid] of f.fire)if(side===s)(shots[uid]??=new Set()).add(at);
 const total=(ids,m)=>ids.reduce((a,u)=>a+m(u),0);
 const hits=f.dmg.filter(d=>d[1]!==s&&d[3]>0),top=hits.reduce((a,b)=>b[3]>a[3]?b:a,hits[0]);
 const art=ids=>{const it=ids.length&&f.boards[s].items.find(i=>i[0]===ids[0]);return it&&!NOPIC.has(it[1])?pic('items/'+it[1],30):'<span></span>'};
 const wait=ids=>Math.max(0,...ids.map(u=>w[u]||0));
 const list=rows.slice(0,7).map(([n,v,ids])=>`<div class="row">${art(ids)}<span>${n}</span><b>${v}</b><small>${pct(v,all)}</small><span class="num">${ids.length?total(ids,u=>shots[u]?.size||0):'—'}</span><span class="num ${wait(ids)>=1?'bad':''}">${wait(ids)>.05?wait(ids).toFixed(1):'—'}</span><s style="--p:${v/rows[0][1]*100}%"></s></div>`).join('');
 const line=key=>{let d='M0 4',max=f.max[s][key==='hp'?0:1];for(const r of f.res)if(r[1]===s&&r[2]===key)d+=`H${(r[0]/f.dur*1000).toFixed(0)}V${(66-62*r[3]/max).toFixed(1)}`;return d+'H1000'};
 return `<section class="panel detail">${plate(f,s,s?said():'')}
 <div class="sums"><div><small>造成伤害</small><b>${all}</b></div><div><small>每秒</small><b>${(all/f.dur).toFixed(1)}</b></div><div><small>最重的一下</small><b>${top?top[3]:0}</b></div><div><small>剩余生命</small><b>${now(f,f.dur,s,'hp')}</b></div></div>
 <div class="table scroll"><div class="row head"><span></span><span></span><span>伤害</span><span>占比</span><span>出手</span><span>等耐力（秒）</span></div>${list}</div>
 <svg class="life" viewBox="0 0 1000 70" preserveAspectRatio="none" aria-label="生命和耐力"><path d="${line('stamina')}" stroke="#c59a45"/><path d="${line('hp')}" stroke="#b8574a"/></svg></section>`;
}
function reportHtml(){
 const v=state.verdict==='on'?verdict():'';
 return `<div class="report ${report==='grow'?'grow':''}">${detail(0)}<div class="mid">${v?`<section class="panel verdict"><p>${v}</p></section>`:''}${log()}</div>${detail(1)}</div>`;
}
function deck(){
 if(before())return readyDeck();
 const over=t>=f.dur;
 return `<section class="panel deck"><div class="line"><button data-play>${over?'重播':playing?'暂停':'播放'}</button>${timeline(f,t)}<span class="num">${t.toFixed(1)} / ${f.dur} 秒</span><button data-speed data-tip="倍速">${speed}×</button><button data-skip ${over?'disabled':''}>跳过</button></div>
 <div class="after"><div class="facts">${over?f.facts.map((x,i)=>`<button data-fact="${i}" data-tip="点一下，在战记里看这几下">${factText(f,x)}</button>`).join(''):''}</div>${over?`<button class="flagkey" data-say="继续" data-text="${f.win?'去战利品。':'这一局结束，去结算。'}" aria-label="继续"><img src="${A}ui/battle/continue_${f.win?'win':'lose'}.png" alt="继续"></button><div class="line end"><button data-report>${report?'看棋盘':'看战报'}</button><a class="btn" href="replay.html?fight=${fights.indexOf(f)}">回放</a></div>`:''}</div></section>`;
}
function render(){
 markToolbar(state);
 const b=before();
 draw(hud({life:state.scene==='lose'?0:3,level:4})+`<article class="duel ${state.axis==='on'?'axis':''}">${side(0)}<div class="mid ${b?'plan':''}">${b?opening():meter()+log()}</div>${side(1)}${deck()}${report?reportHtml():''}</article>`);
 app.querySelectorAll('[data-log]').forEach(l=>l.scrollTop=l.scrollHeight);
}
document.addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.set){state[d.set]=d.value;if(d.set==='axis'||d.set==='flag')render();else if(d.set==='verdict'&&report){report='open';render()}else enter()}
 else if('start' in d||(d.act&&starts().some(n=>n.replace('◆','')===d.act))){{const i=state.scene==='big'?3:2;state.scene='fight';enter();f=fights[i]}t=0;playing=true;render()}
 else if(d.act)say(d.act,ACTS[state.scene].away.some(n=>n.replace('◆','')===d.act)?'这一场不打了。':'做完还停在这一页。');
 else if('play' in d){clearTimeout(growing);report=null;if(t>=f.dur){t=0;playing=true}else playing=!playing;render()}
 else if('speed' in d){speed=speed===4?1:speed*2;render()}
 else if('skip' in d)finish();
 else if('report' in d){clearTimeout(growing);report=report?null:'grow';render()}
 else if(d.fact)jump(f.facts[d.fact][3]);
});
bindTimeline(()=>f,jump);
setInterval(()=>{if(!playing||modal)return;t=Math.min(f.dur,t+.1*speed);if(t>=f.dur)finish();else render()},100);
enter();fit();
