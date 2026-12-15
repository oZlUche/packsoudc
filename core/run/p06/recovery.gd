class_name P06Recovery
extends RefCounted
## P06-4 同章追索（docs/collaboration/推进/发布/P06-4.md，C6、C7、C9～C11）：
## 一份遗失行囊（[member MetaState.lost_pack]）在同一章的下一趟正式出发时放到地图上一个可达的点（二线 4A 选点），
## 走到那个点，原件落到这个点的地上（弹窗写明「还没带出」）；拿进背包算取回。
## 次数与到期按二线 4B 的 `advance(state, event)`（模块没到时用本文件的 [method _fallback]，同一张表）。
## 放置和扣次在出发存档点里一起提交（失败整笔回滚，[method GameFlow.begin]）；读档不重放、不重扣。
## 结算时先判这一趟：取回 → recovered（记录终止，原件是局内普通物品，照常带出 / 托付 / 损失）；没取回 → left（有余次回 waiting，没有才 expired）。

## 节点 content 与实例 state 上的标记键（值 = 行囊的 key）
const TAG := "p06_pack"
## 节点 content：这一趟已经落到地上了（读档不再落一次）
const OUT := "p06_pack_out"
## 能放行囊的点（不放在出生点、撤离点、商店、核心与首领上）
const PLACE_TYPES: Array[StringName] = [&"search", &"event", &"random", &"rest", &"junction", &"battle"]
## 初试：危险度最多差 1
const MAX_DELTA := 1

const WAITING := "waiting"
const ACTIVE := "active"
const RECOVERED := "recovered"
const EXPIRED := "expired"

const WINDOW_PATH := "res://core/run/p06_recovery_window.gd"
## 结算去向：这一趟没取回、还躺在地上的原件副本（不是玩家的，不算损失）
const LEFT := "pack_left"


## 记录还在等追索（waiting / active）
static func is_open(record: Dictionary) -> bool:
	return String(record.get("status", "")) in [WAITING, ACTIVE]


## 投影成 4B 的单份状态
static func window_state(record: Dictionary) -> Dictionary:
	return {
		"loss_key": String(record.get("key", "")),
		"chapter_id": String(record.get("chapter", "")),
		"origin_run": String(record.get("run_id", "")),
		"remaining": int(record.get("remaining", 0)),
		"status": String(record.get("status", "")),
		"active_run": String(record.get("active_run", "")),
		"charged_runs": (record.get("charged_runs", []) as Array).duplicate() if record.get("charged_runs", []) is Array else [],
	}


## 4B 的结果写回记录（只写这几个键；返回新记录，不改入参）
static func apply_window(record: Dictionary, next: Dictionary) -> Dictionary:
	var out := record.duplicate(true)
	out["remaining"] = int(next.get("remaining", 0))
	out["status"] = String(next.get("status", ""))
	out["active_run"] = String(next.get("active_run", ""))
	out["charged_runs"] = (next.get("charged_runs", []) as Array).duplicate()
	return out


## 调 4B（有就用）或同表的本地版本。返回 {reason, next, charged}
static func advance(state: Dictionary, event: Dictionary) -> Dictionary:
	if ResourceLoader.exists(WINDOW_PATH):
		var mod: Script = load(WINDOW_PATH)
		if mod != null:
			return mod.call(&"advance", state, event)
	return _fallback(state, event)


## 4B 未交出前的固定结果：只走卡上的四种生效变化，别的一律不改
static func _fallback(state: Dictionary, event: Dictionary) -> Dictionary:
	var next := state.duplicate(true)
	var kind := String(event.get("kind", ""))
	var run_key := String(event.get("run_key", ""))
	if String(event.get("loss_key", "")) != String(state["loss_key"]) or String(event.get("chapter_id", "")) != String(state["chapter_id"]) or run_key == "":
		return {"reason": "noop", "next": next, "charged": false}
	var status := String(state["status"])
	match kind:
		"placed":
			if status == WAITING and int(state["remaining"]) > 0 and run_key != String(state["origin_run"]) and not (state["charged_runs"] as Array).has(run_key):
				next["status"] = ACTIVE
				next["active_run"] = run_key
				next["remaining"] = int(state["remaining"]) - 1
				(next["charged_runs"] as Array).append(run_key)
				return {"reason": "placed", "next": next, "charged": true}
		"picked":
			if status == ACTIVE and run_key == String(state["active_run"]):
				next["status"] = RECOVERED
				next["active_run"] = ""
				return {"reason": "picked", "next": next, "charged": false}
		"left":
			if status == ACTIVE and run_key == String(state["active_run"]):
				next["active_run"] = ""
				next["status"] = WAITING if int(state["remaining"]) > 0 else EXPIRED
				return {"reason": "left", "next": next, "charged": false}
	return {"reason": "noop", "next": next, "charged": false}


static func _event(record: Dictionary, run_key: String, kind: String) -> Dictionary:
	return {"loss_key": String(record.get("key", "")), "chapter_id": String(record.get("chapter", "")), "run_key": run_key, "kind": kind}


## 地图快照：每个点一行（4A 的输入）。可达 = 从出生点沿路走得到；能放 = 类型在 [constant PLACE_TYPES]、不是出生点、还没走过
static func rows_for(map: MapGraph) -> Array:
	var dist := {}
	var queue: Array[int] = []
	for e in map.entry_ids:
		dist[e] = 0
		queue.append(e)
	map.spread(dist, queue)
	var rows: Array = []
	for id in map.node_ids():
		var n := map.get_node(id)
		rows.append({"node_id": id, "danger": maxi(0, n.danger), "reachable": dist.has(id),
			"placeable": PLACE_TYPES.has(NodeEvents.effective_type(n)) and not map.entry_ids.has(id) and not n.is_visited()})
	return rows


