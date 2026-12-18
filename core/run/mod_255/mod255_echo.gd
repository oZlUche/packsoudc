## MOD-255 元素回响的触发窗口与实际补层：沿原 EchoStatus 规则（[method LevelModule.echo_def] 拼的那条：对手身上、本方施加的
## 「被施加」触发，CooldownCadence 冷却，EchoStatus 补 N 层）与原有施印事件，按施加方、目标、触发事件和冷却窗口查：
## 哪一下原印点着了回响、哪一下在冷却里被跳过、回响实际补了几层、补层又引起了什么反应。原印、回响、反应后的净变化分列。
## 只读旁听记录（[Mod255Tap] 的 heard，纯数据，可存下来回看）；回看不碰战斗、不加层。选印规则不重判（MOD-238）。
class_name Mod255Echo
extends RefCounted

const UNKNOWN := "unknown"


## 战斗里挂着的回响规则：[{key, side, order, seconds, stacks, haste}]（规则效果里有 [EchoStatus] 的那几条）
static func watch(ctx: BattleContext) -> Array:
	var out: Array = []
	if ctx == null:
		return out
	for side_rt in ctx.sides:
		for rt in (side_rt as CombatantRuntime).rules:
			var rule := (rt as RuleRuntime).rule
			if rule == null:
				continue
			for e in rule.effects:
				if e is EchoStatus:
					var cad := rule.cadence as CooldownCadence
					out.append({"key": "%d:%d" % [(rt as RuleRuntime).owner_side, (rt as RuleRuntime).order], "side": (rt as RuleRuntime).owner_side,
						"order": (rt as RuleRuntime).order, "seconds": cad.seconds if cad != null else -1.0,
						"haste": cad.use_haste if cad != null else false, "stacks": maxi(1, (e as EchoStatus).stacks)})
					break
	return out


## 打一场：开着且原 trace 为空时挂旁听（原 trace 在就套在它外面、照转）。返回 {result, tap（关 = null）, watch, rows}
static func fight(ctx: BattleContext, sec: float, cfg: Mod255Config = null) -> Dictionary:
	var tap: Mod255Tap = null
	var w := watch(ctx)
	if cfg == null or cfg.why() == "":
		tap = Mod255Tap.new()
		tap.ctx = ctx
		tap.prev = ctx.trace
		ctx.trace = tap
	var res := BattleSim.run_context(ctx, sec)
	if tap != null:
		ctx.trace = tap.prev
	return {"result": res, "tap": tap, "watch": w, "rows": read(tap.heard, w) if tap != null else []}


