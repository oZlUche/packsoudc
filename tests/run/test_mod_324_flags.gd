## MOD-324：事件旗标跨局传递与条件重查（真一局 free_mode + 独立存档路径；真实事件 tut_elite 与代码里造的临时分支事件）。
extends RefCounted

const Q := preload("res://core/run/mod_324/mod324_flags.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")

const PREFIX := "mod324"
const F := &"mod324_probe"


static func sf(flag: StringName, value: int = 1, add: bool = false, clear: bool = false) -> SetFlag:
	var s := SetFlag.new()
	s.flag = flag
	s.value = value
	s.add = add
	s.clear = clear
	return s


static func hf(flag: StringName, min_value: int = 1, absent: bool = false) -> HasFlag:
	var h := HasFlag.new()
	h.flag = flag
	h.min_value = min_value
	h.absent = absent
	return h


static func opt(label: String, outcomes: Array, requires: Array = []) -> EventOption:
	var o := EventOption.new()
	o.label = label
	for x in outcomes:
		o.outcomes.append(x)
	for x in requires:
		o.requires.append(x)
	return o


## 临时分支事件：0 立 1 再 +2（同一选项多次写）、1 -5（负增量）、2 先拔再 +4（清与加并存）、3 空键、
## 4 要求还没立（禁选两头）、5 要求至少 3
static func branch() -> EventDef:
	var d := EventDef.new()
	d.id = &"mod324_branch"
	d.options.append(opt("A", [sf(F, 1), sf(F, 2, true)]))
	d.options.append(opt("B", [sf(F, -5, true)]))
	d.options.append(opt("C", [sf(F, 0, false, true), sf(F, 4, true)]))
	d.options.append(opt("D", [sf(&"", 7)]))
	d.options.append(opt("E", [sf(F, 9)], [hf(F, 1, true)]))
	d.options.append(opt("G", [sf(F, 1, true)], [hf(F, 3)]))
	return d


## 开一局（独立存档路径），把 [param def] 挂成当前点的待选事件
static func setup(def: EventDef, keep := false) -> GameFlow:
	var c = NodeScreens._content()
	var f: GameFlow = Support.flow(c, PREFIX, 10000.0, null, keep)
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		return null
	f.pick_spawn(run.map.entry_ids[0])
	hang(f, def)
	return f


static func hang(f: GameFlow, def: EventDef) -> void:
	var run := f.run
	run.events.event_defs[def.id] = def
	run.events.pending = {}
	run.events.set_pending(run.current_node(), def, run.current_node().type)


static func run_plan(t: TestCase) -> void:
	t.begin("MOD-324 · 推演：覆盖、同一选项多次写、负增量、清与加并存、空键、无局外数据；推演值 = 真写后的内存值")
	var d := branch()
	var p0 := Q.plan(d.options[0].outcomes, {})
	t.eq(Q.value_of(p0["flags"], F), 3, "立 1 再 +2 = 3")
	var p1 := Q.plan(d.options[1].outcomes, {String(F): 3})
	t.eq(Q.value_of(p1["flags"], F), -2, "3 − 5 = −2（负数照存）")
	var p2 := Q.plan(d.options[2].outcomes, {String(F): -2})
	t.eq(Q.value_of(p2["flags"], F), 4, "先拔再 +4 = 4")
	t.eq((p2["rows"] as Array).map(func(r): return r["op"]), [Q.OP_CLEAR, Q.OP_ADD], "逐条：清、加")
	var p3 := Q.plan(d.options[3].outcomes, {"x": 1})
	t.check(p3["flags"] == {"x": 1} and (p3["rows"] as Array)[0]["op"] == Q.SKIP_EMPTY, "空键：不写")
	var p4 := Q.plan(d.options[0].outcomes, {}, false)
	t.check((p4["flags"] as Dictionary).is_empty() and (p4["rows"] as Array).all(func(r): return r["op"] == Q.SKIP_NO_META), "没有局外：什么都不写")
	var back := Q.plan([sf(F, 2, true), sf(F, -2, true)], {})
	t.check(not (back["flags"] as Dictionary).has(String(F)), "加到 0 = 拔掉（键没了）")
	var m := MetaState.new()
	var ctx := EventContext.new()
	ctx.meta = m
	for o in d.options[0].outcomes:
		(o as EventOutcome).apply(ctx)
	t.eq(m.flags, p0["flags"], "真 SetFlag.apply 写出来的和推演一样")
	var none := EventContext.new()
	for o in d.options[0].outcomes:
		(o as EventOutcome).apply(none)
	t.check(none.meta == null, "沙盒（没有局外）：真函数也什么都不做")
	t.eq(hf(F).check(none), false, "没有局外：HasFlag 当作没立过")
	t.eq(Q.flag_ok(hf(F), {}, false), false, "本卡同样")


