## MOD-336 同一事件多笔收付与体力耗尽判定（[Mod336Order] [Mod336Config] [Mod336Run]）：真实一局（free_mode，出生点旁的事件点）挂起
## 原事件（陌生人、路边担架、藏物）与合成序列，正式 choose 逐笔流水、信号时序、detail 净额、挂起与战败次数；刚好够、余额不足、先收后付与反序、
## 扣到零再恢复、满额溢出、等待后才归零；直接调用后果另列。
extends RefCounted

const EC := preload("res://tests/run/test_event_constructs.gd")
const E := preload("res://tests/run/test_erosion.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules", "difficulties"])


static func _money(n: int) -> ChangeMoney:
	var o := ChangeMoney.new()
	o.amount = n
	return o


static func _spend(n: int) -> SpendVitality:
	var o := SpendVitality.new()
	o.amount = n
	return o


static func _rest(n: int) -> RestoreVitality:
	var o := RestoreVitality.new()
	o.amount = n
	return o


static func _wait(n: int) -> PassTime:
	var o := PassTime.new()
	o.actions = n
	return o


static func _afford(n: int) -> CanAfford:
	var c := CanAfford.new()
	c.amount = n
	return c


## 一局：出生点旁的事件点挂上 [param eid]（[param defs] 合成的也放进去），走过去。返回 run（挂起着），没找到返回 null
static func _at(c: TestSupport.Content, eid: StringName, defs: Dictionary = {}, diff: DifficultyDef = null) -> RunState:
	for seed_ in range(1, 80):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword", &"knife"] as Array[StringName],
			{}, [] as Array[StringName], null, [], diff)
		if s == null:
			continue
		for entry in s.map.entry_ids:
			for nid in s.map.neighbors(entry):
				if s.map.get_node(nid).type != &"event":
					continue
				s.player_baseline = CombatantBaseline.with_hp(10000.0)
				s.event_defs = c.events.duplicate()
				for id in defs:
					s.event_defs[id] = defs[id]
				s.events.event_defs = s.event_defs
				s.pick_spawn(entry)
				s.map.get_node(nid).content["event"] = String(eid)
				if s.step_to(nid) and String(s.events.pending.get("event", "")) == String(eid):
					return s
				break
	return null


static func _synth(c: TestSupport.Content, outcomes: Array, requires: Array = [], diff: DifficultyDef = null) -> RunState:
	var outs: Array[EventOutcome] = []
	for o in outcomes:
		outs.append(o)
	var reqs: Array[EventCondition] = []
	for q in requires:
		reqs.append(q)
	var def := EC._event(&"mod336_probe", [["做", outs, reqs], ["走"]])
	return _at(c, &"mod336_probe", {&"mod336_probe": def}, diff)


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(r["ok"], "%s：选上了" % what)
	t.eq(r["diff"], [], "%s：detail 净额 = 耗时前流水 = 复演" % what)
	t.check(r["defeat_ok"], "%s：体力归零战败 %s 与体力 %s 相符" % [what, str(r["defeat_reasons"]), str(r["after"])])
	t.eq(int(r["resolved"]), 1, "%s：event_resolved 一次" % what)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-336 开关：缺省开；false 停明细；非布尔只停这一项；未知键原样留；存读来回")
	t.eq(Mod336Config.from({}).why(), "", "缺省开")
	t.eq(Mod336Config.from({"event.resource_order_detail": false}).why(), "off", "关")
	t.eq(Mod336Config.from({"event.resource_order_detail": 0}).why(), "invalid", "0 = invalid")
	var c := Mod336Config.from({"event.resource_order_detail": false, "q": 2})
	t.eq(c.unknown, {"q": 2}, "未知键留着")
	t.eq(Mod336Run.restore(JSON.parse_string(JSON.stringify(Mod336Run.save(c)))).why(), "off", "存读后仍关")
	t.eq(Mod336Run.restore({}).why(), "", "旧档 = 缺省开")
	t.check(Mod336Run.HOST_POINTS.size() >= 5, "宿主接点列了")


