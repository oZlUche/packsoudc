## P05-3b 第二轮（Codex 168a7dc8f 第 1 条）：局内金银与贵重品共用的 bullion_premium 1.1 → 1.12 前后对照。
## 每套局内规则、每件局内买得到的金银 / 贵重品：
##   main（P04 合并时）：金银 round(V × 1.1)、贵重品按普通货 round(V × 店价倍率 × 讨价)（讨价可以叠到 [method SpreadCheck.best_shop_mult]）
##   a8cf9128f：金银和贵重品都 ceil(V × 1.1)，不吃讨价（金银的取整从四舍五入变成向上取整，这一条前一份简报漏写了）
##   现在：ceil(V × bullion_premium)，规则表里 1.12
## 并列局内回收（floor(定价 × 卖比)）、基地面值回收、局内买进基地卖出的回收率。现价一列用游戏真函数 [method ShopSession.price_for] / [method ShopSession.sell_price_for]
## 用法：godot --headless --path . -s res://tools/p05/bullion_premium.gd -- <输出目录（绝对路径）>
extends SceneTree


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var mult := SpreadCheck.best_shop_mult(RunBuffs.load_all().values())
	var lines: Array[String] = ["局内规则\t道具\t类\t面值 V\tmain 买价（讨价后）\ta8cf9128f 买价\t现在买价\tround 与 ceil 不同\tmain 局内回收\ta8cf9128f 局内回收\t现在局内回收\t基地回收\tmain 回收率\ta8cf9128f 回收率\t现在回收率\t现在判级"]
	var worst := 0.0
	for e in SpreadCheck.load_economies():
		var er := e as EconomyRules
		var ids: Array = ShopSession.candidates(er, items)
		for id in er.bullion_shallow.keys() + er.bullion_deep.keys():
			if items.get_def(StringName(String(id))) != null and not ids.has(StringName(String(id))):
				ids.append(StringName(String(id)))
		for raw in ids:
			var d := items.get_def(StringName(String(raw)))
			if d == null or not (d.is_bullion() or d.is_valuable()):
				continue
			var v := ItemValue.of(d)
			var main_b := roundi(v * 1.1) if d.is_bullion() else maxi(1, roundi(v * er.shop_price_mult * mult))
			var main_list := roundi(v * 1.1) if d.is_bullion() else maxi(1, roundi(v * er.shop_price_mult))
			var a8_b := maxi(1, ceili(v * 1.1 - 0.000001))
			var now_b := ShopSession.price_for(d, er, mult)
			var main_s := floori(main_list * er.shop_sell_ratio)
			var a8_s := floori(a8_b * er.shop_sell_ratio)
			var now_s := ShopSession.sell_price_for(d, null, er)
			var base := MetaState.sell_price_of(ItemInstance.create(d))
			var g := SpreadCheck.grade(now_b, base, 0.9)
			worst = maxf(worst, float(base) / float(now_b))
			lines.append("%s\t%s\t%s\t%d\t%d\t%d\t%d\t%s\t%d\t%d\t%d\t%d\t%.4f\t%.4f\t%.4f\t%s" % [er.id, d.id, "金银" if d.is_bullion() else "贵重品", v, main_b, a8_b, now_b,
				"是" if roundi(v * 1.1) != a8_b else "", main_s, a8_s, now_s, base, float(base) / main_b, float(base) / a8_b, float(base) / now_b, g])
	lines.append("")
	lines.append("说明\t讨价折扣 ×%.3f（所有 ShopPriceMult < 1 连乘）只影响 main 那一列的贵重品；金银从来不吃折扣。局内回收 = floor(不打折定价 × 卖比)。现在最高回收率 %.4f" % [mult, worst])
	print("BULLION rows=%d worst=%.4f" % [lines.size() - 3, worst])
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(dir.path_join("bullion_premium.tsv"), FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		print("BULLION wrote ", dir)
	quit(0 if worst <= 0.9 else 1)