## 回看：按记录顺序把每一下「对手被本方施加」配上回响规则的那一次求值（出手带 parent = 触发事件序号；冷却跳过不带，
## 按派发先进先出配）。每行 = 一次触发机会：
## {key, seq, at, applier, target, buff, element, orig, after_orig, from_echo, outcome: fired / cooldown / unseen,
##  ready_at, wait, echo: {requested, before, lost_before, added, capped, reactions, consumed, after} | null, why, net}
## net = 回响结算完的层 − 原印之前的层（出手的行）；跳过的行 = 原印层数
## 出手了却没补上的 why：target_dead / not_element / mark_gone / reacted / capped / unknown_trigger。触发事件不在记录里 = applier / buff 记 unknown
static func read(entries: Array, w: Array, buffs: Dictionary = {}) -> Array:
	var lib := buffs if not buffs.is_empty() else ContentLibrary.buffs()
	var by_key := {}
	var queues := {}
	for x in w:
		by_key[String(x["key"])] = x
		queues[String(x["key"])] = []
	var stacks := {}     # "side:buff" → 层
	var dead := {}
	var rows: Array = []
	var span: Dictionary = {}     # 正在结算的那一下回响（出手记录 → 下一条规则记录或换时刻为止）
	for e in entries:
		var ed := e as Dictionary
		if not span.is_empty() and int(ed["at"]) != int(span["at"]):
			_close(span, stacks)
			span = {}
		var kind := String(ed["kind"])
		if kind == "event":
			var n := String(ed["name"])
			var p: Dictionary = ed["payload"]
			var side := int(ed["side"])
			match n:
				"died":
					dead[side] = true
				"reaction":
					if not span.is_empty() and side == int(span["target"]):
						(span["echo"]["reactions"] as Array).append({"reaction": String(p.get("reaction", "")), "present": String(p.get("present", "")),
							"incoming": String(p.get("incoming", "")), "stacks": int(p.get("stacks", 0))})
				"status_stacked", "status_unstacked":
					var b := String(p.get("buff", ""))
					if not span.is_empty() and side == int(span["target"]) and b == String(span["buff"]):
						if n == "status_stacked":
							span["echo"]["added"] = int(span["echo"]["added"]) + maxi(0, int(p.get("delta", 0)))
							if int(p.get("delta", 0)) == 0:
								span["echo"]["capped"] = true
						else:
							span["echo"]["consumed"] = int(span["echo"]["consumed"]) - int(p.get("delta", 0))
					stacks["%d:%s" % [side, b]] = int(p.get("stacks", 0))
				"status_applied":
					for key in queues:
						var x: Dictionary = by_key[key]
						var src := int(p.get("source_side", -1))
						if side == int(x["side"]) or src != int(x["side"]) or int(p.get("delta", 0)) <= 0:
							continue
						var b2 := String(p.get("buff", ""))
						var def: BuffDef = lib.get(StringName(b2), null)
						var row := {"key": key, "seq": int(ed["seq"]), "at": int(ed["at"]), "applier": src, "target": side, "buff": b2,
							"element": String(def.element) if def != null else UNKNOWN, "orig": int(p.get("delta", 0)), "after_orig": int(p.get("stacks", 0)),
							"from_echo": (not span.is_empty() and String(span["key"]) == key and side == int(span["target"])),
							"outcome": "unseen", "ready_at": -1, "wait": 0, "echo": null, "why": "", "net": int(p.get("delta", 0))}
						rows.append(row)
						(queues[key] as Array).append(row)
		elif kind == "fire" or kind == "skip":
			if not span.is_empty():
				_close(span, stacks)
				span = {}
			var d: Dictionary = ed["data"]
			var key2 := "%d:%d" % [int(ed["side"]), int(d.get("order", -1))]
			if not by_key.has(key2):
				continue
			var q: Array = queues[key2]
			var row2: Dictionary = {}
			if kind == "fire":
				var parent := int(d.get("parent", -1))
				for i in q.size():
					if int((q[i] as Dictionary)["seq"]) == parent:
						row2 = q[i]
						q.remove_at(i)
						break
				if row2.is_empty():
					row2 = _unknown(key2, parent, int(ed["at"]), 1 - int(ed["side"]))
					rows.append(row2)
			else:
				if q.is_empty():
					row2 = _unknown(key2, -1, int(ed["at"]), 1 - int(ed["side"]))
					rows.append(row2)
				else:
					row2 = q.pop_front()
			row2["ready_at"] = int(d.get("ready_at", -1))
			if kind == "skip":
				row2["outcome"] = "cooldown"
				row2["wait"] = int(row2["ready_at"]) - int(ed["at"])
				continue
			row2["outcome"] = "fired"
			var tgt := int(row2["target"])
			var bk := "%d:%s" % [tgt, String(row2["buff"])]
			row2["echo"] = {"requested": int(by_key[key2]["stacks"]), "added": 0, "capped": false, "reactions": [], "consumed": 0,
				"before": int(stacks.get(bk, 0)), "after": int(stacks.get(bk, 0)), "lost_before": 0}
			if String(row2["buff"]) == UNKNOWN:
				row2["why"] = "unknown_trigger"
			elif dead.has(tgt):
				row2["why"] = "target_dead"
			elif String(row2["element"]) == "":
				row2["why"] = "not_element"
			elif String(row2["buff"]) != UNKNOWN and int(stacks.get(bk, 0)) <= 0:
				row2["why"] = "mark_gone"
			span = row2
	if not span.is_empty():
		_close(span, stacks)
	return rows


static func _unknown(key: String, parent: int, at: int, target: int) -> Dictionary:
	return {"key": key, "seq": parent, "at": at, "applier": UNKNOWN, "target": target, "buff": UNKNOWN, "element": UNKNOWN,
		"orig": -1, "after_orig": -1, "from_echo": false, "outcome": "unseen", "ready_at": -1, "wait": 0, "echo": null, "why": "", "net": -1}


