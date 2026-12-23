## P05-3c · D1 切换对照（Codex 答复：切换前按全部受影响配方给出差异，尤其是白绿之外尚未接入真料优势的；会提前取消原收益的按开放范围控制；
## 验证切回不重解释已产出的物品）。只读，不改 affix_rules。
## 每张配方：仓库里放能顶每一行的料，材料格尽量用高一档的（铁匠铺「仅补缺料」原路的品质来源，[method Smithy._material_quality]）；
## 现有配方都没有旧的一类一件格，原路另一处来源是点名件本身带旧品质，所以第一件点名的料记旧品质 1，
## 分别在 quality_mode = legacy / p05 下走原路打一件，比产物的品质、编译加数；再把两件分别放到另一种模式下编译，看有没有被重解释。
## 用法：godot --headless --path . --script res://tools/p05/d1_switch.gd -- <输出目录（绝对路径）>；切回重解释了退出 1
extends SceneTree

const QT := preload("res://tools/p05/quality_trial.gd")

var c: TestSupport.Content


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	c = TestSupport.load_content("free_mode", ["faiths"])
	var keep := ItemAffixes.rules().duplicate(true)
	var lines: Array[String] = ["配方\t成品\t成品稀有度\t标准制作清单\t原路品质来源\tlegacy 品质\tlegacy 编译\tp05 品质\tp05 编译\t切换差额（p05 − legacy）\t切回 legacy 后 p05 件\t切到 p05 后 legacy 件\t结论"]
	var reinterpret := 0
	var lost := 0
	var lost_listed := 0
	for rec in SmithRecipeDef.load_all():
		var r := rec as SmithRecipeDef
		var out_def := c.items.get_def(r.output)
		if out_def == null:
			continue
		var made := {}
		for mode in [ItemAffixes.QUALITY_LEGACY, ItemAffixes.QUALITY_P05]:
			var rules := keep.duplicate(true)
			rules["quality_mode"] = mode
			ItemAffixes.set_rules_for_test(rules)
			var m := _meta(r)
			_stock(m, r)
			if r.material_inputs.is_empty() and not r.inputs.is_empty():
				# 原路另一处品质来源：点名件本身带旧品质（吃掉那把取较高）。第一件点名的料记旧品质 1
				var first := String(r.inputs.keys()[0])
				for v in m.warehouse.items():
					if String((v as ItemInstance).def.id) == first:
						(v as ItemInstance).set_quality(1)
						break
			made[mode] = Smithy.forge(m, r, c.items, {})
		var a: ItemInstance = made[ItemAffixes.QUALITY_LEGACY]
		var b: ItemInstance = made[ItemAffixes.QUALITY_P05]
		var listed := StandardCraft.listed(r, c.items)
		if a == null or b == null:
			lines.append("%s\t%s\t%d\t%s\t-\t打不出\t\t\t\t\t\t\t原路打不出（料或科技不够，见 forge 结论）" % [r.id, r.output, out_def.rarity, "是" if listed else "否"])
			continue
		ItemAffixes.set_rules_for_test(_with(keep, ItemAffixes.QUALITY_LEGACY))
		var na := _numbers(a)
		var nb_back := _numbers(b)     # p05 件在 legacy 下编译
		ItemAffixes.set_rules_for_test(_with(keep, ItemAffixes.QUALITY_P05))
		var nb := _numbers(b)
		var na_new := _numbers(a)     # legacy 件在 p05 下编译
		var back_ok := JSON.stringify(nb_back) == JSON.stringify(nb)     # 同一件换开关编译出的数不变（按件上的标记，不按开关）
		var fwd_ok := JSON.stringify(na_new) == JSON.stringify(na)
		if not back_ok or not fwd_ok:
			reinterpret += 1
		var delta := QT._delta(na, nb)
		var verdict := "无差（原路不出品质）"
		if a.quality() > 0 and delta != "0":
			if listed:
				verdict = "差额由标准制作的真料初始词条替代（白绿已开）"
				lost_listed += 1
			else:
				verdict = "清单外：切换会提前取消原品质收益且没有替代"
				lost += 1
		elif a.quality() > 0:
			verdict = "无差（清单外，按开放范围保留旧品质）" if not listed else "无差"
		lines.append("%s\t%s\t%d\t%s\t%s\t%d\t%s\t%d\t%s\t%s\t%s\t%s\t%s" % [r.id, r.output, out_def.rarity, "是" if listed else "否",
			"高一档材料格" if r.material_inputs.size() > 0 else "点名件带旧品质 1", a.quality(), QT._fmt(na), b.quality(), QT._fmt(nb), delta,
			"不变" if back_ok else "被重解释", "不变" if fwd_ok else "被重解释", verdict])
	ItemAffixes.set_rules_for_test(keep)
	print("D1 recipes=%d lost_unlisted=%d lost_listed=%d reinterpret=%d" % [lines.size() - 1, lost, lost_listed, reinterpret])
	lines.append("")
	lines.append("说明\tlegacy = 铁匠铺原路打出旧品质（编译按品质加数）；p05 = 原路打出新品质（只记打造结果，不加数）。标准制作（白绿）不管开关一律记新品质。")
	lines.append("切回\t新品质件靠 quality_v 标记识别，开关切回 legacy 不会让它加数；旧品质件切到 p05 也保留原倍率（D2 / M0）。")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
		var f := FileAccess.open(dir.path_join("d1_switch.tsv"), FileAccess.WRITE)
		for l in lines:
			f.store_line(l)
		print("D1 wrote ", dir)
	quit(1 if reinterpret > 0 else 0)


