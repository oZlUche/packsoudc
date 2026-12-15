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


## 调二线 4B（[P06RecoveryWindow]，按复测版 `716557d78` 引入）。返回 {reason, next, charged}；次数和到期只由它判
static func advance(state: Dictionary, event: Dictionary) -> Dictionary:
	return P06RecoveryWindow.advance(state, event)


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
	if kind == "left":
		note_left(meta.lost_pack, run.run_id)
	if inst != null:
		inst.state.erase(TAG)
		if kind == "left" and result.destinations.has(inst.uid) and on_ground(run, inst):
			result.destinations[inst.uid]["target"] = LEFT
			result.lost_items.erase(inst)
	result.recovery = kind
	return kind


## QA-Recovery-Identity（Codex 2026-12-15 裁定）：完整扣次不足以证明从未拾回。结算时确实没取回的那一趟（上面的判定：
## 没进过背包、还躺在地上或根本没落地）记一条凭据 [constant LEFT_RUNS]；到期要每一趟扣过的远征都有凭据（[method P06Rebuild.loss_state]）。
## 旧记录没有凭据，按未确认 —— 原终态与已结收益不动，不恢复、不补发、不追回
const LEFT_RUNS := "left_runs"


static func note_left(record: Dictionary, run_key: String) -> void:
	var charged: Variant = record.get("charged_runs", [])
	if run_key == "" or not (charged is Array) or not (charged as Array).has(run_key):
		return
	var proof: Variant = record.get(LEFT_RUNS, [])
	var list: Array = (proof as Array).duplicate() if proof is Array else []
	if not list.has(run_key):
		list.append(run_key)
	record[LEFT_RUNS] = list


#region P06-4 出发和地图提示（发布卡「出发和地图提示」1～3）
## 地图协会线索档：基础（大致区域）/ 调查（加从当前位置看的方向）/ 结案（加精确标记和附近危险）
const HINT_BASE := 0
const HINT_INQUIRY := 1
const HINT_FINALE := 2
const SOCIETY := &"cartographers"
## 「中部」：离图中心不到这么多（半宽 / 半高的比例）
const CENTER_SHARE := 0.34
## 方向：离当前点不到这么远（归一化距离）就说「就在附近」
const HERE_DIST := 0.6
const DIRS := ["e", "se", "s", "sw", "w", "nw", "n", "ne"]


## 地图协会到了哪一档（[method Commissions.has_effect]）：结案 > 调查 > 基础。没有协会、没来过都是基础
static func hint_level(meta: MetaState) -> int:
	var f := Commissions.faction(SOCIETY)
	if meta == null or f == null:
		return HINT_BASE
	if Commissions.has_effect(meta.commissions, f, Commissions.EFFECT_FINALE):
		return HINT_FINALE
	if Commissions.has_effect(meta.commissions, f, Commissions.EFFECT_INQUIRY):
		return HINT_INQUIRY
	return HINT_BASE


## 结案时多给的初始机会（配置 `finale_bonus`，默认 0）：只在新记录生成时算一次
static func finale_bonus(meta: MetaState, rules: Dictionary) -> int:
	return maxi(0, int(rules.get("finale_bonus", 0))) if hint_level(meta) == HINT_FINALE else 0


## 出发前那一句（免费、只读）：等追索的一份在不在这一章、还有几次；最后一次写明本趟仍可取、离章到期；异章说不扣。
## [param chapters] 用来写那一章的名字。没有等追索的一份返回空串
static func departure_note(meta: MetaState, chapter: ChapterDef, items: ItemDatabase, chapters: Array = []) -> String:
	if meta == null or chapter == null or meta.lost_pack.is_empty():
		return ""
	var record := meta.lost_pack
	if P06LostPack.why_bad(record, items) != "" or String(record.get("status", "")) != WAITING:
		return ""
	var def := items.get_def(StringName(String(record["def"]))) if items != null else null
	var name_ := Names.of(def) if def != null else String(record["def"])
	if String(record["chapter"]) != String(chapter.id):
		var where := String(record["chapter"])
		for c in chapters:
			if c is ChapterDef and String((c as ChapterDef).id) == where:
				where = Names.of(c)
		return UiText.t("lost_pack.depart_other") % [name_, where]
	var left := int(record.get("remaining", 0))
	if left <= 1:
		return UiText.t("lost_pack.depart_last") % name_
	return UiText.t("lost_pack.depart") % [name_, left]


