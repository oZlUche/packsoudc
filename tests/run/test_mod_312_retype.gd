## MOD-312 事件改点后续行动与原节点内容（[Mod312Config] [Mod312Retype] [Mod312Run]）：真实一局（free_mode，出生点旁的事件点）、
## 真实祭坛「砸了它」（改成战斗 + 开战）与临时改型选项，原 ChangeNodeType.apply、NodeEvents.choose / _after_option / _proceed / _battle_at，
## 以及直接改造 NodeEvents.retype / _enemy_for / _event_for。对照无效、同型、重复改型、非战斗转战斗、有敌与临时造敌、改型后耗时局终；
## 核事件标识、敌方条目、信号次序、挂战内容与再访读回；查询不写节点、不重造已有敌人。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _ct(type: StringName) -> ChangeNodeType:
	var o := ChangeNodeType.new()
	o.node_type = type
	return o


static func _def(id: StringName, outcomes: Array) -> EventDef:
	var def := EventDef.new()
	def.id = id
	def.title = String(id)
	var a := EventOption.new()
	a.label = "改"
	var arr: Array[EventOutcome] = []
	for o in outcomes:
		arr.append(o)
	a.outcomes = arr
	def.options = [a] as Array[EventOption]
	return def


static func _at(c: TestSupport.Content, def: EventDef, pause := true, seed_from: int = 1) -> Dictionary:
	var f := Pools._run_with(c, def, seed_from)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	s.events.pause_before_battle = pause
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"]))}


## 图上一个带敌人的点（拿它的敌人条目放到事件点上）
static func _enemy_node(s: RunState) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if EnemyKit.has_enemy(n.content) and n.state == MapNode.State.UNVISITED:
			return n
	return null


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-312 · 开关：缺省开，关 / 非布尔只停明细（直接原 choose / retype），存读")
	t.eq(Mod312Config.from({}).why(), "", "缺省开")
	t.eq(Mod312Config.from({"event.retype_detail": false}).why(), "off", "关")
	t.eq(Mod312Config.from({"event.retype_detail": 0}).why(), "invalid", "非布尔")
	t.eq(Mod312Run.restore(Mod312Run.save(Mod312Config.from({"event.retype_detail": false}))).why(), "off", "存读")
	var c := _content()
	var def := _def(&"t312_rest", [_ct(&"rest")])
	var a := _at(c, def)
	if a.is_empty():
		t.check(false, "开局")
		return
	var r := Mod312Retype.choose((a["run"] as RunState).events, 0, "", Mod312Config.from({"event.retype_detail": false}))
	t.eq([bool(r["ok"]), String(r["why"]), String((a["node"] as MapNode).content.get("resolved_type", ""))], [true, "off", "rest"], "关：原 choose 照改")


static func run_altar(t: TestCase) -> void:
	t.begin("MOD-312 · 真实祭坛「砸了它」：事件点改成战斗、写 resolved_type、type_changed 一次（option_chosen → type_changed → event_resolved → battle_pending）；旧事件标识留着；没敌人 → 现造一个按 battle 挂战、不写回节点")
	var c := _content()
	var altar: EventDef = c.events.get(&"event_altar", null)
	if altar == null:
		t.check(false, "装回祭坛")
		return
	var at := _at(c, altar)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var st0 := Mod312Retype.node_stamp(node)
	var lk := Mod312Retype.look(s.events, 2)
	t.eq(Mod312Retype.node_stamp(node), st0, "明细不写节点")
	t.eq([String(lk["old_type"]), String(lk["new_type"]), bool(lk["writes"]), String(lk["action"]), String(lk["fight"]), String(lk["source"])],
		["event", "battle", true, "battle", "battle", "temp_battle"], "改成战斗、开战、临时造敌")
	var r := Mod312Retype.choose(s.events, 2, String(lk["stamp"]))
	_ok(t, r, "砸")
	t.eq(String(node.content.get("resolved_type", "")), "battle", "resolved_type = battle")
	t.eq(String(node.content.get("event", "")), "event_altar", "旧事件标识留着（事件内改型不清）")
	t.check(not EnemyKit.has_enemy(node.content), "临时敌人没写回节点")
	t.check(EnemyKit.has_enemy(s.events.pending_battle.get("content", {})), "挂战里有敌人")
	t.eq(String(s.events.pending_battle.get("type", "")), "battle", "挂战类型 battle")
	var sig: Array = r["signals"]
	t.eq(sig.slice(0, 4), ["option_chosen", "type_changed", "event_resolved", "battle_pending"], "信号次序")
	# 读回：类型、挂战照存
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	var bn := back.map.get_node(node.id)
	t.eq([String(NodeEvents.effective_type(bn)), String(bn.content.get("event", ""))], ["battle", "event_altar"], "读回：类型与旧标识同")


