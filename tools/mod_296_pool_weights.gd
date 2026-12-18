## MOD-296：全部真实奖励池在深度 0 / 0.5 / 1、难度 0 / 12 下的候选数、同物合计、概率最高的一件，与原 probabilities / draw（20 抽、下一随机值）对账；
## 再把药品池深度 0.5 难度 12 逐行拆开。
##
##     godot --headless --path . --script res://tools/mod_296_pool_weights.gd -- --out [out.md]
extends SceneTree


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode", [])
	var pools := RewardPool.load_all()
	var ids: Array = pools.keys()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	var lines: PackedStringArray = ["# MOD-296 主题奖励池资格与有放回抽取", "", "free_mode 道具库与章节。理论概率 = 归一化权重。工具：`tools/mod_296_pool_weights.gd`。", "",
		"| 池 | 深度 | 难度 | 行 | 合格行 | 件 | 概率最高 | 概率 | 20 抽同原 | 下一随机值同 | 对账 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var n := 0
	for pid in ids:
		var p: RewardPool = pools[pid]
		for d in [0.0, 0.5, 1.0]:
			for lv in [0, 12]:
				n += 1
				var ex := Mod296Pool.explain(p, c.items, c.chapter.id, d, lv)
				var ok_rows := 0
				for r in ex["rows"]:
					if String(r["why"]) == "":
						ok_rows += 1
				var best := ""
				var bp := 0.0
				for k in ex["items"]:
					if float(ex["items"][k]["p"]) > bp:
						bp = float(ex["items"][k]["p"])
						best = k
				var g := RandomNumberGenerator.new()
				g.seed = n * 31 + 7
				var dr := Mod296Pool.draws(p, c.items, c.chapter.id, d, lv, g, 20)
				var draw_same := not (dr["diff"] as Array).any(func(x): return String(x["what"]) == "draw")
				var next_same := not (dr["diff"] as Array).any(func(x): return String(x["what"]) == "next")
				lines.append("| %s | %.1f | %d | %d | %d | %d | %s | %.3f | %s | %s | %s |" % [String(pid), d, lv, (ex["rows"] as Array).size(), ok_rows, (ex["items"] as Dictionary).size(),
					best if best != "" else "—", bp, "是" if draw_same else "否", "是" if next_same else "否", "无差" if bool(ex["ok"]) and bool(dr["ok"]) else "有差"])
	lines.append_array(["", "## medicine · 深度 0.5 · 难度 12 逐行", "", "| 行 | 件 | 稀有度 | 基础 | 最浅 | 放宽 | 深度倍率 | 难度倍率 | 倾斜 | 权重 | 原 weight_of | 不合格 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"])
	var med := Mod296Pool.explain(pools[&"medicine"], c.items, c.chapter.id, 0.5, 12)
	for r in med["rows"]:
		lines.append("| %d | %s | %d | %.2f | %.2f | %.3f | %.3f | %.3f | %.3f | %.4f | %.4f | %s |" % [int(r["i"]), String(r["item"]), int(r["rarity"]), float(r["base"]), float(r["min_depth"]),
			float(r["relax"]), float(r["deep"]), float(r["hard"]), float(r["tilt"]), float(r["weight"]), float(r["orig"]), String(r["why"]) if String(r["why"]) != "" else "—"])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
