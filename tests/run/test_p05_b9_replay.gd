## P05-7 B9（main docs/collaboration/qa/未解决区/QA-Process-Coverage.md#b9-decision，Codex 裁定）：标准制作同一份成功确认只成交一次。
## 旧确认再到（同一会话连交、成功后没看到提示就退出再读档、换档、同槽重建）一律不成交、什么也不动；
## 玩家主动重新报价再确认，同配方同价也照常再做一次。报价带配方（同价的另一张配方不能借用）；空报价不授权；
## 写盘失败撤回后条件没变，同一份报价可以重试，重试成功后再交又不行
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SWORD := &"smith_shortsword"
const STAFF := &"smith_magic_staff"
const TWIN := &"smith_shortsword_b9twin"


static func _flow(c: TestSupport.Content, prefix: String, keep: bool) -> GameFlow:
	var f := S.flow(c, prefix, 0.0, null, keep)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.tech_defs = GameFlow.load_techs()
	if keep:
		f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules, f.tech_defs)     # 新进程读同一档（科技表一起读，设施等级照档）
	return f


static func _add(f: GameFlow, id: StringName, n: int) -> void:
	for i in n:
		var inst := ItemInstance.create(f.items.get_def(id), 0)
		inst.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(inst, true)


static func _count(f: GameFlow, id: StringName) -> int:
	return f.meta.warehouse.items().filter(func(i) -> bool: return String((i as ItemInstance).def.id) == String(id)).size()


## 账：金、尘、制作次数、产物件数、矿、板、仓库总件数
static func _snap(f: GameFlow, out_id: StringName) -> Array:
	return [f.meta.funds, f.meta.dust, f.meta.craft_ops, _count(f, out_id), _count(f, &"iron_ore"), _count(f, &"hardwood_plank"), f.meta.warehouse.item_count()]


static func _disk(f: GameFlow) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(f.meta_path)


static func _quote(f: GameFlow, id: StringName, mode: String) -> String:
	return StandardCraft.quote_key(StandardCraft.plan(f.meta, SmithRecipeDef.find(f.smith_recipes, id), mode, f.items))


## 三种做法各两次的料：全尘不放料；全真料 2 套（矿 2、板 1）；混料只放矿（板用尘补）
static func _stock(f: GameFlow, mode: String) -> void:
	match mode:
		StandardCraft.MODE_REAL:
			_add(f, &"iron_ore", 4)
			_add(f, &"hardwood_plank", 2)
		StandardCraft.MODE_MIXED:
			_add(f, &"iron_ore", 4)


