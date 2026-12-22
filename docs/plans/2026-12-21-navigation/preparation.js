const app=document.querySelector('#ui');
const itemPath='../../../assets/items/';
const portraits='../../../assets/portraits/characters/';
const roles=[
 {"id": "andreus", "name": "安德烈乌斯", "w": 7, "h": 6, "vitality": 3, "bag": 3, "hp": 160, "stamina": 110, "regen": 8, "capacity": 48, "description": "安德烈乌斯是个懂得避战的奴隶探索者。能偷袭就抢占先机，打输了还可以拿钱物换命。生命 160、体力 3，两项都是最低的。", "skills": [{"name": "偷袭", "type": "战前主动", "text": "开战时对手先失去三成生命。能用 3 次，每到休息点补 1 次。"}, {"name": "求饶", "type": "被动", "text": "打输了，可以用金币和道具抵掉体力损失。核心点不能。"}], "signature": false},
 {"id": "brutus", "name": "布鲁图斯", "w": 9, "h": 6, "vitality": 8, "bag": 3, "hp": 300, "stamina": 130, "regen": 8, "capacity": 64, "description": "布鲁图斯是个命硬的奴隶探索者。生命 300、体力 8，棋盘最宽，负重上限也最高。别人扛不住的，他还能再撑一阵。", "skills": [], "signature": false},
 {"id": "marcus", "name": "马库斯", "w": 8, "h": 6, "vitality": 5, "bag": 2, "hp": 195, "stamina": 130, "regen": 10, "capacity": 48, "description": "军团士兵马库斯胸前的军功牌记着每一场胜仗。军功越高，牌边的武器就越强。他有 130 点耐力，耐力回复也最快。", "skills": [{"name": "操练", "type": "被动", "text": "所有武器的耐力消耗和重量降低两成。"}], "signature": true}
];
const meals=[
 {"name": "不进食", "foods": []},
 {"name": "麦肉餐", "foods": [{"id": "coarse_wheat_bundle", "name": "粗麦捆"}, {"id": "beast_ribs", "name": "兽肋排"}], "icon": "beast_ribs", "changes": {"capacity": [0, 12], "stamina": [5, 0]}, "satiety": 25},
 {"name": "南瓜蔬食", "foods": [{"id": "big_pumpkin", "name": "大南瓜"}, {"id": "cabbage", "name": "卷心菜"}], "icon": "cabbage", "changes": {"capacity": [7, 0], "regen": [0, 13]}, "satiety": 24}
];
const faithChoices=[
 {"name": "无信者", "description": "以无信者身份出征。", "effect": "不获得神祇的起始效果。"},
 {"name": "日神", "faith": "sun", "description": "日神（太阳、火、周期性重复）", "effect": "日月：开战时为白昼，6 秒后换成黑夜，之后每 6 秒一换；白昼造成的伤害 +15%，黑夜急速 +15%"},
 {"name": "自然之神", "faith": "nature", "description": "自然之神（回归、容纳、变化）", "effect": "枯萎 / 新生：对手每失去 1 点生命获得 1 层枯萎，你每恢复 1 点生命获得 1 层新生，持续伤害、持续恢复也算"},
 {"name": "蛮神", "faith": "brute", "description": "蛮神（暴力与杀戮：力 / 冲撞）", "effect": "怒气：受到伤害时按失去的生命获得层数，每一笔各自持续 4 秒，不设上限"},
 {"name": "大地之神", "faith": "earth", "description": "大地之神（体积、空间）", "effect": "天地：边缘贴近棋盘边界的道具成为【大地】，非【大地】道具中贴近棋盘中央的道具成为【穹顶】"},
 {"name": "技巧之神", "faith": "skill", "description": "技巧之神（尺度、变形、结构）", "effect": "连击：每攻击一次获得 1 层，每层急速 +1%；有一次攻击因耐力不足未能出手，连击清零"}
];
const inventory=[
 {"id": "shortsword", "name": "制式短剑", "shape": ["1", "1", "1"], "weight": 9, "weapon": true, "category": "装备"},
 {"id": "battle_axe", "name": "战斧", "shape": ["1", "1", "1"], "weight": 9, "weapon": true, "category": "装备"},
 {"id": "ale", "name": "麦酒", "shape": ["11", "11"], "weight": 2, "weapon": false, "category": "消耗品"},
 {"id": "healing_draught", "name": "治愈药剂", "shape": ["1", "1"], "weight": 1, "weapon": false, "category": "消耗品"},
 {"id": "roast_meat_0", "name": "烤肉块", "shape": ["1"], "weight": 1, "weapon": false, "category": "消耗品"},
 {"id": "bandage", "name": "纱布", "shape": ["1"], "weight": 1, "weapon": false, "category": "消耗品"},
 {"id": "copper_ingot", "name": "铜锭", "shape": ["11"], "weight": 6, "weapon": false, "category": "消耗品"},
 {"id": "honey_jar", "name": "蜂蜜罐", "shape": ["1"], "weight": 1, "weapon": false, "category": "材料"},
 {"id": "club", "name": "棍棒", "shape": ["1", "1", "1", "1", "1"], "weight": 25, "weapon": true, "category": "装备"},
 {"id": "iron_ore", "name": "铁矿石", "shape": ["1", "1"], "weight": 6, "weapon": false, "category": "材料"},
 {"id": "ration", "name": "口粮", "shape": ["1"], "weight": 1, "weapon": false, "category": "消耗品"},
 {"id": "barbarian_necklace", "name": "蛮族的项链", "shape": ["1"], "weight": 1, "weapon": false, "category": "材料"},
 {"id": "boar_belly", "name": "野猪腩", "shape": ["1", "1"], "weight": 2, "weapon": false, "category": "材料"},
 {"id": "clay_bowls", "name": "陶碗一摞", "shape": ["1", "1"], "weight": 2, "weapon": false, "category": "消耗品"},
 {"id": "copper_ore", "name": "铜矿石", "shape": ["1"], "weight": 3, "weapon": false, "category": "材料"},
 {"id": "crystal_shards", "name": "碎晶", "shape": ["1"], "weight": 2, "weapon": false, "category": "材料"},
 {"id": "dried_fruit", "name": "果干", "shape": ["1"], "weight": 1, "weapon": false, "category": "消耗品"},
 {"id": "dried_herbs", "name": "干草药束", "shape": ["1"], "weight": 1, "weapon": false, "category": "材料"},
 {"id": "flint", "name": "燧石", "shape": ["1"], "weight": 2, "weapon": false, "category": "材料"},
 {"id": "fowl_leg", "name": "禽腿", "shape": ["1", "1"], "weight": 2, "weapon": false, "category": "材料"},
 {"id": "linen_bolt", "name": "亚麻布卷", "shape": ["111"], "weight": 2, "weapon": false, "category": "消耗品"},
 {"id": "mountain_pear", "name": "山梨", "shape": ["1", "1"], "weight": 2, "weapon": false, "category": "材料"},
 {"id": "rice_sack", "name": "糙米袋", "shape": ["1", "1"], "weight": 2, "weapon": false, "category": "材料"},
 {"id": "antidote_kit", "name": "解毒包", "shape": ["1"], "weight": 1, "weapon": false, "category": "消耗品"},
 {"id": "rope_coil", "name": "麻绳卷", "shape": ["1"], "weight": 1, "weapon": false, "category": "材料"}
];
const maps=[
 {name:'魔法废墟',form:'环形路线',labels:['西侧入口','东侧入口','南侧入口'],entryHint:['首个节点：搜索','首个节点：商店','首个节点：战斗'],
 positions:[[17,38],[83,38],[50,87],[31,26],[69,26],[28,60],[72,60],[50,70],[50,29],[50,49],[39,42],[61,42],[38,58],[62,58],[50,14],[24,75],[76,75]],
 types:['entry','entry','entry','search','shop','fight','rest','fight','search','core','fight','search','shop','fight','rest','search','fight'],
 links:[[0,3],[0,5],[1,4],[1,6],[2,7],[3,8],[4,8],[5,7],[6,7],[3,10],[4,11],[5,12],[6,13],[7,12],[7,13],[8,10],[8,11],[10,9],[11,9],[12,9],[13,9],[3,14],[14,4],[5,15],[15,7],[7,16],[16,6]]},
 {name:'机关沙漏',form:'两端汇入中央',labels:['西北入口','东北入口','南侧入口'],entryHint:['首个节点：战斗','首个节点：搜索','首个节点：休息'],
 positions:[[17,17],[83,17],[50,88],[31,29],[69,29],[26,68],[74,68],[50,75],[50,37],[50,54],[18,44],[82,44],[39,68],[61,68],[31,86],[69,86],[50,15]],
 types:['entry','entry','entry','fight','search','shop','fight','rest','fight','core','search','shop','fight','search','fight','rest','search'],
 links:[[0,3],[1,4],[2,7],[3,8],[4,8],[3,10],[4,11],[10,8],[11,8],[8,9],[9,12],[9,13],[5,12],[6,13],[5,7],[6,7],[12,7],[13,7],[5,14],[14,7],[7,15],[15,6],[3,16],[16,4]]}
];
const sizes=['小型','中型','大型'];
const difficulties=[
 {"name": "普通"},
 {"name": "进阶一", "title": "敌人装备更好", "detail": "普通敌人的装备档次上限提高一档。", "roman": "Ⅰ", "hp": 10, "stamina": 10},
 {"name": "进阶二", "title": "越深侵蚀越重", "detail": "侵蚀开始蔓延。进入侵蚀越深的地点，损失的体力越多。在进阶一成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅱ", "hp": 20, "stamina": 20},
 {"name": "进阶三", "title": "猎手循迹追来", "detail": "猎手会循迹追来。走得越久，遇到的猎手可能越强。在进阶二成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅲ", "hp": 30, "stamina": 30},
 {"name": "进阶四", "title": "精英装备更好", "detail": "普通敌人的装备上限再提高一档。精英装备上限提高一档，额外携带一件道具。低档敌人也可能使用真实伤害武器。在进阶三成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅳ", "hp": 40, "stamina": 40},
 {"name": "进阶五", "title": "撤离更难", "detail": "休息点减半，不再有付费撤离点。留意免费撤离点的关闭时间。在进阶四成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅴ", "hp": 50, "stamina": 50},
 {"name": "进阶六", "title": "首领更强", "detail": "首领生命上限提高 {boss_hp_percent}%，冷却缩短 {boss_speed_percent}%。在进阶五成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅵ", "hp": 60, "stamina": 60},
 {"name": "进阶七", "title": "侵蚀蔓延更快", "detail": "倒计时额外消耗 {countdown_percent}%，侵蚀更早来临。额外消耗按累计步数计算，向下取整。在进阶六成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅶ", "hp": 70, "stamina": 70},
 {"name": "进阶八", "title": "输给猎手更痛", "detail": "输给猎手额外损失 {hunter_loss_extra} 点体力。所有敌人的武器品质提高一级。在进阶七成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅷ", "hp": 80, "stamina": 80},
 {"name": "进阶九", "title": "深处侵蚀道具", "detail": "进入侵蚀深度达到 {erosion_item_layer_from_depth} 层的地点会随机侵蚀一件随身道具。道具累积 {erosion_item_layer_limit} 层后永久损毁。正常撤离会清除其余道具的侵蚀。在进阶八成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅸ", "hp": 90, "stamina": 90},
 {"name": "进阶十", "title": "首领变成强化版", "detail": "强化首领额外携带一件专属道具，击败后必定掉落。在进阶九成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅹ", "hp": 100, "stamina": 100},
 {"name": "进阶十一", "title": "远处敌情不明", "detail": "只能辨认 {intel_range} 步以内的敌人。更远处只显示地点类型。已看清的敌人不会再次隐藏。在进阶十成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅺ", "hp": 110, "stamina": 110},
 {"name": "进阶十二", "title": "守卫核心", "detail": "每局有一名精英担任守卫。只要守卫还活着，首领就有增援。击败守卫可撤掉增援。在进阶十一成功撤离后解锁，保留此前的挑战规则。", "roman": "Ⅻ", "hp": 120, "stamina": 120}
];
const mapSymbols={search:'搜',shop:'商',fight:'战',rest:'休',core:'核心'};

