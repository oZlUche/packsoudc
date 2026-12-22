// Three layouts on library.html?variant=A#keepsakes. The scenario controls are for this prototype.
const keepsakeLayouts=['A','B','C'];
const keepMode=new URLSearchParams(location.search).get('variant');
let keepsakeVariant=keepsakeLayouts.includes(keepMode)?keepMode:'A';
let keepsakeSample=empty?'new':'current';
let selectedKeep=0;
let keepDetail=false;
const keepsakeNames={A:'陈列柜',B:'目录与详情',C:'按收集状态分区'};
const spyglass={image:'spyglass',name:'望远镜',owned:true,source:'序章二 · 岔路',ability:'悬浮地图节点可查看该节点的情报。'};
const lockedKeep={name:'未收集的纪念品',owned:false};
function keepEntries(){
 const base=[{...spyglass,owned:keepsakeSample!=='new'},lockedKeep];
 if(keepsakeSample!=='expanded')return base;
 return base.concat(Array.from({length:14},(_,i)=>({
  name:'陈列样本 '+(i+1),owned:i<8,sample:true
 })));
}
function keepArt(entry){
 if(!entry.owned)return '<span class="keep-mark" aria-hidden="true">？</span>';
 return entry.image?image(entry.image):'<span class="keep-mark sample" aria-hidden="true">样本</span>';
}
function keepName(entry){return entry.owned?entry.name:'未收集';}
function keepTile(entry,index){
 return `<button class="keep-tile ${entry.owned?'owned':'locked'}" data-keep="${index}" aria-label="${keepName(entry)}${entry.owned?'':'，展位 '+(index+1)}" aria-pressed="${selectedKeep===index}"><span class="keep-art">${keepArt(entry)}</span><strong>${keepName(entry)}</strong></button>`;
}
function keepFacts(entry){
 if(!entry.owned)return `<div class="keep-facts"><h2>未收集</h2>${entry.image?'<dl><dt>获得线索</dt><dd>序章二 · 岔路</dd></dl>':''}</div>`;
 return `<div class="keep-facts"><h2>${entry.name}</h2>${entry.sample?'<p>扩容排版用的示例展位</p>':`<dl><dt>获得来源</dt><dd>${entry.source}</dd><dt>解锁能力</dt><dd>${entry.ability}</dd></dl>`}</div>`;
}
function keepsakes(){
 const entries=keepEntries(),entry=entries[selectedKeep]||entries[0];
 const tiles=entries.map(keepTile).join('');
 const totalOwned=entries.filter(item=>item.owned).length;
 const heading=`<div class="line keep-heading"><h2>已收集 ${totalOwned} / ${entries.length}</h2>${keepsakeSample==='expanded'?'<small>扩展示例</small>':''}</div>`;
 if(keepsakeVariant==='B'){
  const rows=entries.map((item,index)=>`<button class="keep-row" data-keep="${index}" aria-pressed="${selectedKeep===index}">${keepArt(item)}<b>${keepName(item)}</b>${item.owned?'<small>已收集</small>':''}</button>`).join('');
  return `<article class="keeps keep-index">${heading}<section class="keep-list scroll" aria-label="纪念品目录">${rows}</section><section class="keep-inspect"><div class="keep-preview">${keepArt(entry)}</div>${keepFacts(entry)}</section></article>`;
 }
 if(keepsakeVariant==='C'){
  const group=(title,owned)=>`<div class="keep-group"><h2>${title}</h2><div class="keep-tray">${entries.map((item,index)=>item.owned===owned?keepTile(item,index):'').join('')||(owned?'<p>尚未收集纪念品</p>':'<p>已收集全部纪念品</p>')}</div></div>`;
  return `<article class="keeps">${heading}<section class="keep-groups scroll">${group('已收集',true)}${group('未收集',false)}</section><section class="keep-inline">${keepFacts(entry)}</section></article>`;
 }
 return `<article class="keeps">${heading}<section class="keep-grid scroll" aria-label="纪念品陈列柜">${tiles}</section>${keepDetail?`<div class="shade keep-shade"><section class="keep-dialog" role="dialog" aria-modal="true" aria-label="纪念品详情"><button data-keep-close>关闭　Esc</button><div class="keep-preview">${keepArt(entry)}</div>${keepFacts(entry)}</section></div>`:''}</article>`;
}
function keepActions(data,button){
 if(data.variant!=null){
  keepsakeVariant=keepsakeLayouts[(keepsakeLayouts.indexOf(keepsakeVariant)+Number(data.variant)+keepsakeLayouts.length)%keepsakeLayouts.length];
  const address=new URL(location.href);
  address.searchParams.set('variant',keepsakeVariant);
  address.hash='keepsakes';
  // File previews cannot always rewrite their query with history.replaceState.
  try{history.replaceState(null,'',address);}catch{}
 }else if(data.keepsample){
  keepsakeSample=data.keepsample;
  selectedKeep=0;
  scrolls.delete(stateKey());
 }else if(data.keep!=null){
  selectedKeep=Number(data.keep);
  keepDetail=keepsakeVariant==='A';
 }else if(button.hasAttribute('data-keep-close')){
  keepDetail=false;
 }else return false;
 render();
 const focus=keepDetail?'[data-keep-close]':button.hasAttribute('data-keep-close')?`[data-keep="${selectedKeep}"]`:null;
 if(focus)document.querySelector(focus)?.focus();
 return true;
}
function updateKeepControls(){
 const controls=$('keep-controls');
 controls.hidden=view!==2;
 if(controls.hidden)return;
 controls.querySelector('output').textContent=keepsakeVariant+' · '+keepsakeNames[keepsakeVariant];
 controls.querySelectorAll('[data-keepsample]').forEach(button=>{
  button.classList.toggle('active',button.dataset.keepsample===keepsakeSample);
 });
 if(keepDetail){
  document.querySelectorAll('header,.keep-heading,.keep-grid,aside,#keep-controls').forEach(element=>element.inert=true);
 }else{
  document.querySelectorAll('aside,#keep-controls').forEach(element=>element.inert=false);
 }
}
