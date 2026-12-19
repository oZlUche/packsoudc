## MOD-378：离开节点的遗留物品日志与回访实物。真内容 free_mode；离开走真 RunState.step_to 一次，回访与再离开用按点暂存模块自己的入口
extends RefCounted

const X := preload("res://core/run/mod_378/mod378_left.gd")

static var _c: TestSupport.Content = null


static func _content() -> TestSupport.Content:
	if _c == null:
		_c = TestSupport.load_content("free_mode", ["loadouts"])
	return _c


static func _db() -> ItemDatabase:
	return _content().items


static func _kit() -> Array[StringName]:
	for l in _content().loadouts:
		if l.id == &"standard":
			return l.items
	return _content().loadouts[0].items


## 出生点 + 一个邻点
static func _run() -> Dictionary:
	var c := _content()
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, _kit())
		if s == null or s.map.entry_ids.is_empty():
			continue
		var entry := int(s.map.entry_ids[0])
		var near := s.map.neighbors(entry)
		if near.is_empty() or not s.pick_spawn(entry):
			continue
		return {"run": s, "entry": entry, "next": int(near[0]), "seed": seed_}
	return {}


## 按条件找第一件定义
static func _find(pred: Callable) -> ItemDef:
	var ids := _db().all_ids()
	ids.sort()
	for id in ids:
		var d := _db().get_def(id)
		if d != null and d.shape != null and not d.is_ticket() and pred.call(d):
			return d
	return null


static func _inst(d: ItemDef, uid: int) -> ItemInstance:
	var i := ItemInstance.create(d)
	i.uid = uid
	return i


static func _common() -> ItemDef:
	return _find(func(d: ItemDef): return d.rarity == 0 and d.wear == null and not d.stackable)


static func _r1() -> ItemDef:
	return _find(func(d: ItemDef): return d.rarity == 1 and d.wear == null and not d.stackable)


static func _r2() -> ItemDef:
	return _find(func(d: ItemDef): return d.rarity == 2 and d.wear == null and not d.stackable)


static func _stackable() -> ItemDef:
	return _find(func(d: ItemDef): return d.stackable)


## 碎了降档的：表里有就用，没有复制一件 rarity 2 的带耐久定义改成降一档
static func _wear_drop() -> ItemDef:
	var d := _find(func(x: ItemDef): return x.wear != null and x.wear.broken_rarity_drop > 0 and x.rarity >= 2)
	if d != null:
		return d
	var w := _find(func(x: ItemDef): return x.wear != null)
	var copy := w.duplicate() as ItemDef
	copy.id = &"mod378_wear_drop"
	copy.rarity = 2
	copy.wear = w.wear.duplicate() as WearProfile
	copy.wear.broken_rarity_drop = 1
	return copy


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原句照出；未知键留；存读回")
	var items := [_inst(_common(), 9001)]
	var off := X.look(items, null, {Mod378Config.KEY: false})
	t.check(String(off["why"]) == "off" and String(off["host"]) == StorageWarning.describe(items) and not off.has("tally"), "关：只出原句，没有明细")
	t.eq(String(X.look(items, null, {Mod378Config.KEY: "yes"})["why"]), "invalid", "写成字符串：只停明细")
	t.eq(String(X.look(items, null, {})["why"]), "", "缺省开")
	var cfg := Mod378Config.from({Mod378Config.KEY: false, "z": 2})
	t.eq(cfg.unknown, {"z": 2}, "未知键原样留")
	t.eq(Mod378Run.restore(JSON.parse_string(JSON.stringify(Mod378Run.save(cfg)))).why(), "off", "存读回：关")
	t.eq(Mod378Run.restore({}).why(), "", "旧档没这块：开")


static func run_empty(t: TestCase) -> void:
	t.begin("空地面：原句 0 件 0 币，重建逐字相同，没有分歧")
	var l := X.look([])
	t.check(bool(l["same"]) and String(l["host"]) == "0 件，值 0 币", "空清单：%s" % l["host"])
	t.eq((l["gaps"] as Array).size(), 0, "空清单没有分歧")


