## MOD-378：离开节点时地上留下的东西，按同一份地面清单独立重建原日志那句（件数 / 值多少币 / 几件稀有以上），
## 再把实例数、堆内数量、定义标价、实例价值、局内可售价分列。只读：不改归属、不弹提示、不改原日志。
class_name Mod378Left
extends RefCounted

## 原日志按定义判「稀有以上」的门槛（StorageWarning.describe：def.rarity >= 2）
const RARE_AT := 2


## 一件的分列
static func row(inst: ItemInstance, rules: EconomyRules = null) -> Dictionary:
	var has_def := inst != null and inst.def != null
	var out := {
		"uid": inst.uid if inst != null else -1,
		"id": String(inst.def.id) if has_def else "",
		"has_def": has_def,
		"stack": inst.stack_count() if inst != null else 0,
		"def_price": ItemValue.of(inst.def) if has_def else 0,
		"inst_value": ItemValue.of_instance(inst),
		"sell": ShopSession.sell_price_for(inst.def, inst, rules) if has_def else 0,
		"rarity_def": inst.def.rarity if has_def else -1,
		"rarity_inst": inst.rarity() if has_def else -1,
		"broken": has_def and inst.is_broken(),
		"state_value": inst != null and inst.state.has("value"),
	}
	return out


## 一份地面清单的合计：host_* 是原日志会写的口径，其余是实物口径
static func tally(items: Array, rules: EconomyRules = null) -> Dictionary:
	var t := {"instances": items.size(), "units": 0, "host_value": 0, "inst_value": 0, "sell": 0,
		"host_rare": 0, "inst_rare": 0, "no_def": 0, "broken": 0, "stacked": 0, "rows": []}
	for x in items:
		var r := row(x as ItemInstance, rules)
		(t["rows"] as Array).append(r)
		t["units"] = int(t["units"]) + int(r["stack"])
		t["inst_value"] = int(t["inst_value"]) + int(r["inst_value"])
		t["sell"] = int(t["sell"]) + int(r["sell"]) * (int(r["stack"]) if not bool(r["state_value"]) else 1)
		if not bool(r["has_def"]):
			t["no_def"] = int(t["no_def"]) + 1
			continue
		t["host_value"] = int(t["host_value"]) + int(r["def_price"])
		if int(r["rarity_def"]) >= RARE_AT:
			t["host_rare"] = int(t["host_rare"]) + 1
		if int(r["rarity_inst"]) >= RARE_AT:
			t["inst_rare"] = int(t["inst_rare"]) + 1
		if bool(r["broken"]):
			t["broken"] = int(t["broken"]) + 1
		if int(r["stack"]) > 1:
			t["stacked"] = int(t["stacked"]) + 1
	return t


## 用独立合计按原格式拼回那一句（应与 StorageWarning.describe 逐字相同）
static func rebuild(t: Dictionary) -> String:
	var rare := int(t["host_rare"])
	return "%d 件，值 %d 币%s" % [int(t["instances"]), int(t["host_value"]), "，其中 %d 件稀有以上" % rare if rare > 0 else ""]


## 原日志口径与实物口径分开的地方（只列，不改原句）
static func gaps(t: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if int(t["units"]) != int(t["instances"]):
		out.append("stack_units")     # 件数按实例数，堆内数量没算
	if int(t["inst_value"]) != int(t["host_value"]):
		out.append("value_by_def")     # 值多少按定义标价，堆叠 / 碎裂 / 实例定价没算
	if int(t["inst_rare"]) != int(t["host_rare"]):
		out.append("rare_by_def")     # 稀有按定义，碎了降档没算
	if int(t["no_def"]) > 0:
		out.append("no_def_counted")     # 缺定义的算进件数、不算价值
	return out


static func uids(items: Array) -> Array:
	var out: Array = []
	for x in items:
		out.append((x as ItemInstance).uid if x != null else -1)
	out.sort()
	return out


## 一个点：原日志那句 vs 独立重建，及分列
static func look(items: Array, rules: EconomyRules = null, cfg: Variant = {}) -> Dictionary:
	var c := Mod378Config.from(cfg)
	var host := StorageWarning.describe(items)
	if c.why() != "":
		return {"why": c.why(), "host": host}
	var t := tally(items, rules)
	var mine := rebuild(t)
	return {"why": "", "host": host, "mine": mine, "same": host == mine, "tally": t, "gaps": gaps(t), "uids": uids(items)}


## 按点暂存的全部点：每点一行。只读 [member NodeStorageModule.nodes]
static func census(ns: NodeStorageModule, rules: EconomyRules = null) -> Dictionary:
	var out := {}
	if ns == null:
		return out
	for k in ns.nodes:
		out[int(k)] = look(ns.stored_at(int(k)), rules)
	return out


## 两轮隔离存读：to_dict → JSON → 新模块 _load；按点比 UID 与合计
static func roundtrip(ns: NodeStorageModule, db: ItemDatabase, rules: EconomyRules = null) -> Dictionary:
	var copy := NodeStorageModule.new()
	copy._load(JSON.parse_string(JSON.stringify(ns.to_dict())) as Dictionary, db)
	var again := NodeStorageModule.new()
	again._load(JSON.parse_string(JSON.stringify(copy.to_dict())) as Dictionary, db)
	var drift: Array = []
	for k in ns.nodes:
		var a := look(ns.stored_at(int(k)), rules)
		for other in [copy, again]:
			var b := look((other as NodeStorageModule).stored_at(int(k)), rules)
			if a["uids"] != b["uids"] or a["host"] != b["host"] or int(a["tally"]["units"]) != int(b["tally"]["units"]) \
					or int(a["tally"]["inst_value"]) != int(b["tally"]["inst_value"]):
				drift.append(int(k))
	for k in again.nodes:
		if not ns.nodes.has(k):
			drift.append(int(k))
	return {"ok": drift.is_empty(), "drift": drift, "nodes": again.nodes.keys()}
