## MOD-235 调用型道具的目标和实际出手链：只读。
## - [method plan]：从已编译结果（原 BattleCompiler.resolve_calls 写的 [member CompiledItem.calls] / stopped）列每个带调用效果的件
##   配到谁、左邻是空格 / 不参战 / 有目标，被调的那件停没停自主。沿用原版「左边紧挨着、原点左一格」。
## - [method ledger]：从一场战斗的原调用记录（[member BattleContext.calls]，原 RuleEngine.call_linked 写）与出手事件分出
##   主动发动（驱动的自主出手）、被调（调用类出手）、无目标（no_callee）、拒绝（already_called / not_auto / dead / no_rule / cost），
##   每条带双方 UID、父事件、根事件、实际扣费与机会。
## - [method summary]：按件合计次数与资源差。
## 不重触发规则、不改编译与战斗；关来源查询（call.source）时只不记账，战斗照原样。
class_name Mod235Chain
extends RefCounted

const C_DRIVE := "drive"        # 驱动的自主出手（调用成功的那一下）
const C_CALLED := "called"      # 被调出手
const C_NO_TARGET := "no_target"
const C_REFUSED := "refused"

const T_TARGET := "target"
const T_LEFT_EMPTY := "left_empty"
const T_LEFT_OUT := "left_out"      # 左边有东西，但不参战（标了不参战 / 整件休眠 / 不进编译）
const T_NO_BOARD := "no_board"


static func _has_call(item: CompiledItem) -> bool:
	for r in item.rules:
		if r == null:
			continue
		for e in (r as AbilityRule).effects:
			if e is CallItem:
				return true
	return false


## 编译后的调用配对。每个带调用效果的件一行：{driver, callee, target, left, stopped}
static func plan(board: GridInventory, spec: CombatantSpec) -> Array:
	var rows: Array = []
	for raw in spec.items:
		var item := raw as CompiledItem
		if not _has_call(item):
			continue
		var row := {"driver": item.source_uid, "callee": item.calls, "left": 0, "target": T_TARGET, "stopped": false}
		var inst := board.get_item(item.source_uid) if board != null else null
		if inst == null:
			row["target"] = T_NO_BOARD
		else:
			var left := board.cell_uid(inst.origin + Vector2i(-1, 0))
			row["left"] = left if left != GridInventory.EMPTY_UID and left != item.source_uid else 0
			if int(row["left"]) == 0:
				row["target"] = T_LEFT_EMPTY
			elif item.calls == 0:
				row["target"] = T_LEFT_OUT
		if item.calls != 0:
			var callee := spec.item_of(item.calls)
			row["stopped"] = callee != null and callee.stopped
		rows.append(row)
	return rows


## 一场战斗里我方（side）的调用账：rows 每条一次调用尝试；fires 每条一次出手（带父链首两层）
static func ledger(ctx: BattleContext, side: int = 0) -> Dictionary:
	var rows: Array = []
	for raw in ctx.calls:
		var c := raw as Dictionary
		if int(c.get("side", -1)) != side:
			continue
		var cls := C_CALLED if bool(c.get("ok", false)) else (C_NO_TARGET if String(c.get("reason", "")) == "no_callee" else C_REFUSED)
		rows.append({"at": int(c.get("at", 0)), "driver": int(c.get("driver", 0)), "callee": int(c.get("callee", 0)),
			"kind": String(c.get("kind", "")), "class": cls, "reason": String(c.get("reason", "")),
			"parent": int(c.get("parent", -1)), "root": int(c.get("root", -1)), "fire": int(c.get("fire", -1)),
			"spent": (c.get("spent", {}) as Dictionary).duplicate(), "opportunity": (c.get("opportunity", {}) as Dictionary).duplicate(),
			"paid_state": (c.get("paid_state", {}) as Dictionary).duplicate()})
	var drove := {}     # 驱动那一下的出手 seq（调用成功的 parent）
	for r in rows:
		if String(r["class"]) == C_CALLED:
			drove[int(r["parent"])] = true
	var fires: Array = []
	for e in ctx.log:
		var ev := e as BattleEvent
		if ev.name != BattleEvent.ITEM_FIRED or ev.side != side:
			continue
		var kind := String(ev.payload.get("kind", ""))
		var chain := ctx.parent_chain(ev.seq)
		fires.append({"seq": ev.seq, "uid": ev.get_int(&"uid"), "kind": kind, "root": int(ev.payload.get("root", -1)),
			"parent": int(chain[1]["seq"]) if chain.size() > 1 else -1,
			"parent_uid": int(chain[1].get("uid", 0)) if chain.size() > 1 else 0,
			"drive": drove.has(ev.seq)})
	return {"rows": rows, "fires": fires, "seed": ctx.seed_value()}


## 按件合计：{uid: {auto, called, chain, enchant, extra, drive, refused: {reason: n}, no_target, spent: {res: n}}}
static func summary(led: Dictionary) -> Dictionary:
	var out := {}
	for f in led["fires"]:
		var s := _slot(out, int(f["uid"]))
		var k := String(f["kind"])
		s[k] = int(s.get(k, 0)) + 1
		if bool(f["drive"]):
			s["drive"] = int(s["drive"]) + 1
	for r in led["rows"]:
		var d := _slot(out, int(r["driver"]))
		match String(r["class"]):
			C_NO_TARGET:
				d["no_target"] = int(d["no_target"]) + 1
			C_REFUSED:
				(d["refused"] as Dictionary)[String(r["reason"])] = int((d["refused"] as Dictionary).get(String(r["reason"]), 0)) + 1
			C_CALLED:
				var c := _slot(out, int(r["callee"]))
				for res in r["spent"]:
					(c["spent"] as Dictionary)[String(res)] = int((c["spent"] as Dictionary).get(String(res), 0)) + int(r["spent"][res])
	return out


static func _slot(out: Dictionary, uid: int) -> Dictionary:
	if not out.has(uid):
		out[uid] = {"drive": 0, "no_target": 0, "refused": {}, "spent": {}}
	return out[uid]
