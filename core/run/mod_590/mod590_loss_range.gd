## MOD-590：侵蚀预告里「会不会侵蚀一件道具」「会不会毁掉一件」的独立推导。
##
## 只用已知条件：随身合格道具（[method ItemErosion.eligible]）各自的层数和上限、一串路上每个点过不过得了门（开关 / 起始层 / 仅终局）、
## 概率是不是 1。不提前抽目标，不碰随机流，不改任何状态。和 [ActionPreview] 的 ITEM_LAYER、ITEM_LOSS 逐项对照。
##
## 推导（每一击从剩下的合格道具里等权挑一件，所以任何命中次序都有正的概率）：
## - 第 i 件还差 left_i 击损毁（left = 上限 − 层数，至少 1）。合格池打空要正好 Σleft 击，所以「落下的层数」= min(击数, Σleft)，与次序无关。
## - 最多毁几件：先打差得最少的，前 k 小的 left 加起来不超过击数的最大 k。
## - 最少毁几件：先把每件都打到只差 1（共 Σ(left−1) 击），多出来的每一击必毁一件，封顶件数。
## - 击数 ∈ [必中击数, 必中 + 可能击数]，上面两个量都随击数单调，所以范围两端各取一头。
## 直接损毁（旧的 [ErodeDamageItem]）另算；两种同一路上都可能出手时互相改候选，记成信息不足。
class_name Mod590LossRange
extends RefCounted

const NONE := &"none"     # 不可能
const MAYBE := &"maybe"     # 可能
const SURE := &"sure"     # 必然
const UNKNOWN := &"unknown"     # 信息不足

const LABEL := {NONE: "不可能", MAYBE: "可能", SURE: "必然", UNKNOWN: "信息不足"}
## 和 ActionPreview 的 0 / 1 / 2 对应
const LEVEL := {NONE: 0, MAYBE: 1, SURE: 2}