static func run_same_save_and_reload(t: TestCase) -> void:
	t.begin("P05-7 B9 · 全尘 / 全真料 / 混料：同一份确认只成交一次（同会话再交、成功后没看提示就退出再读档都不动）；重新报价主动确认，同价再做一次")
	var c := P00._route_content()
	var sword := SmithRecipeDef.find(SmithRecipeDef.load_all(), SWORD)
	for mode in [StandardCraft.MODE_DUST, StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED]:
		var prefix := "p05_b9_%s" % mode
		ItemInstance.reset_uid_counter()
		var f := _flow(c, prefix, false)
		f.meta.funds = 1000
		f.meta.dust = 1000
		_stock(f, mode)
		t.check(f.save_meta(), "%s：初始档落盘" % mode)
		var p := StandardCraft.plan(f.meta, sword, mode, f.items)
		t.eq(String(p["why"]), "", "%s：能做" % mode)
		var cost := int(p["dust_cost"])
		# 期望（独立于实现）：每做一把扣工钱 40、尘 cost；全真料每把扣矿 2 板 1，混料每把扣矿 2，全尘不碰料
		var ore_each := 0 if mode == StandardCraft.MODE_DUST else 2
		var plank_each := 1 if mode == StandardCraft.MODE_REAL else 0
		var ore0 := _count(f, &"iron_ore")
		var plank0 := _count(f, &"hardwood_plank")
		var items0 := f.meta.warehouse.item_count()
		var want := func(n: int) -> Array:
			return [1000 - n * sword.funds, 1000 - n * cost, n, n, ore0 - n * ore_each, plank0 - n * plank_each, items0 + n * (1 - ore_each - plank_each)]
		var q1 := StandardCraft.quote_key(p)
		t.eq(f.standard_craft(SWORD, mode, q1), "", "%s：第一次确认，做成" % mode)
		t.eq(_snap(f, &"shortsword"), want.call(1), "%s：扣一次、一把" % mode)
		var disk1 := _disk(f)
		t.eq(f.standard_craft(SWORD, mode, q1), UiText.t("craft.quote_changed"), "%s：同一会话再交同一份确认：报价已刷新，不成交" % mode)
		t.eq([_snap(f, &"shortsword"), _disk(f)], [want.call(1), disk1], "%s：同会话再交：账和磁盘都不动" % mode)
		# 成功后、看到提示前退出：新进程读同一档，把原确认原样交上来
		var g := _flow(c, prefix, true)
		t.eq(_snap(g, &"shortsword"), want.call(1), "%s：读回：一次一把" % mode)
		t.eq(g.standard_craft(SWORD, mode, q1), UiText.t("process.expired"), "%s：读档后交原确认：报价过期" % mode)
		t.eq([_snap(g, &"shortsword"), _disk(g)], [want.call(1), disk1], "%s：读档后再交：账和磁盘都不动" % mode)
		var q2 := _quote(g, SWORD, mode)
		t.check(q2 != q1, "%s：重新报价是新的一份" % mode)
		t.eq(g.standard_craft(SWORD, mode, q2), "", "%s：重新报价、主动确认：同价再做一次" % mode)
		t.eq(_snap(g, &"shortsword"), want.call(2), "%s：两次、两把" % mode)
		var disk2 := _disk(g)
		t.eq(g.standard_craft(SWORD, mode, q2), UiText.t("craft.quote_changed"), "%s：第二份确认再交：不成交" % mode)
		t.eq([_snap(g, &"shortsword"), _disk(g)], [want.call(2), disk2], "%s：账和磁盘都不动" % mode)
		var disk := MetaSave.read(c.items, g.meta_path, g.meta_rules, g.tech_defs)
		t.eq([disk.funds, disk.dust, disk.craft_ops], [1000 - 2 * sword.funds, 1000 - 2 * cost, 2], "%s：磁盘上也是两次" % mode)
		S.cleanup(prefix)


static func run_qa_sample(t: TestCase) -> void:
	t.begin("P05-7 B9 · 检验线原样例：魔法杖全尘（金尘各 1000、法杖术 1）第一次 970/980；新进程重交原确认仍 970/980、一次一件；重新报价确认才到 940/960、两次两件")
	var c := P00._route_content()
	var prefix := "p05_b9_qa"
	ItemInstance.reset_uid_counter()
	var f := _flow(c, prefix, false)
	f.meta.funds = 1000
	f.meta.dust = 1000
	f.meta.tech_levels["staffcraft"] = 1
	t.check(f.save_meta(), "初始档")
	var q := _quote(f, STAFF, StandardCraft.MODE_DUST)
	t.eq(f.standard_craft(STAFF, StandardCraft.MODE_DUST, q), "", "第一次：做成")
	var row := func(m: MetaState) -> Array:
		return [m.funds, m.dust, m.craft_ops, m.warehouse.item_count()]
	t.eq(row.call(f.meta), [970, 980, 1, 1], "第一次：970 / 980、一次一件")
	var replay := _flow(c, prefix, true)     # 落盘后从这里分两份：一份重交原确认、一份重新报价
	t.eq(replay.standard_craft(STAFF, StandardCraft.MODE_DUST, q), UiText.t("process.expired"), "重交原确认：报价过期")
	t.eq(row.call(MetaSave.read(c.items, replay.meta_path, replay.meta_rules, replay.tech_defs)), [970, 980, 1, 1], "重交原确认：磁盘仍 970 / 980、一次一件")
	var renew := _flow(c, prefix, true)
	t.eq(renew.standard_craft(STAFF, StandardCraft.MODE_DUST, _quote(renew, STAFF, StandardCraft.MODE_DUST)), "", "重新报价确认：做成")
	t.eq(row.call(MetaSave.read(c.items, renew.meta_path, renew.meta_rules, renew.tech_defs)), [940, 960, 2, 2], "重新报价确认：940 / 960、两次两件")
	S.cleanup(prefix)


