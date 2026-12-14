## P05-3b：散货摊（有限供给）超过上限的闭环 —— 库存、免费补货条件、付费换货的净账。
## 用真的 [method Market.restock] 在满级集市上模拟：每局结束免费换一批（[method GameFlow.after_run_market]），在家花钱换货 40 起每次 +20（局后归零）。
## 对 [EconomyCheck] 散货摊里超过上限的每条闭环（整条算，多件组合一起）：单品出现率（估计边界）、同一批凑齐率、跨批攒齐要几批，
## 算「代表路径」（只吃免费补货）和「模型最大」（每次都恰好有货、不计换货钱）两种净账。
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
	# 超过上限的散货摊闭环：每条记下它要的散货（buy_loose 步，件数）。多件组合整条算：同一批凑齐的概率、跨批攒齐要几批（共同库存，买了能留仓库）
	var combos := {}
	for l in loose.get("loops", []):
		if float(l["ratio"]) <= inp.rho + EconomyCheck.EPS or l["supply"] != EconomyCheck.SUPPLY_LOOSE:
			continue
		var need := {}
		for r in l["routes"]:
			for op in r["ops"]:
				if String(op["op"]) == "buy_loose":
					need[String(op["id"])] = int(need.get(String(op["id"]), 0)) + 1
		var ids := need.keys()
		ids.sort()
		var key := "+".join(ids)
		if not combos.has(key) or float(l["ratio"]) > float(combos[key]["ratio"]):
			combos[key] = {"need": need, "ratio": float(l["ratio"]), "net_f": float(l["net_f"]), "net_d": float(l["net_d"]), "text": l["text"]}
	var all_ids := {}
	for k in combos:
		for id in combos[k]["need"]:
			all_ids[id] = true
	# 模拟：每局结束免费换一批（局后换货价归零），记下每批里有哪几件目标散货（每批同一件至多一件）
	var meta := MetaState.new(GameFlow.load_meta_rules())
	meta.facility_levels[Market.ID] = lv
	var seq: Array = []
	for i in runs:
		meta.market_refreshes = 0
		Market.restock(meta, rules, items, BagPool.standard())
		var got := {}
		for id in all_ids:
			if _has(meta, id):
				got[id] = true
		seq.append(got)
	var lines: Array[String] = ["要的散货（件数）	闭环回收率（模型最大，有限路线）	每做一次净金币	每做一次净尘	散货摊格数	单品每批出现率（估计边界）	同一批凑齐率	跨批攒齐平均批数（共同库存）	代表路径：每批期望净金币	付费换到单品的期望换货钱（解析，按出现率最低那件）	结论	路径"]
	for k in combos:
		var cb: Dictionary = combos[k]
		var need: Dictionary = cb["need"]
		var singles: Array[String] = []
		var p_min := 1.0
		for id in need:
			var hits := seq.filter(func(g: Dictionary) -> bool: return g.has(id)).size()
			var p := float(hits) / float(runs)
			p_min = minf(p_min, p)
			singles.append("%s %.4f" % [id, p])
		var joint := float(seq.filter(func(g: Dictionary) -> bool: return need.keys().all(func(id: Variant) -> bool: return g.has(id)) and need.values().all(func(n: Variant) -> bool: return int(n) <= 1)).size()) / float(runs)
		var span := _collect_span(seq, need)
		var per_batch := float(cb["net_f"]) / span if span > 0.0 else 0.0
		var avg_cost := INF if p_min <= 0.0 else float(rules.refresh_cost) / p_min + float(rules.refresh_step) * (1.0 - p_min) / (p_min * p_min)
		var verdict := "亏（有限路线 %.2f%%，不低于 90%%）" % (float(cb["ratio"]) * 100.0) if float(cb["net_f"]) < 0.0 else "待验"
		var need_txt: Array[String] = []
		for id in need:
			need_txt.append("%s×%d" % [id, int(need[id])])
		lines.append("%s	%.4f	%.2f	%.2f	%d	%s	%.4f	%.1f	%.3f	%.1f	%s	%s" % [", ".join(need_txt), float(cb["ratio"]), float(cb["net_f"]), float(cb["net_d"]),
			rules.slots_at(lv), "；".join(singles), joint, span, per_batch, avg_cost, verdict, cb["text"]])
		print("LOOSE %s ratio=%.4f net_f=%.2f joint=%.4f span=%.1f %s" % [k, float(cb["ratio"]), float(cb["net_f"]), joint, span, verdict])
	if combos.is_empty():
		print("LOOSE 散货摊没有超过上限的闭环")
	lines.append("")
	lines.append("模拟局数\t%d（每局结束免费换一批）" % runs)
	lines.append("集市级数\t%d（%d 格，最后一格从 %d 级起是空包）" % [lv, rules.slots_at(lv), rules.bag_slot_from_level])
	lines.append("换货价\t%d 起每次 +%d，局后归零（GameFlow.after_run_market）" % [rules.refresh_cost, rules.refresh_step])
	lines.append("说明\t模型最大 = 每次都恰好有货、不计换货钱（EconomyCheck 的数），列为有限路线的回收率；单品出现率只是估计边界；多件组合看同一批凑齐率和跨批攒齐要几批（买到的能留仓库）。代表路径每批期望净金币 = 每做一次净金币 ÷ 攒齐平均批数")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(dir.path_join("loose_supply.tsv"), FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		print("LOOSE wrote ", dir)
	quit(0)


## 从序列每个位置起往后数，攒齐 [param need] 要几批（每批每件至多一件）；取平均。序列到头攒不齐的起点不算
static func _collect_span(seq: Array, need: Dictionary) -> float:
	var total := 0.0
	var count := 0
	var step := maxi(1, int(seq.size() / 500.0))
	for start in range(0, seq.size(), step):
		var have := {}
		for i in range(start, seq.size()):
			for id in need:
				if (seq[i] as Dictionary).has(id):
					have[id] = int(have.get(id, 0)) + 1
			if need.keys().all(func(id: Variant) -> bool: return int(have.get(id, 0)) >= int(need[id])):
				total += float(i - start + 1)
				count += 1
				break
	return total / float(count) if count > 0 else -1.0


static func _has(meta: MetaState, id: String) -> bool:
	for s in meta.market_stock:
		if String(s.get("id", "")) == id and not bool(s.get("sold", false)):
			return true
	return false