const steps=['角色与开局选择','配置随身道具','地图、难度与出生点'];
const draft={role:0,gear:[],meal:0,faith:0,cash:0,map:0,size:1,level:0,spawn:null};
let page=0,visited=0,holding=null,returned=[],feedback='',prepPanel='role';
const stockSize={width:10,height:8};
const stockPages=2;
const stockFilters=['全部','装备','消耗品','材料'];
let stockPage=0,stockFilter='全部';
const stockScroll=new Map();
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
function prepVisual(choice){
 if(choice.portrait)return `<img src="${portraits+choice.portrait}.png" alt="">`;
 if(choice.icon)return sprite(choice.icon);
 if(choice.faith)return `<img src="../../../assets/ui/faith/${choice.faith}.png" alt="">`;
 return '<span class="prep-none" aria-hidden="true">—</span>';
}
function prepSection(key,label,choices,picked,details){
 const opened=prepPanel===key;
 const chosen=choices[picked];
 const options=opened?`<div class="prep-options" aria-label="${label}选项">${choices.map((choice,i)=>`<button data-prep-choice="${key},${i}" aria-pressed="${picked===i}" class="${picked===i?'active':''}">${prepVisual(choice)}<span>${choice.name}</span></button>`).join('')}</div>`:'';
 return `<section class="prep-section ${opened?'open':''}" aria-label="${label}">
  <button class="prep-fold" data-panel="${key}" aria-expanded="${opened}" aria-controls="prep-card-${key}"><strong>${label}</strong><span aria-hidden="true">${opened?'−':'＋'}</span></button>
  <div class="prep-card-body" id="prep-card-${key}" ${opened?'':'hidden'}>${options}${opened?details():''}</div>
  ${opened?'':`<button class="prep-summary" data-panel="${key}" aria-label="展开${label}，当前选择${chosen.name}">${prepVisual(chosen)}<b>${chosen.name}</b></button>`}
 </section>`;
}
function roleDetails(){
 const role=currentRole();
 const stats=[['生命上限',role.hp],['体力上限',role.vitality],['耐力上限',role.stamina],['耐力回复',role.regen+' / 秒'],['负重上限',role.capacity],['初始棋盘',role.w+' × '+role.h]];
 const skills=role.skills.map(skill=>`<div class="skill"><div class="line"><strong>${skill.name}</strong><small>${skill.type}</small></div><p>${skill.text}</p></div>`).join('');
 const signature=role.signature?`<div class="skill signature">${sprite('legion_phalera','军功牌')}<div><div class="line"><strong>军功牌</strong><small>初始道具</small></div><p>胜利可积累军功。军功牌升级后，为相邻武器提供增益。</p></div></div>`:'';
 return `<section class="prep-detail" aria-label="角色详情">
 <div class="prep-intro"><img src="${portraits+role.id}.png" alt=""><div><h2>${role.name}</h2><p>${role.description}</p></div></div>
 <div class="role-detail-grid"><div><h3>基础属性</h3><dl class="role-values">${stats.map(([name,value])=>`<div><dt>${name}</dt><dd>${value}</dd></div>`).join('')}</dl></div>
 <div class="role-skill-list"><h3>初始技能</h3>${skills||'<p class="prep-muted">无初始技能</p>'}${signature}<small class="bag-names">初始背包　${role.bag===2?'皮革包、小背包':'皮革包 ×2'}</small></div></div></section>`;
}
function mealDetails(){
 const meal=meals[draft.meal],role=currentRole();
 if(!meal.foods.length)return `<section class="prep-detail" aria-label="食物详情"><h2>不进食</h2><p class="prep-muted">本次出征不附加餐食效果。</p></section>`;
 const display={stamina:['耐力上限',role.stamina],regen:['耐力回复',role.regen],capacity:['负重上限',role.capacity]};
 const changes=Object.entries(meal.changes).map(([key,[flat,pct]])=>{
  const [name,base]=display[key];
  const final=Number((base*(1+pct/100)+flat).toFixed(2));
  return `<div class="meal-change"><span>${name}</span><b>${base} → ${final}</b></div>`;
 }).join('');
 const ingredients=meal.foods.map(food=>`<div>${sprite(food.id,'')}<span>${food.name} ×1</span></div>`).join('');
 return `<section class="prep-detail" aria-label="食物详情"><div class="line panel-heading"><h2>${meal.name}</h2><i></i><small>饱腹度 ${meal.satiety}</small></div>
  <div class="prep-info-grid"><div><h3>食材</h3><div class="prep-ingredients">${ingredients}</div></div><div><h3>本次出征效果 <small> · ${role.name}</small></h3>${changes}</div></div></section>`;
}
function faithDetails(){
 const faith=faithChoices[draft.faith];
 return `<section class="prep-detail" aria-label="信仰详情"><div class="prep-intro faith-intro">${prepVisual(faith)}<div><h2>${faith.name}</h2><p>${faith.description}</p></div></div>
 <div class="skill faith-effect"><h3>起始效果</h3><p>${faith.effect}</p></div></section>`;
}
function rolePage(){
 return `<article class="prep-choices ${prepPanel?'active-'+prepPanel:''}" aria-label="开局选择">
 ${prepSection('role','角色',roles.map(role=>({...role,portrait:role.id})),draft.role,roleDetails)}
 ${prepSection('meal','食物',meals,draft.meal,mealDetails)}
 ${prepSection('faith','信仰',faithChoices,draft.faith,faithDetails)}
 </article>`;
}
function rectStyle(x,y,w=1,h=1){return `grid-area:${y+1}/${x+1}/span ${h}/span ${w}`;}
function packCapacity(){
 return bags(currentRole()).reduce((sum,bag)=>sum+bag.w*bag.h,0);
}
function packUsed(){
 return draft.gear.reduce((sum,{item})=>sum+occupied(inventory[item],0,0).length,0);
}
function packWeight(){
 return Math.round(draft.gear.reduce((sum,{item})=>{
  const gear=inventory[item];
  return sum+gear.weight*(draft.role===2&&gear.weapon ? .8 : 1);
 },0));
}
function layoutStock(){
 const result=[];
 const occupancy=Array.from({length:stockPages},()=>new Set());
 inventory.forEach((item,index)=>{
  const page=index<18?0:1;
  const used=occupancy[page];
  const lastRow=stockSize.height-item.shape.length;
  const rows=Array.from({length:lastRow+1},(_,y)=>index%18<13?y:lastRow-y);
  for(const y of rows)for(let x=0;x<=stockSize.width-item.shape[0].length;x++){
   const cells=occupied(item,x,y).map(([cx,cy])=>cy*stockSize.width+cx);
   if(cells.some(cell=>used.has(cell)))continue;
   cells.forEach(cell=>used.add(cell));
   result.push({index,x,y,page});return;
  }
 });
 return result;
}
const stockLayout=layoutStock();
function stockAvailable(page){
 return stockLayout.filter(entry=>entry.page===page&&!draft.gear.some(item=>item.item===entry.index));
}
function stockToolbar(){
 const filters=stockFilters.map(filter=>`<button data-stock-filter="${filter}" aria-pressed="${stockFilter===filter}" class="${stockFilter===filter?'active':''}">${filter}</button>`).join('');
 const pages=Array.from({length:stockPages},(_,i)=>`<button data-stock-page="${i}" aria-label="仓库第 ${i+1} 页" ${stockPage===i?'aria-current="page" class="active"':''}>${i+1} 页</button>`).join('');
 return `<div class="line stock-toolbar"><div class="line stock-filters" role="group" aria-label="仓库分类筛选">${filters}</div><i></i><nav class="line stock-pages" aria-label="仓库页码">${pages}</nav></div>`;
}
function warehouseBoard(){
 const cells=Array.from({length:stockSize.width*stockSize.height},(_,i)=>`<span class="stock-cell" style="${rectStyle(i%stockSize.width,Math.floor(i/stockSize.width))}"></span>`).join('');
 const objects=stockAvailable(stockPage).map(({index,x,y})=>{
  const item=inventory[index],back=returned.includes(item.name);
  const match=stockFilter==='全部'||stockFilter===item.category;
  return `<button data-pick="${index}" aria-pressed="${holding===index}" class="gear-object stock-object ${holding===index?'picked':''} ${back?'back-in-stock':''} ${match?'':'filtered-out'}" ${match?'':'disabled'} style="${rectStyle(x,y,item.shape[0].length,item.shape.length)}" aria-label="${item.name}${back?'，已退回仓库':''}" title="${item.name} · ${item.shape[0].length}×${item.shape.length}${back?' · 已退回':''}">${sprite(item.id,item.name)}${back?'<span class="stock-mark" aria-hidden="true">退</span>':''}</button>`;
 }).join('');
 return `<div class="board stock-board" style="--w:${stockSize.width};--h:${stockSize.height}" aria-label="仓库棋盘">${cells+objects}</div>`;
}
function gearPage(){
 const role=currentRole(),used=packUsed(),capacity=packCapacity(),free=capacity-used;
 const proposed=holding!=null?inventory[holding]:null;
 const available=stockAvailable(stockPage);
 const matchCount=available.filter(({index})=>stockFilter==='全部'||stockFilter===inventory[index].category).length;
 const countLabel=stockFilter==='全部'?available.length+' 件可选':matchCount+' 件匹配';
 const canFit=proposed&&Array.from({length:role.w*role.h},(_,i)=>fits(proposed,i%role.w,Math.floor(i/role.w),role,draft.gear)).some(Boolean);
 const message=proposed?(canFit?'选择高亮格子放入 '+proposed.name:'当前摆法放不下 '+proposed.name+'（'+proposed.shape[0].length+'×'+proposed.shape.length+'）'):'选中仓库道具，再点击随身棋盘。';
 return `<article class="layout gear">
 <section class="warehouse gear-panel"><div class="line panel-heading"><h2>仓库</h2><i></i><small>${stockSize.width} × ${stockSize.height}　·　${countLabel}</small></div>
 ${stockToolbar()}
 <div class="gear-board-area stock-scroll" data-page="${stockPage}" tabindex="0" role="region" aria-label="滚动浏览仓库">${warehouseBoard()}</div>
 <div class="gear-foot"><div class="line"><label for="cash">携带金币</label><input type="number" id="cash" min="0" max="200" value="${draft.cash}"><small>上限 200</small></div>${returned.length?`<p class="return-stock-note">已标出 ${returned.length} 件退回道具</p>`:'<small>已装入的道具会腾出仓库原位</small>'}</div>
 </section>
 <section class="pack-panel gear-panel"><div class="line panel-heading"><h2>随身棋盘</h2><i></i><small>${role.name} · ${role.w} × ${role.h}</small></div>
 <div class="line gear-metrics"><span>占格 <b>${used} / ${capacity}</b></span><strong class="${free<=1?'near-full':''}">剩余 ${free} 格</strong><i></i><span>负重 <b>${packWeight()} / ${role.capacity}</b></span></div>
 <div class="gear-board-area">${board(role,true)}</div>
 <div class="gear-foot">
  ${returned.length?`<p class="revalidate">换角色后已退回仓库　${returned.join('、')}</p>`:''}
  <p class="hint ${proposed&&!canFit?'no-fit':''}" role="status">${feedback||message}</p>
 </div></section></article>`;
}
function showGearExample(scenario){
 draft.role=1;
 draft.gear=[{item:2,x:1,y:1},{item:1,x:3,y:1},{item:5,x:1,y:3},{item:4,x:2,y:3},{item:0,x:6,y:1},{item:3,x:4,y:1},{item:6,x:4,y:3},{item:7,x:5,y:1}];
 draft.cash=45;
 returned=[];
 if(scenario==='returned')changeCharacter(2);
 go(1);
}
function changeCharacter(index){
 if(index===draft.role)return;
 draft.role=index;
 returned=[];
 const keep=[];
 for(const entry of draft.gear){
  if(fits(inventory[entry.item],entry.x,entry.y,currentRole(),keep))keep.push(entry);
  else returned.push(inventory[entry.item].name);
 }
 draft.gear=keep;
}

