## MOD-269：包内减重与总重取整差异（只读）。
##
## 原版次序（[method ItemWeight.of_in]）：基础重（包为 0）+ 实例加重（【提炼】）→ × 摞数 → × 实例倍率（【宝石化】，四舍五入）
## → 整件在一个包里 × 包的减重倍率（四舍五入）；标签百分数（[method ItemWeight.percent_of]，一件命中几条就把几条相加）
## 在单件脚注里四舍五入（[method ItemWeight.of_in_scaled]），整板则逐件乘完求和、最后取整一次（[method ItemWeight.total_scaled]）。
## 所以「逐件取整之和」可以不等于总重：以总重为准，这里只把差额列出来。
class_name Mod269Weight
extends RefCounted

const K := preload("res://core/run/mod_269/mod269_keys.gd")


static func item(inst: ItemInstance, c: ItemContainer, rules: Array = []) -> Dictionary:
	var base := ItemWeight.of(inst.def)
	var add := int(inst.state.get(ItemInstance.WEIGHT_ADD_KEY, 0))
	var stack := inst.stack_count()
	var w := (base + add) * stack
	var inst_mult := 1.0
	if inst.state.has(ItemWeight.WEIGHT_MULT_KEY):
		inst_mult = float(inst.state[ItemWeight.WEIGHT_MULT_KEY])
		w = roundi(w * inst_mult)
	var bag := ItemWeight.bag_def_of(inst, c)
	var bag_mult := 1.0 if bag == null else bag.bag_weight_mult
	var w_in := w if bag == null or bag_mult == 1.0 else roundi(float(w) * bag_mult)
	var pct := ItemWeight.percent_of(inst.def, rules)
	var exact := float(w_in) * (100 + pct) / 100.0
	var shown := w_in if pct == 0 else roundi(exact)
	return {
		"uid": inst.uid, "def": String(inst.def.id), "is_bag": inst.def.is_bag, "base": base, "add": add, "stack": stack,
		"inst_mult": inst_mult, "after_inst": w, "bag": String(bag.id) if bag != null else "", "bag_mult": bag_mult,
		"in_bag": w_in, "pct": pct, "exact": exact, "shown": shown,
		"matches": w_in == ItemWeight.of_in(inst, c) and shown == ItemWeight.of_in_scaled(inst, c, rules),
	}


## 整板：逐件明细、逐件取整之和、原版总重（以它为准）与差额
static func whole(c: ItemContainer, rules: Array = [], raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var rows: Array = []
	var shown_sum := 0
	var exact_sum := 0.0
	for x in c.items():
		var r := item(x as ItemInstance, c, rules)
		rows.append(r)
		shown_sum += int(r["shown"])
		exact_sum += float(r["exact"])
	var total := ItemWeight.total_scaled(c, rules)
	out["rows"] = rows
	out["shown_sum"] = shown_sum
	out["exact_sum"] = exact_sum
	out["total"] = total
	out["gap"] = shown_sum - total
	return out
