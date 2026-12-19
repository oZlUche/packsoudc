## MOD-384 证据表：每条属性每条线 —— 原 lines（6×6 选优、小锅回填）对每种边长各自选优；每锅摆位与公式差；同种子抽样重放。
## godot --headless --path . --script res://tools/mod_384_meal_sampling.gd
extends SceneTree

const X := preload("res://core/run/mod_384/mod384_meal.gd")


func _init() -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var r := Canteen.load_rules()
	var out: Array[String] = ["# MOD-384 整锅抽样与锅尺寸对照", "", "## 选料：6×6 优胜回填 vs 各尺寸自选", "",
		"| 属性:线 | 候选 | 原选（按 6×6） | 边长 | 原值 | 自选 | 自选值 | 选料差 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	for row in X.compare_lines(db, r):
		for side in CanteenAudit.SIDES:
			var s: Dictionary = row["sides"][side]
			out.append("| %s | %d | %s | %d | %s | %s | %s | %s |" % [row["key"], int(row["candidates"]), s["host_id"], side, str(snappedf(float(s["host_value"]), 0.0001)),
				", ".join(s["own_best"]), str(snappedf(float(s["own_value"]), 0.0001)), str(snappedf(float(s["pick_gap"]), 0.0001))])
	out.append_array(["", "## 整锅放一种：份数、空格、公式差（份数 × 单价 − 实际）", "", "| 食材 | 边长 | 份数 | 空格 | 还能放 | 实际 | 公式 | 公式差 | 饱腹 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	var ids: Array = r.entries.keys()
	ids.sort()
	for id in ids:
		var def := db.get_def(StringName(String(id)))
		var e := Canteen.entry_of(def, r)
		if e.is_empty():
			continue
		var first: Array[StringName] = []
		if StringName(e["stat"]) != Canteen.CARRY:
			first = CanteenAudit.BASE_STAPLES
		var s := X.single(def, db, r, first)
		for side in CanteenAudit.SIDES:
			var x: Dictionary = s["sides"][side]
			out.append("| %s | %d | %d | %d | %s | %s | %s | %s | %d |" % [id, side, int(x["count"]), int(x["layout"]["holes"]), "是" if bool(x["layout"]["room_left"]) else "",
				str(x["value"]), str(x["formula"]), str(x["formula_gap"]), int(x["satiety"])])
	out.append_array(["", "## 抽样重放（种子 355，各 30 锅）", ""])
	for side in CanteenAudit.SIDES:
		var rp := X.replay_samples(db, side, 30, 355, r)
		var parts: Array[String] = []
		var keys: Array = rp["top"].keys()
		keys.sort()
		for k in keys:
			parts.append("%s %s（第 %d 锅）" % [k, str(snappedf(float(rp["top"][k]["value"]), 0.0001)), int(rp["top"][k]["pot"])])
		out.append("- %d×%d：与原 samples 不同 %s；%s" % [side, side, str(rp["diff"]), "；".join(parts)])
	print("\n".join(out))
	quit(0)