static func run_same_name(t: TestCase) -> void:
	t.begin("同名多件：实例各算一件，标价相加；稀有度 1 / 2 边界")
	var a := _common()
	var r1 := _r1()
	var r2 := _r2()
	var items := [_inst(a, 9101), _inst(a, 9102), _inst(a, 9103), _inst(r1, 9104), _inst(r2, 9105)]
	var l := X.look(items)
	var tl: Dictionary = l["tally"]
	t.check(bool(l["same"]), "重建与原句逐字相同：%s" % l["host"])
	t.eq(int(tl["instances"]), 5, "实例 5")
	t.eq(int(tl["host_value"]), ItemValue.of(a) * 3 + ItemValue.of(r1) + ItemValue.of(r2), "标价合计 = 3×同名 + 两件")
	t.eq(int(tl["host_rare"]), 1, "稀有以上只算 rarity ≥ 2 那件（rarity 1 不算）")
	t.eq((l["gaps"] as Array).size(), 0, "无堆叠 / 碎裂：原句即实物")
	t.eq(l["uids"], [9101, 9102, 9103, 9104, 9105], "UID 全列")


static func run_stack(t: TestCase) -> void:
	t.begin("堆叠：原句件数按实例、值按定义一份；实物堆内数量与实例价值另列")
	var s := _stackable()
	if s == null:
		t.skip("表里没有可堆叠道具")
		return
	var i := _inst(s, 9201)
	i.set_stack(4)
	var l := X.look([i, _inst(_common(), 9202)])
	var tl: Dictionary = l["tally"]
	t.check(bool(l["same"]), "重建仍与原句逐字相同")
	t.eq(int(tl["instances"]), 2, "原句：2 件")
	t.eq(int(tl["units"]), 5, "实物：堆内 4 + 1 = 5 个")
	t.eq(int(tl["inst_value"]) - int(tl["host_value"]), ItemValue.of(s) * 3, "原句少算了堆里另外 3 个的标价")
	t.check("stack_units" in l["gaps"] and "value_by_def" in l["gaps"], "分歧：%s" % str(l["gaps"]))


static func run_broken(t: TestCase) -> void:
	t.begin("破损：原句按定义标价与定义稀有度；实物价值按碎裂比例、稀有按降档；可售价另列")
	var d := _wear_drop()
	var i := _inst(d, 9301)
	i.state[WearProfile.CHARGES_KEY] = 0
	t.check(i.is_broken(), "这件碎了")
	var rules := (_run()["run"] as RunState).economy
	var l := X.look([i], rules)
	var tl: Dictionary = l["tally"]
	var r: Dictionary = (tl["rows"] as Array)[0]
	t.check(bool(l["same"]), "重建与原句逐字相同：%s" % l["host"])
	t.eq(int(tl["host_value"]), ItemValue.of(d), "原句：定义标价")
	t.eq(int(tl["inst_value"]), ItemValue.of_instance(i), "实物：碎裂打折后")
	t.check(int(tl["inst_value"]) < int(tl["host_value"]), "碎了的实物比原句少")
	t.eq(int(tl["host_rare"]), 1, "原句仍算稀有以上")
	t.eq(int(tl["inst_rare"]), 0, "实物降一档后不算")
	t.eq(int(r["sell"]), ShopSession.sell_price_for(d, i, rules), "可售价 = 局内卖店价（碎裂打折、出售比例）")
	t.check("value_by_def" in l["gaps"] and "rare_by_def" in l["gaps"], "分歧：%s" % str(l["gaps"]))


static func run_state_value(t: TestCase) -> void:
	t.begin("实例定价（state.value）：原句按定义，实物按实例")
	var d := _common()
	var i := _inst(d, 9401)
	i.state["value"] = 77
	var l := X.look([i])
	t.eq(int(l["tally"]["inst_value"]), 77, "实物 77")
	t.eq(int(l["tally"]["host_value"]), ItemValue.of(d), "原句定义标价")


static func run_no_def(t: TestCase) -> void:
	t.begin("缺定义（构造样例）：原句算进件数、不算价值；只读不动归属")
	var i := ItemInstance.new()
	i.uid = 9501
	var items := [i, _inst(_common(), 9502)]
	var l := X.look(items)
	t.check(bool(l["same"]), "重建与原句逐字相同：%s" % l["host"])
	t.eq(int(l["tally"]["no_def"]), 1, "缺定义 1 件")
	t.check("no_def_counted" in l["gaps"], "分歧列出 no_def_counted")
	t.eq(items.size(), 2, "清单没被动")


