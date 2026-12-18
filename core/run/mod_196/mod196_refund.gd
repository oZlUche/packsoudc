## MOD-196：旧科技退还与现役科技推导分开（候选）。补偿表照用 MetaState.RETIRED_TECHS，读档照用 MetaState.from_dict，派生照用 TechService.derive。
##
## - [method plan]：只读，按存档原文（局外 JSON 文本）列：源档版本、原文摘要；每个旧科技的原等级、计入几级（越界压到表长、负数当 0）、
##   退几点见识、移除的旧投料；合计返还、已用见识扣减（扣到 0 为止，不够扣的单列 short）、退后见识与已用；
##   现役科技与未知科技（不在定义表、也不在补偿表）原样不动，只列出。
## - [method read_meta]：先把旧科技从原文里拿掉再交给 from_dict（现役推导里看不到旧科技），再按计划把见识加回去。结果与原版一致。
## - [method commit]：按计划写回：原文摘要对不上（文件变了）changed；版本不认识（新版本只读）readonly；存盘失败 save_failed，原文件不动。
##   写回后再读，计划为空：旧档重读不累计，新档没有旧科技不退。
class_name Mod196Refund
extends RefCounted


static func plan(text: String) -> Dictionary:
	var out := {"ok": false, "why": "", "version": -1, "digest": str(text.hash()), "rows": [], "unknown": [], "active": [],
		"back": 0, "spent_before": 0, "spent_cut": 0, "short": 0, "insight_before": 0, "insight_after": 0, "spent_after": 0}
	var d: Variant = JSON.parse_string(text)
	if not (d is Dictionary):
		out["why"] = "bad"
		return out
	var dd := d as Dictionary
	out["version"] = int(dd.get("version", -1))
	if int(out["version"]) > MetaState.SAVE_VERSION:
		out["why"] = "readonly"
		return out
	if int(out["version"]) != MetaState.SAVE_VERSION:
		out["why"] = "version"
		return out
	var levels: Dictionary = dd.get("tech_levels", {}) if dd.get("tech_levels", {}) is Dictionary else {}
	var deposits: Dictionary = dd.get("tech_deposits", {}) if dd.get("tech_deposits", {}) is Dictionary else {}
	var known := {}
	for t in GameFlow.load_techs():
		known[String((t as TechDef).id)] = true
	var back := 0
	for key in levels:
		var id := String(key)
		if MetaState.RETIRED_TECHS.has(id):
			var cost: Array = MetaState.RETIRED_TECHS[id]
			var lv := int(levels[key])
			var counted := clampi(lv, 0, cost.size())
			var b := 0
			for i in counted:
				b += int(cost[i])
			back += b
			var dep := {}
			var src: Variant = deposits.get(key, {})
			if src is Dictionary:
				for item_id in src:
					dep[String(item_id)] = int((src as Dictionary)[item_id])     # JSON 的数读回来是浮点
			(out["rows"] as Array).append({"id": id, "level": lv, "counted": counted, "back": b, "over": lv > cost.size(), "deposits": dep})
		elif known.has(id):
			(out["active"] as Array).append(id)
		else:
			(out["unknown"] as Array).append(id)
	var spent := int(dd.get("insight_spent", 0))
	var insight := int(dd.get("insight", 0))
	out["back"] = back
	out["spent_before"] = spent
	out["spent_after"] = maxi(0, spent - back)
	out["spent_cut"] = spent - int(out["spent_after"])
	out["short"] = maxi(0, back - spent)
	out["insight_before"] = insight
	out["insight_after"] = insight + back
	out["ok"] = true
	return out


## 读：旧科技从原文拿掉再交 from_dict，再按计划加回见识。{meta, plan, notice}
static func read_meta(text: String, items: ItemDatabase, rules: MetaRules = null, tech_defs: Array = [], cfg: Variant = {}) -> Dictionary:
	var sw := Mod196Keys.resolve(cfg)
	var p := plan(text)
	if not bool(p["ok"]):
		return {"meta": null, "plan": p, "notice": {}}
	var d: Dictionary = JSON.parse_string(text)
	for row in p["rows"]:
		(d.get("tech_levels", {}) as Dictionary).erase(row["id"])
		if d.get("tech_deposits", {}) is Dictionary:
			(d["tech_deposits"] as Dictionary).erase(row["id"])
	var m := MetaState.from_dict(d, items, rules, tech_defs)
	if m == null:
		return {"meta": null, "plan": p, "notice": {}}
	m.insight = int(p["insight_after"])
	m.insight_spent = int(p["spent_after"])
	var notice := {"back": p["back"], "ids": (p["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["id"]))} \
		if bool(sw["on"]) and int(p["back"]) > 0 else {}
	return {"meta": m, "plan": p, "notice": notice}


## 按计划写回 [param path]。[param writer]：(meta, path) -> Error；没给用 MetaSave.write。{ok, why, plan}
static func commit(path: String, p: Dictionary, items: ItemDatabase, rules: MetaRules = null, tech_defs: Array = [],
		writer: Callable = Callable()) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "why": "missing", "plan": p}
	var text := FileAccess.get_file_as_string(path)
	if str(text.hash()) != String(p.get("digest", "")):
		return {"ok": false, "why": "changed", "plan": plan(text)}
	if not bool(p.get("ok", false)):
		return {"ok": false, "why": p.get("why", "bad"), "plan": p}
	if (p["rows"] as Array).is_empty():
		return {"ok": true, "why": "nothing", "plan": p}
	var got := read_meta(text, items, rules, tech_defs)
	var m: MetaState = got["meta"]
	if m == null:
		return {"ok": false, "why": "bad", "plan": p}
	var err: Error = writer.call(m, path) if writer.is_valid() else MetaSave.write(m, path)
	if err != OK:
		return {"ok": false, "why": "save_failed", "plan": p}
	return {"ok": true, "why": "", "plan": p}
