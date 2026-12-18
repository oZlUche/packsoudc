## MOD-313 门禁事件暂离与回到原点再选（[Mod313Config] [Mod313Gate] [Mod313Run]）：真实一局（free_mode，出生点旁的事件点）、
## 真实钟房事件（只有「离开」= 先回地图）与临时门禁事件（要一瓶伤药 / 要 30 钱才能过，另有先回地图），原 RevisitLater.apply、
## NodeEvents.choose / _after_option / handle、RunState.step_to / _on_arrive / _arrived_again。
## 对照未满足先离开、取到道具后原路返回、仍不满足、两次暂离、暂离后存档续玩与已通过再访；核记号何时清、事件身份、选项可用性、首次奖励与扣费。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _money(n: int) -> ChangeMoney:
	var m := ChangeMoney.new()
	m.amount = n
	return m


## 0 = 要一瓶伤药才能过（过了给 7 钱）；1 = 要 30 钱、付 30；2 = 先回地图
static func _gate() -> EventDef:
	var def := EventDef.new()
	def.id = &"t313_gate"
	def.title = "门"
	var a := EventOption.new()
	a.label = "出示伤药"
	var has := HasItem.new()
	has.item = &"salve"
	a.requires = [has] as Array[EventCondition]
	a.outcomes = [_money(7)] as Array[EventOutcome]
	var b := EventOption.new()
	b.label = "交钱"
	var aff := CanAfford.new()
	aff.amount = 30
	b.requires = [aff] as Array[EventCondition]
	b.outcomes = [_money(-30)] as Array[EventOutcome]
	var c := EventOption.new()
	c.label = "先回地图"
	c.outcomes = [RevisitLater.new()] as Array[EventOutcome]
	def.options = [a, b, c] as Array[EventOption]
	return def


static func _at(c: TestSupport.Content, def: EventDef, seed_from: int = 1) -> Dictionary:
	var f := Pools._run_with(c, def, seed_from)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	var from := s.travel.current_id
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"])), "from": from}


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func _opt(rows: Array, i: int) -> Dictionary:
	for r in rows:
		if int(r["i"]) == i:
			return r
	return {}


## 往棋盘上放一瓶伤药（跟着人走）；放不下返回 null
static func _carry(c: TestSupport.Content, s: RunState) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(&"salve"), 0)
	return inst if s.board.admit(inst) else null


static func run_config(t: TestCase) -> void:
	t.begin("MOD-313 · 开关：缺省开，关 / 非布尔只停明细（直接原 choose / step_to），存读")
	t.eq(Mod313Config.from({}).why(), "", "缺省开")
	t.eq(Mod313Config.from({"event.revisit_detail": false}).why(), "off", "关")
	t.eq(Mod313Config.from({"event.revisit_detail": "on"}).why(), "invalid", "非布尔")
	t.eq(Mod313Run.restore(Mod313Run.save(Mod313Config.from({"event.revisit_detail": false}))).why(), "off", "存读")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var r := Mod313Gate.choose(s.events, 2, "", Mod313Config.from({"event.revisit_detail": false}))
	t.eq([bool(r["ok"]), String(r["why"]), bool((at["node"] as MapNode).content.get("revisit_event", false))], [true, "off", true], "关：原 choose 照写记号")


static func run_real_clock(t: TestCase) -> void:
	t.begin("MOD-313 · 真实钟房：唯一的「离开」= 先回地图 —— 写记号、点没踩过、挂起清掉；走开再回来按首访弹同一个事件，记号不清")
	var c := _content()
	var room: EventDef = c.events.get(&"event_clock_room", null)
	if room == null:
		t.check(false, "装回钟房")
		return
	var at := _at(c, room)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var lk := Mod313Gate.look(s.events, 0)
	t.check(bool(lk["leaves"]), "明细：会暂离")
	var r := Mod313Gate.choose(s.events, 0, String(lk["stamp"]))
	_ok(t, r, "离开")
	t.eq([bool(r["flag"]), bool(r["visited"]), s.events.pending.is_empty()], [true, false, true], "记号写上、点没踩过、挂起清掉")
	_ok(t, Mod313Gate.step(s, int(at["from"])), "走开")
	var bk := Mod313Gate.back(s.events, node)
	t.eq([String(bk["route"]), bool(bk["clears_flag"]), String(bk["event"])], ["first_visit", false, "event_clock_room"], "预告：首访路、弹同一个、记号不清")
	var r2 := Mod313Gate.step(s, node.id)
	_ok(t, r2, "回来")
	t.eq([r2["shown"], bool(r2["flag"])], [["event_clock_room"], true], "弹同一个事件、记号还在")


