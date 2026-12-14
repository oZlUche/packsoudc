## P05-3b：散货摊（有限供给）超过上限的闭环 —— 库存、免费补货条件、付费换货的净账。
## 用真的 [method Market.restock] 在满级集市上模拟：每局结束免费换一批（[method GameFlow.after_run_market]），在家花钱换货 40 起每次 +20（局后归零）。
## 对 [EconomyCheck] 散货摊里超过上限的每条闭环，先约成整批（[LooseBatch]：带系数、带件数），再看单品出现率（估计边界）、同批上限、
## 同一批凑齐率、跨批攒齐要几批（含没攒齐的起点），净额按整批算（Codex 49a9235cb）。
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
	# 超过上限的散货摊闭环：约成整批（LooseBatch.whole：每条路线整数次、炼化批量的倍数），要的散货带件数；同一组需求（带件数）留回收率最高的
	var combos := {}
	var skipped: Array[String] = []
	for l in loose.get("loops", []):
		if float(l["ratio"]) <= inp.rho + EconomyCheck.EPS or l["supply"] != EconomyCheck.SUPPLY_LOOSE:
			continue
		var w := LooseBatch.whole(l)
		if int(w["scale"]) < 0:
			skipped.append(String(l["text"]))
			continue
		var key := LooseBatch.need_key(w["need"])
		if not combos.has(key) or float(l["ratio"]) > float(combos[key]["ratio"]):
			combos[key] = {"whole": w, "ratio": float(l["ratio"]), "text": l["text"]}
	var all_ids := {}
	for k in combos:
		for id in combos[k]["whole"]["need"]:
			all_ids[id] = true
	# 模拟：每局结束免费换一批（局后换货价归零），记下每批里每件目标散货有几件
	var meta := MetaState.new(GameFlow.load_meta_rules())
	meta.facility_levels[Market.ID] = lv
	var seq: Array = []
	for i in runs:
		meta.market_refreshes = 0
		Market.restock(meta, rules, items, BagPool.standard())
		var got := {}
		for id in all_ids:
			var c := _count(meta, id)
			if c > 0:
				got[id] = c
		seq.append(got)
	var step := maxi(1, int(runs / 500.0))
	var lines: Array[String] = ["要的散货（整批件数）	整批路线次数	闭环回收率（有限路线）	整批实付金币	整批实付尘	整批回收金币	整批回收尘	整批净金币	整批净尘	散货摊格数	单品每批出现率（估计边界）	同批最多见过几件	同一批凑齐率	跨批起点	攒齐	未攒齐（序列到头）	攒齐平均批数（已攒齐的起点）	最长批数	解析下界（max 件数÷每批期望件数）	每批期望净金币（整批净额÷较大的批数）	结论	路径"]
	for k in combos:
		var cb: Dictionary = combos[k]
		var w: Dictionary = cb["whole"]
		var need: Dictionary = w["need"]
		var singles: Array[String] = []
		var caps: Array[String] = []
		var lower := 0.0
		for id in need:
			var hits := seq.filter(func(g: Dictionary) -> bool: return g.has(id)).size()
			var copies := 0
			for g in seq:
				copies += int((g as Dictionary).get(id, 0))
			lower = maxf(lower, float(need[id]) * float(runs) / float(copies) if copies > 0 else INF)
			singles.append("%s %.4f" % [id, float(hits) / float(runs)])
			caps.append("%s %d" % [id, LooseBatch.batch_max(seq, id)])
		var joint := LooseBatch.joint_rate(seq, need)
		var col := LooseBatch.collect(seq, need, step)
		var mean := float(col["mean"])
		var per_batch := float(w["net_f"]) / maxf(mean, lower) if maxf(mean, lower) > 0.0 else 0.0
		var verdict := ""
		if float(w["net_f"]) < 0.0 and float(w["net_d"]) <= 0.0:
			verdict = "亏（有限路线 %.2f%%，不低于 90%%；整批净 %.0f 金币）" % [float(cb["ratio"]) * 100.0, float(w["net_f"])]
		else:
			verdict = "待验"
		if int(col["done"]) == 0:
			verdict += "；%d 局里一次都没攒齐，样本不足" % runs
		elif int(col["unfinished"]) > 0:
			verdict += "；%d 个起点到序列末尾没攒齐，平均批数偏小" % int(col["unfinished"])
		lines.append("%s	%s	%.4f	%d	%d	%.0f	%.0f	%.0f	%.0f	%d	%s	%s	%.4f	%d	%d	%d	%s	%d	%s	%s	%s	%s" % [LooseBatch.need_key(need), "/".join((w["runs"] as Array).map(func(x: Variant) -> String: return str(x))),
			float(cb["ratio"]), int(w["in_f"]), int(w["in_d"]), float(w["out_f"]), float(w["out_d"]), float(w["net_f"]), float(w["net_d"]),
			rules.slots_at(lv), "；".join(singles), "；".join(caps), joint, int(col["starts"]), int(col["done"]), int(col["unfinished"]),
			"%.1f" % mean if mean > 0.0 else "—", int(col["max"]), "%.1f" % lower, "%.3f" % per_batch, verdict, cb["text"]])
		print("LOOSE %s runs=%s ratio=%.4f net_f=%.0f joint=%.4f done=%d/%d mean=%.1f %s" % [k, str(w["runs"]), float(cb["ratio"]), float(w["net_f"]), joint, int(col["done"]), int(col["starts"]), mean, verdict])
	for t in skipped:
		lines.append("约不成整批（倍数分母超过 %d）	%s" % [LooseBatch.MAX_SCALE, t])
		print("LOOSE 约不成整批 ", t)
	if combos.is_empty():
		print("LOOSE 散货摊没有超过上限的闭环")
	lines.append("")
	lines.append("模拟局数\t%d（每局结束免费换一批）" % runs)
	lines.append("集市级数\t%d（%d 格，最后一格从 %d 级起是空包）" % [lv, rules.slots_at(lv), rules.bag_slot_from_level])
	lines.append("换货价\t%d 起每次 +%d，局后归零（GameFlow.after_run_market）" % [rules.refresh_cost, rules.refresh_step])
	lines.append("说明\t回收率 = EconomyCheck 的有限路线（每次都恰好有货、不计换货钱）。整批 = 各路线按倍数约成最小整数次（炼化批量的倍数），要的散货带件数、净额都按整批；单品出现率只是估计边界；跨批攒齐按共同库存（一批里有几件买几件，买到的留仓库），每 %d 批取一个起点，列出攒齐与未攒齐的起点数" % step)
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(dir.path_join("loose_supply.tsv"), FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		print("LOOSE wrote ", dir)
	quit(0)


## 这批货里这件有几格（没卖掉的）
static func _count(meta: MetaState, id: String) -> int:
	var n := 0
	for s in meta.market_stock:
		if String(s.get("id", "")) == id and not bool(s.get("sold", false)):
			n += 1
	return n
