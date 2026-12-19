import subprocess
R='/home/user/wt-mech'; F='core/authoring/content_schema.gd'
M=[("				if fits(table, n, class_id):\n					out.append(n)","				if true:\n					out.append(n)","候选不筛"),
   ("ContentRegistries.has_type(table, type_name) and fits(table, type_name, class_id):","ContentRegistries.has_type(table, type_name):","make 不核兼容"),
   ("		if s.get_global_name() == class_id:\n			return true\n		s = s.get_base_script()","		if s.get_global_name() == class_id:\n			return true\n		s = null","不顺继承链往上找"),
   ("	if script_of(class_id) == null:\n		return true","	if true:\n		return true","fits 恒真")]
out=[]
for a,b,n in M:
    p=f"{R}/{F}"; s=open(p,encoding='utf-8').read(); assert s.count(a)==1,n
    open(p,'w',encoding='utf-8').write(s.replace(a,b))
    r=subprocess.run(["timeout","600","godot","--headless","--path",R,"--script","res://tests/run_tests.gd","--","/test_qa_mechanics_416.gd"],capture_output=True,text=True)
    subprocess.run(["git","-C",R,"checkout","--",F])
    l=[x for x in r.stdout.splitlines() if x.startswith("通过 ") or x.startswith("失败 ")]
    out.append(f"{n}: {'CAUGHT' if l and l[0].startswith('失败') else 'MISSED'} | {l[0] if l else 'no summary'}"); print(out[-1],flush=True)
open('/tmp/gq/mutations.txt','w').write("\n".join(out)+"\n")
