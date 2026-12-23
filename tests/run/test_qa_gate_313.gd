## MOD-313（QA-Entrust-Coverage#decision-313-290）：一次性事件成功完成时消费「先回地图」留下的暂离标记，
## 走回（首访路过门后再回来）不再弹、不再领奖 / 交费。条件被拒、再次暂离、撤离付不起、托付返回照旧留标记。
## 用真实一局（free_mode，出生点旁的事件点挂事件）：临时门禁、真实钟房、教学 tut_elite。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")

const FLAG := "revisit_event"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _money(n: int) -> ChangeMoney:
	var m := ChangeMoney.new()
	m.amount = n
	return m


## 0 = 出示伤药（给 7 钱）；1 = 交 30 钱；2 = 先回地图
static func _gate() -> EventDef:
	var def := EventDef.new()
	def.id = &"q313_gate"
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


## {run, node, from}：站在出生点，旁边的事件点挂 [param def]，已经走上去（首访弹出）
static func _at(c: TestSupport.Content, def: EventDef) -> Dictionary:
	var f := Pools._run_with(c, def)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	var from := s.travel.current_id
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"])), "from": from}


static func _flag(node: MapNode) -> bool:
	return bool(node.content.get(FLAG, false))


static func _shown(s: RunState, def_id: StringName) -> bool:
	return s.events.pending_event() != null and s.events.pending_event().id == def_id


## 走开再回来
static func _back(s: RunState, from: int, node: MapNode) -> bool:
	return s.step_to(from) and s.step_to(node.id)


static func _carry(c: TestSupport.Content, s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(id), 0)
	return inst if s.board.admit(inst) else null


static func _reload(s: RunState, c: TestSupport.Content) -> RunState:
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, c.items, c.enemies, c.sets)
	if back != null:
		back.event_defs = s.event_defs
	return back


static func run_salve(t: TestCase) -> void:
	t.begin("MOD-313 · 伤药门：两次暂离仍灰、条件被拒不动标记；带伤药走回首访路过门给 7 一次；再回来不弹、仍 7，第三次也不弹")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var from := int(at["from"])
	t.check(_shown(s, &"q313_gate"), "首访弹门")
	t.check(s.events.choose(2) and _flag(node) and not node.is_visited(), "先回地图：写标记、点没用过")
	t.check(_back(s, from, node) and _shown(s, &"q313_gate") and _flag(node), "空手回来：首访路弹门，标记还在")
	t.check(not s.events.choose(0) and _flag(node) and _shown(s, &"q313_gate"), "没伤药选 0：被拒，标记与待选不动")
	t.check(s.events.choose(2) and _flag(node), "再先回地图（连续暂离）：标记仍在")
	t.check(s.step_to(from), "走开")
	t.not_null(_carry(c, s, &"salve"), "背上伤药")
	t.check(s.step_to(node.id) and _shown(s, &"q313_gate"), "带伤药回来：弹门")
	t.check(s.events.choose(0), "过门")
	t.eq([s.wallet.balance, _flag(node), node.is_visited()], [7, false, true], "给 7、标记已消费、点用过")
	t.check(_back(s, from, node), "走开再回来")
	t.eq([s.events.pending_event() == null, s.wallet.balance, _flag(node)], [true, 7, false], "已过再访：不弹、仍 7")
	t.check(_back(s, from, node) and s.events.pending_event() == null and s.wallet.balance == 7, "第三次回来：不弹、仍 7")
	s.dispose()


static func run_fee(t: TestCase) -> void:
	t.begin("MOD-313 · 钱门：暂离后 65 钱回来付 30 剩 35；再回来不弹、不再扣")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var from := int(at["from"])
	t.check(s.events.choose(2) and _flag(node), "先回地图")
	s.wallet.earn(65)
	var start := s.wallet.balance
	t.check(_back(s, from, node) and _shown(s, &"q313_gate"), "带 %d 钱回来：弹门" % start)
	t.check(s.events.choose(1), "交钱")
	t.eq([s.wallet.balance, _flag(node)], [start - 30, false], "付 30、标记已消费")
	t.check(_back(s, from, node), "走开再回来")
	t.eq([s.events.pending_event() == null, s.wallet.balance], [true, start - 30], "不弹、不再扣（%d）" % (start - 30))
	s.dispose()