## 出发时放行囊（在出发存档点之前调；存档失败由调用方整笔回滚）。返回原因：
## placed / no_record / closed / other_chapter / no_location / invalid / noop（4B 不扣）
static func place(meta: MetaState, run: RunState, items: ItemDatabase) -> String:
	if meta == null or run == null or run.map == null or meta.lost_pack.is_empty():
		return "no_record"
	var record := meta.lost_pack
	if P06LostPack.why_bad(record, items) != "" or String(record.get("status", "")) != WAITING:
		return "closed"
	var chapter := String(run.chapter.id) if run.chapter != null else ""
	var at := P06RecoveryLocation.select_location(String(record["chapter"]), chapter, int(record["danger"]), rows_for(run.map), MAX_DELTA)
	if String(at["reason"]) != P06RecoveryLocation.REASON_SELECTED:
		return String(at["reason"])
	var out := advance(window_state(record), _event(record, run.run_id, "placed"))
	if not bool(out.get("charged", false)):
		return "noop"
	meta.lost_pack = apply_window(record, out["next"])
	var node := run.map.get_node(int(at["node_id"]))
	node.content[TAG] = String(record["key"])
	return "placed"


## 这一趟放了行囊的点（没有 -1）
static func placed_node(run: RunState) -> int:
	if run == null or run.map == null:
		return -1
	for id in run.map.node_ids():
		if run.map.get_node(id).content.has(TAG):
			return id
	return -1


## 走到放了行囊的点：原件落到这个点的地上（新的局内编号，标上 [constant TAG]）。返回那一件；不是这个点 / 已经落过 / 记录不对返回 null
static func on_arrive(meta: MetaState, run: RunState, node: MapNode) -> ItemInstance:
	if meta == null or run == null or node == null or not node.content.has(TAG) or node.content.has(OUT):
		return null
	var record := meta.lost_pack
	if String(record.get("key", "")) != String(node.content[TAG]) or String(record.get("status", "")) != ACTIVE or String(record.get("active_run", "")) != run.run_id:
		return null     # 旧索引：记录已终止或换了一份，不再给
	if P06LostPack.why_bad(record, run.items) != "":
		return null     # QA-Recovery-Legacy：原件读不出 / 身份不符，不给、不碰记录
	var inst := ItemInstance.from_dict(record["item"] as Dictionary, run.items)
	if inst == null:
		return null
	inst.uid = ItemInstance.create(inst.def).uid     # 局内编号重新取，不撞这一局的
	inst.state[TAG] = String(record["key"])
	if not run.storage.admit(inst):
		return null
	node.content[OUT] = true
	return inst


## 这一趟里带标记的那一件（没有 null）
static func tagged(run: RunState) -> ItemInstance:
	if run == null:
		return null
	for raw in run._owned_now():
		var inst := raw as ItemInstance
		if inst != null and inst.state.has(TAG):
			return inst
	var stored := NodeStorageModule.of(run)
	if stored != null:
		for k in stored.nodes:
			for raw in stored.nodes[k]:
				if (raw as ItemInstance).state.has(TAG):
					return raw
	return null


## 那一件还在地上（这个点的地上，或走开后留在点上）
static func on_ground(run: RunState, inst: ItemInstance) -> bool:
	if inst == null:
		return false
	if run.storage != null and run.storage.has_item(inst.uid):
		return true
	var stored := NodeStorageModule.of(run)
	if stored != null:
		for k in stored.nodes:
			if (stored.nodes[k] as Array).has(inst):
				return true
	return false


## 一趟结束（在 [P06LostPack] 选新行囊之前调）：这一趟放了行囊的才算。
## 取回（那件不在地上）→ picked，记录 recovered，标记摘掉，那件按普通物品结算；
## 没取回 → left，那件（还在地上的原件副本）从这一局的损失里拿掉、去向记 [constant LEFT]，不当新的损失。返回原因（没放过 = ""）
static func settle(meta: MetaState, run: RunState, result: RunResult) -> String:
	if meta == null or run == null or result == null:
		return ""
	var record := meta.lost_pack
	if String(record.get("status", "")) != ACTIVE or String(record.get("active_run", "")) != run.run_id:
		return ""
	var inst := tagged(run)
	# QA-Recovery-Identity：进过背包就是取回（局内存档记着），卖掉 / 放回地上 / 托付后也不再算「没取回」；
	# 这一趟已经落了地、结算时哪都找不到（地上直接合成 / 熔铸 / 损毁 / 卖掉）也是取回 —— 只有还躺在地上才算没取
	var at := placed_node(run)
	var dropped := at >= 0 and run.map.get_node(at).content.has(OUT)
	var picked := run.p06_picked.has(String(record.get("key", ""))) or (inst != null and not on_ground(run, inst)) \
			or (inst == null and dropped)
	var kind := "picked" if picked else "left"
	var out := advance(window_state(record), _event(record, run.run_id, kind))
	if String(out.get("reason", "")) == "invalid":
		return "invalid"
	meta.lost_pack = apply_window(record, out["next"])
	if inst != null:
		inst.state.erase(TAG)
		if kind == "left" and result.destinations.has(inst.uid) and on_ground(run, inst):
			result.destinations[inst.uid]["target"] = LEFT
			result.lost_items.erase(inst)
	result.recovery = kind
	return kind
