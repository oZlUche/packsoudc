const app=document.querySelector('#ui');
const nodes=[
 ['西侧废墙','spawn',9,49],['商队残棚','shop',17,28],['散落矿箱','search_mine',22,69],['断桥','junction',34,48],
 ['休息点','rest',31,20],['遗物箱','chest',39,72],['北侧撤离点','extract',48,10],['残垣伏兵','battle',49,33],
 ['旧祭坛','event',48,58],['南侧撤离点','extract',54,88],['补给商人','shop',61,20],['核心','core',64,47],
 ['残骸堆','search_remains',65,72],['精英岗哨','elite',77,30],['旧门楼','battle',83,55],['东侧撤离点','extract',91,76],
 ['林间岔路','junction',79,81],['符文废墟','search_runes',92,20],['托付点','safe',26,88],['旅人营火','rest',72,11],
 ['遗落物资','search_resource',89,39],['断柱小径','junction',12,80]
].map(([name,type,x,y],id)=>({name,type,x,y,id}));
const edges=[
 [0,1,1],[0,2,1],[0,3,2],[0,21,1],[1,4,1],[1,3,1],[2,3,1],[2,5,1],[2,18,1],[3,4,1],[3,7,1],[3,8,2],
 [4,6,1],[4,7,1],[5,8,1],[5,9,1],[5,18,1],[6,10,1],[7,10,1],[7,11,2],[7,8,1],[8,11,1],[8,12,1],
 [9,12,1],[9,16,2],[10,13,1],[10,19,1],[11,13,1],[11,14,2],[11,12,1],[12,16,1],[13,17,1],[13,19,1],
 [13,20,1],[14,15,1],[14,16,1],[14,20,1],[15,16,1],[17,20,1],[18,21,1]
];
const types={spawn:'起点',shop:'商店',search_mine:'搜索',search_remains:'搜索',search_runes:'搜索',search_resource:'搜索',junction:'路口',rest:'休息',extract:'撤离',battle:'战斗',event:'事件',chest:'宝箱',core:'核心',elite:'精英',safe:'托付'};
const actions={spawn:'查看当前位置',shop:'查看商品',search_mine:'开始搜索',search_remains:'开始搜索',search_runes:'开始搜索',search_resource:'开始搜索',rest:'休息',extract:'尝试撤离',event:'查看事件',chest:'打开宝箱',battle:'战前准备',core:'战前准备',elite:'战前准备',safe:'查看托付'};
const seenInitial=[0,1,2,3,4,7,8,10,11,12,13,14,16,19];
const params=new URLSearchParams(location.search);
let layout=params.get('layout')==='bottom'?'bottom':'side';
let scene=params.get('state')==='urgent'?'urgent':'normal',hover=null,selected=null,modal=null;
let current=3,time=18,vitality=5,load=38,visited=new Set(seenInitial);
function reset(id){
 scene=id;current=3;time=id==='urgent'?4:18;vitality=id==='urgent'?2:5;load=id==='urgent'?62:38;
 visited=new Set(seenInitial);hover=selected=modal=null;render();
}
function icon(type){return `<img src="../../../assets/nodes/${type}.png" alt="">`;}
function routeTo(id){
 if(id===current)return {points:[id],cost:0};
 const queue=[{points:[current],cost:0}], best=new Map([[current,0]]);
 while(queue.length){
  queue.sort((a,b)=>a.cost-b.cost);
  const route=queue.shift(),at=route.points.at(-1);
  if(at===id)return route;
  if(!visited.has(at))continue;
  for(const [a,b,cost] of edges){
   if(a!==at&&b!==at)continue;
   const near=a===at?b:a,newCost=route.cost+cost;
   if(best.has(near)&&best.get(near)<=newCost)continue;
   best.set(near,newCost);queue.push({points:[...route.points,near],cost:newCost});
  }
 }
 return null;
}
function routeHas(route,a,b){
 return !!route&&route.points.some((id,i)=>i>0&&((id===a&&route.points[i-1]===b)||(id===b&&route.points[i-1]===a)));
}
function status(){
 const warning=time<=5,burden=load>48*1.2;
 return `<header>
  <div class="hud-group"><button data-menu>菜单</button><div class="hud-reading ${vitality<=2?'warning':''}"><small>体力</small><b>${vitality}</b> / 8</div><div class="hud-reading"><small>金币</small><b>165</b></div></div>
  <div class="hud-reading hud-time ${warning?'warning':''}"><small>剩余倒计时</small><b>${time}</b> / 36<div class="time-track" aria-hidden="true"><span style="width:${time/36*100}%"></span></div></div>
  <div class="hud-group"><div class="hud-reading ${burden?'warning':''}"><small>负重${burden?' · 吃力':''}</small><b>${load}</b> / 48</div><button data-pack>背包</button></div></header>`;
}
function graph(){
 const links=edges.map(([a,b])=>`<span class="graph-edge" data-edge="${a},${b}" aria-hidden="true"></span>`).join('');
 const points=nodes.map(node=>`<button class="graph-node ${node.id===current?'current':''} ${visited.has(node.id)?'known':'blocked'}" style="left:${node.x}%;top:${node.y}%" data-node="${node.id}" aria-label="${node.name}，${types[node.type]}${node.id===current?'，当前位置':''}" aria-pressed="false">${icon(node.type)}</button>`).join('');
 const legend=['search_mine','shop','battle','rest','extract','core'].map(type=>`<span>${icon(type)}${types[type]}</span>`).join('');
 return `<section class="map-panel"><div class="line map-title"><h1>魔法废墟</h1><i></i><small>当前位置　${nodes[current].name}</small></div>
 <div class="graph" aria-label="探索路线示意">${links+points}</div>
 <div class="map-legend" aria-label="地图图例">${legend}<span class="route-key"><b></b>悬浮路线</span><span class="route-key chosen"><b></b>已选路线</span></div></section>`;
}
function costLine(route){
 if(!route||!route.cost)return '';
 return `<div class="node-meta"><span>倒计时 <b>−${route.cost}</b></span><span>到达后 <b>${Math.max(0,time-route.cost)}</b></span></div>`;
}
function hoverMarkup(){
 if(hover==null)return '<h2>节点预览</h2><p><small>悬浮节点可查看到达代价与路线。</small></p>';
 const node=nodes[hover],route=routeTo(hover);
 return `<h2>节点预览</h2><p class="node-label">${node.name}<small> · ${types[node.type]}</small></p>
  ${route?route.cost?costLine(route):'<small>当前位置</small>':'<small>当前没有可走路线</small>'}`;
}
function actionMarkup(){
 if(selected==null)return '<div><h2>节点操作</h2><small>选中节点后显示可执行操作。</small></div>';
 const node=nodes[selected],route=routeTo(selected);
 const available=route&&(route.cost===0?!!actions[node.type]:route.cost<time);
 const label=route?.cost===0?actions[node.type]||'无可用操作':route?.points.length>2?'沿路线前往':'前往';
 const warning=route&&route.cost>=time&&route.cost>0?'倒计时不足，无法到达。':!route?'当前没有可走路线。':'';
 return `<div><h2>已选节点</h2><p class="node-label">${node.name}<small> · ${types[node.type]}</small></p>${costLine(route)}${warning?`<small class="node-warn">${warning}</small>`:''}</div>
 <div class="line"><button data-clear>取消</button><button class="primary" data-act ${available?'':'disabled'}>${label}</button></div>`;
}
function updateNodes(){
 const selectedRoute=selected==null?null:routeTo(selected),hoverRoute=hover==null?null:routeTo(hover);
 app.querySelectorAll('[data-node]').forEach(button=>{
  const id=Number(button.dataset.node);
  button.classList.toggle('selected',id===selected);
  button.classList.toggle('hovered',id===hover&&id!==selected);
  button.setAttribute('aria-pressed',String(id===selected));
 });
 app.querySelectorAll('[data-edge]').forEach(edge=>{
  const [a,b]=edge.dataset.edge.split(',').map(Number);
  const active=routeHas(selectedRoute,a,b);
  edge.classList.toggle('selected',active);
  edge.classList.toggle('hovered',!active&&routeHas(hoverRoute,a,b));
 });
 app.querySelector('.readout').innerHTML=hoverMarkup();
 app.querySelector('.action-panel').innerHTML=actionMarkup();
}
function drawGraph(){
 const graph=app.querySelector('.graph');
 graph.querySelectorAll('[data-edge]').forEach(edge=>{
  const [first,second]=edge.dataset.edge.split(',').map(Number);
  const a=nodes[first],b=nodes[second],dx=(b.x-a.x)*graph.clientWidth/100,dy=(b.y-a.y)*graph.clientHeight/100;
  edge.style.left=a.x+'%';edge.style.top=a.y+'%';edge.style.width=Math.hypot(dx,dy)+'px';edge.style.transform=`rotate(${Math.atan2(dy,dx)}rad)`;
 });
}
function render(){
 document.querySelectorAll('aside button').forEach(button=>button.classList.toggle('active',button.dataset.scene===scene||button.dataset.layout===layout));
 app.innerHTML=status()+`<article class="style-${layout}">${graph()}<div class="rail" ${modal?'inert':''}><section class="readout" aria-label="悬浮预览"></section><section class="action-panel" aria-label="已选节点操作"></section></div></article>`
 + (modal?`<div class="dialog"><section role="dialog" aria-modal="true" aria-label="${modal}"><h2>${modal}</h2><p>此入口为流程示意。</p><div class="line"><button data-dismiss>返回地图</button></div></section></div>`:'');
 if(modal){app.querySelector('header').inert=true;app.querySelector('article').inert=true;app.querySelector('[data-dismiss]').focus();}
 drawGraph();updateNodes();
}
function setHover(next){
 if(modal||next===hover)return;
 hover=next;
 const panel=app.querySelector('.readout');
 panel.innerHTML=hoverMarkup();
 const hoverRoute=hover==null?null:routeTo(hover);
 app.querySelectorAll('[data-node]').forEach(button=>{
  const id=Number(button.dataset.node);
  button.classList.toggle('hovered',id===hover&&id!==selected);
 });
 app.querySelectorAll('[data-edge]').forEach(edge=>{
  const [a,b]=edge.dataset.edge.split(',').map(Number);
  edge.classList.toggle('hovered',!edge.classList.contains('selected')&&routeHas(hoverRoute,a,b));
 });
}
app.addEventListener('pointerover',event=>{
 const button=event.target.closest('[data-node]');
 if(button)setHover(Number(button.dataset.node));
});
app.addEventListener('pointerout',event=>{
 const button=event.target.closest('[data-node]');
 if(button&&!button.contains(event.relatedTarget))setHover(null);
});
app.addEventListener('focusin',event=>{
 if(event.target.matches('[data-node]:focus-visible'))setHover(Number(event.target.dataset.node));
});
app.addEventListener('focusout',event=>{
 if(event.target.matches('[data-node]'))setHover(null);
});
document.addEventListener('click',event=>{
 const button=event.target.closest('button');
 if(!button)return;
 const data=button.dataset;
 if(data.scene){reset(data.scene);return;}
 if(data.layout){layout=data.layout;hover=null;render();return;}
 if(data.node!=null){selected=Number(data.node);updateNodes();return;}
 if(button.hasAttribute('data-clear')){selected=null;updateNodes();return;}
 if(button.hasAttribute('data-act')){
  const route=routeTo(selected);
  if(!route)return;
  if(route.cost>0){
   if(route.cost>=time)return;
   time-=route.cost;current=selected;visited.add(current);hover=null;
  }else if(actions[nodes[selected].type]){modal=actions[nodes[selected].type];hover=null;}
  render();return;
 }
 if(button.hasAttribute('data-menu'))modal='暂停菜单';
 if(button.hasAttribute('data-pack'))modal='背包';
 if(button.hasAttribute('data-dismiss'))modal=null;
 hover=null;render();
});
document.addEventListener('keydown',event=>{
 if(event.key!=='Escape')return;
 if(modal){modal=null;render();}
 else if(selected!=null){selected=null;updateNodes();}
 else{modal='暂停菜单';hover=null;render();}
});
function fit(){const scale=Math.min(innerWidth*.97/1440,(innerHeight-document.querySelector('aside').offsetHeight-24)/810);const wrap=document.querySelector('#wrap');wrap.style.width=1440*scale+'px';wrap.style.height=810*scale+'px';app.style.transform='scale('+scale+')';}
reset(scene);fit();addEventListener('resize',fit);
