import subprocess
R='/home/user/wt-map'; F='core/map/map_grid_text.gd'
M=[("				clear = false     # 中间那格已经有点、弧或别的 |","				pass","长边不查中间格"),
   ("	render_error = _verify(g, place, out)","	render_error = \"\"","导出不读回核对"),
   ("	if entries_want != entries_got:","	if false:","核对不比出生点"),
   ("		for y in range(from, to):\n			var row: Array = grid[y]","		for y in range(from, from):\n			var row: Array = grid[y]","只查不到中间格")]
out=[]
for a,b,n in M:
    p=f"{R}/{F}"; s=open(p,encoding='utf-8').read(); assert s.count(a)==1,n
    open(p,'w',encoding='utf-8').write(s.replace(a,b))
    r=subprocess.run(["timeout","600","godot","--headless","--path",R,"--script","res://tests/run_tests.gd","--","/test_qa_map_text_295.gd"],capture_output=True,text=True)
    subprocess.run(["git","-C",R,"checkout","--",F])
    l=[x for x in r.stdout.splitlines() if x.startswith("通过 ") or x.startswith("失败 ")]
    out.append(f"{n}: {'CAUGHT' if l and l[0].startswith('失败') else 'MISSED'} | {l[0] if l else 'no summary'}"); print(out[-1],flush=True)
open('/tmp/gm/mutations.txt','w').write("\n".join(out)+"\n")
