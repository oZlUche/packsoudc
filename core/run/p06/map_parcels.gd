class_name P06MapParcels
extends RefCounted
## P06-3 r2 每张地图一个遗失包裹（docs/collaboration/推进/发布/P06-3.md，C1～C5、C8～C11）。
##
## - 按正式地图的稳定定义 id（[member ChapterDef.id]）分组：尺寸、难度、种子和出生点都不分组。
## - 只在真正失败的那张图结算：先扣已保护和不归玩家的部分（[method RunResult.settle] 已分好去向），
##   剩下确实遗失、可持久化的自有实物全部入一个包；没有价值排名和件数上限。
## - 同图再败原子替换（[method commit]，和局外结算同一次 [method MetaSave.write]）；合法空损失清掉同图旧包，不留空包；
##   归属不明的不算空：同图旧包保持原样，那几件原样留在暂缓区（[member MetaState.parcel_holds]），不进包、不丢。
## - 重复结算（同一事件）不改；更早的事件不能覆盖更晚的包。
## - 开包留给 P06-4：本模块只给读写接口（[method of]、[method instances]、[method take]）。
##
## 一个包（[member MetaState.map_parcels] 的值，存档逐字写）：
## `{"map": 图 id, "event": 失败那一局的 run_id, "started": run_id 里的开局毫秒（读不出 0）, "at": 结算时刻,
##   "items": [{"key": "run_id#局内编号", "item": 清过局内临时层的实物（uid 为 ItemInstance.NONE）}]}`

const PATH_KEY := "map_parcels"
const HOLDS_KEY := "parcel_holds"
const HISTORY_KEY := "parcel_history"
## 旧档（P06 第一轮）的遗失行囊键：读到就按原图迁移一次，之后不再写
const LEGACY_KEY := "lost_pack"

## [method commit] 的结果
const DONE_CREATED := "created"
const DONE_REPLACED := "replaced"
const DONE_CLEARED := "cleared"
const DONE_EMPTY := "empty"
const DONE_HELD := "held"
const DONE_DUPLICATE := "duplicate"
const DONE_STALE := "stale"

## 一件遗失品在这次结算里的去处
const TO_PARCEL := "parcel"
const TO_UNKEPT := "unkept"
const TO_HELD := "held"

## 不可保留的原因（明细只按组显示，原因供测试和简报）
const UNKEPT_TRIAL := "trial"
const UNKEPT_WALLET := "wallet"
const UNKEPT_TRANSIENT := "transient"
## 归属不明的原因
const HELD_UNIQUE := "unique_elsewhere"
const HELD_TWICE := "listed_twice"
const HELD_NO_DEF := "no_def"
const HELD_TARGET := "unknown_target"

## [RunResult] 结算分出的、本模块认识的去向
const KNOWN_TARGETS := ["carried", "entrusted", "lost", "sacrificed", "homed", "box_used"]


#region 哪些局参与
## 正式地图（有持久战利品）：教程、试玩切片不参与
static func map_of(chapter: ChapterDef, tutorials: Array) -> StringName:
	if chapter == null or chapter.id == &"" or tutorials.has(chapter) or chapter.profile == &"slice":
		return &""
	return chapter.id


## 这一局结算要不要动包裹：出发时开着试验、现在开着、或这张图已经有包（开关关了也照真实失败覆盖）
static func active_for(map_id: StringName, departed_on: bool, now_on: bool, meta: MetaState) -> bool:
	if map_id == &"" or meta == null:
		return false
	return departed_on or now_on or meta.map_parcels.has(String(map_id))
#endregion


