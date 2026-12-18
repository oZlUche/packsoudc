## MOD-309 连续事件分支选择和待选状态（[Mod309Config] [Mod309Chain] [Mod309Run]）：真实一局（free_mode，出生点旁的事件点）、
## 真实连锁事件（万神院代表 → 撤离点事件）与演示接续事件，原 NextEvent / NextEventRandom.apply、NodeEvents.choose / _after_option / set_pending。
## 核固定目标、字典插入顺序相反、空池、全非正、缺定义、无随机源、同点同种子；比目标、下一随机值、挂起内容、钱与读回；
## 接上后选下一事件不重放前项、不重复发钱。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _ev(id: StringName, options: Array) -> EventDef:
	var def := EventDef.new()
	def.id = id
	def.title = String(id)
	for o in options:
		var opt := EventOption.new()
		opt.label = String(o[0])
		var arr: Array[EventOutcome] = []
		for x in o[1]:
			arr.append(x)
		opt.outcomes = arr
		def.options.append(opt)
	return def


static func _money(n: int) -> ChangeMoney:
	var m := ChangeMoney.new()
	m.amount = n
	return m


static func _rand(table: Dictionary) -> NextEventRandom:
	var r := NextEventRandom.new()
	r.events = table
	return r


static func _next(id: StringName) -> NextEvent:
	var n := NextEvent.new()
	n.event = id
	return n


## 下一层：b / c / d 三个结局，各给不同的钱，方便看「不重放前项」
static func _leaves() -> Array:
	return [_ev(&"t309_b", [["b", [_money(1)]]]), _ev(&"t309_c", [["c", [_money(2)]]]), _ev(&"t309_d", [["d", [_money(4)]]])]


static func _at(c: TestSupport.Content, def: EventDef, extra: Array = [], seed_from: int = 1) -> Dictionary:
	var f := Pools._run_with(c, def, seed_from)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	for d in extra:
		s.event_defs[(d as EventDef).id] = d
		s.events.event_defs[(d as EventDef).id] = d
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"]))}


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：选上、无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-309 · 开关：缺省开，关 / 非布尔只停明细（直接原 choose），存读")
	t.eq(Mod309Config.from({}).why(), "", "缺省开")
	t.eq(Mod309Config.from({"event.followup_detail": false}).why(), "off", "关")
	t.eq(Mod309Config.from({"event.followup_detail": 1}).why(), "invalid", "非布尔")
	t.eq(Mod309Run.restore(Mod309Run.save(Mod309Config.from({"event.followup_detail": false}))).why(), "off", "存读")
	t.eq(Mod309Run.restore({}).why(), "", "旧档没这一键：缺省开")
	var c := _content()
	var a := _ev(&"t309_a", [["抽", [_money(10), _rand({"t309_b": 1, "t309_c": 1, "t309_d": 1})]]])
	var p := _at(c, a, _leaves())
	var q := _at(c, a, _leaves())
	if p.is_empty() or q.is_empty():
		t.check(false, "开局")
		return
	var sp: RunState = p["run"]
	var sq: RunState = q["run"]
	var r := Mod309Chain.choose(sp.events, 0, "", Mod309Config.from({"event.followup_detail": false}))
	t.eq([bool(r["ok"]), String(r["why"])], [true, "off"], "关：原 choose")
	Mod309Chain.choose(sq.events, 0, "", Mod309Config.from({"event.followup_detail": "x"}))
	t.eq(String(sp.events.pending.get("event", "")), String(sq.events.pending.get("event", "")), "关与非布尔接的同一个")


