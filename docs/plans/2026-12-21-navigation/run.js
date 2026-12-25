// 局内五处草图共用：画板缩放、顶栏、弹层、棋盘。页面自己提供 render()
const app=document.querySelector('#ui');
const A='../../../assets/';
const query=new URLSearchParams(location.search);
let modal=null;
const pic=(path,size,cls='icon')=>`<img class="${cls}" src="${A}${path}.png" width="${size}" height="${size}" alt="">`;
const coin=`<img class="coin" src="${A}ui/tip/coin.png" alt="金币">`;
const FACE={shieldbearer:'持符者',pit_viper:'坑蝰',tusk_boar:'獠牙野猪',butcher:'屠夫'};
const reading=(name,value,rest='',low=false)=>`<div class="reading ${low?'low':''}"><small>${name}</small><b>${value}</b>${rest}</div>`;
// 顶栏沿用探索地图草图，补上等级和回放（游戏顶栏现有）
function hud(now={}){
 const s={life:3,lifeMax:3,coin:85,time:18,level:4,load:40,...now};
 return `<header><div class="line"><button data-say="菜单">菜单</button>${reading('体力',s.life,' / '+s.lifeMax,s.life<2)}${reading('金币',s.coin)}</div>
 <div class="reading time"><small>剩余倒计时</small><b>${s.time}</b> / 36<div class="track"><span style="width:${s.time/36*100}%"></span></div></div>
 <div class="line end">${reading('等级',s.level)}${reading('负重',s.load,' / 48',s.load>48)}<a class="btn" href="replay.html">回放</a><button data-say="背包">背包</button></div></header>`;
}
// 转了 r 次的形状 → 占的格
function cellsOf(shape,r){
 let cells=[];shape.forEach((row,y)=>[...row].forEach((v,x)=>{if(v!=='0'&&v!==' '&&v!=='.')cells.push([x,y])}));
 let h=shape.length;let w=Math.max(...shape.map(s=>s.length));
 for(let i=0;i<r;i++){cells=cells.map(([x,y])=>[h-1-y,x]);[w,h]=[h,w]}
 return {cells,w,h};
}
const BAGS=new Set(['bag_leather','bag_small','sack','quiver','checker_bag','escape_pack_wide','bottomless_sack_2','greed_pouch']);
const NOPIC=new Set(['checker_bag','escape_pack_wide','bottomless_sack_2','greed_pouch','brass_plating','spore_sac']);
// board：{size,items:[[uid,id,x,y,rot,shape]]}；look(uid) 给这一件加的东西 {veil,fill,tag,cls}
function boardHtml(board,defs,{cell=52,look=()=>({}),side=0}={}){
 const under=[],over=[];
 for(const [uid,id,x,y,r,shape] of board.items){
  const {cells,w,h}=cellsOf(shape,r),pos=`--x:${x};--y:${y};--pw:${w};--ph:${h}`;
  const [name,rare]=defs[id];
  const squares=cells.map(([a,b])=>`<span class="cell" style="left:calc(${a}*var(--c));top:calc(${b}*var(--c))"></span>`).join('');
  if(BAGS.has(id)){under.push(`<span class="bagpiece" style="${pos}">${squares}</span>`);continue}
  const more=look(uid)||{};
  const turned=r%2===1,iw=(turned?h:w)*cell-8,ih=(turned?w:h)*cell-8;
  const img=NOPIC.has(id)?`<span class="say">${name}</span>`:`<img src="${A}items/${id}.png" alt="" style="width:${iw}px;height:${ih}px;transform:translate(-50%,-50%) rotate(${r*90}deg)">`;
  over.push(`<button class="piece r${rare} ${more.cls||''}" style="${pos}" data-uid="${uid}" data-side="${side}" data-tip="${name}" aria-label="${name}">${squares}${img}${more.fill!=null?`<span class="fill" style="height:${more.fill*100}%"></span>`:''}<span class="veil" style="height:${(more.veil||0)*100}%"></span>${more.tag!=null?`<span class="tag">${more.tag}</span>`:''}</button>`);
 }
 return `<div class="board" style="--w:${board.size[0]};--h:${board.size[1]};--c:${cell}px">${under.join('')}${over.join('')}</div>`;
}
function draw(html){
 app.innerHTML=html+(modal?`<div class="dialog"><section role="dialog" aria-modal="true"><h2>${modal[0]}</h2><p>${modal[1]}</p><div class="line end"><button class="primary" data-dismiss>返回</button></div></section></div>`:'');
}
function say(title,text='此入口为流程示意。'){modal=[title,text];render()}
function toolbar(groups){
 document.querySelector('aside').innerHTML=groups.map(g=>g.map(([key,value,label])=>`<button data-set="${key}" data-value="${value}">${label}</button>`).join('')).join('<i></i>');
}
function markToolbar(state){document.querySelectorAll('aside [data-set]').forEach(b=>b.classList.toggle('active',String(state[b.dataset.set])===b.dataset.value))}
function fit(){
 const s=Math.min(innerWidth*.97/1440,(innerHeight-document.querySelector('aside').offsetHeight-14)/810),w=document.querySelector('#wrap');
 w.style.width=1440*s+'px';w.style.height=810*s+'px';app.style.transform=`scale(${s})`;
}
addEventListener('resize',fit);
document.addEventListener('click',e=>{
 const b=e.target.closest('[data-say],[data-dismiss]');if(!b)return;
 if(b.hasAttribute('data-dismiss')){modal=null;render()}else say(b.dataset.say,b.dataset.text);
});
document.addEventListener('keydown',e=>{if(e.key==='Escape'&&modal){modal=null;render()}});
document.addEventListener('pointerover',e=>{
 document.querySelector('#tip')?.remove();
 const b=e.target.closest?.('[data-tip]');if(!b||!app.contains(b))return;
 const t=document.createElement('div');t.id='tip';t.textContent=b.dataset.tip;app.append(t);
 const k=app.getBoundingClientRect(),s=k.width/1440,r=b.getBoundingClientRect();
 let x=(r.right-k.left)/s+8,y=(r.top-k.top)/s;
 if(x+t.offsetWidth>1430)x=(r.left-k.left)/s-t.offsetWidth-8;
 t.style.left=Math.max(6,x)+'px';t.style.top=Math.min(y,800-t.offsetHeight)+'px';
});
