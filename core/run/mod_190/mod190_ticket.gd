## MOD-190：首领制式券与实物战利品分账（候选层）。原入口 = NodeEvents._settle_won（boss_ticket → counted("ticket:id") / ticket_won）
## → RunState.tally → RunResult.tickets → MetaState.absorb（add_ticket；带出的实物券 pocket 进券夹，不占仓库格）。
##
## 两笔账分开：
## - 授券（局内）：按来源一次 —— 来源 = 这一局这个核心点；[method look] 只读给资格（核心、本章配了券、券有定义、开关开），
##   [method settle] 复核凭据后调原 _settle_won 一次；开关关 = 这一场借空 boss_ticket 打（普通掉落、金币、首领倒下照常），打完还原。
##   ticket_won 只是通知，重复通知不记数；只认 counted 进的局内计数。
## - 入券夹（局外）：[method preview] 只读分列「局内授的券」（tally，不论胜负）与「带出的实物券」（撤离才有，按 UID 与摞数）、
##   托付进保险箱的实物券，给出每种券的预期增量；[method check] 在原 absorb 之后核券夹增量、仓库与带回棋盘里没有券、重复结算不再加。
## 关项只停之后的授券：已进局内计数的券、已有券夹、券价、出发扣券一概不动。
class_name Mod190Ticket
extends RefCounted

const PREFIX := "mod190:"
const WHY_NOT_CORE := "not_core"
const WHY_UNSET := "unset"            # 本章没配券
const WHY_MISSING := "missing_def"    # 配了但道具库里没有（原入口也不发）
const WHY_OFF := "off"
const WHY_INVALID := "invalid"

const X_STALE := "stale"
const X_CHECK := "check"
const X_BAD := "bad_request"


static func source_of(node: MapNode) -> String:
	return "boss@%d" % (node.id if node != null else -1)


static func tally_key(id: String) -> String:
	return NodeEvents.TICKET_TALLY + id


## 只读：这一场授不授券
static func look(ev: NodeEvents, node: MapNode, type: StringName, cfg: Mod190Config) -> Dictionary:
	if ev == null or node == null:
		return {"why": PREFIX + X_BAD}
	var id := String(ev.boss_ticket)
	var skip := ""
	if type != &"core":
		skip = WHY_NOT_CORE
	elif id == "":
		skip = WHY_UNSET
	elif ev.items == null or ev.items.get_def(StringName(id)) == null:
		skip = WHY_MISSING
	elif cfg != null and not cfg.on(Mod190Config.BOSS_TICKET):
		skip = WHY_INVALID if cfg.invalid.has(Mod190Config.BOSS_TICKET) else WHY_OFF
	return {"why": "", "source": source_of(node), "id": id, "skip": skip, "grant": skip == "",
		"ticket": {"stamp": str(hash(JSON.stringify([node.id, node.content_seed, String(type), id, skip])))}}


