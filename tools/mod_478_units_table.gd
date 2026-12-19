## MOD-478：「所有属性 +N%」逐档逐键对照表（[Mod478AllStatUnits]）。每档 N 列八项：模式、单位、amount、基础、独立复算终值、apply_to 终值、对上；
## 另列改值（set_all_stats）与直接生成是否一致。基础值见 tests/battle/test_mod_478_all_stat_units.gd 的 BASE（暴击取默认）。
##
##     godot --headless --path . --script res://tools/mod_478_units_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/battle/test_mod_478_all_stat_units.gd")
const PCTS := [20.0, -30.0, 0.0, 0.5, 0.333, -150.0, 35.5]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-478 所有属性 +N%：百分比（乘算）与百分点（加算）", "",
		"| N | 键 | 模式 | 单位 | amount | 基础 | 复算终值 | 实际终值 | 建键 | 改值后一致 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var n := 0
	var reused := BattleStats.all_stats_mods(1.0)
	for pct in PCTS:
		var mods := BattleStats.all_stats_mods(pct)
		BattleStats.set_all_stats(reused, pct)
		var l := Mod478AllStatUnits.check_list(mods, pct)
		var lr := Mod478AllStatUnits.check_list(reused, pct)
		var a := Mod478AllStatUnits.check_apply(mods, T.BASE, pct)
		for i in a["rows"].size():
			n += 1
			var r: Dictionary = a["rows"][i]
			var lrow: Dictionary = l["rows"][i]
			var ok := bool(r["ok"]) and bool(lrow["ok"]) and bool(lr["rows"][i]["ok"])
			if not ok:
				bad += 1
			var key := StringName(r["stat"])
			var base := float(T.BASE.get(r["stat"], Mod478AllStatUnits.DEFAULTS.get(key, 0.0)))
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [_g(pct), r["stat"], "乘算" if int(lrow["mode"]) == StatModifier.Mode.MULT else "加算",
				"百分比" if lrow["unit"] == "percent" else "百分点", _g(lrow["amount"]), _g(base), _f(r["want"]), _f(r["got"]),
				"是" if r["created"] else "否", "是" if lr["rows"][i]["ok"] else "否", "是" if ok else "否"])
	lines.insert(2, "共 %d 行；对不上 %d 行。终值保留 4 位。" % [n, bad])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)


func _f(v: Variant) -> String:
	return "%.4f" % StatMath.to_float(int(v))


func _g(v: Variant) -> String:
	return str(snappedf(float(v), 0.00001))
