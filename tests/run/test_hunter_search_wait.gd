## 作者 12-05：搜索点上选「搜索」要花倒计时，那几步里猎手追上来了 —— 猎手的事件屏之后必须先打那一场（看回放），
## 打完、人还在这个点上才开搜索屏；被赶走了就不开。期望从数据推：事件取作者的 search_default、猎手取作者的第一个定义
extends RefCounted

const H := preload("res://tests/run/test_hunters.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "hunter_search_wait"


## 开一局、站到一个相邻的搜索点上、搜索点的事件屏等着选；猎手站在脚下、够得着就扑上来。返回 [flow, run, hunter, node_id]
static func _ready(c: TestSupport.Content, flee: float) -> Array:
	var base := H._first_def(c)
	if base == null:
		return []
	var defs := H._copy_defs(c.hunter_defs)
	var def: HunterDef = defs[base.id]
	def.speed = 0
	def.engage_range = 0.0
	def.flee_chance = flee
	c.hunter_defs = defs
	var f := Support.flow(c, PREFIX)
	var diff := H._difficulty([base.id] as Array[StringName])
	f.difficulties = [diff] as Array[DifficultyDef]
	for seed_ in range(1, 80):
		var run := f.begin(c.chapter, null, seed_, [] as Array[int], null, [], diff)
		if run == null or run.hunters == null:
			continue
		f.pick_spawn(run.map.entry_ids[0])
		run.events.pending = {}
		f.resume()
		for id in run.travel.available_moves():
			var n := run.map.get_node(id)
			if n.type != &"search" or n.is_visited():
				continue
			if not run.hunters.has_spawned:
				run.hunters.spawn()
			if run.hunters.alive().is_empty():
				break
			var h: Hunter = run.hunters.alive()[0]
			h.cooldown = 999     # 先歇着：人到了点上、事件屏排上了再放到脚下
			if not f.step_to(id) or run.events.pending_event() == null or run.events.pending_event().id != &"search_default":
				break
			h.node_id = id
			h.cooldown = 0
			return [f, run, h, id]
	return []


static func run_hunter_during_search_wait(t: TestCase) -> void:
	t.begin("12-05 · 搜索点选「搜索」花倒计时时被猎手追上：先上猎手的事件屏，迎战先打、看回放，打完才开搜索屏")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "events", "loadouts"])
	var got := _ready(c, 0.0)
	if got.is_empty():
		t.check(false, "开得了局、找得到相邻的搜索点（事件是 search_default）")
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	var h: Hunter = got[2]
	var to: int = got[3]
	var search_opt := -1
	var def := run.events.pending_event()
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o is OpenSearch:
				search_opt = i
	t.check(search_opt >= 0, "搜索点的事件有「搜索」一项")
	t.check(f.choose_event(search_opt), "选「搜索」（花倒计时，猎手得一个回合）")
	t.eq(int(run.events.pending.get("hunter", -1)), h.uid, "猎手扑上来了：事件屏换成猎手的")
	t.eq(f.screen, GameFlow.Screen.EVENT, "眼前是猎手的事件屏")
	t.check(run.events.current_search == null, "搜索屏还没开（原来这里直接开了搜索）")
	t.check(not run.events.held_option.is_empty(), "「搜索」剩下的事挂着")
	# 挂着的跟着存档走
	var d := run.to_dict()
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), c.chapter, c.items, c.enemies, c.sets)
	t.eq(int(back.events.held_option.get("node", -1)), to, "读档回来还挂着（点 id 是整数）")
	t.check(bool(back.events.held_option.get("open_search", false)), "读档回来记得要开搜索")
	var before := int(run.tally["battles_won"]) + int(run.tally["battles_lost"])
	t.check(f.choose_event(0), "迎战")
	t.eq(int(run.tally["battles_won"]) + int(run.tally["battles_lost"]), before + 1, "打了一场")
	t.eq(f.screen, GameFlow.Screen.BATTLE, "→ 先看回放，不是搜索屏")
	var guard := 0
	while f.screen != GameFlow.Screen.SEARCH and GameFlow.is_overlay(f.screen) and guard < 10 and not run.is_over():
		guard += 1
		if f.screen == GameFlow.Screen.LOOT:
			f.take_all_loot()
		else:
			f.resume()
	if run.is_over() or run.travel.current_id != to:
		t.check(run.events.current_search == null and run.events.held_option.is_empty(), "（输了 / 被赶走：不开搜索、不再挂着）")
	else:
		t.eq(f.screen, GameFlow.Screen.SEARCH, "打完、人还在点上：接着开搜索屏")
		t.check(run.events.current_search != null and run.events.current_search.node.id == to, "开的是这个点的搜索")
		t.check(run.events.held_option.is_empty(), "不再挂着")
	Support.cleanup(PREFIX)


static func run_hunter_flee_then_search(t: TestCase) -> void:
	t.begin("12-05 · 搜索时被猎手追上、逃掉了：不打，接着开这个点的搜索屏（倒计时已经花了）")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "events", "loadouts"])
	var got := _ready(c, 1.0)
	if got.is_empty():
		t.check(false, "开得了局")
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	var h: Hunter = got[2]
	var to: int = got[3]
	t.check(f.choose_event(0), "选「搜索」")
	t.eq(int(run.events.pending.get("hunter", -1)), h.uid, "猎手扑上来")
	var flee_i := -1
	var hd := run.events.pending_event()
	for i in hd.options.size():
		for o in (hd.options[i] as EventOption).outcomes:
			if o is HunterFlee and (o as HunterFlee).skill == &"":
				flee_i = i
	t.check(flee_i >= 0, "有逃跑一项")
	var before := int(run.tally["battles_won"]) + int(run.tally["battles_lost"])
	t.check(f.choose_event(flee_i), "逃跑（必定逃掉）")
	t.eq(int(run.tally["battles_won"]) + int(run.tally["battles_lost"]), before, "没打")
	if f.screen == GameFlow.Screen.EVENT and run.events.pending_event() == null:
		f.resume()     # 逃掉的那一页结果看完
	t.eq(f.screen, GameFlow.Screen.SEARCH, "接着开搜索屏")
	t.check(run.events.current_search != null and run.events.current_search.node.id == to, "是这个点的搜索")
	Support.cleanup(PREFIX)
