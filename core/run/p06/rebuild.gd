class_name P06Rebuild
extends RefCounted
## P06-5 基础版重建 · 第一步：真实占用扫描与资格快照（docs/collaboration/推进/发布/P06-5.md，C8、C10 资格部分）。
## 一线给事实（[method snapshot]），二线 5A 给判定（`P06RebuildEligibility.evaluate(snapshot)`，模块到了才调，[method evaluate]）。
## 本文件只读：不发物、不扣料、不改记录。真实交易（铁匠铺入口、Smithy 扣料扣费、新身份、旧索引失效）等 P05 制造服务接口。

const PATH := "res://data/authoring/balance/p06_rebuild.json"
const ELIGIBILITY_PATH := "res://core/meta/p06_rebuild_eligibility.gd"
## 5A 还没交出时 [method evaluate] 的原因（不是判定，不能当资格）
const MODULE_MISSING := "module_missing"

## 占用类型（5A 约定）
const RUN := "run"
const WAREHOUSE := "warehouse"
const PENDING := "pending"
const ENTRUSTED := "entrusted"
const SACRIFICE := "sacrifice"
const RECOVERY := "recovery"
const OTHER_UNIQUE := "other_unique"


## 极稀有可重建名单（读不到 = 空名单 = 都不在名单里）
static func load_allowed(path: String = PATH) -> Array:
	var out: Array = []
	if not FileAccess.file_exists(path):
		return out
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		for id in (data as Dictionary).get("allowed", []):
			if id is String and String(id).strip_edges() != "":
				out.append(String(id).strip_edges())
	return out


## 扫描占用：原件（按行囊 key：局内带 [constant P06Recovery.TAG] 的那件）与同一独一定义的实物在哪。
## 返回 {occupancy: Array[String]（去重、按类型名排序）, complete: bool}。
## 非独一定义只认原件键（取回后的原件就是普通物品，不再有键）；独一定义按定义 id 认任何一件
static func scan(meta: MetaState, record: Dictionary, items: ItemDatabase, run: RunState = null) -> Dictionary:
	var found := {}
	var complete := meta != null and meta.warehouse != null and meta.rack != null and items != null
	var key := String(record.get("key", ""))
	var def_id := StringName(String(record.get("def", "")))
	var def := items.get_def(def_id) if items != null else null
	var unique := def != null and def.is_unique()
	var same := func(inst: ItemInstance) -> bool:
		return inst != null and inst.def != null and (String(inst.state.get(P06Recovery.TAG, "")) == key and key != "" or unique and inst.def.id == def_id)
	if meta != null:
		var held: Array = []
		if meta.warehouse != null:
			held.append_array(meta.warehouse.items())
		if meta.rack != null:
			held.append_array(meta.rack.items())
		if meta.board != null:
			held.append_array(meta.board.items())
		if held.any(same):
			found[WAREHOUSE] = true
		if meta.reward_pending.any(same):
			found[PENDING] = true
	if run != null:
		var safe := SafeModule.of(run)
		var box := P06Protection.boxed(run.board) if run.board != null else []
		for raw in run._owned_now():
			var inst := raw as ItemInstance
			if not same.call(inst):
				continue
			if safe != null and safe.inventory.has_item(inst.uid):
				found[ENTRUSTED] = true
			elif box.has(inst.uid):
				found[SACRIFICE] = true
			else:
				found[RUN] = true
		var stored := NodeStorageModule.of(run)
		if stored != null:
			for k in stored.nodes:
				if (stored.nodes[k] as Array).any(same):
					found[RUN] = true     # 局内地面（走开后留在点上）
	if unique and found.is_empty() and items != null and meta != null:
		var kept := meta.lost_pack
		meta.lost_pack = {}     # 这份登记本身不算占用：查完原样放回
		var owned := UniqueItems.owned_ids(meta, run, items).has(def_id)
		meta.lost_pack = kept
		if owned:
			found[OTHER_UNIQUE] = true     # 商店货架、敌人身上、待开的战斗…… 别处还有一件
	var occ: Array = found.keys()
	occ.sort()
	return {"occupancy": occ, "complete": complete}


## 5A 的输入快照（同一档、这一份登记的装备）。[param rebuilt] 是交易阶段的「这份已重建过」，现在一律 false
static func snapshot(meta: MetaState, items: ItemDatabase, allowed: Array, run: RunState = null) -> Dictionary:
	var record: Dictionary = meta.lost_pack if meta != null else {}
	var registered := not record.is_empty() and P06LostPack.why_bad(record, items) == ""
	var scanned := scan(meta, record, items, run)
	return {
		"def_id": String(record.get("def", "")),
		"item_key": String(record.get("key", "")),
		"allowed": allowed.has(String(record.get("def", ""))),
		"registered": registered,
		"consumed": bool(record.get("rebuilt", false)),
		"scan_complete": bool(scanned["complete"]),
		"loss_state": String(record.get("status", "")),
		"occupancy": scanned["occupancy"],
	}


## 判定：5A 模块在就调它（`{eligible, reason}`），不在就返回 [constant MODULE_MISSING]（不能当资格用）
static func evaluate(snap: Dictionary) -> Dictionary:
	if ResourceLoader.exists(ELIGIBILITY_PATH):
		var mod: Script = load(ELIGIBILITY_PATH)
		if mod != null:
			return mod.call(&"evaluate", snap)
	return {"eligible": false, "reason": MODULE_MISSING}
