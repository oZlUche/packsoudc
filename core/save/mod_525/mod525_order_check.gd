## MOD-525：旧物品换名、失效附魔与耗尽换件的先后 —— [SaveReconcile.item] 的独立对照副本。
## 原路径只读；这里照抄一份能换别名表的（原路径的 [constant IdAliases.ITEMS] 写死且现在是空表），
## 每一步记成一行（走了哪条分支、附魔查没查、换没换碎件），再把原路径与副本各跑两遍对账，比编号、原点、朝向、状态与报告先后。
## 不碰真存档：一切都在字典副本上做。退款归属不在这里（MOD-523）
class_name Mod525OrderCheck
extends RefCounted


## 记下调用先后的报告：原路径和副本都往这里写，`seq` 是 `[种类, id, 附加]` 按调用顺序排
class SeqReport extends SaveReport:
	var seq: Array = []

	func refund(id: StringName, value: int, from: String) -> void:
		super(id, value, from)
		seq.append(["refund", String(id), str(maxi(0, value))])

	func replace(id: StringName, to: StringName, from: String) -> void:
		super(id, to, from)
		seq.append(["replace", String(id), String(to)])

	func drop(id: StringName, from: String) -> void:
		super(id, from)
		seq.append(["drop", String(id), ""])

	func unenchant(id: StringName, why: String, from: String) -> void:
		super(id, why, from)
		seq.append(["unenchant", String(id), why])


## 副本：与 [method SaveReconcile.item] 同一顺序，别名表可换。返回 `{refund, steps}`；steps 是这一遍走过的分支，按先后
static func copy_item(raw: Dictionary, db: ItemDatabase, report: SaveReport = null, from: String = "",
		aliases: Dictionary = IdAliases.ITEMS, retired: Dictionary = IdAliases.RETIRED_ITEMS,
		state_keys: Dictionary = IdAliases.STATE_KEYS) -> Dictionary:
	var steps: Array = []
	_rename_keys(raw, state_keys)
	var id := StringName(String(raw.get("def", "")))
	if id == &"" or db.has_exact(id):
		steps.append("exact" if id != &"" else "empty")
		steps.append(_enchant(raw, id, report, from))
		steps.append(_shatter(raw, id, db, report, from))
		return {"refund": 0, "steps": steps}
	var alias: StringName = aliases.get(id, id)
	if alias != id and db.has_exact(alias):
		raw["def"] = String(alias)
		steps.append("alias")
		steps.append(_enchant(raw, alias, report, from))
		steps.append("shatter:skip_branch")     # 原路径别名分支不看耗尽
		return {"refund": 0, "steps": steps}
	var row: Dictionary = retired.get(id, {})
	var to := StringName(String(row.get("replace", "")))
	if to != &"" and db.has_exact(to):
		raw["def"] = String(to)
		if report != null:
			report.replace(id, to, from)
		steps.append_array(["retired_replace", "enchant:skip_branch", "shatter:skip_branch"])
		return {"refund": 0, "steps": steps}
	raw["def"] = ""
	if bool(row.get("drop", false)):
		if report != null:
			report.drop(id, from)
		steps.append("retired_drop")
		return {"refund": 0, "steps": steps}
	var value := maxi(0, int(row.get("value", 0)))
	if report != null:
		report.refund(id, value, from)
	steps.append("refund")
	return {"refund": value, "steps": steps}


## 一件道具的可比快照：编号、定义、原点、朝向、状态
static func snap(raw: Dictionary) -> Dictionary:
	var st: Variant = raw.get("state", {})
	return {"uid": int(raw.get("uid", -1)), "def": String(raw.get("def", "")), "origin": str(raw.get("origin", [])),
		"rot": int(raw.get("rot", 0)), "state": (st as Dictionary).duplicate(true) if st is Dictionary else st}


