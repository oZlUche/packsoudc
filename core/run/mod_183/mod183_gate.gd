## MOD-183：节点界面收起与重新打开的资格核对（候选）。原版 GameFlow.hide_overlay / can_reopen / _reopen_entry / reopen_node 只读调用。
##
## - [method target]：只读查询「回到这个点」会开哪一屏，不清标志、不重进点、不抽货、不发奖。
## - [method hide_plan]：只读判断按「收起」会走哪条路：refused（必须先处理 / 不是叠层…）、forced（原版强制后续）或 minimize（可选收起）。
## - [method hide]：只有 minimize 受开关管；关着就不收、什么都不动；强制后续照原版走。收起成功给一张凭据（局、节点、会话）。
## - [method reopen_why] / [method reopen]：凭据对不上当前局、节点、会话（读档、换点、会话换了）就说 stale 并给新目标，不拿旧凭据开；
##   不在地图上（已经开着）不重复开。开关不影响重新打开，已收起的会话总有路回来。
class_name Mod183Gate
extends RefCounted


static func _kind(entry: Dictionary) -> String:
	if entry.is_empty():
		return ""
	if bool(entry.get("rest", false)):
		return "rest"
	match int(entry["screen"]):
		GameFlow.Screen.EVENT:
			return "event"
		GameFlow.Screen.PREBATTLE:
			return "prebattle"
		GameFlow.Screen.SEARCH:
			return "search"
		GameFlow.Screen.SHOP:
			return "shop"
		GameFlow.Screen.LOOT:
			return "loot"
		GameFlow.Screen.CHEST:
			return "chest"
		GameFlow.Screen.ALTAR:
			return "altar"
		GameFlow.Screen.FORGE:
			return "forge"
	return "other"


static func _session(entry: Dictionary) -> int:
	for k in ["session", "container"]:
		var o: Variant = entry.get(k, null)
		if o is Object and is_instance_valid(o):
			return (o as Object).get_instance_id()
	var d: Variant = entry.get("def", null)
	if d is Object and is_instance_valid(d):
		return (d as Object).get_instance_id()
	return 0


static func _node(flow: GameFlow, entry: Dictionary) -> int:
	var n: Variant = entry.get("node", null)
	if n is MapNode:
		return (n as MapNode).id
	var here := flow.run.current_node()
	return here.id if here != null else -1


## 只读：「回到这个点」会开的那一屏。{kind, screen, ticket}；没有可开的 kind 为空
static func target(flow: GameFlow) -> Dictionary:
	if flow == null or flow.run == null or flow.run.is_over():
		return {"kind": "", "screen": -1, "ticket": {}}
	var entry: Dictionary = flow._reopen_entry()
	if entry.is_empty():
		return {"kind": "", "screen": -1, "ticket": {}}
	return {"kind": _kind(entry), "screen": int(entry["screen"]), "ticket": ticket(flow, entry)}


## 凭据：这一局（存档 id + 这一份局状态）、这个点、这一会话
static func ticket(flow: GameFlow, entry: Dictionary = {}) -> Dictionary:
	if flow == null or flow.run == null:
		return {}
	var e := entry if not entry.is_empty() else flow._reopen_entry()
	if e.is_empty():
		return {}
	return {"run": flow.run.run_id, "state": flow.run.get_instance_id(), "node": _node(flow, e), "kind": _kind(e), "session": _session(e)}


## 只读：按「收起」会走哪条路。{act: refused / forced / minimize, why}
static func hide_plan(flow: GameFlow) -> Dictionary:
	if flow == null or flow.run == null:
		return {"act": "refused", "why": "no_run"}
	var run := flow.run
	if run.is_over():
		return {"act": "refused", "why": "over"}
	if not GameFlow.is_overlay(flow.screen):
		return {"act": "refused", "why": "not_overlay"}
	var loot := flow.screen == GameFlow.Screen.LOOT
	if loot and run.events.pending_event() != null and bool(run.events.pending.get("search_stage", false)):
		return {"act": "forced", "why": "search_loot"}
	if run.events.pending_event() != null:
		return {"act": "refused", "why": "must_choose"}
	if not run.events.pending_battle.is_empty():
		return {"act": "refused", "why": "must_fight"}
	if not run.events.pending_ransom.is_empty():
		return {"act": "refused", "why": "ransom"}
	if loot and run.has_held_after_hunter():
		return {"act": "forced", "why": "hunter"}     # 原版先接着进点，没事再落到下面几条
	if loot and flow._queue.any(func(e: Dictionary) -> bool: return int(e["screen"]) == GameFlow.Screen.CHEST and not flow._skippable(e)):
		return {"act": "forced", "why": "elite_chest"}
	if loot and flow._boss_extracts():
		return {"act": "forced", "why": "boss_extract"}
	return {"act": "minimize", "why": ""}


## 按「收起」。{ok, act, why, switch, ticket}
static func hide(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var sw := Mod183Keys.resolve(cfg)
	var plan := hide_plan(flow)
	var act := String(plan["act"])
	if act == "refused":
		return {"ok": false, "act": act, "why": plan["why"], "switch": sw, "ticket": {}}
	if act == "minimize" and not bool(sw["on"]):
		return {"ok": false, "act": act, "why": "off" if String(sw["why"]) == "set" else "bad_value", "switch": sw, "ticket": {}}
	var ok := flow.hide_overlay()
	var tk := ticket(flow) if ok and flow.screen == GameFlow.Screen.MAP else {}
	return {"ok": ok, "act": act, "why": plan["why"], "switch": sw, "ticket": tk}


## 只读：拿这张凭据能不能回到这个点。空串 = 能；否则原因。{why, target}
static func reopen_why(flow: GameFlow, tk: Dictionary) -> Dictionary:
	if flow == null or flow.run == null:
		return {"why": "no_run", "target": {}}
	if flow.run.is_over():
		return {"why": "over", "target": {}}
	var now := target(flow)
	if String(now["kind"]) == "":
		return {"why": "none", "target": now}
	if flow.screen != GameFlow.Screen.MAP:
		return {"why": "not_map", "target": now}     # 已经开着：不重复开
	var cur: Dictionary = now["ticket"]
	for k in ["run", "state", "node", "kind", "session"]:
		if str(tk.get(k, null)) != str(cur.get(k, null)):
			return {"why": "stale", "target": now}
	return {"why": "", "target": now}


## 回到这个点（凭据对得上才开）。{ok, why, target}
static func reopen(flow: GameFlow, tk: Dictionary) -> Dictionary:
	var r := reopen_why(flow, tk)
	if String(r["why"]) != "":
		return {"ok": false, "why": r["why"], "target": r["target"]}
	return {"ok": flow.reopen_node(), "why": "", "target": r["target"]}