static func run_leave_revisit(t: TestCase) -> void:
	t.begin("真离开 → 回访 → 拿走一部分 → 再离开：日志那批与按点清单逐件对上，归属不变")
	var g := _run()
	if g.is_empty():
		t.check(false, "找不到出生点有邻点的种子")
		return
	var run: RunState = g["run"]
	var entry := int(g["entry"])
	var ns := NodeStorageModule.of(run)
	t.not_null(ns, "按点暂存装着")
	run.storage.clear()
	var a := _common()
	var r2 := _r2()
	var put := [_inst(a, 9601), _inst(a, 9602), _inst(r2, 9603)]
	for x in put:
		run.storage.admit(x)
	var drops: Array = []
	var backs: Array = []
	ns.dropped.connect(func(id: int, items: Array): drops.append([id, items.duplicate(), StorageWarning.describe(items)]))
	ns.restored.connect(func(id: int, items: Array): backs.append([id, items.duplicate()]))
	t.check(run.step_to(int(g["next"])), "真走一步")
	t.eq(drops.size(), 1, "离开出生点：发一次 dropped")
	var l1 := X.look(ns.stored_at(entry), run.economy)
	t.check(int(drops[0][0]) == entry and String(drops[0][2]) == String(l1["mine"]), "日志那句 = 按点清单独立重建：%s" % l1["mine"])
	t.eq(l1["uids"], [9601, 9602, 9603], "UID 全部留在出生点")
	t.eq(run.storage.item_count(), 0, "地上清空")
	# 回访：模块自己的入口
	ns._on_arrived(entry, false)
	t.eq(backs.size(), 1, "回到出生点：发一次 restored")
	t.eq(X.uids(run.storage.items()), [9601, 9602, 9603], "回到地上的就是那三件")
	t.check(not ns.nodes.has(entry), "点上清单清空（东西回到地上）")
	# 拿走一件再离开
	var taken := run.storage.items()[0] as ItemInstance
	run.storage.remove(taken.uid)
	ns._on_leaving(entry)
	var l2 := X.look(ns.stored_at(entry), run.economy)
	t.eq(drops.size(), 2, "再离开：第二次 dropped")
	t.check(String(drops[1][2]) == String(l2["mine"]), "第二句 = 剩下两件的重建：%s" % l2["mine"])
	t.eq(int(l2["tally"]["instances"]), 2, "拿走的那件不算")
	t.check(not (taken.uid in l2["uids"]), "拿走的 UID 不在点上")
	var before := X.census(ns, run.economy)
	X.census(ns, run.economy)
	t.eq(X.uids(ns.stored_at(entry)), l2["uids"], "统计两遍，点上清单不变（只读）")
	t.eq((before[entry] as Dictionary)["host"], l2["host"], "统计结果稳定")


static func run_never_arrived(t: TestCase) -> void:
	t.begin("同点连离两次中间不回地面（模块暂停后恢复等）：日志只写这一批，点上是累计")
	var g := _run()
	var run: RunState = g["run"]
	var ns := NodeStorageModule.of(run)
	run.storage.clear()
	var node := 4242
	run.storage.admit(_inst(_common(), 9701))
	ns._on_leaving(node)
	var lines: Array = []
	ns.dropped.connect(func(_id: int, items: Array): lines.append(StorageWarning.describe(items)))
	run.storage.admit(_inst(_r2(), 9702))
	ns._on_leaving(node)
	var all := X.look(ns.stored_at(node))
	t.eq(int(all["tally"]["instances"]), 2, "点上累计 2 件")
	t.check(lines.size() == 1 and String(lines[0]).begins_with("1 件"), "日志那句只写新离开的 1 件：%s" % str(lines))


static func run_roundtrip(t: TestCase) -> void:
	t.begin("跨节点读档：两轮隔离存读，按点 UID、件数、堆内数量、实例价值不漂")
	var g := _run()
	var run: RunState = g["run"]
	var ns := NodeStorageModule.of(run)
	run.storage.clear()
	var s := _stackable()
	var i1 := _inst(s if s != null else _common(), 9801)
	if s != null:
		i1.set_stack(3)
	var d := _find(func(x: ItemDef): return x.wear != null)     # 表里的真定义（不往共享物品库里加东西）
	var i2 := _inst(d, 9802)
	i2.state[WearProfile.CHARGES_KEY] = 0
	for x in [i1, i2]:
		run.storage.admit(x)
	ns._on_leaving(111)
	run.storage.admit(_inst(_r2(), 9803))
	ns._on_leaving(222)
	var rt := X.roundtrip(ns, _db(), run.economy)
	t.check(bool(rt["ok"]), "两轮存读无漂移：%s" % str(rt["drift"]))
	var nodes: Array = rt["nodes"]
	nodes.sort()
	t.eq(nodes, [111, 222], "两个点都在")
	t.eq(X.uids(ns.stored_at(111)), [9801, 9802], "原模块没被动")