static func _close(row: Dictionary, stacks: Dictionary) -> void:
	var echo: Dictionary = row["echo"]
	echo["after"] = int(stacks.get("%d:%s" % [int(row["target"]), String(row["buff"])], 0))
	if String(row["why"]) == "" and int(echo["added"]) == 0:
		if not (echo["reactions"] as Array).is_empty():
			row["why"] = "reacted"
		elif bool(echo["capped"]):
			row["why"] = "capped"
	if int(row["orig"]) >= 0:
		# 原印之前的层 → 回响结算完的层：原印 + 回响 − 中间（同刻别的施加引起的反应）与回响自己引起的反应扣掉的
		row["net"] = int(echo["after"]) - (int(row["after_orig"]) - int(row["orig"]))
		echo["lost_before"] = int(row["after_orig"]) - int(echo["before"])


#region 查询
static func by_applier(rows: Array, side: Variant) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return str(r["applier"]) == str(side))


static func by_target(rows: Array, side: int) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return int(r["target"]) == side)


static func by_trigger(rows: Array, seq: int) -> Dictionary:
	for r in rows:
		if int(r["seq"]) == seq:
			return r
	return {}


static func fired(rows: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return String(r["outcome"]) == "fired")


## 第一下真的补上层的（{} = 一次都没补上）
static func first_effective(rows: Array) -> Dictionary:
	for r in rows:
		if String(r["outcome"]) == "fired" and int(r["echo"]["added"]) > 0:
			return r
	return {}


## 冷却窗口：按就绪时刻分段 [{ready_at, opened_at, opened_by: first_seen / fired, fired_seq, skipped}]；
## 第一段由这一场头一次触发机会起算（原 CooldownCadence 首次求值从那一刻起算一个整冷却，那一下本身被跳过）
static func windows(rows: Array, key: String) -> Array:
	var out: Array = []
	var cur: Dictionary = {}
	for r in rows:
		if String(r["key"]) != key or String(r["outcome"]) == "unseen":
			continue
		if String(r["outcome"]) == "fired":
			cur = {"ready_at": int(r["ready_at"]), "opened_at": int(r["at"]), "opened_by": "fired", "fired_seq": int(r["seq"]), "skipped": 0}
			out.append(cur)
		elif cur.is_empty() or int(r["ready_at"]) != int(cur["ready_at"]):
			cur = {"ready_at": int(r["ready_at"]), "opened_at": int(r["at"]), "opened_by": "first_seen", "fired_seq": -1, "skipped": 1}
			out.append(cur)
		else:
			cur["skipped"] = int(cur["skipped"]) + 1
	return out
#endregion


## 对账：回响不递归（回响自己补的那一下只会落在冷却里）；出手都在就绪之后、跳过都在就绪之前；补上的不超过请求；
## 每次出手的冷却 = 规则的整秒数（不吃急速时）；出手了没补上的都有原因
static func check(rows: Array, w: Array) -> Array:
	var bad: Array = []
	var by_key := {}
	for x in w:
		by_key[String(x["key"])] = x
	var last_ready := {}
	for r in rows:
		var key := String(r["key"])
		var tag := "#%d @%d %s" % [int(r["seq"]), int(r["at"]), String(r["outcome"])]
		match String(r["outcome"]):
			"fired":
				if bool(r["from_echo"]):
					bad.append(tag + "：回响补的那一下又点着了回响")
				if last_ready.has(key) and int(r["at"]) < int(last_ready[key]):
					bad.append(tag + "：没到就绪就出手")
				var x: Dictionary = by_key.get(key, {})
				if not x.is_empty() and not bool(x["haste"]) and int(r["ready_at"]) - int(r["at"]) != StatMath.from_float(float(x["seconds"])):
					bad.append(tag + "：冷却不是 %.1f 秒" % float(x["seconds"]))
				var echo: Dictionary = r["echo"]
				if int(echo["added"]) > int(echo["requested"]):
					bad.append(tag + "：补的比请求多")
				if int(echo["added"]) == 0 and String(r["why"]) == "":
					bad.append(tag + "：出手了没补上，也没原因")
				last_ready[key] = int(r["ready_at"])
			"cooldown":
				if int(r["at"]) >= int(r["ready_at"]):
					bad.append(tag + "：到点了还被跳过")
				last_ready[key] = int(r["ready_at"])
	return bad
