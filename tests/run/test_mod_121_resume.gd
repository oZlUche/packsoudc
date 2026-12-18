## MOD-121：搜索遇敌中断与收获续接 —— 固定种子对照连续搜索与遇敌前后存读、同一回调两次、主动离开、达到上限、关风险和关搜索
extends RefCounted

const SEED := 7
## 普通搜索点上写的遭遇曲线：第二次必遇敌，其余不遇
const CURVE_MET := [0.0, 1.0, 0.0]
const CURVE_NONE := [0.0, 0.0, 0.0]


static func _content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"items": items, "enemies": enemies, "sets": sets, "defs": EventPlacer.load_all(),
		"who": load(ContentPaths.asset_file("characters", "marcus")) as CharacterDef,
		"ch": load(ContentPaths.asset_file("chapters", "free_mode")) as ChapterDef}


static func _start(c: Dictionary, raw: Dictionary = {}, p_seed: int = SEED) -> Mod121Run:
	var cfg := Mod06Config.from(raw)
	var res := Mod06Run.start(c["ch"], p_seed, c["items"], c["enemies"], c["sets"], cfg, {"character": c["who"]})
	var run: RunState = res["run"]
	if run == null:
		return null
	run.event_defs = c["defs"]
	run.events.pause_before_battle = true     # 正式游戏同样先停在战前准备屏（GameFlow）
	run.pick_spawn(run.map.entry_ids[0])
	return Mod121Run.attach(run, cfg)


## 第 [param nth] 个普通搜索点（没写剧本、不是资源点）
static func _node(m: Mod121Run, nth: int = 0) -> MapNode:
	var k := 0
	for id in m.run.map.node_ids():
		var n := m.run.map.get_node(id)
		if n.type == &"search" and not n.content.has("search_finds") and not n.content.has("search_kind"):
			if k == nth:
				return n
			k += 1
	return null


static func _reload(m: Mod121Run, c: Dictionary, raw: Dictionary = {}) -> Mod121Run:
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.save()))
	var cfg := Mod06Config.from(raw)
	var back := Mod121Run.load_from(d, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict())
	if back != null:
		back.run.events.pause_before_battle = true     # 宿主（GameFlow）读档后同样设
	return back


static func _opt(m: Mod121Run, prefix: String) -> int:
	var lk := m.look()
	var labels: Array = lk["options"]
	for i in labels.size():
		if String(labels[i]).begins_with(prefix):
			return i
	return -1


## 这一刻的样子（对照用）
static func _shot(m: Mod121Run, node: MapNode) -> Dictionary:
	var lk := m.look()
	var ev := m.run.events
	var s := ev.current_search
	var found: Array = []
	if s != null:
		for id in s.found:
			found.append(String(id))
	return {"event": lk["event"], "searches": lk["searches"], "left": lk["left"], "active": lk["active"], "met": lk["met"],
		"uids": lk["uids"], "rng": lk["rng"], "battle": lk["battle"], "found": found,
		"enc": JSON.stringify(Mod121Resume._norm(s.encounter)) if s != null else "",
		"foe": JSON.stringify(Mod121Resume._norm(ev.pending_battle.get("content", {}))),
		"visited": node.is_visited(), "closed": ev.searches_closed, "total": ev.searches_total()}


## 按步走：「搜索」「再搜」「迎战」「离开」= 选事件；pause = 关搜索屏；smite = 等着的那一场按赢了收（不模拟）；
## reload = 存一次读一次。返回 {m, trace}
static func _play(m: Mod121Run, c: Dictionary, node: MapNode, steps: Array, raw_load: Dictionary = {}) -> Dictionary:
	var trace: Array = []
	var i := 0
	for step in steps:
		i += 1
		var rid := "s%d" % i
		match String(step):
			"reload":
				m = _reload(m, c, raw_load)
				node = m.run.map.get_node(node.id)
			"pause":
				m.pause(rid)
			"smite":
				m.run.events.smite_pending_battle()
			"enter":
				m.run.events.handle(node)
			_:
				m.choose(rid, _opt(m, String(step)), m.look()["ticket"])
		trace.append(_shot(m, node))
	return {"m": m, "trace": trace}


