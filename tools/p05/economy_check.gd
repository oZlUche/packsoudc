## P05-3b：跑一遍 [EconomyCheck]，把闭环和 14 张 forge_ 配方逐张结论写成 TSV。
## 用法：godot --headless --path . -s res://tools/p05/economy_check.gd -- <输出目录（绝对路径）>
extends SceneTree


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	var items := TestSupport.load_content("free_mode", ["faiths"]).items
	var inp := EconomyCheck.from_disk(items)
	var t0 := Time.get_ticks_msec()
	var got := EconomyCheck.run(inp)
	var ms := Time.get_ticks_msec() - t0
	var fixed: Dictionary = got["fixed"]
	var loose: Dictionary = got["loose"]
	print("ECON fixed max=%.4f grade=%s routes=%d loops=%d ms=%d" % [float(fixed["max"]), fixed["grade"], int(fixed["routes"]), (fixed["loops"] as Array).size(), ms])
	print("ECON fixed top: ", (fixed["loop"] as Dictionary).get("text", ""))
	print("ECON f2d best: %.4f %s" % [float(fixed["f2d"]["rate"]), fixed["f2d"]["text"]])
	print("ECON loose max=%.4f grade=%s" % [float(loose["max"]), loose["grade"]])
	print("ECON loose top: ", (loose["loop"] as Dictionary).get("text", ""))
	var rows := _top(fixed["loops"] as Array, inp.rho)
	rows.append_array(_top(loose["loops"] as Array, inp.rho).filter(func(l: Dictionary) -> bool: return l["supply"] == EconomyCheck.SUPPLY_LOOSE))
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		_write_loops(dir.path_join("loops.tsv"), rows, inp.rho)
		_write_forge(dir.path_join("forge_recipes.tsv"), inp, fixed["loops"] as Array, loose["loops"] as Array)
		print("ECON wrote ", dir)
	quit(0 if bool(got["ok"]) else 1)


## 超过目标的全部 + 每档前几名
static func _top(loops: Array, rho: float) -> Array:
	var s := loops.duplicate()
	s.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ratio"]) > float(b["ratio"]))
	var seen := {}
	var out: Array = []
	for l in s:
		var key := String(l["text"]).substr(0, 300)
		if seen.has(key):
			continue
		seen[key] = true
		if float(l["ratio"]) > rho + EconomyCheck.EPS or out.size() < 15:
			out.append(l)
	return out


static func _write_loops(path: String, rows: Array, rho: float) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("等级\t回收率\t计价\t供给\t金币净变化\t尘净变化\t用到的配方\t建议先调\t路径")
	for l in rows:
		f.store_line("%s\t%.4f\t%s\t%s\t%.2f\t%.2f\t%s\t%s\t%s" % [EconomyCheck.grade(float(l["ratio"]), rho), float(l["ratio"]), l["by"], l["supply"],
			float(l["net_f"]), float(l["net_d"]), ",".join(l["recipes"]), l["hint"], l["text"]])


## 14 张 forge_ 逐张：能否全买、能否尘补、最好的闭环（无限 / 含有限）
static func _write_forge(path: String, inp: EconomyCheck.Inputs, fixed: Array, loose: Array) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_line("配方\t成品\t成品价值\t卖价\t工钱\t尘补行/总行\t固定摊可买行\t无限闭环最高\t等级\t含散货摊最高\t等级\t借别的配方降本\t用到批量炼化取整\t结论\t最高那条路径")
	var buy := {}
	for st in inp.stalls:
		if (st as StallDef).fixed:
			for id in Market.catalogue(inp.market, inp.items, st, inp.market.slots_per_level.size()):
				buy[String(id)] = true
	for rec in inp.recipes:
		var r := rec as SmithRecipeDef
		if not String(r.id).begins_with("forge_"):
			continue
		var def := inp.items.get_def(r.output)
		var keys := Smithy.line_keys(r)
		var dustable := 0
		var buyable := 0
		for key in keys:
			if Alchemy.line_cost(r, key, inp.items, inp.alchemy) >= 0:
				dustable += 1
			if key.begins_with("slot:"):
				var slot := r.slots()[int(key.substr(5))]
				if buy.keys().any(func(id: String) -> bool: return SmithRecipeDef.slot_fits(slot, inp.items.get_def(StringName(id)))):
					buyable += 1
			elif buy.has(key):
				buyable += 1
		var bf := _best(fixed, String(r.id))
		var bl := _best(loose, String(r.id))
		var sold := MetaState.sell_price_of(ItemInstance.create(def), inp.sell_ratio)
		var gf := EconomyCheck.grade(float(bf.get("ratio", 0.0)), inp.rho) if not bf.is_empty() else "无无风险做法"
		var gl := EconomyCheck.grade(float(bl.get("ratio", 0.0)), inp.rho) if not bl.is_empty() else "无无风险做法"
		var other := (bf.get("recipes", []) as Array).size() > 1
		var batch := String(bf.get("text", "")).contains("件一批")
		var verdict := "保留（无限供给满足目标）"
		if gf == EconomyCheck.OVER:
			verdict = "超标，拟调参数交 Codex 审"
		elif gf == EconomyCheck.EVEN or gf == EconomyCheck.GAIN:
			verdict = "必须修"
		elif gf == "无无风险做法":
			verdict = "保留（必须用探索料，不在无风险账里）"
		if gl == EconomyCheck.EVEN or gl == EconomyCheck.GAIN:
			verdict += "；散货摊有限供给%s" % gl
		f.store_line("%s\t%s\t%d\t%d\t%d\t%d/%d\t%d/%d\t%.4f\t%s\t%.4f\t%s\t%s\t%s\t%s\t%s" % [r.id, r.output, ItemValue.of(def), sold, r.funds, dustable, keys.size(), buyable, keys.size(),
			float(bf.get("ratio", 0.0)), gf, float(bl.get("ratio", 0.0)), gl, "是" if other else "否", "是" if batch else "否", verdict, bf.get("text", bl.get("text", ""))])


## 这张配方自己最高的闭环：用到它、且不借别的 forge_ 配方（别张的套利不算到这张头上）
static func _best(loops: Array, id: String) -> Dictionary:
	var out := {}
	for l in loops:
		var recs: Array = l["recipes"]
		if not recs.has(id) or recs.any(func(x: String) -> bool: return x != id and x.begins_with("forge_")):
			continue
		if out.is_empty() or float(l["ratio"]) > float(out["ratio"]):
			out = l
	return out