static func run_real_options(t: TestCase) -> void:
	t.begin("MOD-336 原事件：陌生人「给他 10 币」刚好够 / 不够被拒（挂起原样）；路边担架「付钱快速处理」与「坐下处理（耗时）」；藏物「撬开」扣体力")
	var c := _content()
	var s := _at(c, &"event_stranger")
	t.not_null(s, "陌生人挂上了")
	if s != null:
		s.wallet.balance = 9
		var r := Mod336Order.choose(s, 0)
		t.check(r["refused"] and r["pending_kept"], "9 币：被拒、挂起原样")
		t.eq(r["timeline"], [], "被拒：没有流水与信号")
		t.eq(s.wallet.balance, 9, "钱没动")
		s.wallet.balance = 10
		r = Mod336Order.choose(s, 0)
		_ok(t, r, "陌生人 10 币刚好够")
		t.eq(s.wallet.balance, 0, "付完 0")
		t.eq(r["order"].slice(0, 2), ["wallet", "option_chosen"], "时序：先扣钱、后 option_chosen")
	var f := _at(c, &"event_field_stretcher")
	t.not_null(f, "担架挂上了")
	if f != null:
		f.vitality.spend(2)
		f.wallet.balance = 40
		var r := Mod336Order.choose(f, 1)
		_ok(t, r, "担架付钱")
		t.eq(int(r["detail"].get("money", 0)), -15, "净额 -15")
		t.check(int(r["detail"].get("restored", 0)) > 0, "回了体力 %d" % int(r["detail"].get("restored", 0)))
	var f2 := _at(c, &"event_field_stretcher")
	if f2 != null:
		f2.vitality.spend(2)
		var r := Mod336Order.choose(f2, 0)
		_ok(t, r, "担架坐下（耗时 2）")
		t.check(r["order"].has("waited") and r["order"].find("waited") > r["order"].find("event_resolved"), "耗时在 event_resolved 之后")
		t.eq(int(r["detail"].get("waited", 0)), 2, "detail 记耗时 2")
	var k := _at(c, &"event_cache")
	t.not_null(k, "藏物挂上了")
	if k != null:
		var r := Mod336Order.choose(k, 0)
		_ok(t, r, "藏物撬开")
		t.check(int(r["detail"].get("spent", 0)) > 0, "扣了体力 %d" % int(r["detail"].get("spent", 0)))


static func run_money_order(t: TestCase) -> void:
	t.begin("MOD-336 合成：同选项先收后付成，反序（先付后收）付不起那笔一分不动、只剩收；余额不足没有锁时也只是跳过那笔")
	var c := _content()
	var a := _synth(c, [_money(10), _money(-15)])
	var b := _synth(c, [_money(-15), _money(10)])
	t.check(a != null and b != null, "两局挂上了")
	if a == null or b == null:
		return
	a.wallet.balance = 8
	b.wallet.balance = 8
	var ra := Mod336Order.choose(a, 0)
	var rb := Mod336Order.choose(b, 0)
	_ok(t, ra, "先收后付")
	_ok(t, rb, "先付后收")
	t.eq(a.wallet.balance, 3, "先收后付：8 + 10 - 15 = 3")
	t.eq(int(ra["detail"].get("money", 0)), -5, "净额 -5")
	t.eq(b.wallet.balance, 18, "先付后收：付不起跳过，8 + 10 = 18")
	t.eq(int(rb["detail"].get("money", 0)), 10, "净额 +10")
	t.eq(rb["plan"]["rows"][0]["why"], "short", "复演：第一笔 short")
	t.eq((rb["event_flows"] as Array).size(), 1, "只发了一笔流水")
	var lk := _synth(c, [_money(-15), _money(10)], [_afford(15)])
	if lk != null:
		lk.wallet.balance = 8
		var r := Mod336Order.choose(lk, 0)
		t.check(r["refused"] and r["pending_kept"], "有 CanAfford 锁：被拒、挂起原样")
		t.eq(lk.wallet.balance, 8, "钱没动")
		t.eq(int(r["defeats"]), 0, "被拒不判战败")