static func _enter(m: Mod121Run, curve: Variant) -> MapNode:
	var node := _node(m)
	if node != null and curve is Array:
		node.content["search_curve"] = (curve as Array).duplicate()
	return node


const PATH := ["enter", "搜索", "pause", "再搜", "迎战", "smite", "pause", "再搜", "pause", "离开"]


static func run_before_encounter(t: TestCase) -> void:
	t.begin("MOD-121 遇敌前存读：搜一次关屏后存读，接回会话；再搜遇敌、迎战、打赢接着搜，与连续搜索逐步一致")
	var c := _content()
	var a := _start(c)
	t.not_null(a, "开局")
	if a == null:
		return
	var na := _enter(a, CURVE_MET)
	t.not_null(na, "有普通搜索点")
	if na == null:
		return
	var cont := _play(a, c, na, PATH)
	var b := _start(c)
	var nb := _enter(b, CURVE_MET)
	var steps := PATH.duplicate()
	steps.insert(3, "reload")
	var cut := _play(b, c, nb, steps)
	var tb: Array = cut["trace"]
	tb.remove_at(3)
	var ta: Array = cont["trace"]
	t.eq(tb.size(), ta.size(), "步数")
	for k in ta.size():
		t.eq(tb[k], ta[k], "第 %d 步（%s）一致" % [k + 1, PATH[k]])
	var met: Dictionary = ta[4]
	t.check(bool(met["battle"]) and String(met["foe"]) != "{}", "第二次遇敌、迎战后停在战前：%s" % String(met["foe"]).left(60))
	var won: Dictionary = ta[6]
	t.check(bool(won["active"]) and int(won["searches"]) == 2 and int(won["left"]) == 1, "打赢后会话接着开（搜 2 剩 1）")
	t.eq(String(ta[-1]["event"]), "", "最后离开")
	t.check(bool(ta[-1]["visited"]) and int(ta[-1]["closed"]) == 3, "点用过、三次记进总账")


static func run_after_encounter(t: TestCase) -> void:
	t.begin("MOD-121 遇敌后存读：停在「迎战 / 逃跑」与停在战前两处各存读一次，首场敌人、UID、剩余次数、随机状态不变；读回来不替玩家开打")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var cont := _play(a, c, na, PATH)
	var ta: Array = cont["trace"]
	for at in [4, 5, 6]:     # 4 = 停在「迎战 / 逃跑」；5 = 选了迎战、停在战前；6 = 打赢后
		var b := _start(c)
		var nb := _enter(b, CURVE_MET)
		var steps := PATH.duplicate()
		steps.insert(at, "reload")
		var cut := _play(b, c, nb, steps)
		var tb: Array = cut["trace"]
		var right_after: Dictionary = tb[at]
		var before: Dictionary = tb[at - 1]
		t.eq(right_after, before, "在第 %d 步后存读：读回来与存前一样（不开打、不多搜）" % at)
		tb.remove_at(at)
		t.eq(tb, ta, "在第 %d 步后存读：后面全程与连续一致" % at)
	var b2 := _start(c)
	var nb2 := _enter(b2, CURVE_MET)
	var cut2 := _play(b2, c, nb2, ["enter", "搜索", "pause", "再搜"])
	var m2: Mod121Run = cut2["m"]
	var battles: int = int(m2.run.tally.get("battles_won", 0)) + int(m2.run.tally.get("battles_lost", 0))
	var back := _reload(m2, c)
	t.check(bool(back.restored.get("ok", false)), "遇敌那一屏接回：%s" % str(back.restored.get("why", "")))
	t.eq(back.look()["event"], "search_encounter", "仍停在「迎战 / 逃跑」")
	t.check(back.run.events.pending_battle.is_empty(), "没有替玩家开打")
	t.eq(int(back.run.tally.get("battles_won", 0)) + int(back.run.tally.get("battles_lost", 0)), battles, "战斗数不变")
	t.check(not bool(back.look()["active"]) and bool(back.look()["met"]), "会话停着、遭遇在")


