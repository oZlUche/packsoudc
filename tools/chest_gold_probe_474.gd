## 474：宝箱各档平均出几件金、红（按 standard 规则与宝箱自己的档权重、深度 0.5、危险 0，每档 3000 个箱子）；`--w=50,30,15,4,0.35,0.08` 换一张权重试）。只打印
extends CliTool


func run() -> void:
	var items := ItemDatabase.new()
	items.load_dir()
	var nr := ContentPaths.load_asset("node_rules", "standard") as NodeRules
	var cr := nr.chest
	var sr := nr.search.duplicate() as SearchRules
	var excl: Array[StringName] = sr.exclude_tags.duplicate()
	excl.erase(&"treasure")
	sr.exclude_tags = excl
	if not cr.item_rarity_weights.is_empty():
		sr.rarity_weights = cr.item_rarity_weights.duplicate()     # 和 [method NodeEvents._open_chest] 一样
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if opts.has("w"):
		var arr: Array[float] = []
		for x in String(opts["w"]).split(","):
			arr.append(float(x))
		sr.rarity_weights = arr
	var rng := RandomNumberGenerator.new()
	rng.seed = 474
	var md := "| 宝箱档 | 件数 | 下限 | 金/箱 | 其中珍宝 | 红/箱 |\n|---|---|---|---|---|---|\n"
	for r in 6:
		var span := cr.item_range(r)
		var f := cr.floor_of(r)
		var gold := 0
		var gold_t := 0
		var red := 0
		for i in 3000:
			var n := rng.randi_range(span.x, maxi(span.x, span.y))
			sr.items_per_search = Vector2i(n, n)
			var row: Array[int] = []
			if f > 0:
				for k in n:
					row.append(f)
			for id in SearchSession.draw_items(sr, items, 0.5, 0, rng, -1, row):
				var d := items.get_def(id)
				if d.rarity == 4:
					gold += 1
					if d.has_tag(&"treasure"):
						gold_t += 1
				elif d.rarity >= 5:
					red += 1
		md += "| %d | %d–%d | %d | %.2f | %.2f | %.2f |\n" % [r, span.x, span.y, f, gold / 3000.0, gold_t / 3000.0, red / 3000.0]
	print(md)
	finish(0)