## 原路径（[method SaveReconcile.item]）与副本各对账两遍。[param aliases] 只喂副本（原路径用写死的表）；
## [param retired] 两边都喂。返回四列快照 + 报告先后 + 首个分歧
static func twice(raw: Dictionary, db: ItemDatabase, aliases: Dictionary = IdAliases.ITEMS,
		retired: Dictionary = IdAliases.RETIRED_ITEMS) -> Dictionary:
	var orig := raw.duplicate(true)
	var mine := raw.duplicate(true)
	var out := {"before": snap(raw), "orig": [], "copy": [], "steps": []}
	for round_ in 2:
		var ro := SeqReport.new()
		var refund_o := SaveReconcile.item(orig, db, ro, "board", retired)
		(out["orig"] as Array).append({"snap": snap(orig), "seq": ro.seq.duplicate(true), "refund": refund_o})
		var rc := SeqReport.new()
		var r := copy_item(mine, db, rc, "board", aliases, retired)
		(out["copy"] as Array).append({"snap": snap(mine), "seq": rc.seq.duplicate(true), "refund": int(r["refund"])})
		(out["steps"] as Array).append(r["steps"])
	out["orig_vs_copy"] = first_split(out["orig"], out["copy"])
	out["copy_round2"] = diff(out["copy"][0], out["copy"][1])
	out["orig_round2"] = diff(out["orig"][0], out["orig"][1])
	return out


## 两遍之间变了什么（空 = 第二遍不动）
static func diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	var sa: Dictionary = a["snap"]
	var sb: Dictionary = b["snap"]
	for k in ["uid", "def", "origin", "rot", "state"]:
		if str(sa[k]) != str(sb[k]):
			out.append("%s %s→%s" % [k, str(sa[k]), str(sb[k])])
	if not (b["seq"] as Array).is_empty():
		out.append("report %s" % str(b["seq"]))
	return out


## 原路径与副本的首个分歧（按遍、按字段；空 = 一致）
static func first_split(orig: Array, copy: Array) -> String:
	for i in mini(orig.size(), copy.size()):
		for k in ["uid", "def", "origin", "rot", "state"]:
			if str(orig[i]["snap"][k]) != str(copy[i]["snap"][k]):
				return "round %d %s: %s vs %s" % [i + 1, k, str(orig[i]["snap"][k]), str(copy[i]["snap"][k])]
		if str(orig[i]["seq"]) != str(copy[i]["seq"]):
			return "round %d report: %s vs %s" % [i + 1, str(orig[i]["seq"]), str(copy[i]["seq"])]
		if int(orig[i]["refund"]) != int(copy[i]["refund"]):
			return "round %d refund" % (i + 1)
	return ""


## 这件现在的状态归哪一类：附魔 ok / bad / none，次数 missing / zero / n
static func kind(raw: Dictionary, db: ItemDatabase) -> Dictionary:
	var st: Variant = raw.get("state", {})
	var ench := "none"
	var charges := "missing"
	if st is Dictionary:
		if (st as Dictionary).has(Forge.KEY):
			var e: Variant = (st as Dictionary)[Forge.KEY]
			ench = "ok" if e is Dictionary and Forge.problem(e) == "" else "bad"
		if (st as Dictionary).has(WearProfile.CHARGES_KEY):
			var c := int((st as Dictionary)[WearProfile.CHARGES_KEY])
			charges = "zero" if c == 0 else str(c)
	var def := db.get_def(StringName(String(raw.get("def", "")))) if String(raw.get("def", "")) != "" else null
	var into := ""
	if def != null and def.wear != null:
		into = String(def.wear.broken_into)
	return {"enchant": ench, "charges": charges, "broken_into": into, "into_ok": into != "" and db.has_exact(StringName(into))}


static func _enchant(raw: Dictionary, id: StringName, report: SaveReport, from: String) -> String:
	var state: Variant = raw.get("state", null)
	if not (state is Dictionary) or not (state as Dictionary).has(Forge.KEY):
		return "enchant:none"
	var ench: Variant = (state as Dictionary)[Forge.KEY]
	var why := Forge.problem(ench) if ench is Dictionary else "附魔不是字典"
	if why == "":
		return "enchant:ok"
	(state as Dictionary).erase(Forge.KEY)
	if report != null:
		report.unenchant(id, why, from)
	return "enchant:removed"


static func _shatter(raw: Dictionary, id: StringName, db: ItemDatabase, report: SaveReport, from: String) -> String:
	var def := db.get_def(id) if id != &"" else null
	if def == null or def.wear == null:
		return "shatter:no_wear"
	if def.wear.broken_into == &"":
		return "shatter:no_into"
	if not db.has_exact(def.wear.broken_into):
		return "shatter:into_missing"
	var state: Variant = raw.get("state", {})
	if not (state is Dictionary):
		return "shatter:no_state"
	if int((state as Dictionary).get(WearProfile.CHARGES_KEY, def.wear.max_charges)) != 0:
		return "shatter:not_empty"
	raw["def"] = String(def.wear.broken_into)
	raw["rot"] = 0
	raw["state"] = {}
	if report != null:
		report.replace(id, def.wear.broken_into, from)
	return "shatter:done"