## 单独放一块板上编译取主要的数（同 quality_trial.gd 的口径；不实例化那个工具，免得它的 _init 跑起来写文件）
func _numbers(inst: ItemInstance) -> Dictionary:
	var board := GridInventory.new(Vector2i(8, 8), 0, false)
	var copy := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), c.items)
	copy.uid = 1
	copy.state.erase(TempLayers.MARK_KEY)
	if not board.place(copy, Vector2i.ZERO, 0):
		return {}
	var item := BattleCompiler.compile_board(board).item_of(copy.uid)
	if item == null:
		return {}
	var sum := 0.0
	for r in item.rules:
		for e in (r as AbilityRule).effects:
			if e is ApplyStatus:
				sum += (e as ApplyStatus).stacks
			elif e is ShiftAxis:
				sum += absi((e as ShiftAxis).delta)
			elif e is DealDamage:
				sum += (e as DealDamage).amount
			elif e is PrimeNextHit:
				sum += (e as PrimeNextHit).amount
	return {"damage": StatMath.to_float(item.stats.total_of(BattleStats.DAMAGE)),
		"block": StatMath.to_float(item.stats.total_of(BattleStats.BLOCK)),
		"armor": StatMath.to_float(item.stats.total_of(BattleStats.MAX_ARMOR)),
		"crit": StatMath.to_float(item.stats.total_of(BattleStats.CRIT_CHANCE)),
		"rules": sum}


static func _with(r: Dictionary, mode: String) -> Dictionary:
	var out := r.duplicate(true)
	out["quality_mode"] = mode
	return out


## 一切科技、铁匠铺满级、钱够
func _meta(r: SmithRecipeDef) -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.facility_levels[Smithy.ID] = 9
	if r.tech != &"":
		m.tech_levels[String(r.tech)] = r.tech_level
	m.funds = 1000000
	return m


## 点名的放基础件；材料格放能顶这一格、稀有度最高的那种（品质来源），件数照要求
func _stock(m: MetaState, r: SmithRecipeDef) -> void:
	for key in r.inputs:
		for i in int(r.inputs[key]):
			_add(m, StringName(String(key)))
	for slot in r.slots():
		var best: ItemDef = null
		for id in c.items.ids(true):
			var d := c.items.get_def(id)
			if r.inputs.has(d.id) or r.inputs.has(String(d.id)) or not SmithRecipeDef.slot_fits(slot, d) or d.is_valuable():
				continue
			if best == null or d.rarity > best.rarity or (d.rarity == best.rarity and String(d.id) < String(best.id)):
				best = d
		if best != null:
			for i in int(slot["count"]):
				_add(m, best.id)


func _add(m: MetaState, id: StringName) -> void:
	var inst := ItemInstance.create(c.items.get_def(id))
	inst.uid = m.allocate_uid()
	m.warehouse.try_add(inst, true)