static func run_invalid_same_repeat(t: TestCase) -> void:
	t.begin("MOD-312 · 无效类型 / 同型：不写、不发信号；重复改型：后面的覆盖前面的，只写一次、发一次；后续按最后的类型走")
	var c := _content()
	var cases := [
		["invalid", [_ct(&"nope"), Proceed.new()], false, "event"],
		["same", [_ct(&"event")], false, "event"],
		["repeat", [_ct(&"rest"), _ct(&"search"), Proceed.new()], true, "search"],
	]
	for cs in cases:
		var at := _at(c, _def(StringName("t312_" + String(cs[0])), cs[1]))
		if at.is_empty():
			continue
		var s: RunState = at["run"]
		var node: MapNode = at["node"]
		var lk := Mod312Retype.look(s.events, 0)
		t.eq([bool(lk["writes"]), String(lk["used"])], [bool(cs[2]), String(cs[3])], "%s：写不写、用哪种" % String(cs[0]))
		if String(cs[0]) == "invalid":
			t.eq(lk["asked"], [{"type": "nope", "valid": false}], "无效：记下、不认")
		var r := Mod312Retype.choose(s.events, 0, String(lk["stamp"]))
		_ok(t, r, String(cs[0]))
		var tc := (r["signals"] as Array).count("type_changed")
		t.eq(tc, 1 if bool(cs[2]) else 0, "%s：type_changed 次数" % String(cs[0]))
		if String(cs[0]) == "repeat":
			t.eq(String(node.content.get("resolved_type", "")), "search", "只留最后的 search")
			t.eq(String(lk["action"]), "search", "照常发生 = 开搜索")
			t.check((r["signals"] as Array).has("search_opened"), "真的开了搜索")


static func run_node_enemy(t: TestCase) -> void:
	t.begin("MOD-312 · 点上已有敌人：改成精英 + 开战 → 按 elite 打节点上的那个，不重造；改成战斗 + 照常（没敌人）→ 当走过，不挂战")
	var c := _content()
	var at := _at(c, _def(&"t312_elite", [_ct(&"elite"), StartBattle.new()]))
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var src := _enemy_node(s)
	t.check(src != null, "图上有带敌人的点")
	if src == null:
		return
	for k in ["enemy", "strength"]:
		if src.content.has(k):
			node.content[k] = (src.content[k] as Variant)
	var enemy0 := JSON.stringify(node.content.get("enemy", {}))
	var lk := Mod312Retype.look(s.events, 0)
	t.eq([String(lk["fight"]), String(lk["source"])], ["elite", "node"], "按 elite 打节点上的")
	var r := Mod312Retype.choose(s.events, 0, String(lk["stamp"]))
	_ok(t, r, "精英")
	t.eq(JSON.stringify(node.content.get("enemy", {})), enemy0, "节点上的敌人没被重造")
	t.eq(String(s.events.pending_battle.get("type", "")), "elite", "挂战 elite")
	var at2 := _at(c, _def(&"t312_pb", [_ct(&"battle"), Proceed.new()]))
	if not at2.is_empty():
		var s2: RunState = at2["run"]
		var lk2 := Mod312Retype.look(s2.events, 0)
		t.eq([String(lk2["action"]), String(lk2["source"])], ["battle", "none"], "照常 → 战斗，但点上没敌人")
		var r2 := Mod312Retype.choose(s2.events, 0, String(lk2["stamp"]))
		_ok(t, r2, "没敌人")
		t.check(s2.events.pending_battle.is_empty(), "没挂战（原 _battle_at 打不起来就当走过）")


