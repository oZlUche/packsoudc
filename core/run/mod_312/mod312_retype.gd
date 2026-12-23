## MOD-312 事件改点与直接改造：后续行动与原节点内容。只读原 ChangeNodeType.apply、NodeEvents.choose / _after_option / _proceed / _battle_at
## 与 NodeEvents.retype / _enemy_for / _event_for；不接管随机点首次揭晓，不改宿主。
##
## 两条路不一样（照原样分开记）：
## - 事件内改型（choose）：后果写 ctx.new_type；和挂起类型不同才写 content.resolved_type、发 type_changed，旧内容（event / enemy …）一概不动、不重造敌人；
##   同一选项后面的「开战」用新类型（不是战斗类就按 battle 打），点上有敌人打它，没有就现造一个（按 battle、随机数 "event_enemy"，不写回节点）；
##   「照常发生」按新类型走 _proceed（战斗类直接打节点内容 —— 没敌人就当走过）。
## - 直接改造（retype，神坛）：写 resolved_type，清 event / outcome / enemy / items / strength / bags / bag / board，
##   战斗 / 精英按新类型现造敌人（随机数 "retype"）写进节点，点重置为没踩过，按新类型配事件，发 type_changed。
class_name Mod312Retype
extends RefCounted

## retype 清掉的键（照原）
const CLEARED := ["event", "outcome", "enemy", "items", "strength", "bags", "bag", "board"]
## _after_option 里排在开战 / 照常前面、会提前 return 或改道的
const EARLY := {"FleeEncounter": "flee", "JimieAscend": "jimie_ascend", "ExtractOutcome": "extract", "OpenSafe": "open_safe",
	"RevisitLater": "revisit", "NextEvent": "next_event", "NextEventRandom": "next_event", "OpenSearch": "open_search", "OpenShop": "open_shop"}
const SIGNALS := ["option_chosen", "type_changed", "event_resolved", "waited", "defeated", "battle_pending", "battle_finished",
	"search_opened", "shop_opened", "rested", "event_pending", "extract_reached", "chest_shown"]


static func _kind(o: Object) -> String:
	var sc: Script = o.get_script() if o != null else null
	return String(sc.get_global_name()) if sc != null else ""


static func _keys(content: Dictionary) -> Dictionary:
	var out := {}
	for k in CLEARED:
		if content.has(k):
			out[k] = content[k]
	return out


## 节点指纹：类型、状态与内容
static func node_stamp(node: MapNode) -> String:
	return str(hash("%d|%s|%d|%s" % [node.id, String(node.type), int(node.state), JSON.stringify(node.content)]))


## 挂起事件第 [param i] 个选项：新类型、旧内容去留、同一选项后续真正采用的类型。只读：不写节点、不造敌人
static func look(events: NodeEvents, i: int) -> Dictionary:
	var def := events.pending_event() if events != null else null
	var node := events.pending_node() if events != null else null
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": "no_pending"}
	var opt := def.options[i] as EventOption
	var old_type := StringName(String(events.pending.get("type", String(node.type))))
	var asked: Array = []
	var new_type := &""
	var follow := ""
	var early: Array = []
	var wait := 0
	var drain := 0
	for o in opt.outcomes:
		var k := _kind(o)
		if o is ChangeNodeType:
			var want := (o as ChangeNodeType).node_type
			var valid := want != &"" and MapNodeTypes.has(want)
			asked.append({"type": String(want), "valid": valid})
			if valid:
				new_type = want     # 原 apply：后面的覆盖前面的
		elif o is StartBattle:
			follow = "start_battle" if follow == "" or follow == "proceed" else follow
		elif o is Proceed:
			follow = "proceed" if follow == "" else follow
		elif o is PassTime:
			wait += maxi(0, (o as PassTime).actions)
		elif o is SpendVitality:
			drain += maxi(0, (o as SpendVitality).amount)
		if EARLY.has(k):
			early.append(EARLY[k])
	var writes := new_type != &"" and new_type != old_type
	var used := new_type if writes else old_type
	var out := {"ok": true, "why": "" if not asked.is_empty() else "no_retype", "event": String(def.id), "option": i, "node": node.id,
		"old_type": String(old_type), "asked": asked, "new_type": String(new_type), "writes": writes, "used": String(used),
		"keeps": _keys(node.content), "follow": follow, "early": early, "wait": wait, "stamp": node_stamp(node) + "|" + JSON.stringify(events.pending) + "|%d" % i}
	var ctx := events._event_ctx(node)
	out["locked"] = opt.locked_reason(ctx)
	var has_enemy := EnemyKit.has_enemy(node.content)
	# 耗时 / 扣体力可能把这一局耗完：耗时在判战败之前、改型之后
	var vit := events.vitality
	out["may_end"] = vit != null and drain > 0 and drain >= vit.current
	var action := "visited"
	var fight := ""
	var source := ""
	if not early.is_empty():
		action = String(early[0])
	elif follow == "start_battle":
		fight = String(used) if used in [&"battle", &"elite", &"core"] else "battle"
		source = "node" if has_enemy else "temp_battle"
		action = "battle"
	elif follow == "proceed":
		match used:
			&"battle", &"elite", &"core":
				action = "battle"
				fight = String(used)
				source = "node" if has_enemy else "none"
			&"search":
				action = "search"
			&"rest":
				action = "rest"
			&"shop":
				action = "shop"
			&"event":
				action = "event"
			&"extract":
				action = "extract"
			&"chest":
				action = "chest"
	elif used == &"rest":
		action = "settle_rest"
	out["action"] = action
	out["fight"] = fight
	out["source"] = source
	if source == "node":
		out["enemy"] = JSON.stringify(node.content.get("enemy", {}))
	return out


