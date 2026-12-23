import subprocess, sys
R='/home/user/wt-tut'
M=[
 ("core/run/tutorial_rewards.gd","	var lack := missing(chapter, items)\n	if not lack.is_empty():","	var lack := missing(chapter, items)\n	if false:","claim 不拦缺件"),
 ("core/run/tutorial_rewards.gd","		if items == null or items.get_def(id) == null:\n			out.append(String(id))\n	return out\n\n\n## QA-Entrust-Coverage#qa-2050：写盘前","		if items != null and items.get_def(id) == null:\n			out.append(String(id))\n	return out\n\n\n## QA-Entrust-Coverage#qa-2050：写盘前","没有道具库不算缺"),
 ("core/run/game_flow.gd","	if not lack.is_empty():\n		push_warning(\"GameFlow: 教程奖励缺道具定义","	if false:\n		push_warning(\"GameFlow: 教程奖励缺道具定义","跳过不预检"),
 ("core/run/game_flow.gd","	if save_meta():\n		return true\n	TutorialRewards.undo(meta, TutorialRewards.since(meta, held))\n	return false","	if save_meta():\n		return true\n	return false","跳过写失败不退回"),
 ("core/run/game_flow.gd","				TutorialRewards.undo(meta, tutorial_got)","				pass","通关写失败不退回"),
 ("core/run/game_flow.gd","			if TutorialRewards.state_of(meta, c.id) == TutorialRewards.STARTED:","			if false:","迁移把欠件记成 legacy"),
 ("core/run/game_flow.gd","	_claim_owed(owed)\n","	pass\n","读档不补领"),
 ("core/run/game_flow.gd","	if not first_kit_missing().is_empty():     # qa-2050","	if false:     # qa-2050","开局那套不拦缺件"),
 ("core/run/game_flow.gd","		if c.tutorial_items_carried:\n			continue","		if false:\n			continue","补领不管带回抵扣"),
 ("core/run/tutorial_rewards.gd","	for k in flags:\n		if flags[k] == null:\n			meta.flags.erase(k)","	for k in []:\n		if flags[k] == null:\n			meta.flags.erase(k)","undo 不退旗标"),
 ("core/run/tutorial_rewards.gd","		for inst in delta[\"stored\"]:\n			meta.warehouse.remove","		for inst in []:\n			meta.warehouse.remove","undo 不退仓库"),
]
out=[]
for f,a,b,name in M:
    p=f"{R}/{f}"; s=open(p,encoding='utf-8').read()
    assert s.count(a)==1,(name)
    open(p,'w',encoding='utf-8').write(s.replace(a,b))
    r=subprocess.run(["timeout","600","godot","--headless","--path",R,"--script","res://tests/run_tests.gd","--","/test_qa_tutorial_claim.gd"],capture_output=True,text=True)
    subprocess.run(["git","-C",R,"checkout","--",f])
    line=[l for l in r.stdout.splitlines() if l.startswith("通过 ") or l.startswith("失败 ")]
    caught = bool(line) and line[0].startswith("失败")
    out.append(f"{name}: {'CAUGHT' if caught else 'MISSED'} | {line[0] if line else 'no summary (parse error?)'}")
    print(out[-1], flush=True)
open('/tmp/gtc/mutations.txt','w').write("\n".join(out)+"\n")