static func run_defeat(t: TestCase) -> void:
	t.begin("MOD-312 · 改型后耗时局终：类型照写（在判战败之前），局终，不开战")
	var c := _content()
	var sp := SpendVitality.new()
	sp.amount = 999
	var at := _at(c, _def(&"t312_end", [_ct(&"battle"), sp, StartBattle.new()]))
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var node: MapNode = at["node"]
	var lk := Mod312Retype.look(s.events, 0)
	t.check(bool(lk["may_end"]), "明细：会耗完")
	var r := Mod312Retype.choose(s.events, 0, String(lk["stamp"]))
	t.check(bool(r["ok"]), "选上")
	t.check(s.events.over, "局终")
	t.eq(String(node.content.get("resolved_type", "")), "battle", "类型已写")
	t.check(s.events.pending_battle.is_empty() and not (r["signals"] as Array).has("battle_pending"), "没开战")
	t.check((r["signals"] as Array).has("defeated"), "发了 defeated")


static func run_direct(t: TestCase) -> void:
	t.begin("MOD-312 · 直接改造（原 retype）：预演 = 实改 —— 清旧内容、战斗 / 精英按新类型现造敌人（随机数 retype）、点重置、配事件、type_changed 一次；无效不动；再访读回同")
	var c := _content()
	var at := _at(c, _def(&"t312_x", [_ct(&"rest")]))
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var n := _enemy_node(s)
	if n == null:
		t.check(false, "带敌人的点")
		return
	var enemy0 := JSON.stringify(n.content.get("enemy", {}))
	var st0 := Mod312Retype.node_stamp(n)
	var pv := Mod312Retype.preview_retype(s.events, n, &"elite")
	t.eq(Mod312Retype.node_stamp(n), st0, "预演不写节点")
	t.check((pv["cleared"] as Array).has("enemy") and bool(pv["built"]), "预演：清掉旧敌人、现造新的")
	var r := Mod312Retype.retype(s.events, n, &"elite")
	_ok(t, r, "改精英")
	t.eq(JSON.stringify(n.content.get("enemy", {})), String(pv["enemy"]), "敌人 = 预演现造的那个（旧的%s）" % ("换了" if JSON.stringify(n.content.get("enemy", {})) != enemy0 else "恰好同"))
	t.eq(String(NodeEvents.effective_type(n)), "elite", "类型 elite")
	var bad := Mod312Retype.retype(s.events, n, &"nope")
	t.eq([String(bad["why"]), (bad["diff"] as Array)], ["invalid", []], "无效：不动、不发信号")
	var rr := Mod312Retype.retype(s.events, n, &"rest")
	_ok(t, rr, "改休息")
	t.check(not EnemyKit.has_enemy(n.content), "休息点：敌人清了、不造")
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	var bn := back.map.get_node(n.id)
	t.eq([String(NodeEvents.effective_type(bn)), int(bn.state), JSON.stringify(bn.content)], ["rest", int(MapNode.State.UNVISITED), JSON.stringify(n.content)], "再访读回：类型、没踩过、内容同")
	# 同型也照原走一遍（清了再造）：记 same
	var m := _enemy_node(s)
	if m != null:
		var ty := NodeEvents.effective_type(m)
		var p2 := Mod312Retype.preview_retype(s.events, m, ty)
		t.check(bool(p2["same"]), "同型：标 same")
		_ok(t, Mod312Retype.retype(s.events, m, ty), "同型照原清了再造")
