const roles=['安德烈乌斯','布鲁图斯','马库斯'];
const runs=Array.from({length:23},(_,i)=>{
 const failed=i%4===1,full=i===2,won=failed?4:full?19:9+i%9,elite=failed?1:full?5:2,core=failed?0:Number(i%3===2);
 const value=failed?0:full?1830:642+i*29;
 const parts=[failed?0:full?930:360+i*11,won*25+elite*35+core*150,failed?72:246+i*4];
 return {no:64-i,date:'12 月 '+(21-Math.floor(i/2))+' 日　'+(i%2?'14':'21')+'∶'+String(48-i).padStart(2,'0'),role:roles[i%3],map:i%2?'机关沙漏':'魔法废墟',difficulty:['普通','进阶一','进阶三'][i%3],failed,full,won,elite,core,value,parts,score:parts.reduce((s,n)=>s+n),safe:i%3===1?1:2,safeValue:i%3===1?56:128,coins:failed?0:165+i*4}
});
const pins=new Set([0,2,6,11,20,21,22]);let pinnedOnly=false;
function records(){
 if(empty)return '<article class="panel"><div class="empty">暂无出征记录</div></article>';
 const ids=runs.map((r,i)=>i).filter(i=>pinnedOnly?pins.has(i):i<20);
 if(!ids.includes(record))record=ids[0]??-1;
 const history=ids.map(i=>{
  const r=runs[i],p=pins.has(i);
  return '<div class="run '+(record===i?'selected':'')+'"><button class="summary" data-run="'+i+'" aria-pressed="'+(record===i)+'"><b>第 '+r.no+' 局　'+r.role+'</b><b class="'+(r.failed?'loss':'win')+'">'+(r.failed?'战败':'成功撤离')+'</b><small>'+r.map+' · '+r.difficulty+'</small><span>'+r.score+' 分</span></button><button class="pin '+(p?'saved':'')+'" data-pin="'+i+'" aria-label="'+(p?'取消收藏':'收藏')+'第'+r.no+'局" >'+(p?'★':'☆')+'</button></div>'
 }).join('');
 const left='<section class="log"><div class="line"><h2>出征记录</h2><i></i><button data-pins="0" class="'+(!pinnedOnly?'active':'')+'">最近 20</button><button data-pins="1" class="'+(pinnedOnly?'active':'')+'">★ 收藏 '+pins.size+'</button></div><div class="logList scroll">'+history+'</div></section>';
 if(record<0)return '<article class="history">'+left+'<div class="empty">暂无收藏记录</div></article>';
 const i=record,r=runs[i],outcome=r.failed?'战败 · 核心挑战失败':'成功撤离';
 const intro='<div class="intro"><div class="line"><h2>第 '+r.no+' 局　'+r.role+'</h2><b class="'+(r.failed?'loss':'win')+'">'+outcome+'</b><i></i><small>'+r.date+'</small></div><div class="line">'+r.map+'　·　'+r.difficulty+'　·　'+(i%2?'中型':'大型')+'地图<i></i>等级 '+(r.failed?5:r.full?18:11)+'　　'+['自然之神　信力 32','无信者','日神　信力 58'][i%3]+'<button data-inspect="cards">本局选牌　'+r.cards.length+' 张 ›</button></div></div>';
 const block=(title,rows)=>'<div><h3>'+title+(title==='战斗统计'?'<button data-inspect="battle">展开详情 ›</button>':'')+'</h3>'+rows.map(([k,v])=>'<div class="line">'+k+'<i></i><b>'+v+'</b></div>').join('')+'</div>';
 const numbers='<section class="numbers">'+block('战斗统计',[['战斗场次',r.won+Number(r.failed)],['胜 / 负',r.won+' / '+Number(r.failed)],['击败精英',r.elite],['击败核心',r.core]])+block('探索统计',[['行动步数',r.failed?18:46+i],['到达节点',r.failed?15:32+i],['搜索',r.failed?6:14+i],['合成',i%5+1]])+block('得分明细',[['战利',r.parts[0]],['战绩',r.parts[1]],['探索',r.parts[2]],['总分',r.score]])+'</section>';
 const count=r.loot.reduce((s,a)=>s+a[1],0);
 const tiles=r.loot.map(([idx,n])=>{
  const [id,name,t]=items[idx];
  return '<div class="entry" data-index="'+idx+'" data-quantity="'+n+'" tabindex="0">'+image(id)+(n>1?'<b class="qty">×'+n+'</b>':'')+'<span class="name" style="color:'+colors[t]+'">'+name+'</span></div>'
 }).join('');
 const cargo=`<section class="cargo"><div class="line"><button data-layout="0" class="${layout?'':'active'}">道具列表</button><button data-layout="1" class="${layout?'active':''}">背包布局</button><small>带出 ${r.loot.length} 种 · ${count} 件</small><small id="range"></small><i></i>道具价值 <b>${r.value}</b>　剩余金币 <b>${r.coins}</b></div>
 ${layout?snapshot(r):'<div class="contents scroll">'+(tiles||'<div class="empty">背包道具全部遗失，可切换至「背包布局」查看战败前快照。</div>')+'</div>'}
 <div class="line result"><b>保险箱</b><span>${r.safe} 件</span><i></i>保险箱价值 <b>${r.safeValue}</b></div></section>`;
 return '<article class="history">'+left+'<div class="report">'+intro+numbers+cargo+'</div></article>'
}

