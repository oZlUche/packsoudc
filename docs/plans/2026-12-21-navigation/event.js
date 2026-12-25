// 每个选项一行：编号、做什么、付什么、得什么，各占一列。只写现在选项文字里已经告诉玩家的
const state={scene:query.get('scene')||'altar'};
toolbar([[['scene','altar','祭坛'],['scene','doll','投币人偶 · 没有插图'],['scene','result','人偶 · 结果'],['scene','extract','撤离点']]]);
// 没定下是哪一件的只写类别，不画图标，免得看着像已经定了
const pay=(html,cls='cost')=>`<span class="${cls}">${html}</span>`;
const DOLL='铁皮柜台后坐着一只人偶，胸口有道投币口。牌子上写着「先付钱」，字迹被人划掉，又描了回去。';
const SCENES={
 altar:{name:'祭坛',art:'altar',text:'石台中央刻着一枚掌印。指缝里积满了灰，掌心却磨得发亮。',options:[
  ['献上棋盘上最值钱的一件',pay(pic('items/shortsword',30)+'制式短剑'),'<span>纸符 ×2</span>'],
  ['用匕首撬开石缝',pay(pic('items/knife',30)+'缺匕首','lack'),'',true],
  ['砸了它','',''],['离开','','']]},
 doll:{name:'投币人偶',node:'event',text:DOLL,options:[
  ['投币',pay(coin+'20'),'<span>机关零件 ×2</span>'],
  ['撬它的钱箱',pay(pic('nodes/battle',30,'icon node')+'打一场'),''],['离开','','']]},
 result:{name:'投币人偶',node:'event',text:'人偶咔哒一声低头，从柜台下推出齿轮臂。',got:true},
 extract:{name:'撤离点',art:'extract',text:'接应的人就在前面。撤离后，本局结束。棋盘上的道具可以存进仓库，包回包架，剩下的钱也能带走。地上的东西留在这里。',options:[
  ['撤离','',''],['再看看','',''],['托付','','']],go:{0:'result.html'}},
};
function render(){
 markToolbar(state);
 const s=SCENES[state.scene];
 const tools=`<button data-say="整理背包">整理背包<small>　B</small></button>`;
 const body=s.got
  ?`<div class="got"><div class="cost">${coin}<span>−20</span></div>${[0,1].map(()=>`<div><span class="slot r1">${pic('items/gear_arm',42)}</span><span>齿轮臂</span></div>`).join('')}</div>`
  :`<div class="options">${s.options.some(o=>o[1]||o[2])?'<div class="head"><span></span><span></span><span>付出</span><span>得到</span></div>':''}${s.options.map(([n,cost,gain,locked],i)=>`<button class="option" data-choose="${i}" ${locked?'disabled':''}><span>${i+1}</span><strong>${n}</strong><span class="goods">${cost}</span><span class="goods">${gain}</span></button>`).join('')}</div>`;
 draw(hud({coin:s.got?65:85})+`<article class="page"><section class="panel art">${s.art?`<img class="full" src="${A}events/${s.art}.png" alt="">`:pic('nodes/'+s.node,180,'node')}</section>
 <section class="panel story"><h1>${s.name}</h1><p class="text">${s.text}</p>${body}<div class="tools">${tools}<i></i>${s.got?'<button class="primary" data-go="doll">都拿，继续</button>':''}</div></section></article>`);
}
function choose(i){
 const s=SCENES[state.scene];if(!s.options||!s.options[i]||s.options[i][3])return;
 if(s.go?.[i]){location.href=s.go[i];return}
 if(state.scene==='doll'&&i===0){state.scene='result';render();return}
 say(s.options[i][0]);
}
document.addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.set){state.scene=d.value;modal=null;render()}else if(d.go){state.scene=d.go;render()}else if(d.choose)choose(+d.choose);
});
document.addEventListener('keydown',e=>{if(!modal&&/^[1-9]$/.test(e.key))choose(e.key-1)});
render();fit();