static func run_gate(t: TestCase) -> void:
	t.begin("MOD-313 · 门禁：没伤药先离开 → 两次暂离、仍不满足照样灰 → 带上伤药原路返回才能过、给 7 钱一次；钱门：不够灰不扣、凑够了付 30 一次")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var from := int(at["from"])
	for inst in s.board.items() + s.storage.items():
		if (inst as ItemInstance).def.id == &"salve":
			t.check(false, "开局不该有伤药")
	var lk := Mod313Gate.look(s.events, 2)
	t.eq([bool(_opt(lk["options"], 0)["ok"]), bool(_opt(lk["options"], 0)["gate"])], [false, true], "没伤药：门禁选项灰")
	var m0 := s.wallet.balance
	t.eq(String(Mod313Gate.choose(s.events, 0)["why"]), "locked", "硬选门禁：拒")
	t.eq(s.wallet.balance, m0, "拒了不动钱")
	_ok(t, Mod313Gate.choose(s.events, 2), "第一次先回地图")
	_ok(t, Mod313Gate.step(s, from), "走开")
	var r2 := Mod313Gate.step(s, node.id)
	_ok(t, r2, "空手回来")
	t.eq(r2["shown"], ["t313_gate"], "同一个门")
	t.check(not bool(Mod313Gate.options(s.events, node)[0]["ok"]), "仍不满足：照样灰")
	_ok(t, Mod313Gate.choose(s.events, 2), "第二次先回地图")
	_ok(t, Mod313Gate.step(s, from), "再走开")
	var salve := _carry(c, s)
	t.check(salve != null, "出生点上把伤药放进背包")
	var bk := Mod313Gate.back(s.events, node)
	t.check(bool(_opt(bk["options"], 0)["ok"]), "预告：带着伤药回去门禁能过（按当下物品重判）")
	var r3 := Mod313Gate.step(s, node.id)
	_ok(t, r3, "带伤药回来")
	var m1 := s.wallet.balance
	var r4 := Mod313Gate.choose(s.events, 0)
	_ok(t, r4, "过门")
	t.eq([s.wallet.balance - m1, node.is_visited()], [7, true], "给 7 钱一次、点标用过")
	t.check(bool(node.content.get("revisit_event", false)), "过了门记号却还在（首访路从不清 —— 记为发现）")
	# 钱门：另开一局
	var at2 := _at(c, _gate(), 9)
	if at2.is_empty():
		return
	var s2: RunState = at2["run"]
	var n2: MapNode = at2["node"]
	if s2.wallet.balance >= 30:
		s2.wallet.spend(s2.wallet.balance, &"test")
	t.check(not bool(Mod313Gate.options(s2.events, n2)[1]["ok"]), "钱不够：交钱灰")
	var mm := s2.wallet.balance
	t.eq(String(Mod313Gate.choose(s2.events, 1)["why"]), "locked", "钱不够：拒、不扣")
	t.eq(s2.wallet.balance, mm, "没扣")
	_ok(t, Mod313Gate.choose(s2.events, 2), "先回地图")
	_ok(t, Mod313Gate.step(s2, int(at2["from"])), "走开")
	s2.wallet.earn(40, &"test")
	_ok(t, Mod313Gate.step(s2, n2.id), "凑够钱回来")
	var m2 := s2.wallet.balance
	_ok(t, Mod313Gate.choose(s2.events, 1), "交钱")
	t.eq(m2 - s2.wallet.balance, 30, "付 30 一次")


static func run_passed_again(t: TestCase) -> void:
	t.begin("MOD-313 · 已通过再访：暂离过的门过了以后记号还在 → 再回来走再访路，清记号、同一个门又弹 —— 门禁选项还能再选、首次奖励能再拿（原样记为发现）；没暂离过的门过了再访不弹")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var from := int(at["from"])
	_ok(t, Mod313Gate.choose(s.events, 2), "先回地图")
	_ok(t, Mod313Gate.step(s, from), "走开")
	_carry(c, s)
	_ok(t, Mod313Gate.step(s, node.id), "带伤药回来")
	_ok(t, Mod313Gate.choose(s.events, 0), "过门")
	_ok(t, Mod313Gate.step(s, from), "走开")
	var bk := Mod313Gate.back(s.events, node)
	t.eq([String(bk["route"]), bool(bk["clears_flag"]), bool(bk["pops"])], ["arrived_again", true, true], "预告：再访路、清记号、会弹")
	var r := Mod313Gate.step(s, node.id)
	_ok(t, r, "已过再访")
	t.eq([r["shown"], bool(r["flag"])], [["t313_gate"], false], "又弹了同一个门、记号清了")
	var m0 := s.wallet.balance
	t.check(bool(Mod313Gate.options(s.events, node)[0]["ok"]), "门禁选项还能选")
	_ok(t, Mod313Gate.choose(s.events, 0), "再过一次")
	t.eq(s.wallet.balance - m0, 7, "首次奖励又给了一次")
	_ok(t, Mod313Gate.step(s, from), "再走开")
	var r2 := Mod313Gate.step(s, node.id)
	_ok(t, r2, "记号清了以后再访")
	t.eq(r2["shown"], [], "不再弹")
	# 对照：没暂离过直接过的门
	var at2 := _at(c, _gate(), 9)
	if at2.is_empty():
		return
	var s2: RunState = at2["run"]
	var n2: MapNode = at2["node"]
	_carry(c, s2)
	_ok(t, Mod313Gate.choose(s2.events, 0), "直接过")
	_ok(t, Mod313Gate.step(s2, int(at2["from"])), "走开")
	var r3 := Mod313Gate.step(s2, n2.id)
	_ok(t, r3, "再访")
	t.eq([String(r3["preview"]["route"]), r3["shown"]], ["none", []], "没暂离过：再访不弹")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-313 · 暂离后存档续玩：记号、点状态、事件身份跟存档走；读回后回去同样弹同一个门、门禁按读回后的物品判")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	_ok(t, Mod313Gate.choose(s.events, 2), "先回地图")
	_ok(t, Mod313Gate.step(s, int(at["from"])), "走开")
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	back.events.event_defs = c.events.duplicate()
	back.events.event_defs[&"t313_gate"] = _gate()
	back.event_defs = back.events.event_defs
	var bn := back.map.get_node(node.id)
	var st := Mod313Gate.state(back.events, bn)
	t.eq([bool(st["flag"]), bool(st["visited"]), String(st["event"]), String(st["route"])], [true, false, "t313_gate", "first_visit"], "读回：记号、没踩过、事件身份、首访路")
	var r := Mod313Gate.step(back, node.id)
	_ok(t, r, "读回后回去")
	t.eq(r["shown"], ["t313_gate"], "弹同一个门")
	t.check(not bool(Mod313Gate.options(back.events, bn)[0]["ok"]), "读回后仍没伤药：灰")