static func run_vitality(t: TestCase) -> void:
	t.begin("MOD-336 合成：扣到零再恢复不判败；扣到零不恢复判败一次；满额回复溢出截掉；扣超过剩余只扣到 0")
	var c := _content()
	var z := _synth(c, [_spend(99), _rest(1)])
	if z != null:
		var r := Mod336Order.choose(z, 0)
		_ok(t, r, "扣到零再恢复")
		t.eq(z.vitality.current, 1, "最后 1 点")
		t.eq(int(r["defeats"]), 0, "不判败")
		t.check(not z.events.over, "局没结束")
		t.eq(r["plan"]["rows"][0]["why"], "floor", "复演：扣到 0 截底")
	var d := _synth(c, [_spend(99)])
	if d != null:
		var r := Mod336Order.choose(d, 0)
		_ok(t, r, "扣到零")
		t.eq(int(r["defeats"]), 1, "判败一次")
		t.check(d.events.over, "局结束")
		t.eq(r["order"].back(), "defeated", "defeated 最后")
	var o := _synth(c, [_rest(3)])
	if o != null:
		var r := Mod336Order.choose(o, 0)
		_ok(t, r, "满额回复")
		t.eq(int(r["detail"].get("restored", 0)), 0, "满的回 0（detail 不出 restored）")
		t.eq(r["timeline"].filter(func(e: Dictionary) -> bool: return e["sig"] == "vitality"), [], "满额不发体力流水")
		t.eq(r["plan"]["rows"][0]["why"], "full", "复演：full")
	var h := _synth(c, [_spend(2), _rest(5)])
	if h != null:
		var r := Mod336Order.choose(h, 0)
		_ok(t, r, "扣 2 回 5")
		t.eq(int(r["detail"].get("restored", 0)), 2, "只回到上限：2")


static func run_wait_depletes(t: TestCase) -> void:
	t.begin("MOD-336 等待后才归零：选项只耗时、体力靠原地耗时的侵蚀扣光 —— detail 不含这笔，损耗另列，判败一次")
	var c := _content()
	var ero := ErodeSpendVitality.new()
	ero.amount = 99
	var diff := E._difficulty(3, 1, 0, [ero])
	var s := _synth(c, [_wait(30)], [], diff)
	t.not_null(s, "挂上了")
	if s == null:
		return
	t.check(not s.vitality.is_depleted(), "选之前还有体力 %d" % s.vitality.current)
	var r := Mod336Order.choose(s, 0)
	_ok(t, r, "等待")
	t.eq(int(r["detail"].get("spent", 0)), 0, "detail 没有 spent")
	t.check((r["wait_flows"] as Array).size() >= 1, "损耗记在耗时之后 %s" % str(r["wait_flows"]))
	t.eq(r["defeat_reasons"], ["erosion", "vitality_depleted"], "战败信号两次：耗时里侵蚀先发 erosion，choose 再判 vitality_depleted")
	t.eq(r["order"], ["option_chosen", "event_resolved", "vitality", "defeated", "waited", "defeated"], "时序：侵蚀扣光 → erosion 战败 → waited → 体力归零战败")
	t.eq(String(s.end_reason), "erosion", "局的结局原因按第一次（_set_phase 同阶段不再改）：erosion")


static func run_direct(t: TestCase) -> void:
	t.begin("MOD-336 直接调用后果（不经 choose）：一样逐条记账，但不发 event_resolved、不耗时、扣到 0 不判败")
	var w := Wallet.new(8)
	var v := Vitality.new(5)
	var r := Mod336Order.direct([_money(-15), _money(10), _spend(9), _wait(2)], w, v)
	t.eq(w.balance, 18, "付不起跳过、收 10")
	t.eq(r["detail"].get("money", 0), 10, "detail 净额 +10")
	t.eq(r["detail"].get("spent", 0), 5, "扣到 0：5")
	t.eq(int(r["wait_pending"]), 2, "耗时只记在 ctx 上，没有走")
	t.check(r["depleted"], "体力 0")
	t.eq((r["flows"] as Array).size(), 2, "两笔流水")
	var p := Mod336Order.plan([_money(-15), _money(10), _spend(9), _wait(2)], 8, 5, 5)
	t.eq([p["money"], p["spent"], p["wait"], p["balance"], p["vit"], p["depleted"]], [10, 5, 2, 18, 0, true], "复演与直接调用一致")
