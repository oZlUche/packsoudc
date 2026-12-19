## MOD-374：食材仓批量烤制与满仓退回。照原 Roast.roast_pantry，只在营地副本上烤；真物品库，局外存档自造
extends RefCounted

const R := preload("res://core/run/roast.gd")
const X := preload("res://core/run/mod_374/mod374_pantry.gd")

static var _db: ItemDatabase = null


static func _items() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
		var gold := (_db.get_def(&"game_meat") as ItemDef).duplicate() as ItemDef
		gold.id = &"mod374_gold_meat"
		gold.rarity = 4
		gold.blessed_of = &"game_meat"     # 表里按原件查「肉」
		_db.register(gold)
	return _db


static func _meta() -> MetaState:
	return MetaState.new()


static func _put(m: MetaState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(_items().get_def(id))
	inst.uid = m.allocate_uid()
	m.canteen.store.try_add(inst, true)
	return inst


## 普通仓库塞到只剩 [param free] 格
static func _fill(m: MetaState, free: int) -> void:
	var filler: ItemDef = null
	for id in _items().all_ids():
		var d := _items().get_def(id)
		if d.shape != null and d.shape.cells.size() == 1 and not Canteen.is_ingredient(d) and not d.is_ticket() and not d.is_bag:
			filler = d
			break
	var page := m.warehouse.page(0)
	var total := page.size.x * page.size.y
	for i in total - free:
		var inst := ItemInstance.create(filler)
		inst.uid = m.allocate_uid()
		m.warehouse.try_add(inst, false)


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口在副本上烤；原件不动；未知键留；存读回一致")
	var m := _meta()
	_put(m, &"game_meat")
	var off := X.look(m, _items(), {Mod374Config.KEY: false})
	t.check(String(off["why"]) == "off" and int((off["got"] as Dictionary).get(&"roast_meat_0", 0)) == 1 and bool(off["source_same"]), "关：副本上照烤，原件不动")
	t.eq(String(X.look(m, _items(), {Mod374Config.KEY: 1})["why"]), "invalid", "写成数字：只停明细")
	var cfg := Mod374Config.from({Mod374Config.KEY: false, "z": 1})
	t.eq(cfg.unknown, {"z": 1}, "未知键原样留")
	t.eq(Mod374Run.restore(JSON.parse_string(JSON.stringify(Mod374Run.save(cfg)))).why(), "off", "存读回：关")


static func run_tiers(t: TestCase) -> void:
	t.begin("五档原料各一件 + 器官 + 同名多件：逐件转化成对应档成品，器官留着；编号每件一个；原件不动")
	var m := _meta()
	var raws := [&"game_meat", &"prime_game_meat", &"vulture_breast", &"vulture_breast_nature", &"mod374_gold_meat", &"game_meat", &"game_meat"]
	var u: Array = []
	for id in raws:
		u.append(_put(m, id).uid)
	var organ := _put(m, &"wolf_heart")
	var l := X.look(m, _items())
	t.check(bool(l["source_same"]), "原件（存档文本）不变")
	t.check(bool(l["cmp"]["ok"]), "原入口与独立推算逐件一致")
	var done: Dictionary = l["done"]
	t.eq(done["got"], {&"roast_meat_0": 3, &"roast_meat_1": 1, &"roast_meat_2": 1, &"roast_meat_3": 1, &"roast_meat_4": 1}, "白 3、绿、蓝、紫、金各 1")
	t.eq(int(done["gone"]), 7, "七件生肉离开食材仓")
	t.eq((done["new_in_wh"] as Dictionary).size(), 7, "普通仓库实收 7 件")
	t.eq([int(done["uids_used"]), int(done["wasted_uids"])], [7, 0], "编号用 7 个，没有空耗")
	var org: Dictionary = (done["fate"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == organ.uid)[0]
	t.check(String(org["fate"]) == "kept" and not bool(org["moved"]), "器官不算生肉，原位留着")
	var cp: MetaState = l["copy"]
	t.eq(X.pantry_rows(cp).size(), 1, "副本食材仓只剩器官")
	t.eq(X.pantry_rows(m).size(), 8, "原件食材仓 8 件都还在")


static func run_full(t: TestCase) -> void:
	t.begin("只够放一件：第一件转化，第二件放回、后面不烤；编号空耗一个；全满：一件不烤；放回的位置")
	var m := _meta()
	var a := _put(m, &"game_meat")
	var b := _put(m, &"prime_game_meat")
	var c := _put(m, &"vulture_breast")
	_fill(m, 1)
	var l := X.look(m, _items())
	var rows: Array = l["cmp"]["rows"]
	t.eq(rows.map(func(r: Dictionary) -> String: return String(r["want"])), ["converted", "stopped_full", "after_stop"], "独立推算：转化、满仓停、后面不烤")
	t.eq(rows.map(func(r: Dictionary) -> String: return String(r["fate"])), ["converted", "kept", "kept"], "原入口：第一件转化，其余留着")
	t.check(bool(l["cmp"]["ok"]), "两边一致")
	var done: Dictionary = l["done"]
	t.eq(done["got"], {&"roast_meat_0": 1}, "只烤出一件")
	t.eq([int(done["uids_used"]), int(done["wasted_uids"])], [2, 1], "差异：满仓那件也取了编号，空耗一个")
	var moved: Array = (done["fate"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == b.uid)
	t.eq(String(moved[0]["fate"]), "kept", "放回的那件还在食材仓（同一 UID）")
	t.check(not bool((done["fate"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == c.uid)[0]["moved"]), "后面没烤的原位不动")
	t.check(true if a != null else false, "（第一件 uid %d）" % a.uid)
	var m2 := _meta()
	_put(m2, &"game_meat")
	_fill(m2, 0)
	var l2 := X.look(m2, _items())
	t.eq(l2["done"]["got"], {}, "全满：一件不烤")
	t.eq(int(l2["done"]["wasted_uids"]), 1, "差异：全满也空耗一个编号")


static func run_put_back_spot(t: TestCase) -> void:
	t.begin("放回位置：满仓那件拿走后 try_add 找第一处空位，原先之前有空格时会换位置")
	var m := _meta()
	var a := _put(m, &"meat_scrap")
	var b := _put(m, &"game_meat")
	m.canteen.store.remove(a.uid)     # 前面腾出一格
	_fill(m, 0)
	var before: Dictionary = X.pantry_rows(m)[b.uid]
	var l := X.look(m, _items())
	var f: Dictionary = (l["done"]["fate"] as Array)[0]
	var after: Dictionary = X.pantry_rows(l["copy"])[b.uid]
	t.check(String(f["fate"]) == "kept", "满仓：生肉留在食材仓")
	t.check(bool(f["moved"]) == (after["origin"] != before["origin"] or int(after["rot"]) != int(before["rot"])), "放回位置 %s → %s（换位 %s）" % [str(before["origin"]), str(after["origin"]), str(f["moved"])])


static func run_no_product(t: TestCase) -> void:
	t.begin("缺成品定义：那一档跳过、生肉留着，后面照烤（不中断）")
	var db := ItemDatabase.new()
	db.load_dir()
	db._defs.erase(&"roast_meat_1")
	var m := _meta()
	var g := ItemInstance.create(db.get_def(&"prime_game_meat"))
	g.uid = m.allocate_uid()
	m.canteen.store.try_add(g, true)
	var w := ItemInstance.create(db.get_def(&"game_meat"))
	w.uid = m.allocate_uid()
	m.canteen.store.try_add(w, true)
	var l := X.look(m, db)
	t.eq((l["cmp"]["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["want"])), ["no_product", "converted"], "推算：绿档缺成品跳过，白档照烤")
	t.check(bool(l["cmp"]["ok"]), "与原入口一致")
	t.eq(l["done"]["got"], {&"roast_meat_0": 1}, "只烤出白档")
	t.eq(int(l["done"]["wasted_uids"]), 0, "跳过的不取编号")


static func run_save_retry(t: TestCase) -> void:
	t.begin("存读后腾位重试：只烤剩下的，不重复产出；两轮合计 = 生肉件数")
	var m := _meta()
	for id in [&"game_meat", &"prime_game_meat", &"vulture_breast"]:
		_put(m, id)
	_fill(m, 1)
	var first := X.look(m, _items())
	var cp: MetaState = first["copy"]
	t.eq(int(first["done"]["products"]), 1, "第一轮只烤一件")
	var back := X.copy(cp, _items())
	t.eq(X.pantry_rows(back).size(), 2, "存读后食材仓剩两件")
	var wh: Array = back.warehouse.items()
	for i in 2:
		back.warehouse.remove((wh[i] as ItemInstance).uid)
	var second := X.look(back, _items())
	t.eq(int(second["done"]["products"]), 2, "腾两格重试：烤剩下两件")
	t.check(bool(second["cmp"]["ok"]), "第二轮也与推算一致")
	var all := {}
	for g in [first["done"]["got"], second["done"]["got"]]:
		for k in g:
			all[k] = int(all.get(k, 0)) + int(g[k])
	t.eq(all, {&"roast_meat_0": 1, &"roast_meat_1": 1, &"roast_meat_2": 1}, "两轮合计每档一件，没有重复")
	var third := X.look(second["copy"], _items())
	t.eq(third["done"]["got"], {}, "第三轮：没有生肉，不产出")
	var uids := {}
	for mm in [second["copy"]]:
		for it in (mm as MetaState).warehouse.items():
			t.check(not uids.has((it as ItemInstance).uid), "仓库 uid %d 不重号" % (it as ItemInstance).uid)
			uids[(it as ItemInstance).uid] = true