static func run_real_chain(t: TestCase) -> void:
	t.begin("MOD-309 · 真实连锁：万神院代表「返回」→ 同点挂起撤离点事件，类型照旧，点不标用过；只发一次 event_pending；读回同挂起")
	var c := _content()
	var envoy: EventDef = c.events.get(&"pantheon_envoy", null)
	t.check(envoy != null and c.events.has(&"extract_default"), "装回两件真实事件")
	if envoy == null:
		return
	var at := _at(c, envoy)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var lk := Mod309Chain.look(s.events, 0)
	t.eq([String(lk["target"]), String(lk["def"]), bool(lk["chains"])], ["extract_default", "ok", true], "固定目标、有定义、会接")
	t.eq(lk["steps"][0]["kind"], "NextEvent", "逐项：NextEvent")
	var r := Mod309Chain.choose(s.events, 0, String(lk["stamp"]))
	_ok(t, r, "返回")
	t.eq(r["shown"], ["extract_default"], "只挂起一次")
	t.eq(String(s.events.pending.get("type", "")), String(lk["type"]), "类型照旧")
	t.check(not node.is_visited(), "点没标用过")
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	back.events.event_defs = c.events.duplicate()     # 事件定义由宿主（GameFlow）每局装上，不进存档
	t.eq([int(back.events.pending.get("node", -1)), String(back.events.pending.get("event", "")), String(back.events.pending.get("type", ""))],
		[node.id, "extract_default", String(lk["type"])], "读回：挂起同")
	t.check(back.events.pending_event() != null and back.events.pending_event().id == &"extract_default", "读回：认得出下一事件")