function mapLimit(){return [11,14,17][draft.size];}
function miniature(map){
 const pos=(x,y)=>`left:${x}%;top:${y}%`;
 const limit=mapLimit();
 const nodes=map.positions.slice(0,limit).map(([x,y],i)=>{
  if(i<map.labels.length)return `<button class="flag ${draft.spawn===i?'active':''}" data-spawn="${i}" aria-label="选择${map.labels[i]}" aria-pressed="${draft.spawn===i}" style="${pos(x,y)}">${map.labels[i]}</button>`;
  const kind=map.types[i];
  return `<span class="map-node node-${kind}" style="${pos(x,y)}" aria-hidden="true">${mapSymbols[kind]}</span>`;
 }).join('');
 const paths=map.links.filter(([from,to])=>from<limit&&to<limit).map(([from,to])=>{
  const [x,y]=map.positions[from], [tx,ty]=map.positions[to];
  const chosen=from===draft.spawn||to===draft.spawn;
  return `<span class="path ${chosen?'chosen':''}" data-line="${[x,y,tx,ty]}" style="${pos(x,y)}" aria-hidden="true"></span>`;
 }).join('');
 return `<div class="map map-${draft.map}" aria-label="${map.name}路线示意">${paths+nodes}</div>`;
}
const difficultyArt='../../../assets/ui/setup/';
const routeParams=new URLSearchParams(location.search);
const difficultyCap=routeParams.get('difficulty')==='all'?difficulties.length-1:routeParams.get('difficulty')==='locked'?0:2;
function difficultyPanel(){
 if(draft.level===0){
  return `<div class="difficulty-closed"><img src="${difficultyArt}diff_roller.png" alt=""><img src="${difficultyArt}diff_roller.png" alt="">
   <button class="difficulty-open" data-difficulty-open ${difficultyCap===0?'disabled':''}>开启挑战</button></div>
   ${difficultyCap===0?'<small class="difficulty-unlock">通关一次后开放</small>':''}`;
 }
 const current=difficulties[draft.level];
 const notes=difficulties.slice(1,draft.level+1).reverse().filter(entry=>entry.title);
 const affixes=[current.hp?'+ '+current.hp+'% 敌人生命':'',current.stamina?'+ '+current.stamina+'% 敌人耐力':''].filter(Boolean);
 return `<div class="difficulty-opened">
 <div class="difficulty-title">当前难度</div>
 <div class="difficulty-counter" aria-label="当前难度 ${current.name}"><span>${current.roman}</span></div>
 <div class="difficulty-steps"><button class="difficulty-minus" data-difficulty-step="-1" aria-label="降一级" title="降一级"><img src="${difficultyArt}diff_minus_normal.png" alt=""></button>
 <button class="difficulty-plus" data-difficulty-step="1" aria-label="升一级" title="${draft.level>=difficultyCap?'已到当前解锁上限':'升一级'}" ${draft.level>=difficultyCap?'disabled':''}><img src="${difficultyArt}diff_plus_${draft.level>=difficultyCap?'disabled':'normal'}.png" alt=""></button></div>
 <div class="difficulty-scroll" aria-label="累积挑战">
 <img src="${difficultyArt}diff_roller.png" alt="">
 <div class="challenge-paper" tabindex="0">
 ${affixes.map(text=>`<p class="challenge-affix">${text}</p>`).join('')}
 ${notes.map(entry=>`<div class="challenge-line" title="${entry.detail}"><span>${entry.roman}.</span><span>${entry.title}</span></div>`).join('')}
 </div><img class="difficulty-bottom-rod" src="${difficultyArt}diff_roller.png" alt="">
 </div></div>`;
}
function routePage(){
 const map=currentMap();
 const spawn=draft.spawn==null?null:map.labels[draft.spawn];
 const sizesBar=sizes.map((size,i)=>`<button data-size="${i}" aria-pressed="${i===draft.size}" class="${i===draft.size?'active':''}">${size}</button>`).join('');
 const mapOptions=maps.map((entry,i)=>`<div><button data-map="${i}" aria-pressed="${i===draft.map}" class="${i===draft.map?'active':''}"><b>${entry.name}</b><small>${entry.form}</small></button>${i===draft.map?`<div class="line map-sizes" role="group" aria-label="地图规模">${sizesBar}</div>`:''}</div>`).join('');
 return `<article class="layout route">
 <section class="route-side"><h2 class="panel-heading">地图</h2><div class="map-options" role="group" aria-label="地图">${mapOptions}</div></section>
 <section class="map-panel">
 <div class="line panel-heading"><h2>${map.name}</h2><small>路线示意</small><i></i><small>${sizes[draft.size]}</small></div>
 ${miniature(map)}
 <div class="map-footer"><div class="spawn-readout" role="status"><small>出生点</small><b>${spawn||'尚未选择'}</b><span>${spawn?map.entryHint[draft.spawn]:feedback||'点击地图上的入口'}</span></div>
 <div class="map-legend" aria-label="预览图例">${Object.entries(mapSymbols).filter(([key])=>key!=='core').map(([key,mark])=>`<span><b class="node-${key}">${mark}</b>${{search:'搜索',shop:'商店',fight:'战斗',rest:'休息'}[key]}</span>`).join('')}</div></div>
 </section>
 <section class="difficulty-panel" aria-label="难度"><div class="difficulty-character">${currentRole().name}</div>${difficultyPanel()}</section>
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
 const outgoingStock=app.querySelector('.stock-scroll');
 if(outgoingStock)stockScroll.set(Number(outgoingStock.dataset.page),outgoingStock.scrollTop);
 const summary=[currentRole().name,draft.gear.length+' 件',draft.spawn==null?currentMap().name:currentMap().labels[draft.spawn]];
 app.innerHTML=`<header><a href="base.html">← 基地</a><i></i><h1>出征准备</h1></header>
 <nav class="steps" aria-label="出征准备步骤">${steps.map((label,i)=>`<button data-step="${i}" ${i>visited?'disabled':''} ${i===page?'class="active" aria-current="step"':''}"><span>${i+1}　${label}</span>${visited>=i?'<small>'+summary[i]+'</small>':''}</button>`).join('')}</nav>
 ${[rolePage,gearPage,routePage,donePage][page]()}
 <footer>${page>0&&page<3?'<button data-prev>上一步</button>':''}<small>${page===1?'角色　'+currentRole().name:page===2?currentRole().name+'　·　'+draft.gear.length+' 件随身道具　·　'+draft.cash+' 金币':''}</small><i></i>
 ${page<2?'<button class="primary" data-next>下一步</button>':page===2?`<button class="primary" data-depart ${draft.spawn==null?'disabled':''}>出发</button>`:'<small>流程示例</small>'}</footer>`;
 const stockPane=app.querySelector('.stock-scroll');
 if(stockPane)stockPane.scrollTop=stockScroll.get(stockPage)||0;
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
 if(data.stockPage!=null||data.stockFilter){
  if(data.stockPage!=null)stockPage=Number(data.stockPage);
  else stockFilter=data.stockFilter;
  render();
  const selector=data.stockPage!=null?`[data-stock-page="${stockPage}"]`:`[data-stock-filter="${stockFilter}"]`;
  app.querySelector(selector)?.focus({preventScroll:true});
  return;
 }
 if(data.step!=null){go(Number(data.step));return;}
 if(button.hasAttribute('data-next')){go(page+1);return;}
 if(button.hasAttribute('data-prev')){go(page-1);return;}
 if(button.hasAttribute('data-depart')&&draft.spawn!=null){page=3;render();return;}
 let choiceFocus=null;
 if(data.panel){
  prepPanel=prepPanel===data.panel?null:data.panel;
  render();
  app.querySelector('[data-panel="'+data.panel+'"]')?.focus({preventScroll:true});
  return;
 }
 if(data.prepChoice){
  const [key,index]=data.prepChoice.split(',');
  choiceFocus='[data-prep-choice="'+data.prepChoice+'"]';
  if(key==='role')data.role=index;
  else draft[key]=Number(index);
 }
 if(data.role!=null&&draft.role!==Number(data.role)){
  changeCharacter(Number(data.role));
 }else if(data.pick!=null){
  holding=holding===Number(data.pick)?null:Number(data.pick);feedback='';
 }else if(data.place&&holding!=null){
  const [x,y]=data.place.split(',').map(Number);
  if(!fits(inventory[holding],x,y,currentRole(),draft.gear))return;
  draft.gear.push({item:holding,x,y});
  returned=returned.filter(name=>name!==inventory[holding].name);
  holding=null;
 }else if(data.remove!=null){
  draft.gear=draft.gear.filter(entry=>entry.item!==Number(data.remove));
 }else if(data.map!=null||data.size!=null){
  const field=data.map!=null?'map':'size';
  const value=Number(data[field]);
  if(draft[field]===value)return;
  draft[field]=value;draft.spawn=null;
  feedback=field==='map'?'地图已更换，请重新选入口。':'地图规模已更换，请重新选入口。';
  choiceFocus=`[data-${field}="${value}"]`;
 }else if(button.hasAttribute('data-difficulty-open')||data.difficultyStep!=null){
  const delta=data.difficultyStep!=null?Number(data.difficultyStep):1;
  draft.level=Math.max(0,Math.min(difficultyCap,draft.level+delta));
  choiceFocus=draft.level===0?'[data-difficulty-open]':draft.level===difficultyCap||delta<0?'[data-difficulty-step="-1"]':'[data-difficulty-step="1"]';
 }else if(data.spawn!=null){
  draft.spawn=Number(data.spawn);feedback='';
 }else if(!choiceFocus)return;
 render();
 const match=choiceFocus||(data.pick!=null?`[data-pick="${data.pick}"]`:data.role!=null?`[data-role="${data.role}"]`:data.spawn!=null?`[data-spawn="${data.spawn}"]`:null);
 if(match)app.querySelector(match)?.focus({preventScroll:true});
});
app.addEventListener('change',event=>{
 const {id,value}=event.target;
 if(id==='cash'){
  draft.cash=Math.max(0,Math.min(200,Math.trunc(Number(value)||0)));
  event.target.value=draft.cash;
  return;
 }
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
const gearExample=new URLSearchParams(location.search).get('gear');
const routeExample=new URLSearchParams(location.search).get('route');
if(routeExample==='ruins'||routeExample==='hourglass'){
 showGearExample('near-full');
 draft.map=routeExample==='hourglass'?1:0;
 const exampleLevel=routeParams.get('level');
 draft.level=exampleLevel!==null?Math.min(difficultyCap,Math.max(0,Math.trunc(Number(exampleLevel))||0)):0;
 go(2);
}else if(gearExample==='near-full'||gearExample==='returned')showGearExample(gearExample);
else render();
fit();addEventListener('resize',fit);