let layout=0,opener;
const skills=[['锋锐','武器伤害 +4%','刃'],['持久','耐力上限 +6','盾'],['迅捷','武器急速 +3%','风'],['调息','耐力回复 +0.6','息'],['熟练','武器耐力消耗 −3%','技'],['安歇','提高休息收益','营']];
const blessings=[
 [['生长','战斗结束时，获得你新生层数 10% 的生命上限（本局有效）','叶'],['护佑','每 10 秒移除所有新生，获得等同于层数 50% 的护甲','叶'],['凋零','对手获得枯萎时，失去层数 33% 的生命上限','叶']],
 [],[['日光浴','白昼每秒获得 1 层日光，黑夜每秒失去 1 层','日'],['日蚀','白昼同时视为黑夜','日']]
];
// Sample snapshots use the actual item masks. Both views derive from the same placements.
const singletons=items.map((a,i)=>i).filter(i=>items[i][4]===1&&!items[i][3].includes('keepsake'));
runs.forEach((r,i)=>{
 const used=new Set(),counts=new Map();
 r.cards=skills.slice(0,r.failed?4:6).concat(blessings[i%3].map(c=>[...c,i%3?'日神':'自然之神']));
 r.pack=[];
 function place(idx){
  const mask=items[idx][5];
  for(let y=0;y<=6-mask.length;y++)for(let x=0;x<=10-mask[0].length;x++){
   const cells=[];
   mask.forEach((row,j)=>[...row].forEach((v,k)=>{if(v==='1')cells.push((y+j)*10+x+k)}));
   if(cells.some(c=>used.has(c)))continue;
   cells.forEach(c=>used.add(c));counts.set(idx,(counts.get(idx)||0)+1);
   r.pack.push({idx,x,y,w:mask[0].length,h:mask.length});return
  }
 }
 const gear=i%2?'大棒 手斧 手弩':'阔剑 战斧 轻弩';
 const goods=r.full?'皮甲 麦酒 治愈药剂 铜锭':'皮甲 麦酒 兽肋排 治愈药剂 大块兽肉 鹿角 蜂蜜罐 血色红宝石 绷带卷 烤肉块 烤肉块 治愈药剂 铁矿石 粗制弓';
 (gear+' '+goods).split(' ').forEach(name=>place(items.findIndex(a=>a[1]===name)));
 for(let j=0;j<singletons.length&&used.size<(r.full?60:r.failed?42:52);j++)place(singletons[(j+i*9)%singletons.length]);
 r.cells=used.size;r.loot=r.failed?[]:[...counts]
});
function snapshot(r){
 const pos=(x,y,w,h)=>'left:'+x*10+'%;top:'+y*100/6+'%;width:'+w*10+'%;height:'+h*100/6+'%';
 const packs=['war_pack','bag_leather','sack','belt_potion','hunting_bag','bag_leather','war_pack','belt_potion'];
 let x=0;
 const base=packs.map((id,i)=>{
  const w=items.find(a=>a[0]===id)[5][0].length;
  const html='<div class="pack" style="'+pos(x,i<4?0:3,w,3)+'">'+image(id)+'</div>';x=(x+w)%10;return html
 }).join('');
 const objects=r.pack.map(({idx,x,y,w,h})=>`<div class="entry" data-index="${idx}" data-snap tabindex="0" style="${pos(x,y,w,h)}">${image(items[idx][0])}</div>`).join('');
 return `<div class="snapshot"><div class="board">${base+objects}</div><div class="caption"><h2 class="${r.failed?'loss':'win'}">${r.failed?'战败前':'撤离时'}的背包</h2><p>装有 ${r.pack.length} 件　·　占用 ${r.cells} / 60 格</p><p>${r.failed?'背包内道具均已遗失。<br>仅保留保险箱内的物品。':'重复道具按原位置分别显示。'}</p></div></div>`
}
function combat(r){
 const n=r.won+Number(r.failed),total=n*320;
 const bars=[45,30,20,5].map((share,j)=>{
  const [id,name]=items[r.pack[j].idx];
  return `<div class="damage">${j===3?'<span>＋</span>':image(id)}<div><div class="line">${j===3?'其他来源':name}<i></i><b>${total*share/100}</b>　${share}%</div><div class="track"><div style="width:${share}%"></div></div></div></div>`
 }).join('');
 const fields=rows=>rows.map(([k,v])=>'<p class="line">'+k+'<i></i><b>'+v+'</b></p>').join('');
 const secs=n*27+13;
 return `<div class="combat"><div><h2 class="line">伤害来源<i></i>总伤害　${total.toLocaleString()}</h2>${bars}</div><div><h2>承伤与恢复</h2>${fields([['承受伤害',n*116],['护甲吸收',n*42],['格挡次数',n*3],['生命恢复',n*56]])}</div><div><h2>战斗进程</h2>${fields([['战斗时长',Math.floor(secs/60)+' 分 '+secs%60+' 秒'],['胜 / 负',r.won+' / '+Number(r.failed)],['击败普通敌人',r.won-r.elite-r.core],['击败精英',r.elite],['击败核心',r.core]])}</div></div>`
}
function inspectRun(mode,b){
 const r=runs[record],battle=mode==='battle';
 opener=b;$('tip')?.remove();
 const cards=r.cards.map(([name,desc,mark,god],j)=>`<button class="choice ${god?'faith':''}" aria-describedby="effect${j}"><small>${god?god+' · 神牌':'普通卡牌'}</small><strong>${mark}</strong><b>${name}</b><span id="effect${j}">${desc}</span></button>`).join('');
 $('ui').insertAdjacentHTML('beforeend',`<div class="shade" id="detail"><div role="dialog" aria-modal="true" aria-labelledby="modalName"><div class="line"><h2 id="modalName">${battle?'战斗统计':'本局选牌'}</h2><small>第 ${r.no} 局　·　${r.role}　·　${r.failed?'战败':'成功撤离'}</small><i></i>${battle?r.won+Number(r.failed)+' 场战斗':r.cards.length+' 张　·　神牌 '+r.cards.filter(c=>c[3]).length+' 张'}<button data-dismiss>关闭　Esc</button></div>${battle?combat(r):'<div class="choices">'+cards+'</div>'}</div></div>`);
 document.querySelectorAll('#ui>header,#ui>article,aside').forEach(el=>el.inert=true);
 $('detail').onclick=e=>{if(e.target===$('detail'))closeRun()};
 $('detail').querySelector('[data-dismiss]').focus()
}
function closeRun(){
 $('detail').remove();document.querySelectorAll('#ui>header,#ui>article,aside').forEach(el=>el.inert=false);opener.focus()
}
