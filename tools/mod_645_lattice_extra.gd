## MOD-645 格阵附加点之间的连边顺序和实际通行（只读：不改生成器、规模、路网、随机序列与章节配置，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_645_lattice_extra.gd -- --table[=<文件>]
## 真实沙漏章节（大档）形状上，对照例 × 种子 × 声明顺序 × 入口（原入口 / 两遍铺点再连边的隔离副本），按坐标对齐。
## 退出 0 = 现配置不用附加点互连且两入口一致；副本除「重复格」（谁占格本就看先后）外交换顺序后边集不变；随机流与原配置不变。
extends CliTool


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args()).opts
	var cfg := Mod645Cases.real_config()
	var gen := HourglassMapGenerator.new()
	var base := gen.shape(cfg)
	var res := Mod645Survey.all(base, cfg)
	var text := Mod645Report.table(res)
	var bad := Mod645Survey.order_changes(res, Mod645Probe.TWO_PASS, ["dup_cell"]) + Mod645Survey.entry_gaps(res, ["real"])
	for x in base.extras:
		for lc in x.get("links", []):
			for y in base.extras:
				bad += 1 if int(y["row"]) == int(x["row"]) and int(y["col"]) == int(lc) else 0
	for r in res:
		bad += 0 if r["rng_same"] and r["untouched"] else 1
	print("原入口交换后边集变化 %d / %d，副本 %d（其中重复格 %d），两入口同序不同 %d" % [
		Mod645Survey.order_changes(res, Mod645Probe.ORIGINAL), res.size(), Mod645Survey.order_changes(res, Mod645Probe.TWO_PASS),
		Mod645Survey.order_changes(res, Mod645Probe.TWO_PASS) - Mod645Survey.order_changes(res, Mod645Probe.TWO_PASS, ["dup_cell"]),
		Mod645Survey.entry_gaps(res)])
	if opts.has("table"):
		var path := String(opts["table"])
		if path == "" or path == "true":
			print(text)
		else:
			write_text(path, text)
	finish(0 if bad == 0 else 1)