## 凭据复核 → 原 _settle_won 一次 → 核局内计数与通知
static func settle(run: RunState, node: MapNode, type: StringName, content: Dictionary, ctx: LootContext, cfg: Mod190Config, ticket: Dictionary) -> Dictionary:
	if run == null or run.events == null or node == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": PREFIX + X_BAD}
	var ev := run.events
	var p := look(ev, node, type, cfg)
	if String((p["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": PREFIX + X_STALE, "look": p}
	var id := String(p["id"])
	var before := int(run.tally.get(tally_key(id), 0)) if id != "" else 0
	var held := ev.boss_ticket
	var blanked := String(p["skip"]) in [WHY_OFF, WHY_INVALID]
	if blanked:
		ev.boss_ticket = &""
	var box := {"won": 0, "loot": 0, "corpse_tickets": 0}
	var on_won := func(_n: MapNode, _id: StringName) -> void:
		box["won"] = int(box["won"]) + 1
	var on_loot := func(_n: MapNode, corpse: GridInventory) -> void:
		box["loot"] = int(box["loot"]) + 1
		if corpse != null:
			for raw in corpse.items():
				if (raw as ItemInstance).def.is_ticket():
					box["corpse_tickets"] = int(box["corpse_tickets"]) + 1
	ev.ticket_won.connect(on_won)
	ev.loot_ready.connect(on_loot)
	ev._settle_won(node, type, content, ctx)
	ev.loot_ready.disconnect(on_loot)
	ev.ticket_won.disconnect(on_won)
	if blanked:
		ev.boss_ticket = held
	var want := 1 if bool(p["grant"]) else 0
	var got := (int(run.tally.get(tally_key(id), 0)) if id != "" else 0) - before
	var bad: Array = []
	if got != want:
		bad.append({"field": "tally", "want": want, "got": got})
	if int(box["won"]) != want:
		bad.append({"field": "notice", "want": want, "got": box["won"]})
	if int(box["corpse_tickets"]) != 0:
		bad.append({"field": "corpse_ticket", "got": box["corpse_tickets"]})
	if ev.boss_ticket != held:
		bad.append({"field": "boss_ticket"})
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else PREFIX + X_CHECK, "source": p["source"], "id": id,
		"skip": p["skip"], "granted": got, "notice": box["won"], "loot_events": box["loot"]}
	if not bad.is_empty():
		res["check"] = bad
	return res


## 只读：这一局结算时券夹每种券该加几张，分列来源
static func preview(result: RunResult, meta: MetaState) -> Dictionary:
	var rows: Array = []
	var want := {}
	if result == null:
		return {"rows": rows, "want": want, "dup": false}
	var dup := meta != null and result.run_id != "" and meta.settled_runs.has(result.run_id)
	var ids: Array = result.tickets.keys()
	ids.sort()
	for k in ids:
		var n := int(result.tickets[k])
		rows.append({"from": "credit", "id": String(k), "n": n})
		want[String(k)] = int(want.get(String(k), 0)) + n
	if result.is_extracted():
		for inst in result.carried:
			if inst.def.is_ticket():
				rows.append({"from": "carried", "id": String(inst.def.id), "uid": inst.uid, "n": inst.stack_count()})
				want[String(inst.def.id)] = int(want.get(String(inst.def.id), 0)) + inst.stack_count()
	for inst in result.safe_items:
		if inst.def.is_ticket():
			rows.append({"from": "safe", "id": String(inst.def.id), "uid": inst.uid, "n": inst.stack_count()})
			want[String(inst.def.id)] = int(want.get(String(inst.def.id), 0)) + inst.stack_count()
	if dup:
		want = {}
	var before := {}
	if meta != null:
		for k in meta.tickets:
			before[String(k)] = int(meta.tickets[k])
	return {"rows": rows, "want": want, "dup": dup, "before": before}


## 原 absorb 之后：券夹增量 = 预演；仓库与带回棋盘里没有券
static func check(meta: MetaState, p: Dictionary) -> Dictionary:
	var bad: Array = []
	var ids := {}
	for k in (p["want"] as Dictionary):
		ids[k] = true
	for k in meta.tickets:
		ids[String(k)] = true
	for k in (p["before"] as Dictionary):
		ids[k] = true
	for k in ids:
		var d := meta.ticket_count(StringName(String(k))) - int((p["before"] as Dictionary).get(k, 0))
		if d != int((p["want"] as Dictionary).get(k, 0)):
			bad.append({"field": "wallet", "id": k, "want": int((p["want"] as Dictionary).get(k, 0)), "got": d})
	for g in [meta.warehouse, meta.board]:
		if g != null:
			for raw in (g as ItemContainer).items():
				if (raw as ItemInstance).def.is_ticket():
					bad.append({"field": "cell", "uid": (raw as ItemInstance).uid})
	return {"ok": bad.is_empty(), "why": "" if bad.is_empty() else PREFIX + X_CHECK, "check": bad}