static func run_choose(t: TestCase) -> void:
	t.begin("MOD-324 · 真流程：选完内存值 = 推演值、局外存档读回一样；禁选不写；下一选项按新值重查；同一请求号不重复累加")
	var f := setup(branch())
	if f == null:
		t.check(false, "开局")
		return
	var m := Q.make(f)
	var r0 := m.choose(0, "a")
	t.check(bool(r0["ok"]) and bool(r0["matches_plan"]) and bool(r0["persisted"]), "选 A：内存 = 推演 = 落盘 %s" % [r0["after"]])
	var nx: Array = r0["next"]
	t.check(not bool(nx[4]["flag_ok"]) and bool(nx[5]["flag_ok"]), "下一选项：E（要还没立）禁、G（要至少 3）开")
	var again := m.choose(0, "a")
	t.check(bool(again["replayed"]) and Q.value_of(f.meta.flags, F) == 3, "同一请求号再交：照回执，还是 3")
	hang(f, branch())
	var e := m.choose(4, "e")
	t.check(not bool(e["ok"]) and e["code"] == &"refused" and Q.value_of(f.meta.flags, F) == 3, "禁选 E：不写，仍 3")
	hang(f, branch())
	var b := m.choose(1, "b")
	t.check(bool(b["persisted"]) and Q.value_of(b["disk"], F) == -2, "负增量落盘 −2")
	hang(f, branch())
	var c := m.choose(2, "c")
	t.check(bool(c["persisted"]) and Q.value_of(c["disk"], F) == 4, "清与加并存落盘 4")
	hang(f, branch())
	var dd := m.choose(3, "d")
	t.check(bool(dd["ok"]) and dd["after"] == c["after"], "空键：内存不变")
	Support.cleanup(PREFIX)


static func run_persist(t: TestCase) -> void:
	t.begin("MOD-324 · 落盘失败不虚报：局外存档写不进（只读档）时原流程照样返回选上了，本卡报 not_persisted；读回与下一局可见值")
	var f := setup(branch())
	if f == null:
		t.check(false, "开局")
		return
	var m := Q.make(f)
	f.newer_slot = 1     # 只读：更新版本的存档（save_meta 拒写）
	var r := m.choose(0, "w")
	t.check(bool(r["ok"]) and not bool(r["persisted"]) and r["code"] == &"not_persisted", "选上了，但没存上：如实报")
	t.check(Q.value_of(f.meta.flags, F) == 3 and (r["disk"] == null or Q.value_of(r["disk"], F) != 3), "内存 3、盘上没有")
	f.newer_slot = 0
	t.check(f.save_meta(), "恢复可写后存一次")
	var g := setup(branch(), true)
	t.eq(Q.value_of(g.meta.flags, F), 3, "下一局（同一位读回）看得见 3")
	var view := Q.options_view(branch(), g.meta.flags)
	t.check(not bool(view[4]["flag_ok"]) and bool(view[5]["flag_ok"]), "下一局条件：E 禁、G 开")
	Support.cleanup(PREFIX)


static func run_slots(t: TestCase) -> void:
	t.begin("MOD-324 · 两档切换：甲档立的旗乙档看不见；切回甲档读回还在；条件跟着档变")
	var f := setup(branch())
	if f == null:
		t.check(false, "开局")
		return
	var m := Q.make(f)
	var a_path := f.meta_path
	m.choose(0, "s")
	var b_path := "user://test_%s_b_meta.json" % PREFIX
	MetaSave.remove(b_path)
	f.meta_path = b_path
	f.meta = MetaState.new(f.meta_rules)
	t.check(f.save_meta(), "乙档新建")
	t.eq(Q.value_of(m.disk_flags(), F), 0, "乙档：看不见")
	t.check(bool(Q.options_view(branch(), f.meta.flags)[4]["flag_ok"]), "乙档：E 能选")
	f.meta_path = a_path
	f.meta = MetaSave.read(f.items, a_path, f.meta_rules)
	t.eq(Q.value_of(f.meta.flags, F), 3, "切回甲档：还是 3")
	t.check(not bool(Q.options_view(branch(), f.meta.flags)[4]["flag_ok"]), "甲档：E 禁")
	MetaSave.remove(b_path)
	Support.cleanup(PREFIX)


static func run_real_event(t: TestCase) -> void:
	t.begin("MOD-324 · 真实事件 tut_elite：「补领一把小刀」立 tut_knife_given，之后这一项因旗标禁；跳过配方那一项立 tut_craft_skipped；不重做教程奖励")
	var ev := load("res://data/events/tut_elite.tres") as EventDef
	t.not_null(ev, "读到 tut_elite")
	if ev == null:
		return
	var view0 := Q.options_view(ev, {})
	t.check(bool(view0[2]["flag_ok"]) and (view0[2]["flag_conds"] as Array).size() == 1 and int(view0[2]["other_conds"]) == 3, "没立：补领那一项旗标条件过（另有 3 条物品条件本卡不判）")
	var p := Q.plan((ev.options[2] as EventOption).outcomes, {})
	t.eq(Q.value_of(p["flags"], &"tut_knife_given"), 1, "补领后 tut_knife_given = 1")
	t.check(not bool(Q.options_view(ev, p["flags"])[2]["flag_ok"]), "立了之后：补领那一项禁（不重复给）")
	var p1 := Q.plan((ev.options[1] as EventOption).outcomes, {})
	t.eq(Q.value_of(p1["flags"], &"tut_craft_skipped"), 1, "跳过配方：tut_craft_skipped = 1")
	var m := MetaState.new()
	var ctx := EventContext.new()
	ctx.meta = m
	for o in (ev.options[2] as EventOption).outcomes:
		if o is SetFlag:
			(o as SetFlag).apply(ctx)
	t.eq(m.flags, p["flags"], "真函数写出来的旗标和推演一样（只跑旗标那条，不发刀）")
	var hc := hf(&"tut_knife_given", 1, true)
	t.eq(hc.check(ctx), Q.flag_ok(hc, m.flags), "HasFlag 真判 = 本卡判")