#region 结算
## 战败的这一局，算出这次包裹该怎么变（只读，不改任何东西）。成功撤离、不参与的图返回空表
static func plan(result: RunResult, meta: MetaState, items: ItemDatabase, map_id: StringName) -> Dictionary:
	if result == null or result.is_extracted() or map_id == &"" or meta == null:
		return {}
	var out := {"map": String(map_id), "event": result.run_id, "started": started_of(result.run_id), "at": result.ended_at,
		"entries": [], "held": [], "routes": {}, "odd": 0}
	var taken := UniqueItems.owned_ids(meta, null, items, map_id)     # 同图旧包这次就要放掉，不算「别处已有」
	for list in [result.safe_items, result.sacrifice_items, result.homed_items]:
		for inst: ItemInstance in list:
			if inst.def != null and inst.def.is_unique():
				taken[inst.def.id] = true     # 这次保住、马上入账的
	var seen := {}
	for inst: ItemInstance in result.lost_items:
		var why := _unkept_why(result, inst)
		var route := TO_UNKEPT if why != "" else TO_PARCEL
		if inst.def == null:
			route = TO_HELD
			why = HELD_NO_DEF
		elif seen.has(inst.uid):
			route = TO_HELD
			why = HELD_TWICE
		elif route == TO_PARCEL and inst.def.is_unique() and taken.has(inst.def.id):
			route = TO_HELD
			why = HELD_UNIQUE
		seen[inst.uid] = true
		out["routes"][inst.uid] = {"to": route, "why": why}
		if route == TO_PARCEL:
			taken[inst.def.id] = true
			out["entries"].append(entry_of(result.run_id, inst))
		elif route == TO_HELD:
			var e := entry_of(result.run_id, inst) if inst.def != null else {"key": key_of(result.run_id, inst.uid), "item": {}}
			e["why"] = why
			out["held"].append(e)
	for uid in result.destinations:
		if not KNOWN_TARGETS.has(String((result.destinations[uid] as Dictionary).get("target", ""))):
			out["odd"] = int(out["odd"]) + 1     # 去向认不出来的：不算空，整笔暂缓
	return out


## 不可保留（不入包）的原因；可以入包返回空串
static func _unkept_why(result: RunResult, inst: ItemInstance) -> String:
	if inst.def == null:
		return ""
	if String((result.destinations.get(inst.uid, {}) as Dictionary).get("source", "")) == "trial":
		return UNKEPT_TRIAL     # 试验配发：这一局发的，不算玩家的
	if inst.def.is_ticket():
		return UNKEPT_WALLET     # 券记在钱包上，和钱一样不入包
	if not MetaState.keeps(inst.def) and not BagRack.holds(inst.def):
		return UNKEPT_TRANSIENT     # 回不了局外的
	return ""


## 按 [param p] 改局外（和结算同一次写盘）。返回 DONE_*
static func commit(meta: MetaState, p: Dictionary) -> String:
	if meta == null or p.is_empty():
		return ""
	var map_id := String(p["map"])
	var old: Dictionary = meta.map_parcels.get(map_id, {})
	if not old.is_empty() and String(old.get("event", "")) == String(p["event"]):
		return DONE_DUPLICATE     # 同一次失败再结算：不动
	if not old.is_empty() and int(old.get("started", 0)) > 0 and int(p["started"]) > 0 and int(old["started"]) > int(p["started"]):
		return DONE_STALE     # 更早出发的那一局迟到的结算：不覆盖更晚的包
	var held: Array = p["held"]
	var done := DONE_EMPTY
	if not (p["entries"] as Array).is_empty():
		meta.map_parcels[map_id] = {"map": map_id, "event": String(p["event"]), "started": int(p["started"]), "at": int(p["at"]),
			"items": (p["entries"] as Array).duplicate(true)}
		done = DONE_REPLACED if not old.is_empty() else DONE_CREATED
	elif not held.is_empty() or int(p["odd"]) > 0:
		done = DONE_HELD     # 归属不明不算空：旧包原样
	elif not old.is_empty():
		meta.map_parcels.erase(map_id)     # 合法空损失：清掉同图旧包，不生成空包
		done = DONE_CLEARED
	if not held.is_empty() or int(p["odd"]) > 0:
		meta.parcel_holds.append({"map": map_id, "event": String(p["event"]), "items": held.duplicate(true), "odd": int(p["odd"])})
	return done
#endregion


#region 一件
## 一件在这一局里的稳定实物键：局 id + 局内编号（编号随远征存档走，读档不变）
static func key_of(run_id: String, uid: int) -> String:
	return "%s#%06d" % [run_id, uid]


