const rank=id=>['普通','优良','稀有','史诗','传说','神话'][meta[id][0]];
function material(id,tip=false){
 const img='<img alt="" src="../../../assets/items/'+id+'.png">';
 const title='<b class="material" '+(tip?'tabindex="0" aria-describedby="tip-'+id+'"':'')+'>'+img+items[id]+'</b>';
 return tip?title+'<div role="tooltip" class="tip" id="tip-'+id+'">'+img+'<div><b>'+items[id]+'</b><small>'+rank(id)+'　'+meta[id][1]+' 格</small><small>库存　'+own[id]+' 件</small></div></div>':title
}