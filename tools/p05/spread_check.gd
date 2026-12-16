## P05-3b：跑一遍全局买卖价差 [SpreadCheck]，写 spread.tsv（错 / 可重复超标 / 有限供给超上限 全列，其余每种渠道组合留最高几行）与 spread_summary.tsv（按买卖渠道汇总）。
## 用法：godot --headless --path . -s res://tools/p05/spread_check.gd -- <输出目录（绝对路径）>；有错退出 1
extends SceneTree

const KEEP_PER_PAIR := 5


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var inp := SpreadCheck.from_disk(items)
	var got := SpreadCheck.run(inp)
	var rows: Array = got["rows"]
	print("SPREAD ok=%s rows=%d errors=%d over=%d limited=%d shop_mult=%.3f rho=%.2f" % [str(got["ok"]), rows.size(), (got["errors"] as Array).size(),
		(got["over"] as Array).size(), (got["limited"] as Array).size(), inp.shop_mult, inp.rho])
	print("SPREAD channels ", got["channels"])
	for msg in got["inexact"]:
		print("SPREAD inexact ", msg)
	for k in ["errors", "over", "limited"]:
		for r in _dedup(got[k] as Array):
			print("SPREAD %s %s" % [k, SpreadCheck.describe(r)])
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		_write_rows(dir.path_join("spread.tsv"), _pick(rows, inp.rho))
		_write_summary(dir.path_join("spread_summary.tsv"), rows, got, inp)
		print("SPREAD wrote ", dir)
	quit(0 if bool(got["ok"]) else 1)


## 同一 id × 买渠道 × 卖渠道只留一行（数量最大的那行回收率最高或相同）
static func _dedup(rows: Array) -> Array:
	var best := {}
	for r in rows:
		var key := "%s|%s|%s" % [r["id"], r["buy"], r["sell"]]
		if not best.has(key) or float(r["ratio"]) > float(best[key]["ratio"]):
			best[key] = r
	var out := best.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ratio"]) > float(b["ratio"]))
	return out


## 超上限的全留；其余每种买卖渠道组合按回收率留前几行
static func _pick(rows: Array, rho: float) -> Array:
	var out: Array = []
	var per := {}
	for r in _dedup(rows):
		var pair := "%s>%s" % [r["buy"], r["sell"]]
		var n := int(per.get(pair, 0))
		if float(r["ratio"]) > rho or n < KEEP_PER_PAIR:
			out.append(r)
			per[pair] = n + 1
	return out


static func _write_rows(path: String, rows: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("等级\t回收率\t道具\t数量\t买渠道\t实付\t卖渠道\t到手\t可重复\t供给")
	for r in rows:
		f.store_line("%s\t%.4f\t%s\t%s\t%s\t%d\t%s\t%d\t%s\t%s" % [r["grade"], float(r["ratio"]), r["id"], _n(r), r["buy"], int(r["B"]), r["sell"], int(r["S"]),
			"是" if bool(r["repeatable"]) else "否", r["supply"]])


static func _n(r: Dictionary) -> String:
	if int(r["n"]) == SpreadCheck.STACK_BOUND:
		return "上界"
	return "×%d%s" % [int(r["n"]), "（见证）" if bool(r.get("witness", false)) else ""]


static func _write_summary(path: String, rows: Array, got: Dictionary, inp: SpreadCheck.Inputs) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("买渠道\t卖渠道\t行数\t道具数\t最高回收率\t最高那件\t通过\t超标\t等价\t倒挂\t非正买价")
	var acc := {}
	for r in rows:
		var key := "%s\t%s" % [String(r["buy"]), String(r["sell"])]
		if not acc.has(key):
			acc[key] = {"n": 0, "ids": {}, "max": -1.0, "top": "", "g": {}}
		var a: Dictionary = acc[key]
		a["n"] = int(a["n"]) + 1
		a["ids"][r["id"]] = true
		if float(r["ratio"]) > float(a["max"]):
			a["max"] = float(r["ratio"])
			a["top"] = "%s %s" % [r["id"], _n(r)]
		a["g"][r["grade"]] = int(a["g"].get(r["grade"], 0)) + 1
	var keys := acc.keys()
	keys.sort()
	for k in keys:
		var a: Dictionary = acc[k]
		var g: Dictionary = a["g"]
		f.store_line("%s\t%d\t%d\t%.4f\t%s\t%d\t%d\t%d\t%d\t%d" % [k, int(a["n"]), (a["ids"] as Dictionary).size(), float(a["max"]), a["top"],
			int(g.get(SpreadCheck.PASS, 0)), int(g.get(SpreadCheck.OVER, 0)), int(g.get(SpreadCheck.EVEN, 0)), int(g.get(SpreadCheck.INVERT, 0)), int(g.get(SpreadCheck.NON_POSITIVE, 0))])
	f.store_line("")
	f.store_line("上限\t%.2f（craft_rules economy.max_recovery，整数比 1000×S ≤ %d×B）" % [inp.rho, roundi(inp.rho * 1000.0)])
	f.store_line("局内买价折扣\t×%.3f（所有 ShopPriceMult < 1 连乘）" % inp.shop_mult)
	f.store_line("堆叠数量\t%s，另加一行上界（未取整精确比：B = 单价×分母，S = 每件回收的分子；超标时加一行可证超标的数量并实算）" % str(SpreadCheck.STACK_NS))
	f.store_line("上界判不了\t%d 条%s" % [(got["inexact"] as Array).size(), "" if (got["inexact"] as Array).is_empty() else "：" + "；".join(got["inexact"])])
	f.store_line("未覆盖\t%s" % "；".join(got["uncovered"]))
