## P05-2 经济闭环：每张铁匠配方用真实服务各走一圈，看同起终点上有没有只增不减的圈。
## 走法（全部是真实的 Market / Smithy / Alchemy / MetaState 调用，期望值另行手算对照）：
##   L1 买料→造→卖       料全能在固定摊买到才走；资金净额
##   L2 买料→造→炼       资金换尘的比率
##   L3 尘补料→造→卖     要先真料造过一次（dust_open）；资金和尘一增一减
##   L4 尘补料→造→炼     尘的净额
## 炼化按两种折损各走一遍：起始折损、协会节点里最低的折损（满声望）。
## 一增一减的不直接下结论：取「资金→尘」最好的比率乘「尘→资金」最好的比率，大于 1 就是借反向兑换绕出来的只增不减。
##
## 用法：godot --headless --path . --script res://tools/p05/economy_loops.gd -- <输出目录>
## 输出：loops.tsv、rates.tsv。退出码：0 写好且没有只增不减；1 有只增不减的圈或手算对不上；2 写不了
extends SceneTree

const Ledger := preload("res://tests/run/p05_ledger.gd")

var items: ItemDatabase
var mrules: MarketRules
var ratio := 0.5
var bad := 0


func _init() -> void:
	call_deferred("_main")


func _meta() -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.facility_levels[Smithy.ID] = 3
	m.facility_levels[Market.ID] = mrules.slots_per_level.size()
	m.funds = 1000000
	m.dust = 100000
	return m


## 能买到这件的固定摊（最高集市级），没有返回 null
func _stall_for(meta: MetaState, id: StringName) -> StallDef:
	for st in Market.stalls():
		if st.fixed and Market.catalogue(mrules, items, st, Market.level(meta)).has(id):
			return st
	return null


## 一张配方每一行买什么：[[def_id, 件数, 摊位], ...]；有一行买不到返回 {"missing": 行}
func _shopping(meta: MetaState, rec: SmithRecipeDef) -> Dictionary:
	var out: Array = []
	for key in rec.inputs:
		var id := StringName(String(key))
		var st := _stall_for(meta, id)
		if st == null:
			return {"missing": String(id)}
		out.append([id, int(rec.inputs[key]), st])
	for slot in rec.slots():
		var best: ItemDef = null
		var best_st: StallDef = null
		for id in items.ids():
			var d := items.get_def(id)
			if not SmithRecipeDef.slot_fits(slot, d):
				continue
			var st := _stall_for(meta, d.id)
			if st == null:
				continue
			if best == null or Market.price_of(mrules, d) < Market.price_of(mrules, best):
				best = d
				best_st = st
		if best == null:
			return {"missing": "%s>=%d" % [slot["material"], slot["min"]]}
		out.append([best.id, int(slot["count"]), best_st])
	return {"list": out}


func _buy(meta: MetaState, list: Array) -> bool:
	for row in list:
		for i in int(row[1]):
			if Market.buy_listed(meta, mrules, items, row[2] as StallDef, row[0] as StringName) == null:
				return false
	return true


## 手算：买料总价（价值 × 倍率，四舍五入，至少 1）
func _hand_buy(list: Array) -> int:
	var total := 0
	for row in list:
		var v := ItemValue.of(items.get_def(row[0] as StringName))
		total += maxi(1, roundi(float(v) * mrules.price_mult)) * int(row[1])
	return total