static func _rename_keys(raw: Dictionary, state_keys: Dictionary) -> void:
	var state: Variant = raw.get("state", null)
	if not (state is Dictionary) or state_keys.is_empty():
		return
	for old in state_keys:
		var nk: String = String(state_keys[old])
		if (state as Dictionary).has(String(old)) and not (state as Dictionary).has(nk):
			(state as Dictionary)[nk] = (state as Dictionary)[String(old)]
			(state as Dictionary).erase(String(old))


## 交件矩阵：别名 / 退役换件 / 真名 × 附魔（无 / 好 / 坏）× 次数（缺 / 0 / 3）× 碎件（在 / 缺）。
## 碎件那一维在 [param shard_id] 的共享定义上临时写 broken_into，末尾还原。返回 markdown 行
static func matrix(db: ItemDatabase, shard_id: StringName = &"ice_crystal", into: StringName = &"crystal_shards") -> Array:
	var rows: Array = ["| 来源 | 附魔 | 次数 | 碎件 | 第一遍 def/rot/状态键 | 第一遍报告 | 第二遍变化 | 原路径 vs 副本 |", "|---|---|---|---|---|---|---|---|"]
	var w := db.get_def(shard_id).wear
	var keep := w.broken_into
	var good := {"trigger": "metal", "effect": "bone", "magnitude": 1}
	var bad := {"trigger": "gone", "effect": "bone"}
	var old := StringName("old_" + String(shard_id))
	for src in ["exact", "alias", "retired"]:
		for ench in ["none", "ok", "bad"]:
			for ch in ["missing", "0", "3"]:
				for shard in ["yes", "no"]:
					w.broken_into = into if shard == "yes" else &"no_such_shard"
					var st := {}
					if ench == "ok":
						st[Forge.KEY] = good.duplicate()
					elif ench == "bad":
						st[Forge.KEY] = bad.duplicate()
					if ch != "missing":
						st[WearProfile.CHARGES_KEY] = int(ch)
					var def := String(shard_id) if src == "exact" else String(old)
					var raw := {"uid": 41, "def": def, "rot": 1, "origin": [2, 1], "seq": 0, "state": st}
					var aliases := {old: shard_id} if src == "alias" else {}
					var retired := {old: {"replace": String(shard_id)}} if src == "retired" else {}
					var r := twice(raw, db, aliases, retired)
					var c1: Dictionary = r["copy"][0]
					var s: Dictionary = c1["snap"]
					var keys: Array = (s["state"] as Dictionary).keys() if s["state"] is Dictionary else []
					keys.sort()
					var seq: Array = (c1["seq"] as Array).map(func(x): return String(x[0]))
					var split := String(r["orig_vs_copy"])
					if src == "alias" and split != "":
						split = "【注入】" + split.substr(0, 20)
					rows.append("| %s | %s | %s | %s | %s/%d/%s | %s | %s | %s |" % [src, ench, ch, shard, s["def"], s["rot"],
						",".join(keys) if not keys.is_empty() else "-", ",".join(seq) if not seq.is_empty() else "-",
						"; ".join(r["copy_round2"]) if not (r["copy_round2"] as Array).is_empty() else "-", split if split != "" else "一致"])
	w.broken_into = keep
	return rows


## 正式可达：现行数据里哪些定义写了 broken_into、别名表多大、退役换件的接班件里哪些有耐久
static func reach(db: ItemDatabase) -> Dictionary:
	var into: Array = []
	var wear: Array = []
	for id in db.ids(true):
		var d := db.get_def(id)
		if d != null and d.wear != null:
			wear.append(String(id))
			if d.wear.broken_into != &"":
				into.append(String(id))
	var targets: Array = []
	for old in IdAliases.RETIRED_ITEMS:
		var to := String((IdAliases.RETIRED_ITEMS[old] as Dictionary).get("replace", ""))
		if to != "" and wear.has(to):
			targets.append("%s→%s" % [old, to])
	return {"broken_into": into, "aliases": IdAliases.ITEMS.size(), "wear_count": wear.size(), "replace_into_wear": targets}