## 这一趟落了行囊、还没取走时那个点（结案的精确标记用；取走了、没放、旧索引返回 -1）
static func open_node(meta: MetaState, run: RunState) -> int:
	var at := placed_node(run)
	if at < 0 or meta == null:
		return -1
	var record := meta.lost_pack
	if String(record.get("status", "")) != ACTIVE or String(record.get("active_run", "")) != run.run_id \
			or String(record.get("key", "")) != String(run.map.get_node(at).content.get(TAG, "")):
		return -1
	if run.map.get_node(at).content.has(OUT):
		var inst := tagged(run)
		if inst == null or not on_ground(run, inst):
			return -1     # 已经拿走：消标
	return at


## 地图上的提示（只读、不耗随机数）：按 [param level] 逐档加信息；[param pos] 是节点 → 归一化坐标（[method MapView.unit_positions]）。
## 一句一行；没有可取的一份返回空
static func map_hint_lines(meta: MetaState, run: RunState, items: ItemDatabase, pos: Dictionary, level: int) -> PackedStringArray:
	var lines := PackedStringArray()
	var at := open_node(meta, run)
	if at < 0 or not pos.has(at):
		return lines
	var record := meta.lost_pack
	var def := items.get_def(StringName(String(record.get("def", "")))) if items != null else null
	lines.append(UiText.t("lost_pack.hint_region") % [Names.of(def) if def != null else String(record.get("def", "")), UiText.t("dir." + region_of(pos, at))])
	if level >= HINT_INQUIRY and run.current_node() != null and pos.has(run.current_node().id):
		var d := direction(Vector2(pos[run.current_node().id]), Vector2(pos[at]))
		lines.append(UiText.t("lost_pack.hint_here") if d == "" else UiText.t("lost_pack.hint_dir") % UiText.t("dir." + d))
	if level >= HINT_FINALE:
		lines.append(UiText.t("lost_pack.hint_exact") % nearby_danger(run.map, at))
	if int(record.get("remaining", 0)) <= 0:
		lines.append(UiText.t("lost_pack.hint_last"))
	return lines


## 同 [method map_hint_lines]，连成一句
static func map_hint(meta: MetaState, run: RunState, items: ItemDatabase, pos: Dictionary, level: int) -> String:
	return UiText.t("lost_pack.hint_sep").join(map_hint_lines(meta, run, items, pos, level))


## 点在全图的哪一块：中部或八个方位之一（屏幕往下是南）
static func region_of(pos: Dictionary, id: int) -> String:
	var box := Rect2(Vector2(pos[id]), Vector2.ZERO)
	for k in pos:
		box = box.expand(Vector2(pos[k]))
	var half := box.size / 2.0
	var off := Vector2(pos[id]) - box.get_center()
	var rel := Vector2(off.x / half.x if half.x > 0.0 else 0.0, off.y / half.y if half.y > 0.0 else 0.0)
	if absf(rel.x) < CENTER_SHARE and absf(rel.y) < CENTER_SHARE:
		return "center"
	return _octant(rel)


## 从 [param from] 看 [param to] 在哪个方位；很近返回空串
static func direction(from: Vector2, to: Vector2) -> String:
	var off := to - from
	return "" if off.length() < HERE_DIST else _octant(off)


static func _octant(v: Vector2) -> String:
	var a := fposmod(rad_to_deg(v.angle()) + 22.5, 360.0)
	return DIRS[int(a / 45.0) % 8]


## 这个点和相邻点里最高的危险度（只报等级，不揭隐藏事件）
static func nearby_danger(map: MapGraph, id: int) -> int:
	var top := maxi(0, map.get_node(id).danger)
	for n in map.neighbors(id):
		top = maxi(top, map.get_node(n).danger)
	return top
#endregion
