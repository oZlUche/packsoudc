// Achievement layout prototype. Only the first seven definitions come from the game.
const awardGroups=['出征与撤离','战斗','道具收集','基地发展'];
const awardStates=['进行中','未解锁','已解锁'];
const awardViews=['分类与表格','状态与分组','状态并排'];
const actualAwards=[
 ['第一次回来','成功撤离 1 次',0,1,1,'战锤','warhammer'],
 ['老手','累计成功撤离 3 次',0,2,3,'秘银附魔长剑','mithril_sword'],
 ['满载而归','单局带出至少价值 300 币的物品',0,240,300,'进阶一'],
 ['直捣核心','击败 1 次核心首领',1,0,1,'灰白色的金属碎片','pale_shard'],
 ['收藏家','点亮 10 种不同的道具',2,7,10],
 ['看得更远','获得望远镜',2,1,1],
 ['屡败屡战','累计战败 3 次',0,2,3,null,null,true]
];
const extraAwards=[
 ['带回补给','成功撤离 2 次',0,2,2],['常客','累计成功撤离 5 次',0,2,5],['归途熟客','累计成功撤离 10 次',0,2,10],['深入险境','从进阶难度撤离 1 次',0,0,1],['有备而归','单局带出至少价值 500 币的物品',0,240,500],['长途跋涉','累计完成 15 次出征',0,4,15],
 ['初试锋芒','赢得 3 场战斗',1,3,3],['稳住阵脚','赢得 10 场战斗',1,9,10],['连战连捷','赢得 20 场战斗',1,9,20],['精英猎手','击败 5 名精英敌人',1,2,5],['核心终结者','击败 3 次核心首领',1,0,3],['再闯难关','在进阶难度击败核心首领',1,0,1],
 ['辨认物资','点亮 5 种不同的道具',2,5,5],['搜罗百物','点亮 25 种不同的道具',2,7,25],['大收藏家','点亮 50 种不同的道具',2,7,50],['兵器见习','点亮 5 种武器',2,3,5],['药柜一角','点亮 5 种药剂',2,1,5],['红色藏品','点亮 1 件神话道具',2,0,1],
 ['初次开炉','打造 1 件装备',3,1,1],['熟练工匠','打造 10 件装备',3,2,10],['规划先行','升级 1 项科技',3,1,1],['长期投资','升级 5 项科技',3,1,5],['第一季收成','收获 8 份作物',3,3,8],['配方研究','完成 5 次炼金',3,0,5]
];
const awardVariants=['A','B','C'];
const presetVariant=awardVariants.indexOf(new URLSearchParams(location.search).get('variant'));
let awardVariant=Math.max(0,presetVariant),awardGroup=-1,awardState=-1,awardSample='live';
function awardEntries(){
 const rows=awardSample==='many'?actualAwards.concat(extraAwards):actualAwards;
 return rows.map(([name,condition,group,count,goal,reward,icon,hidden])=>{
  const progress=empty?0:count;
  if(hidden&&progress<goal)return {name:'？？？',group,state:1,hidden:true};
  return {name,condition,group,progress,goal,reward,icon,state:progress>=goal?2:progress?0:1};
 });
}
function awardButton(dataset,value,name,active){
 return `<button data-aw-${dataset}="${value}" class="${active?'active':''}" aria-pressed="${active}">${name}</button>`;
}
function awardProgress(item){
 if(item.hidden)return '<span class="aw-muted">—</span>';
 const done=item.state===2;
 const binary=item.goal===1;
 return `<div class="aw-progress"><div class="aw-progress-head"><b>${awardStates[item.state]}</b>${binary?'':`<span>${item.progress} / ${item.goal}</span>`}</div>${binary||done?'':`<progress value="${item.progress}" max="${item.goal}" aria-label="${item.name}的进度"></progress>`}</div>`;
}
function awardReward(item){
 if(item.hidden)return '<span class="aw-muted">—</span>';
 const reward=item.reward||'成就徽章';
 const imageMarkup=item.icon?image(item.icon):'';
 return `<div class="aw-reward">${imageMarkup}<div><b>${reward}</b>${item.reward?`<small>${item.state===2?'已开放':'完成后解锁'}</small>`:''}</div></div>`;
}
function awardRow(item,compact=false){
 return `<div class="aw-row aw-state-${item.state} ${compact?'aw-compact':''}"><div class="aw-goal"><b>${item.name}</b><small>${item.hidden?'隐藏成就':item.condition}</small></div>${awardProgress(item)}${awardReward(item)}</div>`;
}
function awardOrder(a,b){
 return a.state-b.state||(b.progress/b.goal||0)-(a.progress/a.goal||0);
}
function achievements(){
 const all=awardEntries();
 const groupList=all.filter(item=>awardGroup<0||item.group===awardGroup);
 const list=groupList.filter(item=>awardState<0||item.state===awardState).sort(awardOrder);
 const count=group=>all.filter(item=>group<0||group===item.group).length;
 const statusCount=state=>groupList.filter(item=>state<0||state===item.state).length;
 const categories=['全部分类',...awardGroups].map((name,i)=>awardButton('group',i-1,`${name}<span>${count(i-1)}</span>`,i-1===awardGroup)).join('');
 const statuses=['全部状态',...awardStates].map((name,i)=>awardButton('state',i-1,`${name} <span>${statusCount(i-1)}</span>`,i-1===awardState)).join('');
 const heading=`<div class="line aw-heading"><h2>已解锁 ${all.filter(item=>item.state===2).length} / ${all.length}</h2>${awardSample==='many'?'<small>扩展示例</small>':''}<i></i>${awardVariant===0?statuses:''}</div>`;
 const zero='<p class="aw-none">暂无符合条件的成就</p>';
 if(awardVariant===2){
  return `<article class="awards aw-columns">${heading}<nav class="aw-category-strip" aria-label="成就分类">${categories}</nav><div class="aw-lanes">${awardStates.map((name,i)=>`<section class="aw-lane"><h2>${name} <small>${statusCount(i)}</small></h2><div class="scroll">${groupList.filter(item=>item.state===i).sort(awardOrder).map(item=>awardRow(item,true)).join('')||zero}</div></section>`).join('')}</div></article>`;
 }
 if(awardVariant===1){
  const blocks=awardGroups.map((name,i)=>{
   const rows=list.filter(item=>item.group===i);
   if(!rows.length)return '';
   return `<div class="aw-block"><h3>${name} <small>${rows.length}</small></h3>${rows.map(item=>awardRow(item)).join('')}</div>`;
  }).join('');
  return `<article class="awards aw-groups">${heading}<nav aria-label="成就状态">${statuses}</nav><section class="scroll aw-group-list">${blocks||zero}</section></article>`;
 }
 return `<article class="awards aw-table">${heading}<section class="aw-menu"><h2>分类</h2>${categories}</section>
  <section class="aw-table-main"><div class="aw-row aw-table-title"><b>成就与条件</b><b>状态与进度</b><b>奖励</b></div><div class="scroll aw-table-list">${list.map(item=>awardRow(item)).join('')||zero}</div></section></article>`;
}
function awardStateKey(){return [awardVariant,awardGroup,awardState,awardSample].join(':');}
function updateAwardControls(){
 const controls=$('award-controls');
 controls.hidden=view!==3;
 if(controls.hidden)return;
 controls.querySelector('output').textContent=awardVariants[awardVariant]+' · '+awardViews[awardVariant];
 controls.querySelectorAll('[data-aw-sample]').forEach(button=>button.classList.toggle('active',awardSample===button.dataset.awSample));
}
function awardActions(data){
 if(data.awVariant!=null){
  awardVariant=(awardVariant+Number(data.awVariant)+awardVariants.length)%awardVariants.length;
  awardGroup=-1;awardState=-1;
  const address=new URL(location.href);
  address.searchParams.set('variant',awardVariants[awardVariant]);
  address.hash='achievements';
  try{history.replaceState(null,'',address);}catch{}
 }else if(data.awSample){
  awardSample=data.awSample;awardGroup=-1;awardState=-1;
 }else if(data.awGroup!=null)awardGroup=Number(data.awGroup);
 else if(data.awState!=null)awardState=Number(data.awState);
 else return false;
 render();
 const focus=data.awGroup!=null?`[data-aw-group="${awardGroup}"]`:data.awState!=null?`[data-aw-state="${awardState}"]`:null;
 if(focus)document.querySelector(focus)?.focus();
 return true;
}