static func run_same_price_other_recipe(t: TestCase) -> void:
	t.begin("P05-7 B9 · 同价异方：另一张配方的报价除配方外处处相同（同产物、同料、同工钱、同尘），也借不来；各自报价各自成交")
	var c := P00._route_content()
	var keep := StandardCraft.rules()
	var rr := keep.duplicate(true)
	var sword := SmithRecipeDef.find(SmithRecipeDef.load_all(), SWORD)
	var twin := sword.duplicate(true) as SmithRecipeDef
	twin.id = TWIN
	(StandardCraft.tier_row(c.items.get_def(sword.output).rarity, rr)["recipes"] as Array).append(String(TWIN))
	StandardCraft.set_rules_for_test(rr)
	var prefix := "p05_b9_twin"
	ItemInstance.reset_uid_counter()
	var f := _flow(c, prefix, false)
	f.smith_recipes.append(twin)
	f.meta.funds = 1000
	f.meta.dust = 1000
	var pa := StandardCraft.plan(f.meta, sword, StandardCraft.MODE_DUST, f.items)
	var pb := StandardCraft.plan(f.meta, twin, StandardCraft.MODE_DUST, f.items)
	t.eq([String(pa["why"]), String(pb["why"])], ["", ""], "两张都能做")
	var qa := StandardCraft.quote_key(pa)
	var qb := StandardCraft.quote_key(pb)
	var a_parts := qa.split("|")
	var b_parts := qb.split("|")
	t.eq([a_parts.slice(1), a_parts[0], b_parts[0]], [b_parts.slice(1), String(SWORD), String(TWIN)], "两份报价只差配方那一段")
	var before := _snap(f, &"shortsword")
	t.eq(f.standard_craft(TWIN, StandardCraft.MODE_DUST, qa), UiText.t("craft.quote_changed"), "拿短剑的报价去做另一张：不成交")
	t.eq(_snap(f, &"shortsword"), before, "账不动")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_DUST, qa), "", "短剑的报价做短剑：做成")
	t.eq(f.standard_craft(TWIN, StandardCraft.MODE_DUST, _quote(f, TWIN, StandardCraft.MODE_DUST)), "", "另一张重新报价：做成")
	t.eq(_snap(f, &"shortsword").slice(2, 4), [2, 2], "两次、两把")
	StandardCraft.set_rules_for_test(keep)
	S.cleanup(prefix)


