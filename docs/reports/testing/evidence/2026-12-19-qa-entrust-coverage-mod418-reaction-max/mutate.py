import subprocess
R='/home/user/wt-418'; F='core/authoring/content_importer.gd'
M=[("				if spec[\"max\"] is float or spec[\"max\"] is int:\n					row[\"max\"] = float(spec[\"max\"])","				if true:\n					row[\"max\"] = float(spec[\"max\"])","不查 max 类型（原行为）"),
   ("					report.error(path + \".max\", \"max 得是数","					pass #report.error(path + \".max\", \"max 得是数","不报错只丢行"),
   ("			if row.has(\"max\") or not spec.has(\"max\"):\n				out.append(row)","			if true:\n				out.append(row)","错的照样记行"),
   ("				if not spec.has(\"max\"):\n					report.error(path, \"按 N 秒的得写 max","				if false:\n					report.error(path, \"按 N 秒的得写 max","按秒不必填（对照）")]
out=[]
for a,b,n in M:
    p=f"{R}/{F}"; s=open(p,encoding='utf-8').read(); assert s.count(a)==1,n
    open(p,'w',encoding='utf-8').write(s.replace(a,b))
    r=subprocess.run(["timeout","600","godot","--headless","--path",R,"--script","res://tests/run_tests.gd","--","/test_qa_reaction_max_418.gd"],capture_output=True,text=True)
    subprocess.run(["git","-C",R,"checkout","--",F])
    l=[x for x in r.stdout.splitlines() if x.startswith("通过 ") or x.startswith("失败 ")]
    out.append(f"{n}: {'CAUGHT' if l and l[0].startswith('失败') else 'MISSED'} | {l[0] if l else 'no summary'}"); print(out[-1],flush=True)
open('/tmp/g418/mutations.txt','w').write("\n".join(out)+"\n")