#region 合格池
## 随身合格道具：{uid, id, count, limit, left}。没记过上限的按效果的上限（[method ItemErosion.add] 第一次侵蚀才写上）
static func slots(run: RunState, effect_limit: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.board == null:
		return out
	for inst in run.board.items():
		var it := inst as ItemInstance
		if not ItemErosion.eligible(it):
			continue
		var lim := int(it.state[ItemErosion.LIMIT_KEY]) if it.state.has(ItemErosion.LIMIT_KEY) else maxi(1, effect_limit)
		var n := ItemErosion.count(it)
		out.append({"uid": it.uid, "id": String(it.def.id), "count": n, "limit": lim, "left": maxi(1, lim - n)})
	return out


static func lefts_of(pool: Array[Dictionary]) -> Array[int]:
	var out: Array[int] = []
	for s in pool:
		out.append(int(s["left"]))
	return out


## 落下几层（与次序无关）
static func landed(lefts: Array[int], hits: int) -> int:
	var sum := 0
	for l in lefts:
		sum += l
	return mini(maxi(0, hits), sum)


static func max_lost(lefts: Array[int], hits: int) -> int:
	var sorted := lefts.duplicate()
	sorted.sort()
	var used := 0
	var k := 0
	for l in sorted:
		if used + l > hits:
			break
		used += l
		k += 1
	return k


static func min_lost(lefts: Array[int], hits: int) -> int:
	var spare := 0
	for l in lefts:
		spare += l - 1
	return clampi(hits - spare, 0, lefts.size())


## 小集合枚举：所有合法命中次序（每一击挑剩下的任意一件），返回 {lost: 出现过的损毁件数（升序）, landed: 出现过的落层数, orders: 次序条数}
static func enumerate(lefts: Array[int], hits: int) -> Dictionary:
	var lost := {}
	var land := {}
	var orders := [0]
	_walk(lefts.duplicate(), hits, 0, 0, lost, land, orders)
	var a := lost.keys()
	a.sort()
	var b := land.keys()
	b.sort()
	return {"lost": a, "landed": b, "orders": orders[0]}


static func _walk(left: Array[int], hits: int, dead: int, layers: int, lost: Dictionary, land: Dictionary, orders: Array) -> void:
	var alive: Array[int] = []
	for i in left.size():
		if left[i] > 0:
			alive.append(i)
	if hits <= 0 or alive.is_empty():
		lost[dead] = true
		land[layers] = true
		orders[0] = int(orders[0]) + 1
		return
	for i in alive:
		left[i] -= 1
		_walk(left, hits - 1, dead + (1 if left[i] == 0 else 0), layers + 1, lost, land, orders)
		left[i] += 1
#endregion


#region 一串路上的击数
## [param path] 同 [method ActionPreview.of]（不含脚下）；[param wait_cost] > 0 = 原地耗时（待着不算走进）。
## 返回 {ok, why, paused, limit, stops:[{id, depth, layer: "sure"/"maybe"/"", direct: 同}], layer_sure, layer_maybe, direct_sure, direct_maybe, direct_target}
static func plan(run: RunState, path: Array[int], wait_cost: int = 0) -> Dictionary:
	var out := {"ok": false, "why": "", "paused": false, "limit": ItemErosion.DEFAULT_LIMIT, "stops": [],
		"layer_sure": 0, "layer_maybe": 0, "direct_sure": 0, "direct_maybe": 0, "direct_target": -1}
	if run == null or run.travel == null or run.map == null or run.board == null:
		out["why"] = "没有对局、地图或背包"
		return out
	var travel := run.travel
	var field: ErosionField = travel.erosion
	out["ok"] = true
	if field == null or field.mechanic == null:
		out["why"] = "这一局没有侵蚀"
		return out
	for e in field.mechanic.effects:
		if e is ErodeItemLayer and (e as ErodeItemLayer).enabled:
			out["limit"] = (e as ErodeItemLayer).limit
			break
	if field.paused():
		out["paused"] = true
		out["why"] = "侵蚀暂停：一个点都不结算"
		return out
	var bands := field.eroded_bands
	var next_at := field.next_at_action
	var total := travel.clock.total if travel.clock != null else 0
	var paid := travel.paid_steps
	var at := travel.current_id
	var legs: Array = []     # [[停的点...], 走进?]
	if wait_cost > 0:
		total += wait_cost
		legs.append([[at], false])
	else:
		for to in path:
			var step := MapNavigator.resolve_step(run.map, at, to)
			if step == null or step.action_cost < 0:
				out["ok"] = false
				out["why"] = "走不通：%d 到 %d" % [at, to]
				return out
			var bill := travel.quote(step, paid)
			paid = bill.paid
			var stops: Array[int] = []
			stops.append_array(step.passes_through)
			stops.append(to)
			legs.append([stops, true, int(bill.actions)])
			at = to
	for leg in legs:
		if leg.size() > 2:
			total += int(leg[2])
		while bands < field.max_band and run.module_actions(&"erosion", total) >= next_at:
			bands += 1
			next_at += maxi(1, field.mechanic.interval_actions)
		for id in leg[0]:
			var node := run.map.get_node(id)
			if node == null or bands < 0 or node.erosion_band > bands:
				continue
			var row := {"id": id, "depth": bands - node.erosion_band, "layer": "", "direct": ""}
			for e in field.mechanic.effects:
				var eff := e as ErosionEffect
				if eff == null or not eff.enabled or int(row["depth"]) < eff.from_depth or (eff.only_total and bands < field.max_band) or eff.chance <= 0.0:
					continue
				var kind := "sure" if eff.chance >= 1.0 else "maybe"
				if eff is ErodeItemLayer:
					if not bool(leg[1]):
						continue     # 待着不算走进
					row["layer"] = _stronger(String(row["layer"]), kind)
					out["layer_" + kind] = int(out["layer_" + kind]) + 1
				elif eff is ErodeDamageItem:
					row["direct"] = _stronger(String(row["direct"]), kind)
					out["direct_" + kind] = int(out["direct_" + kind]) + 1
					out["direct_target"] = int((eff as ErodeDamageItem).target)
			(out["stops"] as Array).append(row)
	return out


static func _stronger(a: String, b: String) -> String:
	return "sure" if a == "sure" or b == "sure" else b
#endregion


#region 判断
## {pool, layer: [lo, hi], layer_class, cumulative: [lo, hi], cumulative_class, direct: [lo, hi], direct_class, loss_class, why}
static func judge(run: RunState, p: Dictionary) -> Dictionary:
	var out := {"pool": [], "layer": [0, 0], "layer_class": NONE, "cumulative": [0, 0], "cumulative_class": NONE,
		"direct": [0, 0], "direct_class": NONE, "loss_class": NONE, "why": String(p.get("why", ""))}
	if not bool(p.get("ok", false)):
		for k in ["layer_class", "cumulative_class", "direct_class", "loss_class"]:
			out[k] = UNKNOWN
		return out
	var pool := slots(run, int(p["limit"]))
	out["pool"] = pool
	var lefts := lefts_of(pool)
	var s := int(p["layer_sure"])
	var m := int(p["layer_maybe"])
	out["layer"] = [landed(lefts, s), landed(lefts, s + m)]
	out["cumulative"] = [min_lost(lefts, s), max_lost(lefts, s + m)]
	out["layer_class"] = _class_of(out["layer"])
	out["cumulative_class"] = _class_of(out["cumulative"])
	var ds := int(p["direct_sure"])
	var dm := int(p["direct_maybe"])
	if ds + dm > 0:
		var cands := _direct_pool(run, int(p["direct_target"]))
		out["direct"] = [mini(ds, cands), mini(ds + dm, cands)]
		out["direct_class"] = _class_of(out["direct"])
		if s + m > 0:     # 两种都可能出手：直接损毁先后会改累层的候选，反过来也一样
			out["layer_class"] = UNKNOWN
			out["cumulative_class"] = UNKNOWN
			out["why"] = "直接损毁与累层同路，互改候选"
	out["loss_class"] = _either(out["cumulative_class"], out["direct_class"])
	return out


static func _direct_pool(run: RunState, target: int) -> int:
	var n := 0
	if target != ErodeDamageItem.Target.STORAGE and run.board != null:
		n += ItemPick.candidates([run.board], false).size()
	if target != ErodeDamageItem.Target.BOARD and run.storage != null:
		n += ItemPick.candidates([run.storage], true).size()
	return n


static func _class_of(r: Array) -> StringName:
	if int(r[0]) >= 1:
		return SURE
	return MAYBE if int(r[1]) >= 1 else NONE


## 毁不毁：任一种必然 = 必然；两种都不可能 = 不可能；有信息不足且没有必然 = 信息不足
static func _either(a: StringName, b: StringName) -> StringName:
	if a == SURE or b == SURE:
		return SURE
	if a == UNKNOWN or b == UNKNOWN:
		return UNKNOWN
	return MAYBE if a == MAYBE or b == MAYBE else NONE


static func of(run: RunState, path: Array[int], wait_cost: int = 0) -> Dictionary:
	var p := plan(run, path, wait_cost)
	var j := judge(run, p)
	j["plan"] = p
	return j
#endregion


#region 对照
## 和 ActionPreview 的结果逐项比：[{key, preview, mine, kind}]。信息不足的不算差异，单列 kind = "信息不足"
static func compare(mine: Dictionary, preview: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if preview.is_empty():
		if bool((mine.get("plan", {}) as Dictionary).get("ok", false)):
			out.append({"key": "all", "preview": "空", "mine": "可算", "kind": "预告没给"})
		return out
	for pair in [[ActionPreview.ITEM_LAYER, "layer_class"], [ActionPreview.ITEM_LOSS, "loss_class"]]:
		var pv := int(preview.get(pair[0], 0))
		var cls: StringName = mine[pair[1]]
		if cls == UNKNOWN:
			out.append({"key": pair[0], "preview": pv, "mine": LABEL[cls], "kind": "信息不足"})
		elif int(LEVEL[cls]) != pv:
			out.append({"key": pair[0], "preview": pv, "mine": LABEL[cls], "kind": _why(pair[0], pv, cls, mine)})
	return out


static func _why(key: String, pv: int, cls: StringName, mine: Dictionary) -> String:
	var pool_empty := (mine["pool"] as Array).is_empty()
	if key == ActionPreview.ITEM_LAYER:
		if pool_empty and pv > 0:
			return "合格池空，预告仍说侵蚀"
		if bool((mine.get("plan", {}) as Dictionary).get("paused", false)) and pv > 0:
			return "侵蚀暂停，预告仍说侵蚀"
		return "层：预告 %d，推导 %s" % [pv, LABEL[cls]]
	if pv == 0 and cls != NONE:
		return "累层到限，预告不提损毁"
	return "毁：预告 %d，推导 %s" % [pv, LABEL[cls]]
#endregion


#region 不变
## 背包（uid、定义、状态）、地上、随机流计数、所在点、行动点合计
static func snap(run: RunState) -> Dictionary:
	var items: Array = []
	if run != null and run.board != null:
		for inst in run.board.items():
			var it := inst as ItemInstance
			items.append([it.uid, String(it.def.id), it.state.duplicate(true)])
	var ground: Array = []
	if run != null and run.storage != null:
		for inst in run.storage.items():
			ground.append((inst as ItemInstance).uid)
	return {"items": items, "ground": ground, "rng": run.rng.to_dict() if run != null and run.rng != null else {},
		"at": run.travel.current_id if run != null and run.travel != null else -1,
		"total": run.travel.clock.total if run != null and run.travel != null and run.travel.clock != null else -1}
#endregion
