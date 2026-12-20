extends RefCounted

## 只关心的两个轴（统一用 String 键）
const KEYS: Array[String] = ["crit_chance", "crit_damage"]


## 汇总食物对暴击轴的贡献快照（纯读取，不修改任何状态，不使用随机数）
static func snapshot(run: RunState, base: Dictionary, enabled: bool = true) -> Dictionary:
	var out: Dictionary = {
		"ok": false,
		"base": {},
		"food": {},
		"total": {},
		"delta_pct": {},
		"input": {},
		"servings": [],
	}
	# 关闭时直接跳过
	if not enabled:
		out["ok"] = true
		out["skipped"] = true
		return out
	if run == null or run.items == null:
		return out
	var food: FoodModule = FoodModule.of(run)
	if food == null and run.module_paused(FoodModule.ID):
		food = run.modules.get(FoodModule.ID) as FoodModule
	if food == null:
		return out

	# 基础值：键统一成 String
	var base_n: Dictionary = {}
	for k: String in KEYS:
		base_n[k] = 0.0
	for raw_key: Variant in base.keys():
		var sk: String = String(raw_key)
		if base_n.has(sk):
			var bv: Variant = base[raw_key]
			base_n[sk] = float(bv)

	# 食物合计（仅未暂停时统计）
	var food_sum: Dictionary = {}
	for k: String in KEYS:
		food_sum[k] = 0.0
	var servings: Array[Dictionary] = []
	var paused: bool = food.paused
	if not paused:
		for e: Dictionary in food.entries:
			var id_s: String = String(e.get("id", ""))
			var left_v: Variant = e.get("left", 0)
			var left: float = float(left_v)
			var fruit_v: Variant = e.get("fruit", false)
			var is_fruit: bool = bool(fruit_v)
			# 只算还剩份数且不是水果的
			if left <= 0.0 or is_fruit or id_s.is_empty():
				continue
			var def: ItemDef = run.items.get_def(StringName(id_s))
			if def == null:
				continue
			var axes_v: Variant = def.eat_axes
			if not (axes_v is Dictionary):
				continue
			var axes: Dictionary = axes_v
			# 独立解析该份的原始轴值（不乘任何倍率）
			var raw: Dictionary = {}
			for ak: Variant in axes.keys():
				var sk2: String = String(ak)
				if food_sum.has(sk2):
					var av: Variant = axes[ak]
					var fv: float = float(av)
					raw[sk2] = float(raw.get(sk2, 0.0)) + fv
					food_sum[sk2] = float(food_sum[sk2]) + fv
			servings.append({"id": id_s, "left": left_v, "raw": raw})

	# 总和与百分点增量
	var total: Dictionary = {}
	var delta_pct: Dictionary = {}
	for k: String in KEYS:
		total[k] = float(base_n[k]) + float(food_sum[k])
		var step: float = float(StatAxes.step_of(StringName(k)))
		delta_pct[k] = float(food_sum[k]) * step * 100.0

	# 用真实 CompileInput 复核：先按基础值播种，再让食物模块写入
	var input: CompileInput = CompileInput.new()
	for k: String in KEYS:
		var bval: float = float(base_n[k])
		if bval != 0.0:
			input.shift_axis(StringName(k), int(bval))
	if not paused:
		food.compile_into(input)
	var input_n: Dictionary = {}
	for k: String in KEYS:
		input_n[k] = int(input.axes.get(StringName(k), 0))

	var matched: bool = true
	for k: String in KEYS:
		if not is_equal_approx(float(input_n[k]), float(total[k])):
			matched = false

	out["ok"] = true
	out["base"] = base_n
	out["food"] = food_sum
	out["total"] = total
	out["delta_pct"] = delta_pct
	out["input"] = input_n
	out["servings"] = servings
	out["matched"] = matched
	return out
