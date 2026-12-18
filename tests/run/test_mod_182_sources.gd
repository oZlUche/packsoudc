## MOD-182：局外选用增益与科技增益分开生效（真实 GameFlow 开局，接线样板 Mod182Flow 只换 begin 传给 RunState.start 的列表）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod182_"
const SEL := &"tech_hauling_1"       # 选用来源独有
const BOTH := &"tech_endurance_1"    # 两种来源同名
const TECH_ONLY := &"tech_thorough_search_1"
const MISSING := &"mod182_missing"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "buffs"])


static func _flow(c: TestSupport.Content, tag: String, keep := false) -> Mod182Flow:
	if not keep:
		Support.cleanup(PREFIX + tag)
	var f := Mod182Flow.new(c.items, c.enemies, c.sets, MetaState.new(c.meta_rules))
	f.meta_rules = c.meta_rules
	f.chapters = [c.chapter] as Array[ChapterDef]
	f.loadouts = c.loadouts
	f.event_defs = c.events
	f.buff_defs = c.buffs
	f.difficulties = c.difficulties
	f.characters = c.characters
	f.hunter_defs = c.hunter_defs
	f.faith_defs = c.faiths
	f.recipes = c.recipes
	var p := Support.paths(PREFIX + tag)
	f.save_path = String(p["run"])
	f.meta_path = String(p["meta"])
	f.settings_path = String(p["settings"])
	f.tech_defs = GameFlow.load_techs()
	if keep and MetaSave.exists(f.meta_path):
		f.meta = MetaSave.read(c.items, f.meta_path, c.meta_rules, f.tech_defs)
	else:
		Support.pass_tutorials(f)
		f.meta.tech_levels["endurance"] = 1
		f.meta.tech_levels["thorough_search"] = 1
		f.derive_techs()
		f.toggle_meta_buff(SEL)
		f.toggle_meta_buff(BOTH)
		f.meta.active_buffs.append(SEL)        # 选用里重复一项
		f.meta.active_buffs.append(MISSING)    # 缺定义
		f.save_meta()
	f.player_baseline = CombatantBaseline.with_hp(10000.0)
	return f


static func _cfg(sel: Variant, tech: Variant, notice: Variant = true) -> Dictionary:
	return {Mod182Config.SELECTED: sel, Mod182Config.TECH: tech, Mod182Config.NOTICE: notice}


static func _go(f: GameFlow, c: TestSupport.Content, box: Dictionary) -> Callable:
	return func() -> RunState:
		box["calls"] = int(box.get("calls", 0)) + 1
		return f.begin_direct(c.chapter, 4242)