static func run_original_contrast(t: TestCase) -> void:
	t.begin("MOD-121 对照原流程：遇敌后原样存读，打赢会话接不回（点收掉、收获进待拾取）；接回后还能接着搜")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var cut := _play(a, c, na, ["enter", "搜索", "pause", "再搜"])
	var m: Mod121Run = cut["m"]
	var haul := m.run.events.current_search.haul().item_count()
	var plain := RunState.from_dict(JSON.parse_string(JSON.stringify(m.run.to_dict())), c["ch"], c["items"], c["enemies"], c["sets"])
	plain.event_defs = c["defs"]
	plain.events.pause_before_battle = true
	t.is_null(plain.events.current_search, "原流程：会话不进存档")
	if haul > 0:
		t.check(plain.pending_loot != null and plain.pending_loot.item_count() == haul, "原流程：%d 件收获进待拾取" % haul)
	t.check(plain.events.choose(0), "原流程：迎战")
	t.check(plain.events.smite_pending_battle(), "原流程：打赢")
	t.is_null(plain.events.current_search, "原流程：打赢后没有会话接着搜")
	t.check(plain.map.get_node(na.id).is_visited(), "原流程：点收掉")
	var back := _reload(m, c)
	t.check(back.choose("x1", 0, back.look()["ticket"]).get("ok", false) and back.run.events.smite_pending_battle(), "接回：迎战并打赢")
	t.check(back.run.events.current_search != null and back.run.events.current_search.active, "接回：会话还开着")
	t.eq(back.run.events.current_search.haul().item_count(), haul, "接回：收获 %d 件还在收获箱" % haul)


static func run_twice(t: TestCase) -> void:
	t.begin("MOD-121 同一回调两次：同号选项、同号关屏只回放回执；跨存读仍回放；接回两次第二次 dup")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	a.run.events.handle(na)
	var tk: Dictionary = a.look()["ticket"]
	var r1 := a.choose("r1", _opt(a, "搜索"), tk)
	var s1 := _shot(a, na)
	var r2 := a.choose("r1", _opt(a, "搜索"), tk)
	t.check(bool(r1["ok"]) and int(r1["searches_after"]) == 1, "第一次：搜了 1 次")
	t.check(bool(r2.get("replay", false)) and int(r2["searches_after"]) == 1, "第二次：回放")
	t.eq(_shot(a, na), s1, "第二次什么都没动")
	var p1 := a.pause("p1")
	var p2 := a.pause("p1")
	t.check(bool(p1["ok"]) and bool(p2.get("replay", false)), "关屏同号回放")
	var stale := a.choose("r9", 0, tk)
	t.eq(String(stale.get("why", "")), Mod121Run.WHY_STALE, "旧凭据（换了一屏）不收")
	var back := _reload(a, c)
	var again := back.choose("r1", 0, back.look()["ticket"])
	t.check(bool(again.get("replay", false)), "读档后同号仍回放")
	t.eq(_shot(back, back.run.map.get_node(na.id))["searches"], 1, "读档后没多搜")
	var snap := Mod121Resume.capture(back.run.events)
	var dup := Mod121Resume.restore(back.run.events, snap, back.cfg, c["items"], back.run.rehome)
	t.eq(String(dup["why"]), Mod121Resume.WHY_DUP, "已经接回的再接一次：dup")
	t.eq(back.choose("", 0, {}).get("why", ""), Mod121Run.WHY_BAD, "空请求号不收")


