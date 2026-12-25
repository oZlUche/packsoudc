// 分数从哪来就写在哪：账按总分的四项分组，小计加起来就是总分
const state={scene:query.get('scene')||'win'};
toolbar([[['scene','win','撤离成功'],['scene','lose','战败'],['scene','full','内容最多']]]);
const WIN={title:'撤离成功',ledger:[
 ['战利',435,[['带出的东西','12 件'],['最高稀有度','稀有'],['带出金币',coin+' 340']]],
 ['战绩',200,[['击败的敌人',4],['击败的精英',1],['击败的首领',0],['打输的仗',0]]],
 ['探索',193,[['走过的点',14],['走了多少步',18],['翻过的搜索点',6],['合成',2],['图鉴新点亮',5]]],
 ['成长',180,[['等级',7]]]],insight:1};
const LOSE={title:'战败',ledger:[
 ['战利',0,[['带出的东西','2 件'],['带出金币',coin+' 0']]],
 ['战绩',175,[['击败的敌人',3],['击败的精英',1],['击败的首领',0],['打输的仗',1]]],
 ['探索',118,[['走过的点',9],['走了多少步',14],['翻过的搜索点',4],['合成',1],['图鉴新点亮',3]]],
 ['成长',120,[['等级',5]]]],insight:0};
const FEATS=[['第一次回来','成功撤离一次。'],['满载而归','一局带出总价值至少 300 币的物品，解锁难度加点。'],['看得更远','获得望远镜。']];
const JOBS=[['提交路标',5,5],['每块空地画一笔',2,4]];
const total=r=>r.ledger.reduce((a,g)=>a+g[1],0);
const defs={knife:['匕首',0],rope_coil:['麻绳卷',0]};
const safe={size:[3,2],items:[[901,'knife',0,0,0,['1','1']],[902,'rope_coil',1,0,0,['1']]]};
const ledger=r=>`<section class="panel ledger"><div class="scroll">${r.ledger.map(([n,v,rows])=>`<h3>${n}<b>${v}</b></h3>${rows.map(([k,x])=>`<p class="${x===0?'none':''}"><span>${k}</span><b>${x}</b></p>`).join('')}`).join('')}</div><div class="total"><h2>总分</h2><b>${total(r)}</b></div></section>`;
function haul(lost){
 const f=fights[lost?3:0],hits=f.dmg.filter(d=>d[1]===0&&d[2]),top=hits.reduce((a,b)=>b[3]>a[3]?b:a);
 const head=lost?`<div class="why">${pic(face(f,1),54)}<div><h2>输在哪</h2><p>${f.name}　最重的一下　${nameOf(f,top[2])}　<b class="bad">${top[3]}</b></p></div><a class="btn" href="replay.html?fight=3&view=power">看看这一场</a></div>`:`<h2>带回来的</h2>`;
 return `<section class="panel haul ${lost?'gone':''}">${head}<div class="place">${boardHtml(f.boards[0],f.defs,{cell:lost?48:54})}</div>
 <div class="pair"><div><h3>${lost?'保住的':'保险箱'}</h3></div>${boardHtml(safe,defs,{cell:44})}</div></section>`;
}
function right(r,full){
 const n=total(r),at=v=>Math.min(100,v/2000*100);
 const jobs=full?[...JOBS,['沿山脊画一遍',1,3]]:JOBS;
 const notes=[];
 if(r.title!=='战败')notes.push(`<section><h3>成就</h3>${FEATS.map(([a,b])=>`<strong>${a}</strong><p>${b}</p>`).join('')}</section>`);
 if(full)notes.push('<section><h3>后来怎么样了</h3><p>（撤离时才知道结果的那件事，一两句。）</p></section>','<section><h3>守住的规矩</h3><p>（这一局守住的那一条。）</p></section>','<section><h3>搬回来的大件</h3><p>（哪一件，换了多少钱。）</p></section>');
 return `<div class="right"><section class="panel"><h3>见识<b class="${r.insight?'good':'muted'}">+${r.insight}</b></h3><div class="ruler"><span class="now" style="width:${at(n)}%"></span>${[1000,2000].map(g=>`<em class="${n>=g?'hit':''}" style="left:${at(g)}%"></em><small style="left:${at(g)}%">${g}</small>`).join('')}</div>
 <h3 style="margin-top:14px">委托</h3>${jobs.map(([n,a,b])=>`<div class="job ${a>=b?'done':''}"><span>${n}</span><b>${a>=b?'已完成':a+' / '+b}</b></div>`).join('')}</section>
 ${notes.length?`<section class="panel notes scroll">${notes.join('')}</section>`:'<span></span>'}</div>`;
}
function render(){
 markToolbar(state);
 const lost=state.scene==='lose',full=state.scene==='full',r=lost?LOSE:WIN;
 draw(`<header><h1 class="${lost?'bad':''}">${r.title}</h1><div class="stage"><span class="on">1　结算</span>—<span>2　置入仓库</span></div><i></i></header>
 <article class="settle">${ledger(r)}${haul(lost)}${right(r,full)}<div class="end-row"><a class="btn" href="replay.html">回放</a>${full?'<button data-say="做成雕像">做成雕像</button><button data-say="闭展">闭展</button>':''}<i></i><a class="btn primary" href="warehouse.html">继续</a></div></article>`);
}
document.addEventListener('click',e=>{const b=e.target.closest('[data-set]');if(b){state.scene=b.dataset.value;modal=null;render()}});
render();fit();
