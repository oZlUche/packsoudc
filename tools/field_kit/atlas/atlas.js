'use strict';
const $ = id => document.getElementById(id);
const artPath = '../../../assets/items/';
const rarity = ['普通','优良','稀有','史诗','传说','神话'];
const weapons = new URLSearchParams(location.search).has('weapons');
// Visual families for comparing silhouettes. These never change an item's combat tags.
const weaponColumns = [
  ['匕首与短刃','单手剑','双手剑与巨刃','双持武器'],
  ['枪矛与长柄','战斧与巨斧','锤与棍棒'],
  ['弯刀与异刃','弓','弩','法杖与权杖']
].map(col=>col.map(k=>[k]));
function family(id) {
  if (/twin_|flaying_hooks|shuangsheng/.test(id)) return '双持武器';
  if (/crossbow|poxiao/.test(id)) return '弩';
  if (/bow$|zhuixing/.test(id)) return '弓';
  if (/staff|wand|jimie/.test(id)) return '法杖与权杖';
  if (/maul|hammer|club|bengshan|tibia_violence/.test(id)) return '锤与棍棒';
  if (/spear|lance|halberd|glaive|pole_axe|guanri/.test(id)) return '枪矛与长柄';
  if (/axe$/.test(id)) return '战斧与巨斧';
  if (/greatsword|execution_blade|decapitator_blade/.test(id)) return '双手剑与巨刃';
  if (/sword|rapier|duanshui/.test(id)) return '单手剑';
  if (/scimitar|cleaver|pendulum_blade/.test(id)) return '弯刀与异刃';
  if (/piercer|spike|dagger|chana|_fang$|knife|silent_blade|stiletto|throat_cutter|bloodletter|festering_blade/.test(id)) return '匕首与短刃';
  return '其他武器';
}
const entries=weapons ? inventory.filter(o=>o.kind==='武器').map(o=>({...o,kind:family(o.id)})) : inventory;
if(weapons){
  document.title='行囊图鉴 · 全武器';
  document.querySelector('h1').textContent='武器图鉴';
  document.querySelector('.brand small').textContent='FIELD KIT　/　ARMORY';
  document.querySelector('.brand img').src=artPath+'@2x/executioner_axe.png';
  $('collection').textContent='全道具图鉴';
  $('collection').href='index.html';
  document.querySelector('footer span').textContent='行囊图鉴　◇　武器静态贴图';
}
const columns = weapons ? weaponColumns : [
  [['武器'],['弹药','饰物']],
  [['贵重品'],['背包'],['盾','防具']],
  [['素材'],['食材','素材兼食材'],['食物','药剂'],['晶石','零件'],['特殊道具','券','委托物','内部道具']]
];
const kinds = [...new Set([...columns.flat(2),...entries.map(o=>o.kind)])];
const data = entries.map(o=>{
  const rows=o.mask.split('/');
  return {...o,w:rows[0].length,h:rows.length,n:o.mask.split('#').length-1};
});
const areas = [...new Set(data.map(x=>x.n))].sort((a,b)=>a-b);
const poster = new URLSearchParams(location.search).has('poster');
document.body.classList.toggle('poster',poster);
let mode=new URLSearchParams(location.search).get('group')||'kind';
if(!['r','kind','n'].includes(mode))mode='kind';
let  zoom='fit', names=false, review=false, current, shown=[];
const storage='field-kit:atlas:review';
const valid = new Set(inventory.map(o=>o.id));
let flagged = new Set();
const flagCount=()=>weapons?data.filter(o=>flagged.has(o.id)).length:flagged.size;
try { flagged = new Set(JSON.parse(localStorage.getItem(storage)||'[]').filter(id=>valid.has(id))); } catch {}
if (poster) flagged.clear();
function node(tag,cls='',text=''){
  const el=document.createElement(tag); el.className=cls; el.textContent=text; return el;
}
function options(el,values,label){
  for(const v of values) el.add(new Option(label(v),v));
}
options($('kind'),kinds,v=>v);
options($('rarity'),rarity.map((_,i)=>i),v=>rarity[v]);
options($('area'),areas,v=>v+' 格');
function pressed(id,value){
  $(id).querySelectorAll('button').forEach(b=>b.setAttribute('aria-pressed',String(b.value===value)));
}
function switches(id,act){
  $(id).onclick=e=>{const b=e.target.closest('button');if(b){act(b.value);pressed(id,b.value)}};
}
function loadArt(dest,key,size,o){
  const img = new Image();
  img.alt=key;
  if(o.artWidth) img.style.transform='scaleX('+(o.artWidth/o.w)+')';
  img.src=artPath+(size>60?'@2x/':'')+key+'.png';
  dest.append(img);
}
function grid(o){
  const mask=node('span','mask');
  mask.style.setProperty('--w',o.w);
  for(const c of o.mask.replaceAll('/','')) mask.append(node('i',c==='.'?'hole':''));
  return mask;
}
function describe(o){
  return [o.kind,rarity[o.r],o.n+' 格',o.w+' × '+o.h].join('  ·  ');
}
function tile(o,px){
  const el=node('button','tile');
  el.dataset.id=o.id;
  el.setAttribute('aria-label',o.name+' '+describe(o)+' '+o.id);
  el.style.width=o.w*px+'px'; el.style.height=o.h*px+'px';
  el.classList.toggle('flagged',flagged.has(o.id));
  el.append(grid(o)); loadArt(el,o.id,px,o);
  el.onclick=()=>openItem(o);
  el.oncontextmenu=e=>{e.preventDefault();toggle(o)};
  el.onpointermove=e=>{
    if(e.pointerType==='touch'||poster)return;
    const t=$('tip');
    t.textContent=o.name+'   '+(o.alts.length?'◇ '+o.alts.length+' 个状态':'')+'\n'+describe(o);
    t.hidden=false;
    t.style.left=Math.max(0,Math.min(innerWidth-t.offsetWidth-12,e.clientX+15))+'px';
    t.style.top=(e.clientY+25+t.offsetHeight<innerHeight?e.clientY+20:e.clientY-t.offsetHeight-10)+'px';
  };
  el.onpointerleave=hideTip;
  return el;
}
function hideTip(){$('tip').hidden=true}
addEventListener('scroll',hideTip);
function group(parent,title,count,idx,compact){
  const block=node('section','group');
  const label=node('h2');
  label.append(node('i','',String(idx).padStart(2,'0')),title,node('span','',String(count)));
  const board=node('div','board '+(compact?'':'shelf'));
  block.append(label,board);parent.append(block);
  return board;
}
// Pack bounding rectangles only. Transparent holes must remain visible for silhouette review.
const displayWidth=o=>o.artWidth||o.w;
function pack(board,items,cols,px){
  const inner=node('div','pack');
  const used=[];
  const free=(x,y,o,span)=>{
    for(let i=y;i<y+o.h;i++)for(let j=x;j<x+span;j++)if(used[i]?.[j])return false;
    return true;
  };
  for (const o of items){
    const span=Math.ceil(displayWidth(o));
    if(span>cols)throw Error('超出图鉴列宽 '+o.id);
    let x=0,y=0;
    while(!free(x,y,o,span)){ if(++x+span>cols){x=0;y++} }
    for(let i=y;i<y+o.h;i++){
      used[i]??=[];
      for(let j=x;j<x+span;j++)used[i][j]=true;
    }
    const el=tile(o,px);
    el.style.left=(x+(span-o.w)/2)*px+'px';el.style.top=y*px+'px';
    inner.append(el);
  }
  inner.style.width=cols*px+'px';inner.style.height=used.length*px+'px';
  board.append(inner);
}
const keys={kind:kinds,r:rarity.map((_,i)=>i),n:areas};
const titleFor=(k,v)=>k==='r'?rarity[v]:k==='n'?v+' 格':v;
function order(list,first){
  const order=[first,...(first==='kind'?['r','n']:first==='r'?['kind','n']:['kind','r'])];
  return list.sort((a,b)=>{
    for(const k of order){
      const diff=keys[k].indexOf(a[k])-keys[k].indexOf(b[k]);
      if(diff)return diff;
    }
    return a.h-b.h || a.w-b.w || a.id.localeCompare(b.id);
  });
}
// Keep a family on one baseline. Balance partial rows rather than leaving a
// single spear below an almost full row. Every cell still spans exactly px pixels.
function ranks(board,items,cols,px){
  const inner=node('div','pack');
  if(items.some(o=>o.w>cols))throw Error('超出武器图鉴列宽');
  const width=items.reduce((sum,o)=>sum+displayWidth(o),0);
  let rows=Math.ceil(width/cols);
  let remaining=width;
  let y=0;
  for(let i=0;i<items.length;){
    const row=[];
    let used=0;
    const target=Math.min(cols,Math.ceil(remaining/Math.max(1,rows)));
    while(i<items.length && used+displayWidth(items[i])<=cols){
      if(used>=target && remaining-used<=cols*(rows-1))break;
      row.push(items[i]);used+=displayWidth(items[i++]);
    }
    const height=Math.max(...row.map(o=>o.h));
    const space=(cols-used)*px/row.length;
    let x=0;
    for(const o of row){
      const el=tile(o,px);
      el.style.left=Math.round(x+space/2+(displayWidth(o)-o.w)*px/2)+'px';
      el.style.top=(y+height-o.h)*px+'px';
      inner.append(el);
      x+=displayWidth(o)*px+space;
    }
    y+=height;
    remaining-=used;
    rows--;
  }
  inner.style.width=cols*px+'px';inner.style.height=y*px+'px';
  board.append(inner);
}
function overview(root,items,width,pad,gap){
  const wall=node('div','wall');root.append(wall);
  const full=items.length===data.length && width>=930;
  if(weapons && full && mode==='kind')wall.classList.add('armory');
  const extra=kinds.filter(k=>!columns.flat(2).includes(k));
  const plans={
    kind:{widths:weapons?[20,22,16]:[23,16,15],groups:columns.map(col=>col.slice())},
    r:{widths:[25,29],groups:[[0,1,2],[3,4,5]].map(col=>col.map(k=>[k]))},
    n:weapons
      ? {widths:[20,22,16],groups:[[2,3,4],[5,6,7],[8,9,10]].map(col=>col.map(k=>[k]))}
      : {widths:[15,27,12],groups:[[1,2,3],[4,5,6],[7,8,9,10,12]].map(col=>col.map(k=>[k]))}
  };
  if(extra.length)plans.kind.groups.at(-1).push(extra);
  const {widths,groups:sections}=plans[mode];
  const known=sections.flat(2);
  for(const key of keys[mode])if(!known.includes(key))sections.at(-1).push([key]);
  const groups=full?sections:[sections.flat()];
  const available=width-gap*(groups.length-1)-2*pad*groups.length;
  const cols=full?widths:[Math.max(4,...items.map(o=>o.w),Math.floor(available/(items.length<50?48:items.length<160?36:24)))];
  const px=Math.min(poster?48:80,Math.floor(available/cols.reduce((a,b)=>a+b,0)));
  let i=0;
  groups.forEach((blocks,index)=>{
    const col=node('div','column');
    wall.append(col);
    for(const block of blocks){
      const subset=items.filter(o=>block.includes(o[mode]));
      if(!subset.length)continue;
      const title=mode!=='kind'?titleFor(mode,block[0]):
        block.includes('内部道具') && new Set(subset.map(o=>o.kind)).size>1?'特殊道具与凭证':
        block.includes('食材')&&new Set(subset.map(o=>o.kind)).size===2?'食材与两用素材':
        [...new Set(subset.map(o=>o.kind))].join(' · ');
      const board=group(col,title,subset.length,++i,true);
      // Keep related silhouettes together and avoid a stair-step of unused rows.
      const packed=subset.slice().sort((a,b)=>b.h-a.h||b.w-a.w||a.r-b.r);
      if(weapons && mode==='kind')ranks(board,packed,cols[index],px);
      else pack(board,packed,cols[index],px);
      shown.push(...packed);
    }
  });
  return px;
}
function shelves(root,list,px){
  let i=0;
  const secondary=mode==='kind'?'r':'kind';
  for(const v of keys[mode]){
    const items=list.filter(o=>o[mode]===v);
    if(!items.length)continue;
    const board=group(root,titleFor(mode,v),items.length,++i,false);
    let last;
    for(const o of items){
      if(o[secondary]!==last){
        last=o[secondary];
        board.append(node('h3','',titleFor(secondary,last)+'  ·  '+items.filter(item=>item[secondary]===last).length+' 件'));
      }
      const piece=node('div','piece');
      piece.style.width=Math.max(displayWidth(o)*px,names?86:0)+'px';
      piece.append(tile(o,px));
      if(names){
        const label=node('span','caption',o.name);
        label.title=o.name+' · '+o.id;
        piece.append(label);
      }
      board.append(piece);
      shown.push(o);
    }
  }
}
function refreshFlags(){
  $('badge').textContent=flagCount();
  $('review').setAttribute('aria-pressed',review);
  $('download').hidden=!flagCount();
  $('mark').textContent=flagged.has(current?.id)?'移出待复看':'标记待复看';
}
// The same cell size and fixed baseline make the two versions comparable.
function weaponScale(root,available){
  const families=[
    ['单手',['longsword','imperial_sword','mithril_sword']],
    ['双持',['steel_twin_blades','veteran_twin_blades','steel_twin_axes']],
    ['双手重武器',['steel_greatsword','execution_blade','great_axe','bengshan']],
    ['长柄',['short_spear','long_spear','guanri','dragoon_lance']]
  ];
  const block=node('details','scale');
  block.open=scaleOpen;
  block.ontoggle=()=>{if(block.isConnected)scaleOpen=block.open};
  const px=Math.min(64,Math.max(32,Math.floor((available-80)/29)));
  const summary=node('summary','', '武器比例对照');
  summary.append(node('span','', '同一底线　·　每格 '+px+' px'));
  const scroll=node('div','rulerScroll'),strip=node('div','ruler');
  strip.style.setProperty('--step',px+'px');
  for(const [name,ids] of families){
    const part=node('div','measure');
    part.append(node('h3','',name));
    for(const id of ids){
      const o=data.find(item=>item.id===id);
      const col=node('div','sample');
      const space=node('div','height');
      space.append(tile(o,px));
      col.append(space,node('div','',o.name),node('small','',o.h+' 格长'));
      part.append(col);
    }
    strip.append(part);
  }
  scroll.append(strip);
  block.append(summary,scroll);
  root.append(block);
}
let scaleOpen=true;

