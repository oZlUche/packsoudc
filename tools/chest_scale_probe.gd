## CHEST-01：秤盘箱和同档普通宝箱各开 200 次，比里面的东西值多少（单件按最多 20000 算，免得一件神话盖过全部）
extends SceneTree
const N := 200
func _init() -> void:
	var f := NodeTrial.new_flow("user://probe_chest")
	var per: Array[float] = []
	for id in f.items.all_ids():
		var d: ItemDef = f.items.get_def(id)
		if ItemWeight.of(d) > 0 and d.rarity <= 1 and ItemValue.of(d) > 0:
			per.append(float(ItemValue.of(d)) / ItemWeight.of(d))
	per.sort()
	@warning_ignore("integer_division")
	print("每点重量的价值 普通/精良：中位 %.1f 下四分位 %.1f" % [per[per.size() / 2], per[per.size() / 4]])
	@warning_ignore("integer_division")
	var mid := N / 2
	@warning_ignore("integer_division")
	var high := N * 9 / 10
	for r in 5:
		var line := "档 %d" % r
		for k in ["", "scale_chest"]:
			var vals: Array[int] = []
			var n := 0
			for i in N:
				NodeTrial.enter(f, {"kind": "chest", "temper": k, "rarity": r, "items": "knife", "seed": i + 1})
				var node := f.run.map.get_node(NodeTrial.TARGET)
				if k != "":
					ChestTemper.put(node, "paid", true)
				f.open_chest()
				var v := 0
				for id in f.run.events.current_search.found:
					v += mini(ItemValue.of(f.items.get_def(StringName(String(id)))), 20000)
					n += 1
				vals.append(v)
			vals.sort()
			var sum := 0
			for v in vals: sum += v
			line += " | %s 均 %d 中位 %d 九成 %d 最高 %d 件 %.1f" % ["秤盘" if k != "" else "普通", roundi(float(sum) / N), vals[mid], vals[high], vals[-1], n / float(N)]
		print(line)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	quit()
