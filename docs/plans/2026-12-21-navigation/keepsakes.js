// The exhibit is a read-only record of collected items, with an editable selection of display slots.
const exhibits=[
 {key:'featured', label:'我的陈列'},
 {key:'mythic', label:'神话藏品'},
 {key:'weapons', label:'武器'},
 {key:'special', label:'特殊道具'}
];
const specialItems=[
 {id:'spyglass', source:'序章二 · 岔路', use:'悬浮地图节点可查看该节点的情报。'}
];
const sampleFeatured=['blood_ruby','bengshan','golden_chariot','spyglass',null,null];
let exhibitTab='featured';
let featured=[...sampleFeatured];
let newFeatured=Array(sampleFeatured.length).fill(null);
let exhibitSlot=null;
let exhibitDetail=null;
let exhibitFilter='all';
const exhibitItems=new Map(items.map(item=>[item[0],item]));
for(const id of [...sampleFeatured,'golden_colossus','star_astrolabe'])if(id)seen.add(id);
const galleryCollection=items.filter(([id,,,tags])=>seen.has(id)&&!tags.includes('keepsake'));
function exhibitCollection(filter){
 if(empty)return [];
 const special=specialItems.map(({id})=>exhibitItems.get(id));
 if(filter==='special')return special;
 if(filter==='mythic')return galleryCollection.filter(item=>item[2]===5);
 if(filter==='weapons')return galleryCollection.filter(item=>item[3].includes('weapon'));
 return special.concat(galleryCollection).sort((a,b)=>b[2]-a[2]);
}
function exhibitSlots(){return empty?newFeatured:featured;}
function exhibitName(item){return item[1]+(item[3].includes('lesser')?'（弱化版）':'');}
function exhibitLabel(item){
 return item[3].includes('keepsake')?'特殊道具':rarities[item[2]];
}
function exhibitTabs(){
 return exhibits.map(({key,label})=>`<button data-ex-tab="${key}" aria-pressed="${exhibitTab===key}" class="${exhibitTab===key?'active':''}">${label}</button>`).join('');
}
function exhibitTile(item,slot){
 const numbered=slot!=null;
 if(!item)return `<button class="ex-open-slot" data-ex-slot="${slot}"><span aria-hidden="true">＋</span><strong>添加展品</strong></button>`;
 const [id,,rarity]=item;
 const name=exhibitName(item);
 const rarityColor=colors[rarity];
 return `<div class="ex-case">
  <button class="ex-tile" data-ex-item="${id}" aria-label="查看${name}"><span class="ex-object">${image(id)}</span><strong>${name}</strong><small style="color:${rarityColor}">${exhibitLabel(item)}</small></button>
  ${numbered?`<button class="ex-adjust" data-ex-slot="${slot}" aria-label="更换或撤下${name}">更换</button>`:''}
 </div>`;
}
function exhibitPicker(){
 const slots=exhibitSlots(),picked=slots[exhibitSlot];
 const options=[{key:'all',label:'全部'},...exhibits.slice(1)];
 const list=exhibitCollection(exhibitFilter);
 return `<section class="ex-picker"><div class="line"><h2>${picked?'更换展品':'选择展品'}</h2><i></i><button data-ex-close>关闭</button></div>
  <div class="ex-filters">${options.map(({key,label})=>`<button data-ex-filter="${key}" aria-pressed="${exhibitFilter===key}" class="${exhibitFilter===key?'active':''}">${key==='mythic'?'神话':label}</button>`).join('')}</div>
  <input type="search" id="ex-search" aria-label="搜索藏品" placeholder="搜索藏品名称"><div class="ex-results scroll">${list.map(item=>{
   const [id]=item,shown=slots.includes(id);
   const name=exhibitName(item);
   return `<div class="ex-option">${image(id)}<div><b>${name}</b><small>${exhibitLabel(item)}</small></div><i></i><button data-ex-add="${id}" ${shown?'disabled':''}>${id===picked?'本展位':shown?'已陈列':'陈列'}</button></div>`;
  }).join('')||'<p class="ex-empty">还没有可陈列的藏品</p>'}</div>
  ${picked?`<div class="ex-remove"><button data-ex-remove>撤下${exhibitName(exhibitItems.get(picked))}</button></div>`:''}
 </section>`;
}
function exhibitDialog(item){
 const [id]=item;
 const name=exhibitName(item);
 const special=specialItems.find(entry=>entry.id===id);
 const category=item[3].includes('weapon')?'武器':item[3].includes('valuable')?'贵重品':'道具';
 const onDisplay=exhibitSlots().includes(id);
 return `<div class="shade ex-shade"><section class="ex-dialog" role="dialog" aria-modal="true" aria-label="${name}">
  <button class="ex-dismiss" data-ex-dismiss>关闭　Esc</button><div class="ex-preview">${image(id)}</div>
  <div><h2>${name}</h2><p>${special?'特殊道具':exhibitLabel(item)+' · '+category}</p>
  ${special?`<dl><dt>获得来源</dt><dd>${special.source}</dd><dt>解锁能力</dt><dd>${special.use}</dd></dl>`:''}
  <button class="ex-place" data-ex-feature="${id}" ${onDisplay?'disabled':''}>${onDisplay?'已在我的陈列':'放入我的陈列'}</button></div>
 </section></div>`;
}
function keepsakes(){
 const slots=exhibitSlots();
 const personal=exhibitTab==='featured';
 const picker=personal&&exhibitSlot!=null;
 const list=personal?slots.map(id=>id?exhibitItems.get(id):null):exhibitCollection(exhibitTab);
 return `<article class="exhibit ${pendingExhibit?'replacing':''}"><div class="line ex-head"><nav aria-label="陈列柜分类">${exhibitTabs()}</nav><i></i><small>${personal?slots.filter(Boolean).length+' / '+slots.length+' 件展品':list.length+' 件已收集'}</small></div>
 ${pendingExhibit?'<div class="line ex-pending"><b>选择要替换的展品</b><span>将展出 '+exhibitName(exhibitItems.get(pendingExhibit))+'</span><i></i><button data-ex-cancel>取消</button></div>':''}
 <div class="ex-body ${picker?'choosing':''}"><section class="ex-display scroll" aria-label="展品"><div class="ex-grid ${personal?'personal':''}">${list.map((item,index)=>exhibitTile(item,personal?index:null)).join('')||(exhibitTab==='special'?'<p class="ex-empty">尚未获得特殊道具</p>':'<p class="ex-empty">尚未收集这类道具</p>')}</div>
 ${personal&&!slots.some(Boolean)?'<p class="ex-empty ex-hint">从已收集的藏品中挑选展品</p>':''}</section>${picker?exhibitPicker():''}</div>
 ${exhibitDetail?exhibitDialog(exhibitItems.get(exhibitDetail)):''}</article>`;
}
function resetExhibitView(){
 exhibitTab='featured';exhibitSlot=null;exhibitDetail=null;pendingExhibit=null;
}
let pendingExhibit=null;
let exhibitOpener=null;
function keepActions(data,button){
 const slots=exhibitSlots();
 let focus=null;
 if(data.exTab){
  exhibitTab=data.exTab;exhibitSlot=null;pendingExhibit=null;
 }else if(data.exSlot!=null){
  const next=Number(data.exSlot);
  if(pendingExhibit){
   slots[next]=pendingExhibit;pendingExhibit=null;exhibitSlot=null;
   focus=`[data-ex-slot="${next}"]`;
  }else{
   exhibitSlot=next;exhibitFilter='all';focus='[data-ex-close]';
  }
 }else if(button.hasAttribute('data-ex-close')){
  focus=`[data-ex-slot="${exhibitSlot}"]`;
  exhibitSlot=null;
 }else if(data.exFilter){
  exhibitFilter=data.exFilter;
  focus=`[data-ex-filter="${exhibitFilter}"]`;
 }else if(data.exAdd){
  const target=exhibitSlot;
  if(!slots.includes(data.exAdd))slots[target]=data.exAdd;
  exhibitSlot=null;focus=`[data-ex-slot="${target}"]`;
 }else if(button.hasAttribute('data-ex-remove')){
  const target=exhibitSlot;
  slots[target]=null;exhibitSlot=null;focus=`[data-ex-slot="${target}"]`;
 }else if(data.exItem){
  exhibitOpener=data.exItem;exhibitDetail=data.exItem;focus='[data-ex-dismiss]';
 }else if(button.hasAttribute('data-ex-dismiss')){
  exhibitDetail=null;focus=`[data-ex-item="${exhibitOpener}"]`;
 }else if(data.exFeature){
  const free=slots.indexOf(null);
  exhibitTab='featured';exhibitDetail=null;exhibitSlot=null;
  if(free>=0){slots[free]=data.exFeature;focus=`[data-ex-item="${data.exFeature}"]`;}
  else{pendingExhibit=data.exFeature;focus='[data-ex-slot="0"]';}
 }else if(button.hasAttribute('data-ex-cancel')){
  pendingExhibit=null;
 }else return false;
 render();
 if(focus)document.querySelector(focus)?.focus();
 return true;
}
function updateExhibit(){
 const open=view===2&&!!exhibitDetail;
 document.querySelectorAll('aside,header,.ex-head,.ex-body').forEach(element=>element.inert=open);
}

document.addEventListener('input',event=>{
 if(event.target.id!=='ex-search')return;
 const query=event.target.value.trim();
 document.querySelectorAll('.ex-option').forEach(row=>{
  row.hidden=!row.querySelector('b').textContent.includes(query);
 });
 document.querySelector('.ex-results').scrollTop=0;
});