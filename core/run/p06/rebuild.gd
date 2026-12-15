class_name P06Rebuild
extends RefCounted
## P06-5 基础版重建 · 第一步：真实占用扫描与资格快照（docs/collaboration/推进/发布/P06-5.md，C8、C10 资格部分）。
## 一线给事实（[method snapshot]），二线 5A 给判定（`P06RebuildEligibility.evaluate(snapshot)`，模块到了才调，[method evaluate]）。
## 本文件只读：不发物、不扣料、不改记录。真实交易（铁匠铺入口、Smithy 扣料扣费、新身份、旧索引失效）等 P05 制造服务接口。

const PATH := "res://data/authoring/balance/p06_rebuild.json"
## 远征编号的前缀（[method ExperimentManifest.new_id]("run")）
const RUN_KEY_PREFIX := "run-"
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
## 依据不全时给 5A 的状态
const UNCONFIRMED := "unconfirmed"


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


## 原件登记要有的字段（P06-3 生成时就有）：缺了就是没登记
const REG_FIELDS := ["key", "def", "item", "run_id", "chapter", "lost_at", "chances", "status"]


## 5A 的输入快照（同一档、一份登记的装备；[param record] 不给 = 当前那份 [member MetaState.lost_pack]）。
## `consumed` 读记录上的 `rebuilt`（交易阶段写），现在都没有
static func snapshot(meta: MetaState, items: ItemDatabase, allowed: Array, run: RunState = null, record: Variant = null) -> Dictionary:
	var rec: Dictionary = (record as Dictionary) if record is Dictionary else (meta.lost_pack if meta != null else {})
	var scanned := scan(meta, rec, items, run)
	return {
		"def_id": String(rec.get("def", "")),
		"item_key": String(rec.get("key", "")),
		"allowed": allowed.has(String(rec.get("def", ""))),
		"registered": registered(rec),
		"consumed": bool(rec.get("rebuilt", false)) if rec.get("rebuilt", false) is bool else true,
		"scan_complete": bool(scanned["complete"]),
		"loss_state": loss_state(rec, items),
		"occupancy": scanned["occupancy"],
	}


## 有没有原件登记：登记字段齐、键和定义非空、那一件是字典且定义对得上
static func registered(record: Dictionary) -> bool:
	for f in REG_FIELDS:
		if not record.has(f):
			return false
	if String(record["key"]).strip_edges() == "" or not (record["item"] is Dictionary):
		return false
	return String((record["item"] as Dictionary).get("def", "")) == String(record["def"]) and String(record["def"]) != ""


## 给 5A 的遗失状态。只有字段齐全、追索窗口前后对得上的才照实报；依据不全的一律 `unconfirmed`（不能只凭写着 expired 就算永久损失）：
## - waiting / active / recovered：记录完整（[method P06LostPack.why_bad] 为空）就照报
## - expired：另要机会用光（remaining 0）、没有进行中的一趟、扣过的趟数 = 初始机会数（每次扣都有据可查）
## - 旧试验档没有窗口字段、读不懂、状态不认识：unconfirmed
static func loss_state(record: Dictionary, items: ItemDatabase) -> String:
	if record.is_empty() or P06LostPack.why_bad(record, items) != "":
		return UNCONFIRMED
	var status := String(record.get("status", ""))
	if status in [P06Recovery.WAITING, P06Recovery.ACTIVE, P06Recovery.RECOVERED]:
		return status
	if status != P06Recovery.EXPIRED:
		return UNCONFIRMED
	var trail := int(record.get("remaining", -1)) == 0 and String(record.get("active_run", "")) == "" and trail_ok(record) and proof_ok(record)
	return P06Recovery.EXPIRED if trail else UNCONFIRMED


## QA-Recovery-Identity（Codex 12-15 裁定）：每一趟扣过的远征都有结算时「确实没取回」的凭据（[constant P06Recovery.LEFT_RUNS]），
## 一一对应、不多不少。没有凭据（旧记录、旧代码下结的）一律不够 —— 新旧记录同一标准，当前与登记簿同一标准
static func proof_ok(record: Dictionary) -> bool:
	var proof: Variant = record.get(P06Recovery.LEFT_RUNS, null)
	var charged: Variant = record.get("charged_runs", null)
	if not (proof is Array) or not (charged is Array) or (proof as Array).size() != (charged as Array).size():
		return false
	var seen := {}
	for v: Variant in proof:
		if not (v is String) or seen.has(v) or not (charged as Array).has(v):
			return false
		seen[v] = true
	return true


## QA-Rebuild-Trail：扣次记录逐条有据 —— 条数 = 初始机会数（> 0），每条都是字符串、形如远征编号 `run-…`、
## 去空白后非空且不带首尾空白，彼此不同，也不是丢失那一局本身。只比条数会让 ["a","a","a"] / ["","",""] / [1,2,3] 冒充到期
static func trail_ok(record: Dictionary) -> bool:
	var charged: Variant = record.get("charged_runs", null)
	var chances: Variant = record.get("chances", null)
	if not (charged is Array) or not (chances is int or chances is float) or int(chances) <= 0 \
			or (charged as Array).size() != int(chances):
		return false
	var origin := String(record.get("run_id", "")) if record.get("run_id", "") is String else ""
	var seen := {}
	for v: Variant in charged:
		if not (v is String):
			return false
		var k := String(v)
		if k.strip_edges() != k or not k.begins_with(RUN_KEY_PREFIX) or k.length() <= RUN_KEY_PREFIX.length() \
				or k == origin or seen.has(k):
			return false
		seen[k] = true
	return true


## 这一档所有遗失登记（登记簿里结束了的 + 当前一份），按登记先后
static func records(meta: MetaState) -> Array:
	var out: Array = []
	if meta == null:
		return out
	for raw in meta.lost_book:
		out.append(raw if raw is Dictionary else {})
	if not meta.lost_pack.is_empty():
		out.append(meta.lost_pack)
	return out


## 资格说明（可重放）：每份登记一行 {key, def_id, eligible, reason, text, snapshot}。只读
static func report(meta: MetaState, items: ItemDatabase, allowed: Array, run: RunState = null) -> Array:
	var out: Array = []
	for rec: Dictionary in records(meta):
		var snap := snapshot(meta, items, allowed, run, rec)
		var verdict := evaluate(snap)
		out.append({"key": snap["item_key"], "def_id": snap["def_id"], "eligible": bool(verdict.get("eligible", false)),
			"reason": String(verdict.get("reason", "")), "text": explain(verdict, snap), "snapshot": snap})
	return out


## 一句话说明（中英，[UiText]）：判定原因；有占用时后面列出在哪
static func explain(verdict: Dictionary, snap: Dictionary = {}) -> String:
	var reason := String(verdict.get("reason", MODULE_MISSING))
	var text := UiText.t("rebuild.why." + reason)
	var occ: Array = snap.get("occupancy", []) if snap.get("occupancy", []) is Array else []
	if reason == "occupied" and not occ.is_empty():
		var where := PackedStringArray()
		for o in occ:
			where.append(UiText.t("rebuild.where." + String(o)))
		text += UiText.t("rebuild.where_list") % UiText.t("rebuild.sep").join(where)
	return text


## 判定：5A 模块在就调它（`{eligible, reason}`），不在就返回 [constant MODULE_MISSING]（不能当资格用）
static func evaluate(snap: Dictionary) -> Dictionary:
	if ResourceLoader.exists(ELIGIBILITY_PATH):
		var mod: Script = load(ELIGIBILITY_PATH)
		if mod != null:
			return mod.call(&"evaluate", snap)
	return {"eligible": false, "reason": MODULE_MISSING}
