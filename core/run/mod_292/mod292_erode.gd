## MOD-292：深层侵蚀命中实物与到限损毁，只读 + 临时局副本试走。
##
## [method candidates] 按原 ErodeItemLayer.apply 的次序（棋盘 items() 顺序、ItemErosion.eligible）列候选与不收的原因。
## [method trial] 把这一局存一份、读回成副本，在副本上走原 ErosionField.settle（同一套效果、同一条 erosion 流），
## 记抽中的 UID、首次写下的上限、加完的层数、是否损毁、损毁通知、日志与随机流序号；真局一个字节不动。
## [method predict] 只在道具侵蚀是这一档唯一取随机数的效果时，按原派生 hash("局种:erosion:序号") 预言抽中哪件，供对照。
## [method finish] 在副本上按撤离 / 战败收尾，列剩余实例的层数（撤离清零、战败保留）。与 MOD-128 的时间推进、MOD-213 的通用销毁分开。
class_name Mod292Erode
extends RefCounted

const K := preload("res://core/run/mod_292/mod292_keys.gd")


static func _limit_of(run: RunState) -> Dictionary:
	var field: ErosionField = run.travel.erosion if run != null and run.travel != null else null
	if field == null or field.mechanic == null:
		return {}
	for e in field.mechanic.effects:
		if e is ErodeItemLayer:
			return {"effect": e, "limit": (e as ErodeItemLayer).limit, "from_depth": (e as ErodeItemLayer).from_depth, "enabled": (e as ErodeItemLayer).enabled}
	return {}


## 候选：{rows: [{uid, id, count, limit, has_limit, locked}], skipped: [{uid, id, why}]}
static func candidates(run: RunState) -> Dictionary:
	var rows: Array = []
	var skipped: Array = []
	if run == null or run.board == null:
		return {"rows": rows, "skipped": skipped}
	for inst in run.board.items():
		var row := {"uid": inst.uid, "id": String(inst.def.id) if inst.def != null else "", "count": ItemErosion.count(inst),
			"limit": ItemErosion.limit(inst), "has_limit": inst.state.has(ItemErosion.LIMIT_KEY), "locked": inst.is_locked_by_player()}
		if ItemErosion.eligible(inst):
			rows.append(row)
		else:
			var why := "bag" if inst.def != null and inst.def.is_bag else ("pinned" if inst.is_pinned() else "tag")
			skipped.append({"uid": inst.uid, "id": row["id"], "why": why})
	return {"rows": rows, "skipped": skipped}


## 预言（只当这一档效果里只有道具侵蚀会取随机数）：{uid, index, seed, count_after, limit, destroyed} 或 {why}
static func predict(run: RunState, node_id: int, entered: bool = true) -> Dictionary:
	var lim := _limit_of(run)
	if lim.is_empty():
		return {"why": "no_effect"}
	var field: ErosionField = run.travel.erosion
	var node := run.map.get_node(node_id) if run.map.has_node(node_id) else null
	if node == null or not field.is_eroded(node):
		return {"why": "not_eroded"}
	if not entered:
		return {"why": "stayed"}
	if not bool(lim["enabled"]) or field.depth_of(node) < int(lim["from_depth"]):
		return {"why": "gated"}
	for e in field.mechanic.effects:
		var ef := e as ErosionEffect
		if ef != lim["effect"] and ef.enabled and ef.chance > 0.0 and ef.chance < 1.0:
			return {"why": "shared_rng"}
		if ef == lim["effect"] and ef.chance < 1.0:
			return {"why": "shared_rng"}
	var c := candidates(run)
	var rows: Array = c["rows"]
	if rows.is_empty():
		return {"why": "none"}
	var idx := run.rng.index_of(ErosionField.STREAM)
	var g := RandomNumberGenerator.new()
	g.seed = hash("%d:%s:%d" % [run.run_seed, ErosionField.STREAM, idx])
	var pick: Dictionary = rows[g.randi_range(0, rows.size() - 1)]
	var limit := int(pick["limit"]) if bool(pick["has_limit"]) else maxi(1, int(lim["limit"]))
	var after := int(pick["count"]) + 1
	return {"why": "ok", "uid": pick["uid"], "index": idx, "seed": int(g.seed), "count_after": after, "limit": limit, "destroyed": after >= limit}


## 副本：存一份读回（难度对象由调用方给，装回侵蚀场）
static func copy_of(run: RunState, difficulty: DifficultyDef) -> RunState:
	var c := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	c.difficulty = difficulty
	c.install_modules()
	return c


## 在副本上走一次原结算：{on, why, uid, count_before, count_after, limit, first_limit, destroyed, notices, log, rng_before, rng_after, left}
static func trial(run: RunState, difficulty: DifficultyDef, node_id: int, entered: bool = true, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var c := copy_of(run, difficulty)
	var field: ErosionField = c.travel.erosion
	if field == null or not c.map.has_node(node_id):
		return {"on": true, "why": "no_field"}
	var before := {}
	for inst in c.board.items():
		before[inst.uid] = [ItemErosion.count(inst), inst.state.has(ItemErosion.LIMIT_KEY)]
	var notices: Array = []
	c.item_destroyed.connect(func(inst: ItemInstance, reason: StringName) -> void: notices.append([inst.uid, String(reason)]))
	var applied: Array = []
	field.applied.connect(func(_n: MapNode, d: Dictionary) -> void: applied.append(d))
	var r0 := c.rng.index_of(ErosionField.STREAM)
	field.settle(c.map.get_node(node_id), entered)
	var out := {"on": true, "why": "ok", "uid": -1, "destroyed": false, "notices": notices, "rng_before": r0, "rng_after": c.rng.index_of(ErosionField.STREAM), "copy": c,
		"detail": applied[0] if not applied.is_empty() else {}}
	var now := {}
	for inst in c.board.items():
		now[inst.uid] = inst
	for uid in before:
		var was: Array = before[uid]
		if not now.has(uid):
			out.merge({"uid": uid, "count_before": was[0], "destroyed": true}, true)
		elif ItemErosion.count(now[uid]) != int(was[0]):
			var inst: ItemInstance = now[uid]
			out.merge({"uid": uid, "count_before": was[0], "count_after": ItemErosion.count(inst), "limit": ItemErosion.limit(inst), "first_limit": not bool(was[1])}, true)
	out["left"] = now.keys()
	return out


## 副本收尾：extracted 真 = 撤离（幸存道具侵蚀清零），假 = 战败（不清）。返回 {outcome, cleared, counts: {uid: 层数}}
static func finish(c: RunState, extracted: bool) -> Dictionary:
	var carried := c.board.items()
	c.phase = RunState.Phase.EXTRACTED if extracted else RunState.Phase.DEFEATED
	var r := RunResult.settle(c)
	var counts := {}
	for inst in carried:
		counts[inst.uid] = ItemErosion.count(inst)
	return {"outcome": String(r.outcome) if r != null else "", "cleared": r.erosion_cleared if r != null else -1, "counts": counts}