## run_id 里的开局毫秒（`run-<十六进制毫秒>-<随机>`）；读不出 0
static func started_of(run_id: String) -> int:
	var parts := run_id.split("-")
	if parts.size() < 3 or not parts[1].is_valid_hex_number():
		return 0
	return parts[1].hex_to_int()


## 包里的一件：原件复制，清局内临时层（基石、临时赐福、本金、不参战、生长阶、带进标记），永久属性照旧（耐久、词条、附魔、品质、加工、侵蚀、锁定）
static func entry_of(run_id: String, inst: ItemInstance) -> Dictionary:
	return {"key": key_of(run_id, inst.uid), "item": clean_item(inst)}


## 一件进包前的清理（[method entry_of] 和旧行囊迁移共用）：清局内临时层，永久属性照旧；不占编号、不留位置和置入序号
static func clean_item(inst: ItemInstance) -> Dictionary:
	var copy := ItemInstance.new()
	copy.def = inst.def
	copy.state = inst.state.duplicate(true)
	GrowthProfile.on_leave(copy)
	copy.set_benched(false)
	for k in RUN_ONLY_KEYS:
		copy.state.erase(k)
	var d := copy.to_dict()
	d["uid"] = ItemInstance.NONE     # 不占局外或局内的编号；开包时由接收方编号
	d["origin"] = [0, 0]
	d["rot"] = 0
	d["seq"] = 0
	return d


## 进包时一定清掉的局内键。包里的一件还带着这些、或置入序号不是 0，说明没经过 [method clean_item]：
## 只可能是修复前的候选版原样搬进来的第一轮旧行囊（[method legacy_unchecked]）
const RUN_ONLY_KEYS: Array[String] = [ItemInstance.STONE_KEY, TempLayers.MARK_KEY, ItemInstance.RUN_IN_KEY, ItemInstance.BASIS_KEY]
#endregion


#region 读写接口（P06-4 用）
## 这张图的包；没有空表
static func of(meta: MetaState, map_id: StringName) -> Dictionary:
	if meta == null:
		return {}
	return meta.map_parcels.get(String(map_id), {})


