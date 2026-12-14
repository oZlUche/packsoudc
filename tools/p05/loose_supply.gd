## P05-3b：散货摊（有限供给）超过上限的闭环 —— 库存、免费补货条件、付费换货的净账。
## 用真的 [method Market.restock] / [method Market.refresh] 在满级集市上模拟：每局结束免费换一批（[method GameFlow.after_run_market]），
## 在家花钱换货 40 起每次 +20（局后归零）。对 [EconomyCheck] 散货摊里超过上限的每条闭环，统计那件散货多久出现一次、
## 为等它平均要花多少换货钱，算「代表路径」（只吃免费补货）和「模型最大」（每次都恰好有货、不计换货钱）两种净账。
## 用法：godot --headless --path . -s res://tools/p05/loose_supply.gd -- <输出目录（绝对路径）> [模拟局数，默认 2000]
extends SceneTree


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	var runs := int(args[1]) if args.size() > 1 else 2000
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var inp := EconomyCheck.from_disk(items)
	var loose: Dictionary = EconomyCheck.run(inp)["loose"]
	var rules := Market.load_rules()
	var lv := rules.slots_per_level.size()
	# 超过上限的散货摊闭环：每条记下它用到的散货（buy_loose 步）
	var targets := {}
	for l in loose.get("loops", []):
		if float(l["ratio"]) <= inp.rho + EconomyCheck.EPS or l["supply"] != EconomyCheck.SUPPLY_LOOSE:
			continue
		for r in l["routes"]:
			for op in r["ops"]:
				if String(op["op"]) == "buy_loose":
					var id := String(op["id"])
					if not targets.has(id) or float(l["ratio"]) > float(targets[id]["ratio"]):
						targets[id] = {"ratio": float(l["ratio"]), "net_f": float(l["net_f"]), "net_d": float(l["net_d"]), "text": l["text"]}
	# 模拟：每局结束免费换一批（局后换货价归零），数每件散货出现的批数 → 每批出现率 p；
	# 免费那批没有、在家一直付费换到有：第 j 次（从 0 数）要 refresh_cost + j × refresh_step，付它的概率 (1-p)^j → 期望 = cost/p + step × (1-p)/p²（解析，不截断）
	var meta := MetaState.new(GameFlow.load_meta_rules())
	meta.facility_levels[Market.ID] = lv
	var free_hits := {}
	for id in targets:
		free_hits[id] = 0
	for i in runs:
		meta.market_refreshes = 0
		Market.restock(meta, rules, items, BagPool.standard())
		for id in targets:
			if _has(meta, id):
				free_hits[id] = int(free_hits[id]) + 1
	var lines: Array[String] = ["散货\t闭环回收率（模型最大）\t每件闭环净金币\t每件闭环净尘\t散货摊格数\t每批同一件至多\t免费补货（每局一次）出现率\t代表路径：每局期望可做件数\t代表路径：每局期望净金币\t付费换到它的期望换货钱（解析）\t付费路径：每件净金币\t结论\t路径"]
	for id in targets:
		var t: Dictionary = targets[id]
		var p := float(free_hits[id]) / float(runs)
		var avg_cost := INF if p <= 0.0 else float(rules.refresh_cost) / p + float(rules.refresh_step) * (1.0 - p) / (p * p)
		var paid_net := float(t["net_f"]) - avg_cost
		var verdict := "亏" if float(t["net_f"]) < 0.0 and paid_net < 0.0 else "待验"
		lines.append("%s\t%.4f\t%.2f\t%.2f\t%d\t1\t%.4f\t%.4f\t%.2f\t%.1f\t%.2f\t%s\t%s" % [id, float(t["ratio"]), float(t["net_f"]), float(t["net_d"]),
			rules.slots_at(lv), p, p, p * float(t["net_f"]), avg_cost, paid_net, verdict, t["text"]])
		print("LOOSE %s ratio=%.4f net_f=%.2f free_rate=%.4f avg_paid_refresh=%.1f paid_net=%.2f %s" % [id, float(t["ratio"]), float(t["net_f"]), p, avg_cost, paid_net, verdict])
	if targets.is_empty():
		print("LOOSE 散货摊没有超过上限的闭环")
	lines.append("")
	lines.append("模拟局数\t%d" % runs)
	lines.append("集市级数\t%d（%d 格，最后一格从 %d 级起是空包）" % [lv, rules.slots_at(lv), rules.bag_slot_from_level])
	lines.append("换货价\t%d 起每次 +%d，局后归零（GameFlow.after_run_market）" % [rules.refresh_cost, rules.refresh_step])
	lines.append("说明\t模型最大 = 每次都恰好有货、不计换货钱（EconomyCheck 的数）；代表路径 = 只吃每局一次免费补货；付费路径 = 免费那批没有就在家一直换到有（期望换货钱 = 起价/p + 步长×(1-p)/p²）")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(dir.path_join("loose_supply.tsv"), FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		print("LOOSE wrote ", dir)
	quit(0)


static func _has(meta: MetaState, id: String) -> bool:
	for s in meta.market_stock:
		if String(s.get("id", "")) == id and not bool(s.get("sold", false)):
			return true
	return false
