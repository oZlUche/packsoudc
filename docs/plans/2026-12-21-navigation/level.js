// 上面一排等级代替「升到几级、这张是第几级的、还要选几次」三行字。方的是质变那一级
const state={scene:query.get('scene')||'normal'};
toolbar([[['scene','normal','平常升级'],['scene','queue','连升几级'],['scene','big','质变 · 最多十张']]]);
const L='ui/level/card_';
const DECK=[
 ['大地之神','发掘','立刻进行一次符合当前地图材料倾向的搜索','ui/faith/earth'],['探索','细翻','下一个搜索点多搜 1 次',L+'next_search'],['探索','耐行','体力上限 +1',L+'vitality'],
 ['武器','锋锐','伤害 +4%',L+'weapon_damage',2],['属性','绵长','耐力 +4%',L+'stamina_pct'],['探索','背负','负重上限 +3',L+'carry',1],
 ['属性','体魄','生命 +10','ui/effects/axis_max_hp_pos',1],['武器','迅捷','急速 +3%',L+'weapon_haste'],['武器','精准','暴击率 +2%',null]];
const BIG=[['大地共鸣','每次在材料节点搜索时，额外掉落一件道具，并根据稀有度获得经验值'],['举重若轻','所有武器重量越重，耐力消耗越低'],['万象','本局每进入过一个不同类型的节点，获得的经验 +10%，获得的金钱 +10%'],['支柱','每件非【穹顶】且非【大地】道具成为【支柱】，开战时每件【支柱】使自身获得随机增益 ×5'],['修行','每进入一个新节点，获得等同于负重盈余的经验值'],['磐石','每件【大地】开战时提供格子数 × 8 的护甲，同时重量 +50%','护甲 +48　负重 +6'],['天光','每件【穹顶】开战时造成格子数 × 5 的真实伤害'],['基石','进入新节点时，随机一个【大地】成为【基石】，【基石】无法被移动、丢弃或合成，每件【基石】根据类型和稀有度提供增益'],['苦劳','每进入一个新节点，获得等同于负重的金钱'],['锻炼','每进入一个新节点，耐力或生命上限增加等同于【大地】数量 50% 的数值']];
const START={normal:{levels:[4],reroll:2,ban:1,skip:1},queue:{levels:[5,6,7],reroll:2,ban:1,skip:1},big:{levels:[6],reroll:0,ban:0,skip:0}};
let q,off,banning,bag=query.has('bag');
function enter(){q={...START[state.scene],at:0};off=0;banning=false;modal=null;render()}
const level=()=>q.levels[q.at];
const isBig=()=>level()%6===0;
function steps(){
 const top=q.levels.at(-1),from=Math.max(2,Math.min(level()-3,top-4)),out=[];
 for(let n=from;n<from+7;n++)out.push(`<span class="${n%6===0?'big ':''}${n<level()?'done':n===level()?'on':''}"${q.levels.includes(n)&&n>level()?' style="border-color:#21574e;color:#21574e"':''}><b>${n}</b></span>`);
 return `<div class="panel steps">${out.join('<u></u>')}</div>`;
}
function cards(){
 if(isBig())return `<div class="cards spread">${BIG.map(([n,t,now],i)=>`<button class="pick" data-pick="${i}"><div>${pic('ui/faith/earth',30)}<strong>${n}</strong></div><p>${t}</p><small class="good">${now||''}</small></button>`).join('')}</div>`;
 return `<div class="cards">${[0,1,2].map(i=>DECK[(off+i)%9]).map(([k,n,t,img,had],i)=>`<button class="pick k${k}" data-pick="${i}"><span class="kind">${k}</span>${img?.includes('faith')?pic(img,108):pic(img||'ui/effects/axis_crit_chance_pos',108,'icon pale')}<strong>${n}</strong><p>${t}</p><small>${had?`第 ${had+1} 层`:''}</small></button>`).join('')}</div>`;
}
// 背包是盖在牌上面的一扇窗，再按一次收起，牌和已选的都不变
function bagWindow(){
 const [w,b]=[fights[0].boards[0],fights[0].defs];
 return `<div class="bag-shade"><section class="panel bag" role="dialog" aria-label="背包"><div class="line"><h2>背包</h2><i></i><button data-bag aria-label="关闭">×</button></div>${boardHtml(w,b,{cell:66})}</section></div>`;
}
function render(){
 markToolbar(state);
 const keys=isBig()?'<button data-say="用背包试摆">用背包试摆</button>':[['reroll','重选'],['ban',banning?'点一张牌禁用':'禁用'],['skip','跳过']].map(([k,n])=>`<button data-key="${k}" class="${k==='ban'&&banning?'active':''}" ${q[k]?'':'disabled'}>${n}<b>${q[k]}</b></button>`).join('');
 draw(hud({level:level()})+`<article class="lift">${steps()}${cards()}<div class="keys">${keys}</div>${bag?bagWindow():''}</article>`);
 const key=app.querySelector('header [data-say="背包"]');key.removeAttribute('data-say');key.dataset.bag='';key.classList.toggle('active',bag)
}
function next(){off=(off+3)%9;if(q.at<q.levels.length-1){q.at++;render()}else say('选好了','回到地图。')}
document.addEventListener('click',e=>{
 const b=e.target.closest('button');if(!b)return;const d=b.dataset;
 if(d.set){state[d.set]=d.value;bag=false;enter()}
 else if('dismiss' in d)enter();
 else if('bag' in d){bag=!bag;render()}
 else if(d.pick){
  if(banning){banning=false;q.ban--;off=(off+3)%9;render();return}
  next();
 }
 else if(d.key==='reroll'){q.reroll--;off=(off+3)%9;render()}
 else if(d.key==='ban'){banning=!banning;render()}
 else if(d.key==='skip'){q.skip--;next()}
});
document.addEventListener('keydown',e=>{if(modal||e.repeat)return;if(e.key==='b'||e.key==='B'){bag=!bag;render()}else if(e.key==='Escape'&&bag){bag=false;render()}});
enter();fit();