static func run_random(t: TestCase) -> void:
	t.begin("MOD-309 · 随机接续：按原排序与非负权重抽，明细目标 = 原 choose 挂起；同点同种子同目标、下一随机值同；字典插入顺序相反照样")
	var c := _content()
	var fwd := _ev(&"t309_a", [["抽", [_money(10), _rand({"t309_b": 1, "t309_c": 2, "t309_d": 0})]]])
	var rev := _ev(&"t309_a", [["抽", [_money(10), _rand({"t309_d": 0, "t309_c": 2, "t309_b": 1})]]])
	var seen := {}
	for seed_from in range(1, 50, 4):
		var a := _at(c, fwd, _leaves(), seed_from)
		var b := _at(c, rev, _leaves(), seed_from)
		if a.is_empty() or b.is_empty():
			continue
		var sa: RunState = a["run"]
		var sb: RunState = b["run"]
		var la := Mod309Chain.look(sa.events, 0)
		var lb := Mod309Chain.look(sb.events, 0)
		var ta: Dictionary = la["steps"][1]["table"]
		t.eq(ta["order"], ["t309_b", "t309_c", "t309_d"], "照 Ids.sort 排")
		t.eq([String(la["target"]), int(la["next_rand"])], [String(lb["target"]), int(lb["next_rand"])], "插入顺序相反：同目标、同下一随机值")
		t.check(String(la["target"]) != "t309_d", "权重 0 不抽中")
		var u := float(la["steps"][1]["draw"]["u"])
		var want := "t309_b" if u * 3.0 <= 1.0 else "t309_c"
		t.eq(String(la["target"]), want, "按区间：u %.3f → %s" % [u, want])
		var m0 := sa.wallet.balance
		var r := Mod309Chain.choose(sa.events, 0, String(la["stamp"]))
		_ok(t, r, "抽")
		t.eq(String(sa.events.pending.get("event", "")), String(la["target"]), "原 choose 挂起的就是明细目标")
		t.eq(sa.wallet.balance - m0, 10, "前项给的钱只给一次")
		seen[String(la["target"])] = true
		# 选下一事件：只结下一项的钱，不重放前项
		var m1 := sa.wallet.balance
		var r2 := Mod309Chain.choose(sa.events, 0)
		t.eq([bool(r2["ok"]), String(r2["look"]["why"])], [true, "no_followup"], "下一事件没有接续")
		t.eq(sa.wallet.balance - m1, {"t309_b": 1, "t309_c": 2}[String(la["target"])], "只结下一项（不重放前项 +10）")
		t.check(sa.events.pending.is_empty(), "选完不再挂起")
	t.check(seen.size() == 2, "两个正权重目标都抽到过（%s）" % str(seen.keys()))
	# 同点同种子：再看一遍、再开一局同种子同点 → 同目标
	var x := _at(c, fwd, _leaves(), 1)
	var y := _at(c, fwd, _leaves(), 1)
	if not x.is_empty() and not y.is_empty():
		var lx := Mod309Chain.look((x["run"] as RunState).events, 0)
		var lx2 := Mod309Chain.look((x["run"] as RunState).events, 0)
		var ly := Mod309Chain.look((y["run"] as RunState).events, 0)
		t.eq([String(lx["target"]), int(lx["next_rand"]), String(lx["stamp"])], [String(lx2["target"]), int(lx2["next_rand"]), String(lx2["stamp"])], "重看同（明细不动随机数）")
		t.eq([String(lx["target"]), int(lx["next_rand"])], [String(ly["target"]), int(ly["next_rand"])], "同点同种子同目标")
		(x["run"] as RunState).events.choose(0)
		t.eq(String((x["run"] as RunState).events.pending.get("event", "")), String(lx["target"]), "看过再选 = 明细目标")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-309 · 空池、全非正、缺定义：不接，原流程往下走（点标用过）；前项的钱照给一次；固定目标覆盖随机；无随机源 roll 0 → 第一个（含权重 0）")
	var c := _content()
	var cases := [
		["empty", _rand({}), "no_target", ""],
		["nonpos", _rand({"t309_b": 0, "t309_c": -3}), "no_target", ""],
		["missing", _next(&"t309_nope"), "missing_def", "t309_nope"],
	]
	for cs in cases:
		var def := _ev(StringName("t309_e_" + String(cs[0])), [["x", [_money(5), cs[1]]]])
		var at := _at(c, def, _leaves())
		if at.is_empty():
			continue
		var s: RunState = at["run"]
		var node: MapNode = at["node"]
		var lk := Mod309Chain.look(s.events, 0)
		t.check((lk["blocks"] as Array).has(String(cs[2])) and not bool(lk["chains"]), "%s：明细说不接（%s）" % [String(cs[0]), str(lk["blocks"])])
		t.eq(String(lk["target"]), String(cs[3]), "%s：目标" % String(cs[0]))
		if String(cs[0]) != "missing":
			t.eq(String(lk["steps"][1]["table"]["why"]), "empty" if String(cs[0]) == "empty" else "all_nonpositive", "%s：表的原因" % String(cs[0]))
		var m0 := s.wallet.balance
		var r := Mod309Chain.choose(s.events, 0)
		_ok(t, r, String(cs[0]))
		t.check(s.events.pending.is_empty(), "%s：没挂起" % String(cs[0]))
		t.check(node.is_visited(), "%s：照原往下走 → 点标用过" % String(cs[0]))
		t.eq(s.wallet.balance - m0, 5, "%s：前项钱给一次" % String(cs[0]))
	# 空池 / 全非正不抽随机数：下一随机值 = 没有接续时
	var none := _ev(&"t309_none", [["x", [_money(5)]]])
	var emp := _ev(&"t309_none", [["x", [_money(5), _rand({"t309_b": 0})]]])
	var p := _at(c, none, _leaves())
	var q := _at(c, emp, _leaves())
	if not p.is_empty() and not q.is_empty():
		t.eq(int(Mod309Chain.look((p["run"] as RunState).events, 0)["next_rand"]), int(Mod309Chain.look((q["run"] as RunState).events, 0)["next_rand"]), "全非正：不动随机数")
	# 固定目标在随机后面：覆盖
	var both := _ev(&"t309_both", [["x", [_rand({"t309_b": 1, "t309_c": 1}), _next(&"t309_d")]]])
	var bt := _at(c, both, _leaves())
	if not bt.is_empty():
		var sb: RunState = bt["run"]
		var lb := Mod309Chain.look(sb.events, 0)
		t.eq(String(lb["target"]), "t309_d", "后面的固定目标覆盖前面的随机")
		_ok(t, Mod309Chain.choose(sb.events, 0), "覆盖")
		t.eq(String(sb.events.pending.get("event", "")), "t309_d", "挂起 d")
	# 无随机源：原 apply roll 0 → 排序后第一个，哪怕权重 0
	var r0 := _rand({"t309_a0": 0, "t309_b": 1})
	var d0 := Mod309Chain.draw(r0, null)
	var ctx := EventContext.new()
	r0.apply(ctx)
	t.eq([String(d0["pick"]), String(ctx.next_event)], ["t309_a0", "t309_a0"], "无随机源：原样落第一个（权重 0 的 t309_a0，记为发现）")