static func run_leave(t: TestCase) -> void:
	t.begin("MOD-121 主动离开：搜一次就走，会话收掉、收获照原流程交出去；存读没有会话可接，不重开")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var cut := _play(a, c, na, ["enter", "搜索", "pause", "离开"])
	var m: Mod121Run = cut["m"]
	t.is_null(m.run.events.current_search, "会话收掉")
	t.check(na.is_visited(), "点用过")
	t.eq(m.run.events.searches_closed, 1, "一次记进总账")
	t.eq(Mod121Resume.capture(m.run.events), {}, "没有快照")
	var back := _reload(m, c)
	t.eq(String(back.restored.get("why", "")), Mod121Resume.WHY_NONE, "读档：没有可接的")
	t.is_null(back.run.events.current_search, "读档：不重开会话")
	t.eq(back.run.events.searches_closed, 1, "读档：总账不变")


static func run_limit(t: TestCase) -> void:
	t.begin("MOD-121 达到上限：搜满三次停在「搜完了」存读，剩 0、不能再搜，离开后与连续一致")
	var c := _content()
	var path := ["enter", "搜索", "pause", "再搜", "pause", "再搜", "pause", "离开"]
	var a := _start(c)
	var na := _enter(a, CURVE_NONE)
	var ta: Array = _play(a, c, na, path)["trace"]
	t.eq(String(ta[6]["event"]), "search_done", "第三次后是「搜完了」")
	t.eq(int(ta[6]["left"]), 0, "剩 0")
	var b := _start(c)
	var nb := _enter(b, CURVE_NONE)
	var steps := path.duplicate()
	steps.insert(7, "reload")
	var cut := _play(b, c, nb, steps)
	var tb: Array = cut["trace"]
	t.eq(tb[7], tb[6], "存读前后一样")
	t.is_null((cut["m"] as Mod121Run).run.events.current_search, "离开后会话收掉")
	tb.remove_at(7)
	t.eq(tb, ta, "全程一致")
	var c2 := _start(c)
	var n2 := _enter(c2, CURVE_NONE)
	var m3: Mod121Run = _play(c2, c, n2, ["enter", "搜索", "pause", "再搜", "pause", "再搜", "pause", "reload"])["m"]
	var s := m3.run.events.current_search
	t.check(s != null and not s.can_search() and s.is_exhausted(), "接回的会话搜满了、不能再搜")


static func run_risk_off(t: TestCase) -> void:
	t.begin("MOD-121 关风险：不遇敌，但每次照原规则占用随机位置 —— 与开风险时遇敌之前的收获和随机状态逐次相同；关着存读与连续一致")
	var c := _content()
	var compared := 0
	for sd in [SEED, 11, 23, 31]:
		var on := _start(c, {}, sd)
		var off := _start(c, {"map.search_risk": false}, sd)
		if on == null or off == null:
			continue
		var n_on := _node(on)
		var n_off := _node(off)
		if n_on == null or n_off == null:
			continue
		var path := ["enter", "搜索", "pause", "再搜", "pause", "再搜"]
		var t_on: Array = _play(on, c, n_on, path)["trace"]
		var t_off: Array = _play(off, c, n_off, path)["trace"]
		for k in [1, 3, 5]:
			t.check(not bool(t_off[k]["met"]), "种子 %d 第 %d 步：关风险不遇敌" % [sd, k])
			if bool(t_on[k]["met"]):
				break
			t.eq([t_off[k]["found"], t_off[k]["rng"], (t_off[k]["uids"] as Array).size()], [t_on[k]["found"], t_on[k]["rng"], (t_on[k]["uids"] as Array).size()],
				"种子 %d 第 %d 步：收获、随机状态、件数与开风险相同" % [sd, k])
			compared += 1
	t.check(compared >= 2, "至少比了 2 次搜索（%d）" % compared)
	var a := _start(c, {"map.search_risk": false})
	var na := _node(a)
	var path2 := ["enter", "搜索", "pause", "再搜", "pause", "再搜", "pause", "离开"]
	var ta: Array = _play(a, c, na, path2)["trace"]
	var b := _start(c, {"map.search_risk": false})
	var nb := _node(b)
	var steps := path2.duplicate()
	steps.insert(3, "reload")
	var tb: Array = _play(b, c, nb, steps, {"map.search_risk": false})["trace"]
	tb.remove_at(3)
	t.eq(tb, ta, "关风险存读全程一致（读回来规则副本照套）")