static func _tap(events: NodeEvents, trail: Array) -> Array:
	var conns: Array = []
	for s in SIGNALS:
		if not events.has_signal(s):
			continue
		var name: String = s
		var cb := func(_a: Variant = null, b: Variant = null, c: Variant = null) -> void:
			var row := {"sig": name}
			if name == "type_changed":
				row["type"] = String(b)
			elif name == "battle_pending":
				row["type"] = String(b)
				row["enemy"] = JSON.stringify((c as Dictionary).get("enemy", {})) if c is Dictionary else ""
			trail.append(row)
		events.connect(s, cb)
		conns.append([s, cb])
	return conns


static func _untap(events: NodeEvents, conns: Array) -> void:
	for c in conns:
		events.disconnect(c[0], c[1])


## 原 choose 走一次，前后量：resolved_type、旧内容、信号次序、挂战内容。[param cfg] 关 / 非布尔：直接原 choose
static func choose(events: NodeEvents, i: int, ticket: String = "", cfg: Mod312Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		return {"ok": events.choose(i), "why": cw, "detail": false}
	var lk := look(events, i)
	if not bool(lk["ok"]):
		return {"ok": false, "why": String(lk["why"]), "look": lk, "diff": []}
	if ticket != "" and String(lk["stamp"]) != ticket:
		return {"ok": false, "why": "stale", "look": lk, "diff": []}
	var node := events.pending_node()
	var before := node.content.duplicate(true)
	var trail: Array = []
	var conns := _tap(events, trail)
	var ok := events.choose(i)
	_untap(events, conns)
	var r := {"ok": ok, "why": "", "look": lk, "signals": trail.map(func(x: Dictionary) -> String: return String(x["sig"])), "trail": trail,
		"resolved": String(node.content.get("resolved_type", "")), "diff": []}
	var diff: Array = r["diff"]
	if String(lk["locked"]) != "":
		if ok:
			diff.append("禁选却选上了")
		if JSON.stringify(node.content) != JSON.stringify(before):
			diff.append("禁选却改了节点")
		r["why"] = "locked"
		return r
	var tc: Array = trail.filter(func(x: Dictionary) -> bool: return String(x["sig"]) == "type_changed")
	if bool(lk["writes"]):
		if String(r["resolved"]) != String(lk["new_type"]):
			diff.append("resolved_type %s != 明细 %s" % [String(r["resolved"]), String(lk["new_type"])])
		if tc.size() != 1 or String(tc[0]["type"]) != String(lk["new_type"]):
			diff.append("type_changed %s" % str(tc))
		var sigs: Array = r["signals"]
		if sigs.find("option_chosen") > sigs.find("type_changed") or sigs.find("type_changed") > sigs.find("event_resolved"):
			diff.append("信号次序 %s" % str(sigs))
	else:
		if not tc.is_empty():
			diff.append("明细说不改，却发了 type_changed")
		if String(node.content.get("resolved_type", "")) != String(before.get("resolved_type", "")):
			diff.append("明细说不改，却写了 resolved_type")
	# 旧内容：事件内改型一概不动（敌人不重造）。后续行动新添的键（照常发生的事件点会记 outcome）不算
	for k in CLEARED:
		if before.has(k) and JSON.stringify(before[k]) != JSON.stringify(node.content.get(k, null)):
			diff.append("旧内容 %s 变了" % k)
	var bp: Array = trail.filter(func(x: Dictionary) -> bool: return String(x["sig"]) == "battle_pending")
	r["pending_battle"] = events.pending_battle.duplicate(true)
	if String(lk["action"]) == "battle" and String(lk["source"]) != "none" and events.pause_before_battle:
		if bp.size() != 1:
			diff.append("挂战 %d 次" % bp.size())
		elif String(bp[0]["type"]) != String(lk["fight"]):
			diff.append("挂战类型 %s != 明细 %s" % [String(bp[0]["type"]), String(lk["fight"])])
		elif String(lk["source"]) == "node" and String(bp[0]["enemy"]) != String(lk["enemy"]):
			diff.append("挂战敌人不是节点上的那个")
		if String(lk["source"]) == "temp_battle" and EnemyKit.has_enemy(node.content) and not EnemyKit.has_enemy(before):
			diff.append("临时造的敌人写回了节点")
	elif String(lk["action"]) == "battle" and String(lk["source"]) == "none" and not bp.is_empty():
		diff.append("明细说没敌人，却挂了战")
	return r


## 直接改造（原 retype）会做什么：在节点副本上照算 —— 清哪些键、现造的敌人（同随机数 "retype"）、配的事件；不写节点、不发信号
static func preview_retype(events: NodeEvents, node: MapNode, type: StringName) -> Dictionary:
	if node == null or not MapNodeTypes.has(type):
		return {"ok": false, "why": "invalid", "type": String(type)}
	var copy := MapNode.from_dict(node.to_dict())
	copy.content["resolved_type"] = String(type)
	var cleared: Array = []
	for k in ["event", "outcome"] + CLEARED.slice(2):
		if copy.content.has(k):
			cleared.append(k)
			copy.content.erase(k)
	var built := {}
	if type in [&"battle", &"elite"]:
		built = events._enemy_for(copy, type, events._rng_for(node, "retype"))
		for k in built:
			copy.content[k] = built[k]
	var ev := ""
	if events.rules != null:
		var d := events._event_for(copy, type)
		if d != null:
			ev = String(d.id)
	return {"ok": true, "why": "", "type": String(type), "same": NodeEvents.effective_type(node) == type, "cleared": cleared,
		"enemy": JSON.stringify(built.get("enemy", {})), "built": not built.is_empty(), "event": ev, "content": copy.content}


## 原 retype 一次后核：内容 = 预演、点没踩过、type_changed 一次
static func retype(events: NodeEvents, node: MapNode, type: StringName, cfg: Mod312Config = null) -> Dictionary:
	var cw := cfg.why() if cfg != null else ""
	if cw != "":
		events.retype(node, type)
		return {"ok": true, "why": cw, "detail": false}
	var pv := preview_retype(events, node, type)
	var before := node.content.duplicate(true)
	var trail: Array = []
	var conns := _tap(events, trail)
	events.retype(node, type)
	_untap(events, conns)
	var r := {"ok": bool(pv["ok"]), "why": String(pv["why"]), "preview": pv, "signals": trail.map(func(x: Dictionary) -> String: return String(x["sig"])), "diff": []}
	var diff: Array = r["diff"]
	if not bool(pv["ok"]):
		if JSON.stringify(node.content) != JSON.stringify(before):
			diff.append("无效类型却改了节点")
		if not trail.is_empty():
			diff.append("无效类型却发了信号")
		return r
	if JSON.stringify(node.content) != JSON.stringify(pv["content"]):
		diff.append("内容 != 预演")
	if node.state != MapNode.State.UNVISITED:
		diff.append("点没重置为没踩过")
	if r["signals"] != ["type_changed"]:
		diff.append("信号 %s" % str(r["signals"]))
	return r