static func run_blocks(t: TestCase) -> void:
	t.begin("MOD-309 · 排在接事件前面的旗子（先回地图 / 托付 / 撤离）：不接；禁选不扣钱；旧指纹拒")
	var c := _content()
	var rv := _ev(&"t309_rv", [["x", [_money(3), RevisitLater.new(), _next(&"t309_b")]]])
	var at := _at(c, rv, _leaves())
	if not at.is_empty():
		var s: RunState = at["run"]
		var lk := Mod309Chain.look(s.events, 0)
		t.check((lk["blocks"] as Array).has("revisit") and not bool(lk["chains"]), "先回地图：不接")
		var r := Mod309Chain.choose(s.events, 0)
		_ok(t, r, "先回地图")
		t.check(s.events.pending.is_empty() and bool((at["node"] as MapNode).content.get("revisit_event", false)), "没挂 b，点记了回来再弹")
	var sf := _ev(&"t309_sf", [["x", [OpenSafe.new(), _next(&"t309_b")]]])
	var at2 := _at(c, sf, _leaves())
	if not at2.is_empty():
		var s2: RunState = at2["run"]
		var lk2 := Mod309Chain.look(s2.events, 0)
		t.check((lk2["blocks"] as Array).has("open_safe"), "托付：不接")
		_ok(t, Mod309Chain.choose(s2.events, 0), "托付")
		t.check(s2.events.pending.is_empty(), "没挂 b")
	# 禁选：要钱付不起
	var poor := _ev(&"t309_poor", [["x", [_next(&"t309_b")]]])
	var cond := CanAfford.new()
	cond.amount = 999999
	poor.options[0].requires = [cond] as Array[EventCondition]
	var at3 := _at(c, poor, _leaves())
	if not at3.is_empty():
		var s3: RunState = at3["run"]
		var lk3 := Mod309Chain.look(s3.events, 0)
		if String(lk3["locked"]) != "":
			var r3 := Mod309Chain.choose(s3.events, 0)
			t.eq([bool(r3["ok"]), String(r3["why"]), (r3["diff"] as Array)], [false, "locked", []], "禁选：拒、不动")
			t.eq(String(s3.events.pending.get("event", "")), "t309_poor", "还挂着原事件")
		else:
			t.skip("CanAfford 没有 amount：禁选另由空池固定点覆盖")
	# 旧指纹
	var a := _ev(&"t309_a", [["抽", [_money(10), _rand({"t309_b": 1, "t309_c": 1})]], ["走", []]])
	var at4 := _at(c, a, _leaves())
	if not at4.is_empty():
		var s4: RunState = at4["run"]
		var old := String(Mod309Chain.look(s4.events, 0)["stamp"])
		s4.travel.clock.spend(1, &"test")
		var r4 := Mod309Chain.choose(s4.events, 0, old)
		t.eq(String(r4["why"]), "stale", "行动点变了：旧指纹拒")
		t.eq(String(s4.events.pending.get("event", "")), "t309_a", "没选")
		t.eq(String(Mod309Chain.look(s4.events, 1)["why"]), "no_followup", "没有接续的选项")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-309 · 接上后存读：挂起下一事件、前项钱只给一次；读回后选下一事件只结下一项；没选前读回明细同")
	var c := _content()
	var a := _ev(&"t309_a", [["抽", [_money(10), _rand({"t309_b": 1, "t309_c": 1, "t309_d": 1})]]])
	var at := _at(c, a, _leaves(), 7)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var l0 := Mod309Chain.look(s.events, 0)
	var mid := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	mid.event_defs[a.id] = a
	mid.events.event_defs[a.id] = a
	for d in _leaves():
		mid.events.event_defs[(d as EventDef).id] = d
	var l1 := Mod309Chain.look(mid.events, 0)
	t.eq([String(l1["target"]), int(l1["next_rand"]), String(l1["stamp"])], [String(l0["target"]), int(l0["next_rand"]), String(l0["stamp"])], "没选前读回：同目标、同下一随机值、同指纹")
	var m0 := s.wallet.balance
	_ok(t, Mod309Chain.choose(s.events, 0), "抽")
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	for d in _leaves():
		back.events.event_defs[(d as EventDef).id] = d
	t.eq(String(back.events.pending.get("event", "")), String(l0["target"]), "读回挂着下一事件")
	t.eq(back.wallet.balance - m0, 10, "读回：前项钱只算一次")
	var m1 := back.wallet.balance
	var r := Mod309Chain.choose(back.events, 0)
	_ok(t, r, "读回后选下一事件")
	t.eq(back.wallet.balance - m1, {"t309_b": 1, "t309_c": 2, "t309_d": 4}[String(l0["target"])], "只结下一项，不重放前项")
