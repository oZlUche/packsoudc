## TECH-LAB-01：路标拓印
extends RefCounted

const Level := preload("res://tests/run/test_level_372.gd")


## 一局站在岔口上：全图都走过【构造】，找得到两条互相连着的岔路。{run, mod, fork, a, b}
static func _at_fork(level: int) -> Dictionary:
	var run := Level._start(1)
	run.module_inputs[String(WaymarkModule.ID)] = {"level": level}
	var mod := WaymarkModule.new()
	run.install_module(mod)
	for id in run.map.node_ids():
		run.travel.arrivals[id] = true
		run.map.get_node(id).state = MapNode.State.VISITED
	for id in run.map.node_ids():
		var next := run.map.neighbors(id)
		if next.size() < WaymarkModule.FORK:
			continue
		for a in next:
			for b in next:
				if a == b:
					continue
				run.travel.current_id = b
				if not mod.way_back({"fork": id, "to": a}).is_empty() and mod.way_back({"fork": id, "to": a}).size() > 2:
					run.travel.current_id = id
					return {"run": run, "mod": mod, "fork": id, "a": a, "b": b}
	return {}


static func run_absent(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 没研究路标：没有这个模块；装上也不改地图、不掷随机")
	var plain := Level._start(1)
	t.check(WaymarkModule.of(plain) == null and not plain.to_dict()["modules"].has("waymark"), "没装")
	var run := Level._start(1)
	run.module_inputs[String(WaymarkModule.ID)] = {"level": 3}
	run.install_module(WaymarkModule.new())
	t.eq(JSON.stringify(run.map.to_dict()), JSON.stringify(plain.map.to_dict()), "地图一样")
	t.eq(WaymarkModule.of(run).choices(), [] as Array[int], "刚站上出生点：没有走过的路可标")
	plain.dispose()
	run.dispose()


static func run_mark(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 留标记：只有岔路上走过的路能标；1 级一处、2 级两处；再点抹掉")
	for lv in [1, 2]:
		var x := _at_fork(lv)
		var run: RunState = x["run"]
		var mod: WaymarkModule = x["mod"]
		t.check(mod.choices().has(x["a"]) and mod.choices().has(x["b"]), "两条都能标")
		run.travel.arrivals.erase(x["b"])
		t.check(not mod.choices().has(x["b"]) and not mod.toggle(x["b"]), "没走过的标不了")
		run.travel.arrivals[x["b"]] = true
		t.check(mod.toggle(x["a"]) and mod.toggle(x["b"]), "标两条")
		t.eq(mod.marks.map(func(m: Dictionary) -> int: return m["to"]), [x["b"]] if lv == 1 else [x["a"], x["b"]], "%d 级" % lv)
		t.eq(mod.tags().keys(), [x["fork"]], "岔口写着标记")
		mod.toggle(x["b"])
		t.eq(mod.marks.size(), lv - 1, "抹掉一处")
		run.dispose()


static func run_changes(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 回到岔口：写出变了的点；没变写没有变化；看不清的写不清楚，不说是什么；存读后标记还在")
	var x := _at_fork(1)
	var run: RunState = x["run"]
	var mod: WaymarkModule = x["mod"]
	var a: int = x["a"]
	var node := run.map.get_node(a)
	node.type = &"shop"
	node.state = MapNode.State.UNVISITED
	mod.toggle(a)
	var mark: Dictionary = mod.marks[0]
	t.eq(WaymarkModule.text_of(mod.changes(mark)), UiText.t("waymark.same"), "没变")
	node.state = MapNode.State.VISITED
	t.eq(mod.changes(mark), [{"node": a, "what": "used", "type": "shop"}] as Array[Dictionary], "用过了")
	var back := RunSave.from_text(RunSave.to_text(run), run.items, EnemyDatabase.new(), SetDatabase.new())
	if back != null:
		var m2 := WaymarkModule.of(back)
		t.eq([m2.level, m2.marks.size(), m2.changes(m2.marks[0])], [1, 1, mod.changes(mark)], "读档后一样")
		back.dispose()
	else:
		t.check(false, "读不回来")
	node.type = &"random"
	node.content.erase("resolved_type")
	var rows := mod.changes(mark)
	t.eq([rows[0]["what"], rows[0]["type"]], ["unknown", "shop"], "不清楚")
	node.type = &"shop"
	node.state = MapNode.State.UNVISITED
	node.type = &"random"
	mod.marks.clear()
	mod.toggle(a)
	t.eq(mod.marks[0]["seen"][str(a)], {}, "没揭开的什么都不记")
	t.check(WaymarkModule.text_of(mod.changes(mod.marks[0])).contains(UiText.t("waymark.is_unknown").trim_prefix("%s")), "写不清楚")
	run.dispose()


static func run_return(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 真走开再走回来：回到岔口才说，下次从现在算起")
	var x := _at_fork(1)
	var run: RunState = x["run"]
	var mod: WaymarkModule = x["mod"]
	var a: int = x["a"]
	run.map.get_node(a).type = &"shop"
	mod.toggle(a)
	var heard: Array = []
	mod.returned.connect(func(m: Dictionary, rows: Array[Dictionary]) -> void: heard.append([m["to"], rows.duplicate()]))
	t.check(run.travel.step_to(x["b"]), "走开")
	t.eq(heard.size(), 0, "别处不说")
	run.map.get_node(a).type = &"rest"
	t.check(run.travel.step_to(x["fork"]), "走回来")
	t.eq([heard.size(), heard[0][0]], [1, a], "说一次")
	t.check((heard[0][1] as Array).any(func(r: Dictionary) -> bool: return r["node"] == a and r["what"] == "type" and r["type"] == "rest"), "换成休息点了")
	t.eq(mod.changes(mod.marks[0]).size(), 0, "从现在算起")
	run.dispose()


static func run_compare(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 比回程：3 级、两处标记、都走得通；照路线预览报价；一局一次，用掉标记")
	var x := _at_fork(3)
	var run: RunState = x["run"]
	var mod: WaymarkModule = x["mod"]
	t.eq(mod.why_not_compare(), UiText.t("waymark.need_two"), "先标两处")
	mod.toggle(x["a"])
	mod.toggle(x["b"])
	t.eq(mod.why_not_compare(), UiText.t("waymark.no_way"), "还站在岔口上：没有回程")
	run.travel.current_id = x["b"]
	t.eq(mod.why_not_compare(), "", "能比")
	run.travel.arrivals.erase(x["a"])
	t.eq([mod.why_not_compare(), mod.compare()], [UiText.t("waymark.no_way"), {}], "那条没走过：不清楚，也不用掉")
	run.travel.arrivals[x["a"]] = true
	var clock := run.travel.clock.total
	var got := mod.compare()
	var want := ActionPreview.of(run, [x["fork"]] as Array[int])
	t.eq([got["ways"][1]["steps"], got["ways"][1]["actions"]], [1, want[ActionPreview.ACTIONS]], "近的一步，和路线预览一个数")
	t.check(int(got["ways"][0]["steps"]) >= 2, "绕的那条更长")
	if got["better"] >= 0:
		t.eq(got["better"], 1, "近的省")
	t.eq([mod.marks.size(), mod.compared, mod.compare(), run.travel.clock.total], [0, true, {}, clock], "用掉了，不花时间")
	var plain := {"actions": 2, "vitality": 0, "money": 0, "sure": true}
	t.eq([WaymarkModule.cheaper(plain, plain), WaymarkModule.cheaper(plain, plain.merged({"actions": 3}, true)), WaymarkModule.cheaper(plain.merged({"vitality": 1}, true), plain.merged({"actions": 3}, true)),
		WaymarkModule.cheaper(plain, plain.merged({"sure": false}, true))], [-1, 0, -2, -2], "一样、更省、各有贵的、说不准")
	run.dispose()


static func run_tech(t: TestCase) -> void:
	t.begin("TECH-LAB-01 · 科技页：条件只看前置科技，说明逐级不同")
	var techs := GameFlow.load_techs()
	for pair in [[&"pattern_lab", {"smithy": 2}, [1, 2, 3]], [&"waymark", {}, [1, 2, 2]]]:
		var def: TechDef = techs.filter(func(d: TechDef) -> bool: return d.id == pair[0])[0]
		t.eq([def.needs, def.tiers.map(func(x: TechTier) -> int: return x.insight), def.deed], [pair[1], pair[2], &""], String(pair[0]))
		var said := {}
		for lv in [1, 2, 3]:
			said[def.effect.describe_level(lv)] = true
		t.eq(said.size(), 3, "三级三句")