## 包里的实物（新实例、uid 为 ItemInstance.NONE，按存的顺序）；读不出的跳过
static func instances(parcel: Dictionary, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if items == null:
		return out
	for e in parcel.get("items", []):
		if e is Dictionary and (e as Dictionary).get("item", null) is Dictionary:
			var inst := ItemInstance.from_dict((e as Dictionary)["item"], items)
			if inst != null:
				inst.uid = ItemInstance.NONE
				out.append(inst)
	return out


## 一份包的件数（堆叠按件算）
static func count_of(parcel: Dictionary) -> int:
	var n := 0
	for e in parcel.get("items", []):
		if e is Dictionary and (e as Dictionary).get("item", null) is Dictionary:
			n += maxi(1, int(((e["item"] as Dictionary).get("state", {}) as Dictionary).get(ItemInstance.STACK_KEY, 1)))
	return n


## 取走整包（P06-4 开包成功时调，和那一步同一次写盘）：先核身份 —— [param event] 不是这张图现在那一包的事件就不动、返回空表
static func take(meta: MetaState, map_id: StringName, event: String) -> Dictionary:
	var p := of(meta, map_id)
	if p.is_empty() or String(p.get("event", "")) != event:
		return {}
	meta.map_parcels.erase(String(map_id))
	return p


## 全部包和暂缓区里的独一道具（[UniqueItems] 用）；[param skip_map] 那张图的包不算
static func unique_ids(meta: MetaState, items: ItemDatabase, skip_map: StringName = &"") -> Dictionary:
	var out := {}
	if meta == null:
		return out
	for map_id in meta.map_parcels:
		if String(map_id) != String(skip_map):
			_add_unique(out, (meta.map_parcels[map_id] as Dictionary).get("items", []), items)
	for h in meta.parcel_holds:
		if h is Dictionary:
			_add_unique(out, (h as Dictionary).get("items", []), items)
	return out


static func _add_unique(out: Dictionary, entries: Variant, items: ItemDatabase) -> void:
	if not (entries is Array):
		return
	for e in entries:
		if not (e is Dictionary) or not ((e as Dictionary).get("item", null) is Dictionary):
			continue
		var id := StringName(String(((e as Dictionary)["item"] as Dictionary).get("def", "")))
		if id == &"":
			continue
		var def := items.get_def(id) if items != null else null
		if items == null or (def != null and def.is_unique()):
			out[id] = true     # 没给定义库：按有算（宁可不再发）
#endregion


#region 存读
static func to_save(meta: MetaState, out: Dictionary) -> void:
	if not meta.map_parcels.is_empty():
		out[PATH_KEY] = meta.map_parcels.duplicate(true)     # 没有不写键，旧档逐字节不变
	if not meta.parcel_holds.is_empty():
		out[HOLDS_KEY] = meta.parcel_holds.duplicate(true)
	if not meta.parcel_history.is_empty():
		out[HISTORY_KEY] = meta.parcel_history.duplicate(true)


## 读档：包、暂缓、历史原样读回（整数还原）；旧档的遗失行囊按原图迁移一次（[method migrate_legacy]）
static func from_save(m: MetaState, d: Dictionary, items: ItemDatabase) -> void:
	var raw: Variant = d.get(PATH_KEY, {})
	if raw is Dictionary:
		for k in raw:
			var p: Variant = raw[k]
			var why := why_bad(p, String(k), items)
			if why == "" and legacy_unchecked(p as Dictionary):
				why = LEGACY_UNCHECKED
			if why == LEGACY_UNCHECKED:
				m.parcel_history.append({"why": why, "raw": p})     # 修复前原样迁进来的旧行囊：证不了没取，隔离留证
			elif why == "":
				m.map_parcels[String(k)] = normalize(p as Dictionary, items)
			else:
				m.parcel_history.append({"why": "bad_" + why, "raw": p})     # 读不懂的不丢、不发：进历史，不能开
	for key in [HOLDS_KEY, HISTORY_KEY]:
		var arr: Variant = d.get(key, [])
		if arr is Array:
			for v in arr:
				if v is Dictionary:
					(m.parcel_holds if key == HOLDS_KEY else m.parcel_history).append(_ints((v as Dictionary).duplicate(true)))
	var legacy: Variant = d.get(LEGACY_KEY, null)
	if legacy is Dictionary and not (legacy as Dictionary).is_empty():
		migrate_legacy(m, legacy as Dictionary, items)


## 一份包哪里不对（空串 = 能用）
static func why_bad(p: Variant, map_id: String, items: ItemDatabase) -> String:
	if not (p is Dictionary):
		return "not_dict"
	var d := p as Dictionary
	if String(d.get("map", "")) != map_id or map_id == "":
		return "map"
	if String(d.get("event", "")) == "":
		return "event"
	if not (d.get("items", null) is Array) or (d["items"] as Array).is_empty():
		return "items"
	for e in d["items"]:
		if not (e is Dictionary) or String((e as Dictionary).get("key", "")) == "" or not ((e as Dictionary).get("item", null) is Dictionary):
			return "entry"
		if item_shape_why((e as Dictionary)["item"]) != "":
			return "item"     # 结构不对的不解析（[method ItemInstance.from_dict] 会越界）
		var id := StringName(String(((e as Dictionary)["item"] as Dictionary).get("def", "")))
		if id == &"" or (items != null and items.get_def(id) == null):
			return "def"
	return ""


## 一件实物字典的结构（解析前核对）：定义 id 是非空字符串，位置是两个数，朝向、置入序号、编号是整数，状态是字典。空串 = 能解析
static func item_shape_why(item: Variant) -> String:
	if not (item is Dictionary):
		return "not_dict"
	var d := item as Dictionary
	var def_v: Variant = d.get("def", null)
	if not (def_v is String or def_v is StringName) or String(def_v).strip_edges() == "":
		return "def"
	var o: Variant = d.get("origin", [0, 0])
	if not (o is Array) or (o as Array).size() != 2 or not _whole((o as Array)[0]) or not _whole((o as Array)[1]):
		return "origin"
	for f in ["rot", "seq", "uid"]:
		if d.has(f) and not _whole(d[f]):
			return f
	if d.has("state") and not (d["state"] is Dictionary):
		return "state"
	return ""


## 整数（JSON 读回的 3.0 也算）
static func _whole(v: Variant) -> bool:
	return v is int or (v is float and float(v) == floorf(float(v)) and absf(float(v)) < 1e15)


## 第一轮旧行囊的身份与结构（解析前核对；空串 = 对得上）：
## 来源局非空、完整键 = 来源局 + 那件的正整数编号、外层定义 = 里面那件的定义、原图非空、初始次数是至少 1 的整数、那件结构能解析
static func legacy_why(raw: Dictionary) -> String:
	var run_id: Variant = raw.get("run_id", null)
	if not (run_id is String) or String(run_id).strip_edges() == "" or String(run_id).contains("#"):
		return "run_id"
	if not (raw.get("chapter", null) is String) or String(raw["chapter"]).strip_edges() == "":
		return "chapter"
	var item: Variant = raw.get("item", null)
	var shape := item_shape_why(item)
	if shape != "":
		return "item_" + shape
	var uid: Variant = (item as Dictionary).get("uid", null)
	if not _whole(uid) or int(uid) <= 0:
		return "item_uid"
	if String(raw.get("key", "")) != key_of(String(run_id), int(uid)):
		return "key"     # 完整键 = 来源局 + 编号，两样都得对上
	if String(raw.get("def", "")) != String((item as Dictionary)["def"]):
		return "def"
	var total: Variant = raw.get("chances", null)
	if not _whole(total) or int(total) < 1:
		return "chances"
	return ""


static func normalize(p: Dictionary, items: ItemDatabase) -> Dictionary:
	var out := _ints(p.duplicate(true))
	if items != null:
		var fixed: Array = []
		for e in out["items"]:
			var inst := ItemInstance.from_dict((e as Dictionary)["item"], items)
			var row := (e as Dictionary).duplicate(true)
			if inst != null:
				row["item"] = inst.to_dict()     # JSON 读回的 3.0 还原成 3（存档逐字节往返）
			fixed.append(row)
		out["items"] = fixed
	return out


static func _ints(d: Dictionary) -> Dictionary:
	for f in ["started", "at", "odd"]:
		if d.get(f, null) is float:
			d[f] = int(d[f])
	return d


## 旧行囊迁移进历史区的原因（不能开、不补发、不扣回已得收益、不挡新包；原始记录留着核账）
## 扣过趟次、进行中、字段对不上：放出过或说不清，证不了原件没被取走（QA-Recovery-Switch r2）
const LEGACY_UNPROVEN := "legacy_unproven"
## 修复前的候选版已经把这类旧行囊原样迁成了包：原来的趟次记录没留下，同样证不了，读档时隔离
const LEGACY_UNCHECKED := "legacy_unchecked"
## 第一轮追索的窗口字段：有任何一个就说明 P06-4 碰过这份记录
const LEGACY_WINDOW := ["remaining", "active_run", "charged_runs"]


## 第一轮的旧行囊能不能证明从没放到过地图上（原件从没进过任何一局，就不可能被取走、卖掉）：
## - 没有任何追索窗口字段（P06-3 第一版，那时还没有追索），状态 waiting 或 active；
## - 或 waiting、一趟都没扣过、没有进行中的一趟、剩余次数等于初始次数（放置和扣次同一次存档提交）。
## 只看状态或剩余次数不够：旧版取走卖掉后会误退回 waiting（余次少一、已扣一趟）
static func legacy_never_placed(raw: Dictionary) -> bool:
	var status := String(raw.get("status", ""))
	var touched := false
	for f in LEGACY_WINDOW:
		touched = touched or raw.has(f)
	if not touched:
		return status == "waiting" or status == "active"
	if status != "waiting" or String(raw.get("active_run", "")) != "":
		return false
	var charged: Variant = raw.get("charged_runs", null)
	var left: Variant = raw.get("remaining", null)
	var total: Variant = raw.get("chances", null)
	if not (charged is Array) or not (charged as Array).is_empty():
		return false
	if not (left is int or left is float) or not (total is int or total is float):
		return false
	return float(left) == float(total) and float(total) >= 1.0 and float(left) == floorf(float(left))


## 包里的实物有没经过 [method clean_item] 的（还带局内键、置入序号不是 0）：修复前候选版原样迁进来的旧行囊
static func legacy_unchecked(p: Dictionary) -> bool:
	for e in p.get("items", []):
		if not (e is Dictionary) or not ((e as Dictionary).get("item", null) is Dictionary):
			continue
		var d: Dictionary = (e as Dictionary)["item"]
		if int(d.get("seq", 0)) != 0:
			return true
		var st: Variant = d.get("state", {})
		if st is Dictionary:
			for k in RUN_ONLY_KEYS:
				if (st as Dictionary).has(k):
					return true
	return false


## 第一轮的遗失行囊：身份与结构对得上（[method legacy_why]）、合法、可证从未放到过地图上（[method legacy_never_placed]）、没处理过且原图没有更晚的包，迁成那张图的包，旧次数作废；
## 那一件按新包同样清理（[method clean_item]），原始记录另记一条 `legacy_migrated` 进历史核账（不能开）。
## 其余（放出过、进行中、已取回、到期、读不懂、已处理过）原样进历史区：保留核账，不能开、不补发、不扣回、不挡新包
static func migrate_legacy(m: MetaState, raw: Dictionary, items: ItemDatabase) -> String:
	var status := String(raw.get("status", ""))
	var map_id := String(raw.get("chapter", ""))
	var item: Variant = raw.get("item", null)
	var key := String(raw.get("key", "%s#legacy" % String(raw.get("run_id", ""))))
	var why := ""
	var shape := legacy_why(raw)
	if not (status == "waiting" or status == "active"):
		why = "legacy_" + (status if status != "" else "unknown")
	elif shape != "":
		why = "legacy_bad_" + shape     # 身份或结构对不上：不解析、不迁
	elif status == "active" and String(raw.get("active_run", "")) != "":
		why = "legacy_active"     # 某一局正在追索或结算残留：那一局的原件优先，这份不迁
	elif not legacy_never_placed(raw):
		why = LEGACY_UNPROVEN
	elif map_id == "" or not (item is Dictionary) or String((item as Dictionary).get("def", "")) == "":
		why = "legacy_bad"
	elif items != null and items.get_def(StringName(String((item as Dictionary).get("def", "")))) == null:
		why = "legacy_def"
	elif _legacy_seen(m, key):
		why = "legacy_seen"     # 这件已经在某个包或历史里：不再发
	elif m.map_parcels.has(map_id):
		why = "legacy_superseded"     # 原图已经有更新的包
	if why != "":
		m.parcel_history.append({"why": why, "raw": raw.duplicate(true)})
		return why
	var d: Dictionary
	var inst := ItemInstance.from_dict(item as Dictionary, items) if items != null else null
	if inst != null:
		d = clean_item(inst)
	else:
		d = (item as Dictionary).duplicate(true)
		if d.get("state", null) is Dictionary:
			for k in RUN_ONLY_KEYS:
				(d["state"] as Dictionary).erase(k)
		d["uid"] = ItemInstance.NONE
		d["seq"] = 0
	var run_id := String(raw.get("run_id", ""))
	var event := run_id if run_id != "" else "legacy"
	m.map_parcels[map_id] = normalize({"map": map_id, "event": event, "started": started_of(run_id),
		"at": int(raw.get("lost_at", 0)), "items": [{"key": key, "item": d}]}, items)
	m.parcel_history.append({"why": "legacy_migrated", "map": map_id, "event": event, "raw": raw.duplicate(true)})
	return ""


## 这件旧行囊（键）是不是已经在某个包、或历史区的旧记录里
static func _legacy_seen(m: MetaState, key: String) -> bool:
	for map_id in m.map_parcels:
		for e in (m.map_parcels[map_id] as Dictionary).get("items", []):
			if e is Dictionary and String((e as Dictionary).get("key", "")) == key:
				return true
	for h in m.parcel_history:
		if h is Dictionary and (h as Dictionary).get("raw", null) is Dictionary and String(((h as Dictionary)["raw"] as Dictionary).get("key", "")) == key:
			return true
	return false
#endregion