static func run_search_off(t: TestCase) -> void:
	t.begin("MOD-121 关搜索：读档时关着不接会话、不追抽，收获照原流程进待拾取；开局就关的搜索点是过路点，没有会话")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var m: Mod121Run = _play(a, c, na, ["enter", "搜索", "pause"])["m"]
	var haul := m.run.events.current_search.haul().item_count()
	var rng_node := String(na.content.get(SearchSession.RNG_KEY, ""))
	var run_rng := JSON.stringify(m.run.rng.to_dict())
	var back := _reload(m, c, {"map.search": false})
	t.eq(String(back.restored.get("why", "")), Mod121Resume.WHY_OFF, "关着：不接")
	t.is_null(back.run.events.current_search, "关着：没有会话")
	var nb := back.run.map.get_node(na.id)
	t.eq(String(nb.content.get(SearchSession.RNG_KEY, "")), rng_node, "关着：搜索随机位置没动（不追抽）")
	t.eq(int(nb.content.get("searches", 0)), 1, "关着：已搜次数没动")
	t.eq(JSON.stringify(back.run.rng.to_dict()), run_rng, "关着：局内随机流没动")
	if haul > 0:
		t.check(back.run.pending_loot != null and back.run.pending_loot.item_count() == haul, "关着：%d 件收获照原流程进待拾取" % haul)
	var inv := _reload(m, c, {"map.search": "yes"})
	t.eq(String(inv.restored.get("why", "")), Mod121Resume.WHY_INVALID, "非布尔：只停续接这一项")
	t.is_null(inv.run.events.current_search, "非布尔：不接")
	var cfg_off := Mod06Config.from({"map.search": false})
	var res: Dictionary = Mod06Run.start(c["ch"], SEED, c["items"], c["enemies"], c["sets"], cfg_off, {"character": c["who"]})
	var raw_run: RunState = res["run"]
	var before_pick: Array = []
	for id in raw_run.map.node_ids():
		if raw_run.map.get_node(id).type == &"search":
			before_pick.append(id)
	t.eq(before_pick, [], "开局就关：挑出生点前没有搜索点")
	var demoted: Array = []
	for id in raw_run.map.entry_ids:
		if id != raw_run.map.entry_ids[0]:
			demoted.append(id)
	raw_run.pick_spawn(raw_run.map.entry_ids[0])
	var after_pick: Array = []
	for id in raw_run.map.node_ids():
		if raw_run.map.get_node(id).type == &"search":
			after_pick.append(id)
	demoted.sort()
	# 观察（MOD-06，不归本卡）：挑出生点时原 MapGraph.demote_entries 把没挑的入口就地变普通搜索点，不过 map.search
	t.eq(after_pick, demoted, "挑出生点后出现的搜索点只是被降级的入口 %s（MOD-06 观察，记录在交件）" % str(demoted))
	var off := Mod121Run.attach(raw_run, cfg_off)
	t.eq(Mod121Resume.capture(off.run.events), {}, "开局就关：没有快照")