static func run_saves(t: TestCase) -> void:
	t.begin("MOD-313 · 存读：暂离后存读标记还在、回来照弹；过门后存读标记没了、回来不弹不领")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node_id := (at["node"] as MapNode).id
	var from := int(at["from"])
	s.events.choose(2)
	var back := _reload(s, c)
	t.check(back != null and _flag(back.map.get_node(node_id)), "暂离后存读：标记还在")
	s.dispose()
	s = back
	t.not_null(_carry(c, s, &"salve"), "背上伤药")
	t.check(_back(s, from, s.map.get_node(node_id)) and _shown(s, &"q313_gate"), "回来照弹")
	t.check(s.events.choose(0) and s.wallet.balance == 7, "过门 7")
	back = _reload(s, c)
	t.check(back != null and not _flag(back.map.get_node(node_id)) and back.map.get_node(node_id).is_visited(), "过门后存读：标记没了、点用过")
	s.dispose()
	s = back
	t.check(_back(s, from, s.map.get_node(node_id)), "走开再回来")
	t.eq([s.events.pending_event() == null, s.wallet.balance], [true, 7], "读回后再访：不弹、仍 7")
	s.dispose()


static func run_reopen(t: TestCase) -> void:
	t.begin("MOD-313 · 原地重开：暂离后站着再打开（同 GameFlow.reopen_node）过门给 7 一次；走开回来不弹")
	var c := _content()
	var at := _at(c, _gate())
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	s.events.choose(2)
	_carry(c, s, &"salve")
	node.content.erase(FLAG)     # GameFlow.reopen_node 的 rest 分支：清标记再 handle
	s.events.handle(node)
	t.check(_shown(s, &"q313_gate") and s.events.choose(0), "站着重开、过门")
	t.eq([s.wallet.balance, _flag(node)], [7, false], "7、无标记")
	t.check(_back(s, int(at["from"]), node) and s.events.pending_event() == null and s.wallet.balance == 7, "走开回来不弹、仍 7")
	s.dispose()


static func run_clock(t: TestCase) -> void:
	t.begin("MOD-313 · 真实钟房：唯一的「离开」= 先回地图，合法再访每次照弹（标记保留）")
	var c := _content()
	var room: EventDef = c.events.get(&"event_clock_room", null)
	t.not_null(room, "钟房在")
	if room == null:
		return
	var at := _at(c, room)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	for k in 3:
		t.check(_shown(s, &"event_clock_room") and s.events.choose(0) and _flag(node) and not node.is_visited(), "第 %d 次：离开留标记" % (k + 1))
		t.check(_back(s, int(at["from"]), node), "走开再回来")
	t.check(_shown(s, &"event_clock_room"), "回来照弹")
	s.dispose()


static func run_tutorial(t: TestCase) -> void:
	t.begin("MOD-313 · 教学 tut_elite：先回地图后带毒匕回来「进入战前准备」→ 标记消费；再回来不弹")
	var c := _content()
	var guard: EventDef = c.events.get(&"tut_elite", null)
	t.not_null(guard, "tut_elite 在")
	if guard == null:
		return
	var at := _at(c, guard)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var leave := guard.options.size() - 1
	t.check(_shown(s, &"tut_elite") and s.events.choose(leave) and _flag(node), "先回地图")
	t.check(_back(s, int(at["from"]), node) and _shown(s, &"tut_elite"), "空手回来照弹")
	t.check(not s.events.choose(0) and _flag(node), "没毒匕：被拒、标记不动")
	s.events.choose(leave)
	s.step_to(int(at["from"]))
	t.not_null(_carry(c, s, &"poisoned_knife"), "背上毒匕")
	t.check(s.step_to(node.id) and _shown(s, &"tut_elite") and s.events.choose(0), "带毒匕回来、进入战前准备")
	t.check(not _flag(node) and node.is_visited(), "照常发生：点用过、标记已消费")
	t.check(_back(s, int(at["from"]), node) and s.events.pending_event() == null, "再回来不弹")
	s.dispose()