static func run_sources_and_order(t: TestCase) -> void:
	var c := _content()
	var f := _flow(c, "rows")
	t.eq(f.meta.tech_buffs, [BOTH, TECH_ONLY] as Array[StringName], "科技派生（原样读）")
	var orig := Mod182Sources.original_ids(f.meta)
	t.eq(orig, [SEL, BOTH, MISSING, TECH_ONLY] as Array[StringName], "原列表：选用在前、科技在后、去重")
	var plain := GameFlow.new(c.items, c.enemies, c.sets, f.meta)
	t.eq(plain.meta_buffs(), orig, "与原 GameFlow.meta_buffs 一致")
	var m := Mod182Run.attach(f, {})
	var lk := m.look()
	t.eq(lk["ids"], [SEL, BOTH, TECH_ONLY] as Array[StringName], "全开：缺定义不进、同名一次")
	var row_both: Dictionary = (lk["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == String(BOTH))[0]
	t.eq((row_both["from"] as Dictionary).keys().size(), 2, "同名项列两种来源")
	var row_sel: Dictionary = (lk["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == String(SEL))[0]
	t.eq(int((row_sel["from"] as Dictionary)["selected"]), 2, "重复项记次数")
	var row_m: Dictionary = (lk["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == String(MISSING))[0]
	t.eq(String(row_m["why"]), Mod182Sources.WHY_MISSING, "缺定义标原因")
	t.eq(int(lk["compiled"]["vitality_max_bonus"]), 1, "同名双来源体力上限只 +1（重算不叠加）")
	t.eq(JSON.stringify(m.look()), JSON.stringify(lk), "重看一样")
	t.eq(JSON.stringify(lk["compiled"]), JSON.stringify(lk["compiled_original"]), "全开 = 原编译属性")
	var kinds: Array = (lk["notices"] as Array).map(func(n: Dictionary) -> String: return String(n["kind"]))
	t.check(kinds.has("both_sources_once") and kinds.has("repeat_in_source") and kinds.has("missing_def"), "提示：同名、重复、缺定义")
	var quiet := Mod182Run.attach(f, _cfg(true, true, false)).look()
	t.eq((quiet["notices"] as Array).size(), 0, "关提示：不出提示")
	t.eq(quiet["ids"], lk["ids"], "关提示不改生效列表")
	t.eq(JSON.stringify(quiet["compiled"]), JSON.stringify(lk["compiled"]), "关提示不改编译属性")
	var bad := Mod182Run.attach(f, _cfg("yes", true)).look()
	t.eq(String(bad["config"][Mod182Config.SELECTED]), "invalid", "坏值标 invalid")
	t.eq(bad["ids"], [BOTH, TECH_ONLY] as Array[StringName], "坏值只停这一项（同关）")
	Support.cleanup(PREFIX + "rows")


static func run_four_combos(t: TestCase) -> void:
	var c := _content()
	var want := {
		"11": [SEL, BOTH, TECH_ONLY], "01": [BOTH, TECH_ONLY], "10": [SEL, BOTH], "00": []}
	var vmax := {}
	for key in ["11", "01", "10", "00"]:
		var f := _flow(c, "combo" + key)
		var tech_before := JSON.stringify([f.meta.tech_levels, f.meta.tech_buffs, f.meta.active_buffs])
		var m := Mod182Run.attach(f, _cfg(key[0] == "1", key[1] == "1"))
		var lk := m.look()
		t.eq(lk["ids"], want[key] as Array[StringName], "组合 %s 生效列表" % key)
		var box := {}
		var r := m.start(lk["ticket"], _go(f, c, box))
		t.check(bool(r["ok"]) and int(box["calls"]) == 1, "组合 %s 开局一次、核对通过 %s" % [key, str(r.get("bad", ""))])
		var s: RunState = r.get("state", null)
		if s == null:
			continue
		t.eq(s.meta_buff_ids(), (want[key] as Array).map(func(x: StringName) -> String: return String(x)), "组合 %s 这一局带进去的" % key)
		var ctx := s.buff_context()
		t.eq(ctx.extra_searches, 1 if key[1] == "1" else 0, "组合 %s 搜索次数（科技独有）" % key)
		t.eq(ctx.carry_capacity_mult, 15 if key[0] == "1" else 0, "组合 %s 负重（选用独有）" % key)
		vmax[key] = s.vitality.maximum
		t.eq(JSON.stringify([f.meta.tech_levels, f.meta.tech_buffs, f.meta.active_buffs]), tech_before, "组合 %s 不改真实科技与偏好" % key)
		Support.cleanup(PREFIX + "combo" + key)
	if vmax.size() == 4:
		t.eq(int(vmax["11"]) - int(vmax["00"]), 1, "全开：同名只 +1")
		t.eq(int(vmax["01"]) - int(vmax["00"]), 1, "关选用：科技的同名照生效")
		t.eq(int(vmax["10"]) - int(vmax["00"]), 1, "关科技：选用的同名照生效")


static func run_stale_and_fail(t: TestCase) -> void:
	var c := _content()
	var f := _flow(c, "stale")
	var m := Mod182Run.attach(f, {})
	var lk := m.look()
	f.toggle_meta_buff(SEL)     # 看完之后改了选用
	f.toggle_meta_buff(SEL)
	var box := {}
	t.eq(String(m.start(lk["ticket"], _go(f, c, box))["why"]), Mod182Sources.WHY_STALE, "去掉再加回：次序变了，过期")
	var lk2 := m.look()
	f.slot = 1     # 切档
	var r := m.start(lk2["ticket"], _go(f, c, box))
	t.eq(String(r["why"]), Mod182Sources.WHY_STALE, "切档：过期")
	t.eq(int(box.get("calls", 0)), 0, "过期不出发")
	f.slot = 0
	var lk3 := m.look()
	f.meta.active_buffs.append(TECH_ONLY)
	t.eq(String(m.start(lk3["ticket"], _go(f, c, box))["why"]), Mod182Sources.WHY_STALE, "来源变了：过期")
	f.meta.active_buffs.erase(TECH_ONLY)
	var cfg_lk := m.look()
	m.cfg = Mod182Config.from(_cfg(false, true))
	f.mod182_cfg = m.cfg
	t.eq(String(m.start(cfg_lk["ticket"], _go(f, c, box))["why"]), Mod182Sources.WHY_STALE, "开关变了：过期")
	# 开局失败：钱不够付预设
	var lk4 := m.look()
	var meta_before := JSON.stringify(f.meta.to_dict())
	var fail := func() -> RunState: return f.begin(c.chapter, null, 4242, [] as Array[int], null, [], null, &"", 0, -1, 0, 999999999)
	var rf := m.start(lk4["ticket"], fail)
	t.eq(String(rf["why"]), Mod182Run.WHY_START_FAILED, "开局失败")
	t.eq(JSON.stringify(f.meta.to_dict()), meta_before, "开局失败：局外不变")
	t.eq(m.book.size(), 0, "开局失败不记快照")
	var plain := Support.flow(c, PREFIX + "plain")
	var mp := Mod182Run.attach(plain, {})
	t.eq(String(mp.start(mp.look()["ticket"], func() -> RunState: return null)["why"]), Mod182Run.WHY_NOT_WIRED, "没接线的宿主不出发")
	Support.cleanup(PREFIX + "plain")
	Support.cleanup(PREFIX + "stale")


static func run_resume_two_rounds(t: TestCase) -> void:
	var c := _content()
	var f := _flow(c, "resume")
	var m := Mod182Run.attach(f, _cfg(false, true))
	var r := m.start(m.look()["ticket"], _go(f, c, {}))
	t.check(bool(r["ok"]), "关选用出发")
	var snap: Array = r["state"].meta_buff_ids()
	t.check(f.save(), "存局内档")
	var saved: Variant = JSON.parse_string(JSON.stringify(m.to_dict()))
	for round_no in [1, 2]:
		var g := _flow(c, "resume", true)
		g.meta.tech_levels["endurance"] = 2     # 续玩前改科技、改开关：这一局不回头改
		g.derive_techs()
		var m2 := Mod182Run.from_dict(g, _cfg(true, false), saved)
		t.check(g.continue_run(), "第 %d 轮续玩" % round_no)
		if g.run == null:
			return
		t.eq(g.run.meta_buff_ids(), snap, "第 %d 轮：沿用开局快照" % round_no)
		t.check(bool(m2.resume_check(g.run)["ok"]), "第 %d 轮：快照核对" % round_no)
		t.eq(g.run.buff_context().carry_capacity_mult, 0, "第 %d 轮：选用来源仍按开局时关着" % round_no)
		t.check(g.save(), "第 %d 轮再存" % round_no)
		saved = JSON.parse_string(JSON.stringify(m2.to_dict()))
	t.check(not Mod182Run.HOST_POINTS.has("battle"), "战中不新增操作")
	Support.cleanup(PREFIX + "resume")