function render(){
  hideTip();
  const root=$('gallery');
  root.replaceChildren();
  const available=Math.floor(root.clientWidth-parseFloat(getComputedStyle(root).paddingLeft)*2);
  const gap=poster?32:16, pad=poster?14:8;
  root.style.setProperty('--pad',pad+'px');
  root.style.setProperty('--g',gap+'px');
  const q=$('q').value.trim().toLowerCase();
  const filter=(id,v)=>!$(id).value||$(id).value===String(v);
  const items=order(data.filter(o=>(!review || flagged.has(o.id)) && filter('kind',o.kind) &&
     filter('rarity',o.r) && filter('area',o.n) && (o.name+' '+o.id).toLowerCase().includes(q)),mode);
  if(weapons && !poster && items.length===data.length && mode==='kind' && zoom==='fit')weaponScale(root,available);
  shown=[];
  let px=0;
  if(!items.length)root.append(node('p','empty',review&&!flagCount()?'还没有标记。打开任一道具即可加入待复看。':'没有匹配的道具，试试重置筛选。'));
  else if(zoom==='fit')px=overview(root,items,available,pad,gap);
  else{
    px=Math.min(+zoom,Math.floor((available-2*pad)/Math.max(...items.map(o=>o.w))));
    shelves(root,items,px);
  }
  const dimension={kind:'类别',r:'稀有度',n:'实占格数'}[mode];
  const alts=items.reduce((sum,o)=>sum+o.alts.length,0);
  const count=items.reduce((sum,o)=>sum+o.n,0);
  $('count').textContent=items.length===data.length?data.length:items.length+' / '+data.length;
  $('summary').textContent=(weapons?'件武器　':'件道具　')+count+' 格'+(poster?'　·　每格 '+px+' px':'');
  $('foot').textContent=weapons?'按'+dimension+'排列　◆　格数按实际占用计算':
    poster?'按'+dimension+'排列　◆　'+alts+' 张状态变体另列于交互图鉴':alts+' 张额外状态图可在详情中查看';
  $('description').textContent=(zoom==='fit'?'按'+dimension+'拼排 · 切换格宽逐行查看':{kind:'类别 → 稀有度 → 实占格数',r:'稀有度 → 类别 → 实占格数',n:'实占格数 → 类别 → 稀有度'}[mode])+(px?'　/　每格 '+px+' px':'');
  pressed('mode',mode);pressed('zoom',zoom);
  $('names').setAttribute('aria-pressed',names);
  refreshFlags();
}
function toggle(o){
  if(flagged.has(o.id))flagged.delete(o.id);else flagged.add(o.id);
  try{localStorage.setItem(storage,JSON.stringify([...flagged]))}catch{$('hint').textContent='本次标记只在当前页有效，请导出清单'}
  if(review && !$('detail').open)render();
  else{
    refreshFlags();
    for(const el of document.querySelectorAll('.tile')) if(el.dataset.id===o.id)el.classList.toggle('flagged',flagged.has(o.id));
  }
}
function openItem(o){
  hideTip();
  current=o;
  const states=$('states');
  states.replaceChildren();
  $('itemName').textContent=o.name;
  $('index').textContent=(shown.indexOf(o)+1)+' / '+shown.length;
  $('spec').textContent=describe(o);
  if(o.artWidth) $('spec').textContent+=o.id.endsWith('_club')?'　·　棒头按实物比例绘制，仅占一列':'　·　护手宽 1.35 格，仅占中间一列';
  if(o.weight && o.value) $('spec').textContent+='　·　重量 '+o.weight+'　·　基础价值 '+o.value;
  function showState(v){
    const key=o.id+(v?'@'+v:'');
    const art=$('art');
    const px=Math.floor(Math.min(160,(Math.min(innerWidth*.9,550)-96)/o.w,innerHeight*.45/o.h));
    art.style.width=o.w*px+'px';art.style.height=o.h*px+'px';
    art.replaceChildren(grid(o));loadArt(art,key,160,o);
    $('identity').textContent=key;
    $('open').href=artPath+'@2x/'+key+'.png';
    pressed('states',v);
  }
  if(o.alts.length)for(const [v,label] of [['','默认'],...o.alts]){
    const el=node('button','',label);el.value=v;el.onclick=()=>showState(v);states.append(el);
  }
  showState('');
  refreshFlags();
  if(!$('detail').open)$('detail').showModal();
}
function step(n){openItem(shown[(shown.indexOf(current)+n+shown.length)%shown.length])}
$('prev').onclick=()=>step(-1);
$('next').onclick=()=>step(1);
$('close').onclick=()=>$('detail').close();
$('mark').onclick=()=>toggle(current);
$('detail').onclose=()=>{if(review)render()};
$('detail').onkeydown=e=>{
  if(e.key==='ArrowLeft')step(-1);
  if(e.key==='ArrowRight')step(1);
};
$('detail').onclick=e=>{
  const r=e.currentTarget.getBoundingClientRect();
  if(e.clientX<r.left||e.clientY<r.top||e.clientX>r.right||e.clientY>r.bottom)e.currentTarget.close();
};
function update(){render();scrollTo(0,0)}
switches('mode',v=>{mode=v;update()});
switches('zoom',v=>{zoom=v;if(v==='fit')names=false;update()});
switches('themes',v=>document.body.dataset.theme=v);
pressed('themes','linen');
$('names').onclick=()=>{names=!names;if(names&&zoom==='fit')zoom='48';update()};
$('mask').onclick=()=>$('mask').setAttribute('aria-pressed',$('gallery').classList.toggle('showMask'));
$('q').oninput=update;
for(const id of ['kind','area','rarity'])$(id).onchange=update;
$('review').onclick=()=>{review=!review;update()};
$('reset').onclick=()=>{
  for(const id of ['kind','area','rarity','q'])$(id).value='';
  review=false;mode='kind';zoom='fit';names=false;update();
};
$('download').onclick=()=>{
  const text=['名称\tID\t类别\t稀有度\t实占格数\t格形',...data.filter(o=>flagged.has(o.id))
    .map(o=>[o.name,o.id,o.kind,rarity[o.r],o.n,o.mask].join('\t'))].join('\r\n');
  const link=node('a');
  link.href=URL.createObjectURL(new Blob(['\ufeff',text],{type:'text/tab-separated-values'}));
  link.download='行囊图鉴-待复看.tsv';link.click();setTimeout(()=>URL.revokeObjectURL(link.href),1000);
};
let resizeTimer;
addEventListener('resize',()=>{clearTimeout(resizeTimer);resizeTimer=setTimeout(()=>{render();if($('detail').open)openItem(current)},130)});
render();