static func run_switch_and_rebuild(t: TestCase) -> void:
	t.begin("P05-7 B9 · 换档：档 1 的报价在档 2、1→2→1、档 1 删掉同槽重建后都过期，零变化、磁盘不动；重新报价照常")
	var c := P00._route_content()
	var slots := SaveSlots.new("user://test_p05_b9_slots")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	var fresh := func(n: int) -> void:
		ItemInstance.reset_uid_counter()
		var m := GameFlow.new_meta(c.meta_rules)
		m.funds = 1000
		m.dust = 1000
		slots.ensure_dir(n)
		t.eq(MetaSave.write(m, slots.meta_path(n)), OK, "写好存档位 %d" % n)
	fresh.call(1)
	fresh.call(2)
	var f := S.flow(c, "p05_b9_slots")
	f.smith_recipes = SmithRecipeDef.load_all()
	f.slots = slots
	f.use_slot(1)
	var q := _quote(f, SWORD, StandardCraft.MODE_DUST)
	for back in [2, 1]:
		f.load_slot(back)
		var before := _snap(f, &"shortsword")
		var disk := FileAccess.get_file_as_bytes(slots.meta_path(back))
		t.eq(f.standard_craft(SWORD, StandardCraft.MODE_DUST, q), UiText.t("process.expired"), "切到档 %d 交档 1 读档时的报价：过期" % back)
		t.eq([_snap(f, &"shortsword"), FileAccess.get_file_as_bytes(slots.meta_path(back))], [before, disk], "档 %d 零变化、磁盘不动" % back)
	var q1 := _quote(f, SWORD, StandardCraft.MODE_DUST)
	f.load_slot(2)
	slots.remove(1)
	fresh.call(1)     # 同一个槽位删掉重建，内容一模一样
	f.load_slot(1)
	var before1 := _snap(f, &"shortsword")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_DUST, q1), UiText.t("process.expired"), "同槽重建后交重建前的报价：过期")
	t.eq(_snap(f, &"shortsword"), before1, "重建的档零变化")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_DUST, _quote(f, SWORD, StandardCraft.MODE_DUST)), "", "重新报价：做成")
	t.eq(_snap(f, &"shortsword").slice(2, 4), [1, 1], "一次一把")
	t.eq(int(MetaSave.read(c.items, slots.meta_path(2), c.meta_rules).craft_ops), 0, "档 2 磁盘始终没做")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	S.cleanup("p05_b9_slots")


static func run_failed_save_retry(t: TestCase) -> void:
	t.begin("P05-7 B9 · 写盘失败：全部回到旧态、报价不变；条件没变用同一份报价重试做成一次；之后再交同一份不成交")
	var c := P00._route_content()
	var prefix := "p05_b9_fail"
	ItemInstance.reset_uid_counter()
	var f := _flow(c, prefix, false)
	f.meta.funds = 1000
	f.meta.dust = 1000
	_stock(f, StandardCraft.MODE_MIXED)
	t.check(f.save_meta(), "初始档")
	var q := _quote(f, SWORD, StandardCraft.MODE_MIXED)
	var before := _snap(f, &"shortsword")
	var disk0 := _disk(f)
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局外档写入")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_MIXED, q), UiText.t("craft.save_failed"), "写不进去：撤回")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.eq([_snap(f, &"shortsword"), _disk(f)], [before, disk0], "账和磁盘回到提交前")
	t.eq(_quote(f, SWORD, StandardCraft.MODE_MIXED), q, "撤回后报价和提交前一样（还是这次读档）")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_MIXED, q), "", "同一份报价重试：做成")
	var after := _snap(f, &"shortsword")
	t.eq(after.slice(2, 5), [1, 1, 2], "一次一把，扣矿 2")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_MIXED, q), UiText.t("craft.quote_changed"), "做成后再交同一份：不成交")
	t.eq(_snap(f, &"shortsword"), after, "账不动")
	S.cleanup(prefix)


static func run_empty_quote(t: TestCase) -> void:
	t.begin("P05-7 B9 · 空报价不授权：做得了也不成交（报价已刷新），做不了照样给原因；都什么也不动")
	var c := P00._route_content()
	var prefix := "p05_b9_empty"
	ItemInstance.reset_uid_counter()
	var f := _flow(c, prefix, false)
	f.meta.funds = 1000
	f.meta.dust = 1000
	var before := _snap(f, &"shortsword")
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_DUST), UiText.t("craft.quote_changed"), "做得了、不带报价：不成交")
	t.eq(_snap(f, &"shortsword"), before, "账不动")
	f.meta.funds = 0
	t.eq(f.standard_craft(SWORD, StandardCraft.MODE_DUST), UiText.t("smithy.no_funds"), "做不了、不带报价：给原因")
	t.eq(f.meta.craft_ops, 0, "没做")
	S.cleanup(prefix)
