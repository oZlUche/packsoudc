## MOD-383：锻造成品分解尘上限。独立按配方复算点名材料与材料格的单价 × 数量、凑整（100 以下向上取十，其余向上取五十）、
## 同产物多张配方取最低；分列一件的基础尘、损耗与实际受限值，与原 Alchemy.recipe_value / round_cap / forged_cap / dust_of_one 逐项比。
## 只算单件，不分解实物，不碰交易。
class_name Mod383Cap
extends RefCounted


## 独立凑整：整数算，不走浮点
static func my_round(v: int) -> int:
	if v <= 0:
		return 0
	var step := 10 if v < 100 else 50
	var up := v + step - 1
	return up - up % step


## 材料格一件的单价：库里（含锁着的，不含封存的）合格品里最低的基础价；没有合格的（或最低是 0）按门槛那档一格的默认价
static func my_slot_unit(slot: Dictionary, items: ItemDatabase) -> Dictionary:
	var tier := clampi(int(slot.get("min", 0)), 0, ItemValue.BASE_PER_CELL.size() - 1)
	var fallback: int = ItemValue.BASE_PER_CELL[tier]
	var best := -1
	var who := ""
	if items != null:
		var ids := items.ids(true)
		ids.sort()
		for id in ids:
			var d := items.get_def(id)
			if SmithRecipeDef.slot_fits(slot, d) and (best < 0 or ItemValue.of(d) < best):
				best = ItemValue.of(d)
				who = String(id)
	return {"unit": best if best > 0 else fallback, "by": who if best > 0 else "", "fallback": best <= 0}


## 一张配方的料：逐行列点名材料与材料格
static func my_recipe(rec: SmithRecipeDef, items: ItemDatabase) -> Dictionary:
	var rows: Array = []
	var total := 0
	var missing: Array = []
	var keys: Array = rec.inputs.keys()
	keys.sort()
	for key in keys:
		var id := StringName(String(key))
		var d := items.get_def(id) if items != null else null
		var n := int(rec.inputs[key])
		var unit := ItemValue.of(d) if d != null else 0
		if d == null:
			missing.append(String(id))
		rows.append({"kind": "named", "what": String(id), "has_def": d != null, "unit": unit, "count": n, "sub": unit * n})
		total += unit * n
	for slot in rec.slots():
		var u := my_slot_unit(slot, items)
		var n := int(slot.get("count", 1))
		rows.append({"kind": "slot", "what": "%s≥%d" % [slot.get("material", ""), int(slot.get("min", 0))], "has_def": true,
			"unit": int(u["unit"]), "by": u["by"], "fallback": u["fallback"], "count": n, "sub": int(u["unit"]) * n})
		total += int(u["unit"]) * n
	return {"id": String(rec.id), "output": String(rec.output), "rows": rows, "value": total, "cap": my_round(total), "missing": missing}


## 每个产物：全部配方与最低上限（独立，不用缓存）
static func my_caps(items: ItemDatabase, recipes: Array = []) -> Dictionary:
	var recs: Array = recipes if not recipes.is_empty() else SmithRecipeDef.load_all()
	var out := {}
	for r in recs:
		var rec := r as SmithRecipeDef
		var m := my_recipe(rec, items)
		var key := String(rec.output)
		if not out.has(key):
			out[key] = {"recipes": [], "cap": -1}
		(out[key]["recipes"] as Array).append(m)
		var prev := int(out[key]["cap"])
		out[key]["cap"] = int(m["cap"]) if prev < 0 else mini(prev, int(m["cap"]))
	return out


## 原口径对照：每张配方 recipe_value / round_cap，每个产物 forged_cap
static func compare_table(items: ItemDatabase) -> Dictionary:
	var mine := my_caps(items)
	var rows: Array = []
	var bad: Array = []
	var keys := mine.keys()
	keys.sort()
	for out_id in keys:
		var e: Dictionary = mine[out_id]
		for m in e["recipes"]:
			var rec := SmithRecipeDef.find(SmithRecipeDef.load_all(), StringName(m["id"]))
			var hv := Alchemy.recipe_value(rec, items)
			var hc := Alchemy.round_cap(hv)
			var ok := hv == int(m["value"]) and hc == int(m["cap"])
			if not ok:
				bad.append(m["id"])
			rows.append({"recipe": m["id"], "output": out_id, "value": int(m["value"]), "host_value": hv, "cap": int(m["cap"]), "host_cap": hc, "ok": ok})
		var d := items.get_def(StringName(out_id))
		var hf := Alchemy.forged_cap(d, items) if d != null else -2
		if d != null and hf != int(e["cap"]):
			bad.append("cap:" + String(out_id))
	return {"rows": rows, "bad": bad, "products": mine.size(), "multi": keys.filter(func(k): return (mine[k]["recipes"] as Array).size() > 1)}


## 一件：基础尘（实例价值）、折后、损耗、上限、实际，及原 dust_of_one
static func one(inst: ItemInstance, p_loss: float, items: ItemDatabase, caps: Dictionary = {}) -> Dictionary:
	var base := ItemValue.of_instance(inst)
	var raw := maxi(1, floori(float(base) * (1.0 - p_loss) + 0.0001))
	var table := caps if not caps.is_empty() else my_caps(items)
	var cap := -1
	if inst != null and inst.def != null and table.has(String(inst.def.id)):
		cap = int(table[String(inst.def.id)]["cap"])
	var actual := mini(raw, cap) if cap >= 0 else raw
	var host := Alchemy.dust_of_one(inst, p_loss, items)
	return {"uid": inst.uid if inst != null else -1, "id": String(inst.def.id) if inst != null and inst.def != null else "", "base": base, "after_loss": raw,
		"loss": base - raw, "cap": cap, "actual": actual, "limited": cap >= 0 and raw > cap, "cut": raw - actual, "host": host, "same": host == actual}


static func look(inst: ItemInstance, p_loss: float, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var why := Mod383Config.from(cfg).why()
	if why != "":
		return {"why": why, "host": Alchemy.dust_of_one(inst, p_loss, items)}
	var r := one(inst, p_loss, items)
	r["why"] = ""
	return r