static func run_tamper(t: TestCase) -> void:
	t.begin("MOD-121 改过的快照与过期快照：指纹不符拒收、点上次数对不上算过期；接不回时收获照原流程进待拾取，一件不丢")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var m: Mod121Run = _play(a, c, na, ["enter", "搜索", "pause"])["m"]
	var haul := m.run.events.current_search.haul().item_count()
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.save()))
	d["mod121"]["snap"]["searches"] = 0
	var cfg := Mod06Config.from({})
	var bad := Mod121Run.load_from(d, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict())
	t.eq(String(bad.restored.get("why", "")), Mod121Resume.WHY_BAD, "改过次数：指纹不符")
	t.eq(String(bad.restored.get("fallback", "")), "pending_loot", "接不回：走原流程")
	if haul > 0:
		t.check(bad.run.pending_loot != null and bad.run.pending_loot.item_count() == haul, "收获 %d 件进待拾取" % haul)
	var d2: Dictionary = JSON.parse_string(JSON.stringify(m.save()))
	var nodes: Array = d2["run"]["map"]["nodes"] if d2["run"].get("map", {}) is Dictionary and (d2["run"]["map"] as Dictionary).has("nodes") else []
	var touched := false
	for nd in nodes:
		if nd is Dictionary and int((nd as Dictionary).get("id", -1)) == na.id and (nd as Dictionary).get("content", null) is Dictionary:
			nd["content"]["searches"] = 2
			touched = true
	if touched:
		var stale := Mod121Run.load_from(d2, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict())
		t.eq(String(stale.restored.get("why", "")), Mod121Resume.WHY_STALE, "点上次数对不上：过期")
		t.is_null(stale.run.events.current_search, "过期：不接")
	else:
		t.check(true, "（存档里的点结构不同，过期那一项改在 restore 上直接验）")
	var back := _reload(m, c)
	var snap := Mod121Resume.capture(back.run.events)
	back.run.events.current_search = null
	var nb := back.run.map.get_node(na.id)
	nb.content["searches"] = 2
	t.eq(String(Mod121Resume.restore(back.run.events, snap, back.cfg, c["items"]).get("why", "")), Mod121Resume.WHY_STALE, "restore 直验：过期")
	t.eq(String(Mod121Resume.restore(back.run.events, {}, back.cfg, c["items"]).get("why", "")), Mod121Resume.WHY_NONE, "空快照：none")


static func run_twice_roundtrip(t: TestCase) -> void:
	t.begin("MOD-121 两轮存读：遇敌前、遇敌后各存读一次，全程与连续一致")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var ta: Array = _play(a, c, na, PATH)["trace"]
	var b := _start(c)
	var nb := _enter(b, CURVE_MET)
	var steps := PATH.duplicate()
	steps.insert(3, "reload")
	steps.insert(6, "reload")
	var tb: Array = _play(b, c, nb, steps)["trace"]
	tb.remove_at(6)
	tb.remove_at(3)
	t.eq(tb, ta, "两轮存读全程一致")


static func run_not_chest(t: TestCase) -> void:
	t.begin("MOD-121 宝箱会话不归本卡：开着的宝箱会话不记快照（走原流程，交 MOD-123）")
	var c := _content()
	var a := _start(c)
	var node: MapNode = null
	for id in a.run.map.node_ids():
		var n := a.run.map.get_node(id)
		if NodeEvents.effective_type(n) == &"chest" and ChestPlacer.waiting(n):
			node = n
			break
	if node == null:
		node = _node(a, 1)
		node.type = &"chest"
	a.run.events.handle(node)
	t.check(a.run.events.open_chest(node), "开箱（原入口）")
	var s := a.run.events.current_search
	t.check(s != null and s.kind == SearchSession.KIND_CHEST, "开着的是宝箱会话")
	t.eq(Mod121Resume.capture(a.run.events), {}, "不记快照")


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-121 没有本层那一份的旧档：照原流程读（收获进待拾取），不报错")
	var c := _content()
	var a := _start(c)
	var na := _enter(a, CURVE_MET)
	var m: Mod121Run = _play(a, c, na, ["enter", "搜索"])["m"]
	var haul := m.run.events.current_search.haul().item_count()
	var d: Dictionary = JSON.parse_string(JSON.stringify({"run": m.run.to_dict()}))
	var cfg := Mod06Config.from({})
	var back := Mod121Run.load_from(d, c["ch"], c["items"], c["enemies"], c["sets"], c["defs"], cfg, cfg.to_dict())
	t.not_null(back, "读得回来")
	t.eq(String(back.restored.get("why", "")), Mod121Resume.WHY_NONE, "没有快照：none")
	t.eq(back.book, {}, "没有回执")
	t.check(back.run.pending_loot != null and back.run.pending_loot.item_count() == haul, "收获 %d 件照原流程进待拾取" % haul)
