## P05-3 紫档（Codex 验证方式.md「按机制验收与道具批量校验」）：标准制作名单的全库自动校验 ——
## 应测集合 = craft_rules.json 各档的 recipes（作者数据），实测集合 = 实际导入的配方里 [method StandardCraft.listed] 为真的；双向差集都要空。
## 每张配方要么在名单里（逐条查：配方在、产物在、稀有度 = 所在档、只在一档、门槛认识、实物规则对得上、有词条资格），
## 要么有排除原因（[method exclusion_of]）：档关着 / 材料锭 / 专属 forge / 配置 excluded 里写明的；说不出原因的报错（新配方漏配）。
## 导入时跑（[method ContentImporter.validate_economy]），测试和 tools/p05/craft_catalog.gd 也用它
class_name CraftCatalog
extends RefCounted

const GATES: Array[String] = [StandardCraft.GATE_NONE, StandardCraft.GATE_DISCOVERED, StandardCraft.GATE_EXTRACTED]
const WHY_TIER_OFF := "档关着"
const WHY_INGOT := "材料锭"
const WHY_FORGE := "专属 forge"
const WHY_CONFIG := "配置排除"


## 返回 {errors: [句子], rows: [{id, rarity, status: "listed" / "excluded", reason, gate, tech, real, lines}]}，rows 按配方 id 排
static func audit(recipes: Array, items: ItemDatabase, r: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var rows: Array[Dictionary] = []
	var by_id := {}
	for rc in recipes:
		if rc is SmithRecipeDef:
			by_id[String((rc as SmithRecipeDef).id)] = rc
	var tiers: Variant = r.get("tiers", {})
	if not (tiers is Dictionary) or (tiers as Dictionary).is_empty():
		errors.append("tiers 是空的：没有任何档")
		return {"errors": errors, "rows": rows}
	var expected := {}     # 配方 id → 所在档
	var total := 0
	for key in tiers:
		var row: Variant = tiers[key]
		if not (row is Dictionary):
			errors.append("tiers.%s 不是表" % key)
			continue
		var gate := String((row as Dictionary).get("gate", StandardCraft.GATE_NONE))
		if not GATES.has(gate):
			errors.append("tiers.%s 的门槛 %s 不认识" % [key, gate])
		for rid in (row as Dictionary).get("recipes", []):
			total += 1
			if expected.has(String(rid)):
				errors.append("配方 %s 同时在 %s 档和 %s 档" % [rid, expected[String(rid)], key])
			expected[String(rid)] = String(key)
	if total == 0:
		errors.append("名单是空的：一张配方也没列（空集合不能算通过）")
	for rid in expected:
		if not by_id.has(rid):
			errors.append("名单里的配方 %s 不存在" % rid)
	for why in StandardCraft.validate_real_only(recipes, r):
		errors.append(why)
	if items != null:
		errors.append_array(CraftSwap.validate(recipes, items))     # TECH-LAB-01：替代表
	var excluded: Variant = r.get("excluded", {})
	if not (excluded is Dictionary):
		errors.append("excluded 要是表（配方 id → 原因）")
		excluded = {}
	for rid in excluded:
		if not by_id.has(String(rid)):
			errors.append("excluded 里的配方 %s 不存在" % rid)
		elif expected.has(String(rid)):
			errors.append("配方 %s 既在名单里又写了排除" % rid)
		var why: Variant = (excluded as Dictionary)[rid]
		if not (why is String) or (why as String).strip_edges() == "":
			errors.append("excluded 里配方 %s 的排除原因是空的：写明为什么不进名单" % rid)
	var ids := by_id.keys()
	ids.sort()
	for rid in ids:
		var rec: SmithRecipeDef = by_id[rid]
		var out := items.get_def(rec.output) if items != null else null
		if out == null:
			errors.append("配方 %s 的产物 %s 不存在" % [rid, rec.output])
			continue
		var row := {"id": rid, "rarity": out.rarity, "gate": "", "tech": "%s %d" % [rec.tech, rec.tech_level] if rec.tech != &"" else "",
			"real": StandardCraft.real_keys(rec, r), "lines": _lines(rec, items, StandardCraft.real_keys(rec, r))}
		var listed := StandardCraft.listed(rec, items, r)
		if expected.has(rid):
			var tier := String(expected[rid])
			var trow: Dictionary = tiers[tier]
			row["gate"] = String(trow.get("gate", StandardCraft.GATE_NONE))
			if str(out.rarity) != tier:
				errors.append("配方 %s 列在 %s 档，产物 %s 稀有度是 %d" % [rid, tier, out.id, out.rarity])
			if String(rid).begins_with("forge_") or out.tags.has(&"material"):     # 金档准备裁决：专属 forge_、材料锭不管档开没开都不能列
				errors.append("配方 %s 是%s，不能列进标准名单" % [rid, WHY_FORGE if String(rid).begins_with("forge_") else WHY_INGOT])
			if bool(trow.get("on", false)) and not listed:
				errors.append("配方 %s 在开着的 %s 档名单里，实际却没放行" % [rid, tier])
			if not bool(trow.get("on", false)):
				row["status"] = "excluded"
				row["reason"] = WHY_TIER_OFF
			else:
				row["status"] = "listed"
				row["reason"] = ""
				var excl := ItemAffixes.exclusion_for(out, ItemAffixes.SRC_REAL)
				if excl != "":
					errors.append("配方 %s 的产物不能有词条（%s）：全真料奖励给不出" % [rid, excl])
		else:
			if listed:
				errors.append("配方 %s 不在名单里，实际却放行了" % rid)
			row["status"] = "excluded"
			row["reason"] = exclusion_of(rec, out, r)
			if String(row["reason"]) == "":
				errors.append("配方 %s（产物 %s 稀有度 %d）既不在名单里，也说不出排除原因：新配方要么列进名单，要么写进 excluded" % [rid, out.id, out.rarity])
		rows.append(row)
	return {"errors": errors, "rows": rows}


## 不在名单里的配方为什么不在：档关着 / 材料锭（产物带 material 标签）/ 专属 forge（id 以 forge_ 开头）/ 配置 excluded 写明的；说不出给空串
static func exclusion_of(rec: SmithRecipeDef, out: ItemDef, r: Dictionary) -> String:
	var excluded: Variant = r.get("excluded", {})
	if excluded is Dictionary and (excluded as Dictionary).has(String(rec.id)):
		return "%s：%s" % [WHY_CONFIG, (excluded as Dictionary)[String(rec.id)]]
	if out.tags.has(&"material"):
		return WHY_INGOT
	if String(rec.id).begins_with("forge_"):
		return WHY_FORGE
	if not bool(StandardCraft.tier_row(out.rarity, r).get("on", false)):
		return WHY_TIER_OFF
	return ""


## 每一行：键=件数（必须实物 / 尘价）
static func _lines(rec: SmithRecipeDef, items: ItemDatabase, real: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for key in Smithy.line_keys(rec):
		var cost := Alchemy.line_cost(rec, key, items)
		var how := "实物" if real.has(key) else ("尘 %d" % cost if cost >= 0 else "不能补")
		out.append("%s×%d（%s）" % [key, Smithy.line_need(rec, key), how])
	return out
