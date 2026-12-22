const app=document.querySelector('#ui');
const itemPath='../../../assets/items/';
const portraits='../../../assets/portraits/characters/';
const roles=[
 {id:'andreus',name:'安德烈乌斯',w:7,h:6,vitality:3,bag:3},
 {id:'brutus',name:'布鲁图斯',w:9,h:6,vitality:8,bag:3},
 {id:'marcus',name:'马库斯',w:8,h:6,vitality:5,bag:2}
];
const inventory=[
 {id:'shortsword',name:'制式短剑',shape:['1','1','1']},
 {id:'battle_axe',name:'战斧',shape:['1','1','1']},
 {id:'ale',name:'麦酒',shape:['11','11']},
 {id:'healing_draught',name:'治愈药剂',shape:['1','1']},
 {id:'roast_meat_0',name:'烤肉块',shape:['1']},
 {id:'bandage',name:'纱布',shape:['1']},
 {id:'copper_ingot',name:'铜锭',shape:['11']}
];
const maps=[
 {name:'魔法废墟',labels:['西侧入口','东侧入口','南侧入口'],
 positions:[[17,38],[83,38],[50,84],[34,23],[66,23],[34,58],[66,58],[50,68],[50,33],[50,51]],
 links:[[0,3],[0,5],[1,4],[1,6],[2,7],[3,8],[4,8],[5,7],[6,7],[5,9],[6,9],[7,9],[8,9]]},
 {name:'机关沙漏',labels:['西北入口','东北入口','南侧入口'],
 positions:[[18,19],[82,19],[50,86],[37,28],[63,28],[31,67],[69,67],[50,72],[50,35],[50,54]],
 links:[[0,3],[1,4],[2,7],[3,8],[4,8],[5,7],[6,7],[7,9],[8,9]]}
];
const difficulties=[{name:'普通',detail:'使用普通挑战规则。'},{name:'进阶一',detail:'普通敌人的装备档次上限提高一档。'}];
const steps=['角色与开局选择','配置随身道具','地图、难度与出生点'];
const draft={role:0,gear:[],meal:0,faith:0,cash:0,map:0,level:0,spawn:null};
let page=0,visited=0,holding=null,returned=[],feedback='';
const currentRole=()=>roles[draft.role];
const currentMap=()=>maps[draft.map];
const sprite=(id,description='')=>`<img src="${itemPath+id}.png" alt="${description}">`;
function bags(role){return [{x:1,y:1,w:3,h:3},{x:4,y:1,w:role.bag,h:role.bag}];}
function usable(role,x,y){return bags(role).some(bag=>x>=bag.x&&y>=bag.y&&x<bag.x+bag.w&&y<bag.y+bag.h);}
function occupied(item,x,y){
 return item.shape.flatMap((row,dy)=>Array.from(row,(bit,dx)=>bit==='1'?[x+dx,y+dy]:null).filter(Boolean));
}
function fits(item,x,y,role,placed){
 return occupied(item,x,y).every(([cx,cy])=>usable(role,cx,cy)&&placed.every(entry=>!occupied(inventory[entry.item],entry.x,entry.y).some(([px,py])=>px===cx&&py===cy)));
}
function board(role,editable){
 const grid=(x,y,w=1,h=1)=>`grid-area:${y+1}/${x+1}/span ${h}/span ${w}`;
 const cells=Array.from({length:role.w*role.h},(_,i)=>{
  const x=i%role.w,y=Math.floor(i/role.w);
  const canPlace=editable&&holding!=null&&fits(inventory[holding],x,y,role,draft.gear);
  return `<button class="square ${usable(role,x,y)?'usable':''} ${canPlace?'place-target':''}" aria-label="放在第 ${y+1} 行第 ${x+1} 列" data-place="${x},${y}" style="${grid(x,y)}" ${canPlace?'':'disabled'}></button>`;
 }).join('');
 const backgrounds=bags(role).map(bag=>`<span class="board-bag" style="${grid(bag.x,bag.y,bag.w,bag.h)}"></span>`).join('');
 const objects=editable?draft.gear.map(({item,x,y})=>{
  const gear=inventory[item];
  return `<button class="gear-object" style="${grid(x,y,gear.shape[0].length,gear.shape.length)}" data-remove="${item}" aria-label="将${gear.name}放回仓库" title="放回仓库">${sprite(gear.id,gear.name)}</button>`;
 }).join(''):'';
 return `<div class="board" style="--w:${role.w};--h:${role.h}" aria-label="${editable?'随身棋盘':'初始包位示意'}">${cells+backgrounds+objects}</div>`;
}
function select(label,id,values,picked){
 return `<label for="${id}">${label}</label><select id="${id}">${values.map((name,i)=>`<option value="${i}" ${i===picked?'selected':''}>${name}</option>`).join('')}</select>`;
}
function rolePage(){
 const role=currentRole();
 return `<article class="layout roles">
 <section class="role-list"><h2 class="panel-heading">角色</h2>${roles.map((entry,i)=>`<button data-role="${i}" class="${i===draft.role?'active':''}" aria-pressed="${i===draft.role}"><img src="${portraits+entry.id}.png" alt="">${entry.name}</button>`).join('')}</section>
 <section class="role-card"><div class="portrait"><img src="${portraits+role.id}.png" alt=""><h2>${role.name}</h2></div><div class="role-stats"><p>体力上限　<b>${role.vitality}</b></p><p>初始棋盘　<b>${role.w} × ${role.h}</b></p><small>初始包位示意</small>${board(role,false)}</div></section>
 <section class="optional"><h2 class="panel-heading">可选准备</h2>
  <div class="block">${select('出发前用餐','meal',['未选择','烤肉'],draft.meal)}</div>
  <div class="block">${select('信仰','faith',['无信者','日神','自然之神'],draft.faith)}</div>
 </section></article>`;
}
function gearPage(){
 const role=currentRole();
 const list=inventory.map((item,i)=>{
  const equipped=draft.gear.some(entry=>entry.item===i);
  return `<div class="item-line">${sprite(item.id)}<div><b>${item.name}</b> <small>${item.shape[0].length}×${item.shape.length}</small></div><button data-pick="${i}" ${equipped?'disabled':''} class="${holding===i?'active':''}">${equipped?'已装入':holding===i?'取消':'选取'}</button></div>`;
 }).join('');
 return `<article class="layout gear">
 <section class="warehouse"><div class="line panel-heading"><h2>仓库</h2><i></i><small>${inventory.length-draft.gear.length} 件可选</small></div><div class="inventory">${list}</div></section>
 <section class="pack-panel"><div class="line panel-heading"><h2>随身棋盘</h2><i></i><small>${role.name} · ${role.w} × ${role.h}　已装入 ${draft.gear.length} 件</small></div>
 <div class="pack-content">${board(role,true)}<div class="pack-help"><label for="cash">携带金币</label><br><input type="number" id="cash" min="0" max="200" value="${draft.cash}"><p><small>示例上限 200</small></p><small>选取仓库道具，再点击棋盘落点。点击已放置道具可将其放回仓库。</small></div></div>
 ${returned.length?`<p class="revalidate">换角色后放不下，已放回仓库　${returned.join('、')}</p>`:`<p class="hint" role="status">${feedback||(holding!=null?'正在摆放 '+inventory[holding].name:'')}</p>`}
 </section></article>`;
}
function miniature(map){
 const pos=(x,y)=>`left:${x}%;top:${y}%`;
 const nodes=map.positions.map(([x,y],i)=>{
  if(i<map.labels.length)return `<button class="flag ${draft.spawn===i?'active':''}" data-spawn="${i}" aria-pressed="${draft.spawn===i}" style="${pos(x,y)}">${map.labels[i]}</button>`;
  return i===map.positions.length-1?`<span class="map-core" style="${pos(x,y)}">核心</span>`:`<span class="map-node" style="${pos(x,y)}" aria-hidden="true"></span>`;
 }).join('');
 const paths=map.links.map(([from,to])=>{
  const [x,y]=map.positions[from], [tx,ty]=map.positions[to];
  return `<span class="path" data-line="${[x,y,tx,ty]}" style="${pos(x,y)}" aria-hidden="true"></span>`;
 }).join('');
 return `<div class="map" aria-label="地图节点示意">${paths+nodes}</div>`;
}
function routePage(){
 const map=currentMap();
 return `<article class="layout route">
 <section class="route-side"><h2 class="panel-heading">出征路线</h2>
 ${select('地图','map',maps.map(entry=>entry.name),draft.map)}
 ${select('难度','level',difficulties.map(entry=>entry.name),draft.level)}
 <small>${difficulties[draft.level].detail}</small>
 <small>进阶二需在进阶一成功撤离后开放。</small>
 ${feedback?`<p class="revalidate">${feedback}</p>`:''}</section>
 <section class="map-panel"><div class="line panel-heading"><h2>${map.name}</h2><i></i><small>路线示意</small></div>${miniature(map)}<div class="map-footer"><b>出生点</b><span>${draft.spawn==null?'在地图上选择一个入口':map.labels[draft.spawn]}</span></div></section>
 </article>`;
}
function donePage(){
 const map=currentMap(),role=currentRole();
 return `<section class="review"><h2>本次出征</h2><p>${role.name}　·　${draft.gear.length} 件随身道具　·　${draft.cash} 金币</p><p>${map.name}　·　${difficulties[draft.level].name}　·　${map.labels[draft.spawn]}</p><button data-step="2">返回修改</button></section>`;
}
function drawLines(){
 const map=app.querySelector('.map');
 if(!map)return;
 map.querySelectorAll('.path').forEach(line=>{
  const [x,y,tx,ty]=line.dataset.line.split(',').map(Number);
  const dx=(tx-x)*map.clientWidth/100,dy=(ty-y)*map.clientHeight/100;
  line.style.width=Math.hypot(dx,dy)+'px';line.style.transform=`rotate(${Math.atan2(dy,dx)}rad)`;
 });
}
function render(){
 const summary=[currentRole().name,draft.gear.length+' 件',draft.spawn==null?currentMap().name:currentMap().labels[draft.spawn]];
 app.innerHTML=`<header><a href="base.html">← 基地</a><i></i><h1>出征准备</h1></header>
 <nav class="steps" aria-label="出征准备步骤">${steps.map((label,i)=>`<button data-step="${i}" ${i>visited?'disabled':''} ${i===page?'class="active" aria-current="step"':''}"><span>${i+1}　${label}</span>${visited>=i?'<small>'+summary[i]+'</small>':''}</button>`).join('')}</nav>
 ${[rolePage,gearPage,routePage,donePage][page]()}
 <footer>${page>0&&page<3?'<button data-prev>上一步</button>':''}<small>${page===1?'角色　'+currentRole().name:page===2?currentRole().name+'　·　'+draft.gear.length+' 件随身道具　·　'+draft.cash+' 金币':''}</small><i></i>
 ${page<2?'<button class="primary" data-next>下一步</button>':page===2?`<button class="primary" data-depart ${draft.spawn==null?'disabled':''}>出发</button>`:'<small>流程示例</small>'}</footer>`;
 drawLines();
}
function go(next){
 if(next<0||next>2)return;
 visited=Math.max(visited,next);page=next;holding=null;feedback='';render();
}
app.addEventListener('click',event=>{
 const button=event.target.closest('button');
 if(!button)return;
 const data=button.dataset;
 if(data.step!=null){go(Number(data.step));return;}
 if(button.hasAttribute('data-next')){go(page+1);return;}
 if(button.hasAttribute('data-prev')){go(page-1);return;}
 if(button.hasAttribute('data-depart')&&draft.spawn!=null){page=3;render();return;}
 if(data.role!=null&&draft.role!==Number(data.role)){
  draft.role=Number(data.role);
  returned=[];
  const keep=[];
  draft.gear.forEach(entry=>{
   if(fits(inventory[entry.item],entry.x,entry.y,currentRole(),keep))keep.push(entry);
   else returned.push(inventory[entry.item].name);
  });
  draft.gear=keep;
 }else if(data.pick!=null){
  holding=holding===Number(data.pick)?null:Number(data.pick);feedback='';
 }else if(data.place&&holding!=null){
  const [x,y]=data.place.split(',').map(Number);
  if(!fits(inventory[holding],x,y,currentRole(),draft.gear))return;
  draft.gear.push({item:holding,x,y});holding=null;returned=[];
 }else if(data.remove!=null){
  draft.gear=draft.gear.filter(entry=>entry.item!==Number(data.remove));
 }else if(data.spawn!=null){
  draft.spawn=Number(data.spawn);feedback='';
 }else return;
 render();
 const match=data.pick!=null?`[data-pick="${data.pick}"]`:data.role!=null?`[data-role="${data.role}"]`:data.spawn!=null?`[data-spawn="${data.spawn}"]`:null;
 if(match)app.querySelector(match)?.focus({preventScroll:true});
});
app.addEventListener('change',event=>{
 const {id,value}=event.target;
 if(id==='cash'){
  draft.cash=Math.max(0,Math.min(200,Math.trunc(Number(value)||0)));
  event.target.value=draft.cash;
  return;
 }
 if(!['meal','faith','map','level'].includes(id))return;
 if(id==='map'&&draft.map!==Number(value)){
  draft.spawn=null;feedback='地图已更换，请重新选择出生点。';
 }
 draft[id]=Number(value);render();app.querySelector('#'+id)?.focus({preventScroll:true});
});
document.addEventListener('keydown',event=>{
 if(event.key!=='Escape')return;
 if(holding!=null){holding=null;render();}
 else if(page>0&&page<3)go(page-1);
});
function fit(){
 const k=Math.min(innerWidth*.97/1440,(innerHeight-32)/810);
 const wrap=document.querySelector('#wrap');wrap.style.width=1440*k+'px';wrap.style.height=810*k+'px';app.style.transform='scale('+k+')';
}
render();fit();addEventListener('resize',fit);
