// Three layouts for the same authored encyclopedia entries.
const wikiCategories={flow:'流程',bag:'背包',combat:'战斗规则',faith:'信仰',map:'地图',meta:'局外'};
const wikiLayouts=['三栏目录','折叠目录','横向分类'];
const wikiVariants=['A','B','C'];
const wikiPreset=new URLSearchParams(location.search).get('variant');
let wikiLayout=Math.max(0,wikiVariants.indexOf(wikiPreset));
let wikiCategory='flow',wikiArticle='extraction_and_defeat',wikiQuery='';
const wikiSorted=[...wikiPages].sort((a,b)=>a[3]-b[3]||a[0].localeCompare(b[0]));
const wikiById=new Map(wikiPages.map(page=>[page[0],page]));
const wikiByName=new Map(wikiPages.map(page=>[page[1],page]));
const wikiSectionTitles={
 extraction_and_defeat:['如何撤离','开放新地图','撤离点费用和关闭时间','战败会失去什么'],
 drag_and_rotate:['拖动与旋转','落点提示','移动和更换整个包','拖动合成'],
 encumbrance:['什么计入负重','负重上限','吃力','超重','寸步难行']
};
function wikiEscape(value){
 return value.replace(/[&<>"']/g,char=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[char]));
}
function wikiMatches(){
 const terms=wikiQuery.toLocaleLowerCase().trim().split(/\s+/).filter(Boolean);
 if(!terms.length)return [];
 const scored=wikiSorted.map(page=>{
  const [,title,category,,body]=page;
  const headline=title.toLocaleLowerCase(),text=body.toLocaleLowerCase();
  if(!terms.every(term=>headline.includes(term)||text.includes(term)||wikiCategories[category].includes(term)))return null;
  return {page,score:terms.filter(term=>headline.includes(term)).length};
 }).filter(Boolean).sort((a,b)=>b.score-a.score);
 return scored.map(result=>result.page);
}
function wikiArticleButtons(pages,searching=false){
 return pages.map(([id,title,category])=>`<button data-wiki-page="${id}" ${wikiArticle===id?'aria-current="page"':''}><span>${wikiEscape(title)}</span>${searching?'<small>'+wikiCategories[category]+'</small>':''}</button>`).join('');
}
function wikiCategoryButtons(){
 return Object.entries(wikiCategories).map(([id,label])=>{
  const pressed=!wikiQuery.trim()&&wikiCategory===id;
  return `<button data-wiki-category="${id}" class="${pressed?'active':''}" aria-pressed="${pressed}">${label}<small>${wikiPages.filter(page=>page[2]===id).length}</small></button>`;
 }).join('');
}
function wikiContents(){
 const contents=category=>wikiSorted.filter(page=>page[2]===category);
 if(wikiQuery.trim()){
  const matches=wikiMatches();
  return `<h2 class="wiki-results-label" aria-live="polite">${matches.length} 个搜索结果</h2>${wikiArticleButtons(matches,true)||'<p class="wiki-empty">没有匹配条目，试试更短的关键词。</p>'}`;
 }
 if(wikiLayout===1)return Object.entries(wikiCategories).map(([category,name])=>`<div class="wiki-group"><button data-wiki-category="${category}" aria-expanded="${category===wikiCategory}"><span>${category===wikiCategory?'▾':'▸'}　${name}</span><small>${contents(category).length}</small></button>${category===wikiCategory?'<div class="wiki-branches">'+wikiArticleButtons(contents(category))+'</div>':''}</div>`).join('');
 return wikiArticleButtons(contents(wikiCategory));
}
function wikiBody(){
 const [id,title,category,,body,related]=wikiById.get(wikiArticle);
 const heads=wikiSectionTitles[id]||[];
 const paragraphs=wikiEscape(body).split(/\n\s*\n/).map((text,index)=>{
  const heading=heads[index]?'<h3>'+heads[index]+'</h3>':'';
  return heading+'<p>'+text.replace(/\{b\}/g,'<strong>').replace(/\{\/b\}/g,'</strong>')+'</p>';
 }).join('');
 const links=[...new Set(related.map(key=>wikiById.get(key)||wikiByName.get(key)).filter(page=>page&&page[0]!==id))];
 return `<header class="wiki-title"><small>${wikiCategories[category]}</small><h2>${wikiEscape(title)}</h2></header><div class="wiki-text">${paragraphs}${links.length?`<div class="wiki-related"><h3>相关阅读</h3>${links.map(page=>`<button data-wiki-related="${page[0]}">${wikiEscape(page[1])}</button>`).join('')}</div>`:''}</div>`;
}
function encyclopedia(){
 const categoryNav=`<nav class="wiki-categories" aria-label="百科分类">${wikiCategoryButtons()}</nav>`;
 return `<article class="wiki wiki-variant-${wikiLayout}"><div class="line wiki-heading"><label for="wiki-search">搜索</label><input id="wiki-search" type="search" value="${wikiEscape(wikiQuery)}" placeholder="搜索标题或正文"><span>${wikiPages.length} 篇机制说明</span></div>
 ${wikiLayout===2?categoryNav:''}<div class="wiki-layout">${wikiLayout===0?categoryNav:''}
 <section class="wiki-index scroll" aria-label="条目列表">${wikiContents()}</section>
 <section class="wiki-page scroll" aria-label="百科正文" tabindex="0">${wikiBody()}</section></div></article>`;
}
function wikiStateKey(){return [wikiLayout,wikiCategory,wikiQuery].join(':');}
function updateWikiControls(){
 const controls=$('wiki-controls');
 controls.hidden=view!==4;
 if(!controls.hidden)controls.querySelector('output').textContent=wikiVariants[wikiLayout]+' · '+wikiLayouts[wikiLayout];
}
function wikiSelect(id){
 wikiArticle=id;
 if(!wikiQuery.trim())wikiCategory=wikiById.get(id)[2];
}
function wikiActions(data){
 let focus='';
 if(data.wikiMode!=null){
  wikiLayout=(wikiLayout+Number(data.wikiMode)+wikiVariants.length)%wikiVariants.length;
  const address=new URL(location.href);
  address.searchParams.set('variant',wikiVariants[wikiLayout]);address.hash='encyclopedia';
  try{history.replaceState(null,'',address);}catch{}
 }else if(data.wikiCategory){
  wikiQuery='';wikiCategory=data.wikiCategory;
  if(wikiById.get(wikiArticle)[2]!==wikiCategory)wikiSelect(wikiSorted.find(page=>page[2]===wikiCategory)[0]);
  focus=`[data-wiki-category="${wikiCategory}"]`;
 }else if(data.wikiPage){
  wikiSelect(data.wikiPage);focus=`[data-wiki-page="${wikiArticle}"]`;
 }else if(data.wikiRelated){
  wikiQuery='';wikiSelect(data.wikiRelated);focus=' .wiki-page';
 }else return false;
 render();
 const page=document.querySelector('.wiki-page');
 page.scrollTop=0;
 const index=document.querySelector('.wiki-index');
 const selected=index.querySelector('[aria-current="page"]');
 if(!wikiQuery.trim()&&selected)selected.scrollIntoView({block:'nearest'});
 if(focus)document.querySelector(focus)?.focus({preventScroll:true});
 return true;
}
document.addEventListener('input',event=>{
 if(event.target.id!=='wiki-search')return;
 wikiQuery=event.target.value;
 if(!wikiQuery.trim())wikiCategory=wikiById.get(wikiArticle)[2];
 document.querySelectorAll('[data-wiki-category]').forEach(button=>{
  const active=!wikiQuery.trim()&&button.dataset.wikiCategory===wikiCategory;
  if(button.hasAttribute('aria-pressed')){
   button.setAttribute('aria-pressed',active);
   button.classList.toggle('active',active);
  }
 });
 const index=document.querySelector('.wiki-index');
 index.innerHTML=wikiContents();index.scrollTop=0;
});
document.addEventListener('keydown',event=>{
 if(event.target.id!=='wiki-search'||event.key!=='Enter'||event.isComposing)return;
 event.preventDefault();
 document.querySelector('.wiki-index [data-wiki-page]')?.click();
});
function clearWikiSearch(){
 const input=$('wiki-search');
 if(!input||!input.value)return false;
 input.value='';
 input.dispatchEvent(new Event('input',{bubbles:true}));
 input.focus();
 return true;
}
