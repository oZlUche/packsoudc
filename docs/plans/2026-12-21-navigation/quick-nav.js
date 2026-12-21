// Shared by the detailed base wireframes. The layout switch belongs to the review toolbar.
const quickNav = (() => {
 const ui=document.getElementById('ui');
 const paths={'集市':'','铁匠铺':'base.html?smith#blade','苗圃':'nursery.html','炼金':'alchemy.html','食堂':'canteen.html','万神院':'pantheon.html','科技':'tech.html','委托':'commission.html','图书馆':'library.html','仓库':'warehouse.html'};
 const trigger='<button type="button" data-quick aria-expanded="false">☰　快捷导航</button>';
 let vertical=!new URLSearchParams(location.search).has('horizontal');
 const toolbar=document.querySelector('aside');
 toolbar.insertAdjacentHTML('beforeend','<div class="directions"><button data-dir="h">横向</button><button data-dir="v">纵向</button></div>');
 function mark(){toolbar.querySelectorAll('[data-dir]').forEach(b=>b.classList.toggle('picked',vertical===(b.dataset.dir==='v')))}
 mark();
 const active=()=>ui.querySelector('.quick-layer');
 function close(){
  const layer=active();if(!layer)return;
  layer.remove();
  for(const item of ui.querySelectorAll('[data-blocked]')){item.inert=false;delete item.dataset.blocked}
  const b=ui.querySelector('[data-quick]');b.textContent='☰　快捷导航';b.setAttribute('aria-expanded','false');
 }
 function open(){
  close();
  const b=ui.querySelector('[data-quick]');if(!b||b.closest('[inert]')||ui.querySelector('.veil,.shade'))return;
  const title=ui.querySelector('header h1').textContent;
  const link=name=>{
   const url=paths[name],current=title===name||title==='科技树'&&name==='科技';
   if(current)return '<button data-quick aria-current="page">'+name+'</button>';
   if(!url)return '<button disabled>'+name+'</button>';
   const target=new URL(url,location.href);
   target.searchParams.set(vertical?'vertical':'horizontal','1');
   return '<a href="'+target.href+'">'+name+'</a>'
  };
  for(const item of ui.children)if(item.tagName!=='HEADER'&&!item.inert){item.inert=true;item.dataset.blocked=''}
  b.textContent='收起导航';b.setAttribute('aria-expanded','true');
  const list=Object.keys(paths);
  ui.insertAdjacentHTML('beforeend','<div class="quick-layer"><nav aria-label="快捷导航" class="quick-menu '+(vertical?'vertical':'')+'"><b>设施</b>'+list.slice(0,6).map(link).join('')+'<b>管理</b>'+list.slice(6).map(link).join('')+'</nav></div>');
  const layer=active();layer.style.top=ui.querySelector('header').offsetHeight+'px';
 }
 document.addEventListener('click',e=>{
  const dir=e.target.closest('[data-dir]'),toggle=e.target.closest('[data-quick]');
  if(dir||toggle||e.target.matches('.quick-layer')){
   e.stopImmediatePropagation();
   if(dir){vertical=dir.dataset.dir==='v';mark();open()}
   else if(active())close();else open();
  }else if(active()&&!e.target.closest('.quick-menu'))close()
 },true);
 document.addEventListener('keydown',e=>{if(e.key==='Escape'&&active()){e.stopImmediatePropagation();close();ui.querySelector('[data-quick]').focus()}},true);
 return {trigger,open,active};
})();