func _dust_all(rec: SmithRecipeDef, ar: AlchemyRules) -> Dictionary:
	var dust := {}
	for key in Smithy.line_keys(rec):
		if key.begins_with("slot:"):
			var i := int(key.substr(5))
			if Alchemy.slot_dustable(rec.slots()[i], ar):
				dust[key] = int(rec.slots()[i]["count"])
		elif Alchemy.input_dustable(items.get_def(StringName(key)), ar):
			dust[key] = int(rec.inputs[StringName(key)] if rec.inputs.has(StringName(key)) else rec.inputs[key])
	return dust


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("用法：-- <输出目录>")
		quit(2)
		return
	var dir := args[0]
	DirAccess.make_dir_recursive_absolute(dir)
	var c := TestSupport.load_content("free_mode", ["faiths"])
	items = c.items
	mrules = Market.load_rules()
	ratio = GameFlow.load_meta_rules().sell_ratio
	var base_rules := Alchemy.load_rules()
	var best_rules := base_rules.duplicate() as AlchemyRules
	var f := Commissions.faction(base_rules.faction)
	if f != null:
		for n in Commissions.nodes_of(f):
			if String(n.get("effect", "")) == "alchemy_loss":
				best_rules.loss = minf(best_rules.loss, float(n.get("value", best_rules.loss)))
	var rows: Array[String] = ["recipe\toutput\tbuyable\tbuy_cost\thand_buy\tfunds\tsell\tL1_funds\tL1_verdict\tloss\tL2_dust\tL2_funds\tL3_funds\tL3_dust\tL4_funds\tL4_dust\tL4_verdict\tnote"]
	var best_f2d := 0.0     # 一块钱最多换几点尘
	var best_f2d_at := ""
	var best_d2f := 0.0     # 一点尘最多换几块钱
	var best_d2f_at := ""
	for rec in SmithRecipeDef.load_all():
		var out_def := items.get_def(rec.output)
		if out_def == null:
			continue
		for ar in [base_rules, best_rules]:
			var meta := _meta()
			if rec.tech != &"":
				meta.tech_levels[String(rec.tech)] = rec.tech_level
			var shop := _shopping(meta, rec)
			var note := ""
			var cells := {"buyable": "否", "buy_cost": "", "hand_buy": "", "L1_funds": "", "L1_verdict": "", "L2_dust": "", "L2_funds": "",
				"L3_funds": "", "L3_dust": "", "L4_funds": "", "L4_dust": "", "L4_verdict": ""}
			if shop.has("missing"):
				note = "买不到 %s（只能探索）" % shop["missing"]
			else:
				var list: Array = shop["list"]
				cells["buyable"] = "是"
				cells["hand_buy"] = str(_hand_buy(list))
				# L1
				var s0 := Ledger.snapshot(meta)
				if not _buy(meta, list):
					note = "买料失败"
				else:
					var s1 := Ledger.snapshot(meta)
					cells["buy_cost"] = str(int(s0["funds"]) - int(s1["funds"]))
					if cells["buy_cost"] != cells["hand_buy"]:
						bad += 1
						note += "买价和手算不符；"
					var made := Smithy.forge(meta, rec, items)
					if made == null:
						note += "造不出：%s；" % Smithy.can_forge(meta, rec, items)
					else:
						var got := meta.sell_item(made.uid, ratio)
						var hand_sell := floori(float(ItemValue.of(out_def)) * ratio) if not (out_def.is_valuable() or out_def.is_bullion()) else ItemValue.of(out_def)
						if got != hand_sell:
							bad += 1
							note += "卖价 %d 和手算 %d 不符；" % [got, hand_sell]
						var d1 := Ledger.diff(s0, Ledger.snapshot(meta))
						cells["L1_funds"] = str(int(d1["funds"]))
						cells["L1_verdict"] = Ledger.verdict(d1)
						if cells["L1_verdict"] == Ledger.GROW:
							bad += 1
						# L2
						var s2 := Ledger.snapshot(meta)
						_buy(meta, list)
						var made2 := Smithy.forge(meta, rec, items)
						if made2 != null:
							Alchemy.dissolve(meta, [made2.uid], ar, items)
							var d2 := Ledger.diff(s2, Ledger.snapshot(meta))
							cells["L2_dust"] = str(int(d2["dust"]))
							cells["L2_funds"] = str(int(d2["funds"]))
							if int(d2["funds"]) < 0 and int(d2["dust"]) > 0:
								var r := float(d2["dust"]) / float(-int(d2["funds"]))
								if r > best_f2d:
									best_f2d = r
									best_f2d_at = "%s（折损 %.2f）" % [rec.id, ar.loss]
			# L3 / L4：尘补料（真料造过一次以后才开）
			meta.mark_forged(rec.id)
			var dust := _dust_all(rec, ar)
			if dust.is_empty():
				note += "没有能用尘补的行；"
			else:
				var need_buy: Array = []
				if shop.has("list"):
					for row in shop["list"]:
						need_buy.append(row)
				var s3 := Ledger.snapshot(meta)
				var ok := true
				# 尘补不了的行要真料：从固定摊买
				var keys := Smithy.line_keys(rec)
				var lacking := false
				for key in keys:
					if not dust.has(key):
						lacking = true
				if lacking:
					if shop.has("missing"):
						ok = false
						note += "尘补不了的行买不到；"
					else:
						ok = _buy_undustable(meta, rec, shop["list"], dust)
				if ok:
					var m3 := Smithy.forge(meta, rec, items, dust)
					if m3 == null:
						note += "尘造不出：%s；" % Smithy.can_forge(meta, rec, items, dust)
					else:
						meta.sell_item(m3.uid, ratio)
						var d3 := Ledger.diff(s3, Ledger.snapshot(meta))
						cells["L3_funds"] = str(int(d3["funds"]))
						cells["L3_dust"] = str(int(d3["dust"]))
						if int(d3["dust"]) < 0 and int(d3["funds"]) > 0:
							var r3 := float(d3["funds"]) / float(-int(d3["dust"]))
							if r3 > best_d2f:
								best_d2f = r3
								best_d2f_at = "%s" % rec.id
						var s4 := Ledger.snapshot(meta)
						if lacking:
							_buy_undustable(meta, rec, shop["list"], dust)
						var m4 := Smithy.forge(meta, rec, items, dust)
						if m4 != null:
							Alchemy.dissolve(meta, [m4.uid], ar, items)
							var d4 := Ledger.diff(s4, Ledger.snapshot(meta))
							cells["L4_funds"] = str(int(d4["funds"]))
							cells["L4_dust"] = str(int(d4["dust"]))
							cells["L4_verdict"] = Ledger.verdict(d4)
							if cells["L4_verdict"] == Ledger.GROW:
								bad += 1
			rows.append("\t".join([rec.id, rec.output, cells["buyable"], cells["buy_cost"], cells["hand_buy"], str(rec.funds), str(floori(float(ItemValue.of(out_def)) * ratio)),
				cells["L1_funds"], cells["L1_verdict"], "%.2f" % ar.loss, cells["L2_dust"], cells["L2_funds"], cells["L3_funds"], cells["L3_dust"],
				cells["L4_funds"], cells["L4_dust"], cells["L4_verdict"], note]))
	# 单件「买→炼」：固定摊每件货买一件、炼掉（最小返还：每件至少 1 点尘）
	var single: Array[String] = ["id\tprice\tdust_base\tdust_best\trate_best"]
	var probe := _meta()
	var seen := {}
	for st in Market.stalls():
		if not st.fixed:
			continue
		for id in Market.catalogue(mrules, items, st, Market.level(probe)):
			if seen.has(id):
				continue
			seen[id] = true
			var row := [String(id), "", "", "", ""]
			for k in 2:
				var ar2: AlchemyRules = base_rules if k == 0 else best_rules
				var m := _meta()
				var s0 := Ledger.snapshot(m)
				var inst := Market.buy_listed(m, mrules, items, st, id)
				if inst == null:
					continue
				if Alchemy.dissolve(m, [inst.uid], ar2, items)["count"] == 0:
					continue
				var d := Ledger.diff(s0, Ledger.snapshot(m))
				row[1] = str(-int(d["funds"]))
				row[2 + k] = str(int(d["dust"]))
				if int(d["funds"]) < 0:
					var r := float(d["dust"]) / float(-int(d["funds"]))
					row[4] = "%.4f" % r
					if r > best_f2d:
						best_f2d = r
						best_f2d_at = "买 %s 直接炼（折损 %.2f）" % [id, ar2.loss]
			if row[1] != "":
				single.append("\t".join(row))
	var product := best_f2d * best_d2f
	var rates: Array[String] = ["what\tvalue\tat",
		"funds_to_dust_best\t%.4f\t%s" % [best_f2d, best_f2d_at],
		"dust_to_funds_best\t%.4f\t%s" % [best_d2f, best_d2f_at],
		"round_trip\t%.4f\t%s" % [product, "大于 1 = 借反向兑换只增不减" if product > 1.0 else "不大于 1，绕一圈不增"]]
	if product > 1.0:
		bad += 1
	for pair in [["loops.tsv", rows], ["rates.tsv", rates], ["buy_dissolve.tsv", single]]:
		var fh := FileAccess.open(dir.path_join(String(pair[0])), FileAccess.WRITE)
		if fh == null:
			printerr("写不了 %s" % pair[0])
			quit(2)
			return
		fh.store_string("\n".join(pair[1] as Array[String]) + "\n")
		fh.close()
	print("经济闭环：%d 行，问题 %d；资金→尘 %.4f，尘→资金 %.4f，乘积 %.4f" % [rows.size() - 1, bad, best_f2d, best_d2f, product])
	quit(1 if bad > 0 else 0)


## 尘补不了的那几行照 shop 清单买真料（清单的顺序 = 先 inputs 再 slots）
func _buy_undustable(meta: MetaState, rec: SmithRecipeDef, list: Array, dust: Dictionary) -> bool:
	var keys := Smithy.line_keys(rec)
	var want: Array = []
	var i := 0
	for key in rec.inputs:
		if not dust.has(String(key)):
			want.append(list[i])
		i += 1
	var slots := rec.slots()
	for s in slots.size():
		if not dust.has("slot:%d" % s):
			want.append(list[i])
		i += 1
	if keys.is_empty():
		return true
	return _buy(meta, want)
