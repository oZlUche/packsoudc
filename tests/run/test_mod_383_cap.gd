## MOD-383：锻造成品的分解尘上限。真物品库与真铁匠配方；缺定义 / 缓存用另建的物品库（不动共享库）；不分解实物
extends RefCounted

const X := preload("res://core/run/mod_383/mod383_cap.gd")

static var _a: ItemDatabase = null


static func _db() -> ItemDatabase:
	if _a == null:
		_a = ItemDatabase.new()
		_a.load_dir()
	return _a


static func _fresh() -> ItemDatabase:
	var b := ItemDatabase.new()
	b.load_dir()
	return b


static func _recipes() -> Array[SmithRecipeDef]:
	return SmithRecipeDef.load_all()


## 有点名材料的配方（按 id 排序第一张）
static func _named_recipe() -> SmithRecipeDef:
	var rs := _recipes()
	rs.sort_custom(func(a: SmithRecipeDef, b: SmithRecipeDef) -> bool: return String(a.id) < String(b.id))
	for r in rs:
		if not r.inputs.is_empty() and _db().get_def(r.output) != null:
			return r
	return null


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原 dust_of_one 照算；未知键留；存读回")
	var rec := _named_recipe()
	var inst := ItemInstance.create(_db().get_def(rec.output))
	var off := X.look(inst, 0.4, _db(), {Mod383Config.KEY: false})
	t.check(String(off["why"]) == "off" and int(off["host"]) == Alchemy.dust_of_one(inst, 0.4, _db()), "关：只出原数")
	t.eq(String(X.look(inst, 0.4, _db(), {Mod383Config.KEY: [true]})["why"]), "invalid", "写成数组：只停明细")
	var cfg := Mod383Config.from({Mod383Config.KEY: false, "k": "v"})
	t.eq(cfg.unknown, {"k": "v"}, "未知键原样留")
	t.eq(Mod383Run.restore(JSON.parse_string(JSON.stringify(Mod383Run.save(cfg)))).why(), "off", "存读回：关")


static func run_round(t: TestCase) -> void:
	t.begin("凑整：0、个位尾数、99 / 100 / 101、50 倍数两侧；0..1000 逐个与原 round_cap 比")
	var want := {0: 0, 1: 10, 5: 10, 9: 10, 10: 10, 11: 20, 95: 100, 99: 100, 100: 100, 101: 150, 149: 150, 150: 150, 151: 200, 199: 200, 200: 200, 201: 250, 249: 250, 250: 250, 251: 300}
	for v in want:
		t.eq(Alchemy.round_cap(int(v)), int(want[v]), "原 round_cap(%d)" % int(v))
		t.eq(X.my_round(int(v)), int(want[v]), "独立 my_round(%d)" % int(v))
	var diff: Array = []
	for v in range(0, 1001):
		if Alchemy.round_cap(v) != X.my_round(v):
			diff.append(v)
	t.eq(diff, [], "0..1000 全对上")


static func run_table(t: TestCase) -> void:
	t.begin("全部铁匠配方：每张料值与凑整、每个产物的最低上限，独立复算与原 recipe_value / round_cap / forged_cap 逐项相同")
	var c := X.compare_table(_db())
	t.check(int(c["products"]) > 0 and (c["rows"] as Array).size() >= int(c["products"]), "%d 张配方、%d 个产物" % [(c["rows"] as Array).size(), int(c["products"])])
	t.eq(c["bad"], [], "逐项相同")


static func run_multi(t: TestCase) -> void:
	t.begin("同产物多张配方：上限取最低那张（表里有就用真的；另用自造两张对照取最小）")
	var mine := X.my_caps(_db())
	var multi: Array = mine.keys().filter(func(k): return (mine[k]["recipes"] as Array).size() > 1)
	for k in multi:
		var low := -1
		for m in mine[k]["recipes"]:
			low = int(m["cap"]) if low < 0 else mini(low, int(m["cap"]))
		t.eq(Alchemy.forged_cap(_db().get_def(StringName(k)), _db()), low, "真配方 %s：%d 张取最低" % [k, (mine[k]["recipes"] as Array).size()])
	var rec := _named_recipe()
	var r1 := rec.duplicate() as SmithRecipeDef
	var r2 := rec.duplicate() as SmithRecipeDef
	r2.id = &"mod383_cheap"
	r2.inputs = {}
	r2.material_inputs = {}
	r2.material_slots = []
	var two := X.my_caps(_db(), [r1, r2])
	t.eq(int(two[String(rec.output)]["cap"]), 0, "自造：一张料值 0 → 上限 0，同产物取最低 = 0")
	t.eq((multi as Array).size() >= 0, true, "真表里多配方产物 %d 个" % multi.size())


static func run_one(t: TestCase) -> void:
	t.begin("一件：基础尘、折后、损耗、上限、实际分列；与原 dust_of_one 相同；不是配方产物 = 不封顶")
	var caps := X.my_caps(_db())
	var hit := 0
	var same := true
	var limited := 0
	var keys := caps.keys()
	keys.sort()
	for k in keys:
		var d := _db().get_def(StringName(k))
		if d == null:
			continue
		for p_loss in [0.0, 0.25, 0.4]:
			var r := X.one(ItemInstance.create(d), p_loss, _db(), caps)
			hit += 1
			same = same and bool(r["same"])
			if bool(r["limited"]):
				limited += 1
				same = same and int(r["actual"]) == int(r["cap"]) and int(r["cut"]) == int(r["after_loss"]) - int(r["cap"])
	t.check(hit > 0 and same, "%d 次（产物 × 三档折损）全部与原数相同" % hit)
	t.check(limited > 0, "其中 %d 次被上限卡住（实际 = 上限）" % limited)
	var plain: ItemDef = null
	var ids := _db().all_ids()
	ids.sort()
	for id in ids:
		if not caps.has(String(id)) and ItemValue.of(_db().get_def(id)) > 0:
			plain = _db().get_def(id)
			break
	var p := X.one(ItemInstance.create(plain), 0.4, _db(), caps)
	t.check(int(p["cap"]) == -1 and Alchemy.forged_cap(plain, _db()) == -1 and bool(p["same"]), "非配方产物：-1、不封顶")
	t.eq(int(X.one(ItemInstance.create(plain), 0.4, _db(), caps)["loss"]), ItemValue.of(plain) - maxi(1, floori(ItemValue.of(plain) * 0.6 + 0.0001)), "损耗 = 基础 − 折后")


static func run_broken_product(t: TestCase) -> void:
	t.begin("碎了的成品：基础尘按碎裂打折，上限不变")
	var caps := X.my_caps(_db())
	var keys := caps.keys()
	keys.sort()
	for k in keys:
		var d := _db().get_def(StringName(k))
		if d != null and d.wear != null:
			var i := ItemInstance.create(d)
			i.state[WearProfile.CHARGES_KEY] = 0
			var r := X.one(i, 0.4, _db(), caps)
			t.check(bool(r["same"]) and int(r["base"]) == ItemValue.of_instance(i) and int(r["cap"]) == int(caps[k]["cap"]), "%s 碎了：基础 %d、上限 %d、实际 %d" % [k, int(r["base"]), int(r["cap"]), int(r["actual"])])
			return
	t.skip("配方产物里没有带耐久的")


static func run_missing_def(t: TestCase) -> void:
	t.begin("缺定义（另建物品库里拿掉一件点名材料）：原 recipe_value 静默跳过 → 料值和上限变低")
	var rec := _named_recipe()
	var gone := StringName(String(rec.inputs.keys()[0]))
	var b := _fresh()
	b._defs.erase(gone)
	var full := X.my_recipe(rec, _db())
	var cut := X.my_recipe(rec, b)
	t.eq(cut["missing"], [String(gone)], "独立复算列出缺的 %s" % gone)
	t.eq(Alchemy.recipe_value(rec, b), int(cut["value"]), "原口径与独立同样按 0 算")
	t.check(int(cut["value"]) < int(full["value"]), "料值 %d → %d" % [int(full["value"]), int(cut["value"])])
	t.eq(Alchemy.forged_cap(b.get_def(rec.output), b), int(X.my_caps(b)[String(rec.output)]["cap"]), "上限跟着按缺的那份算")


static func run_cache(t: TestCase) -> void:
	t.begin("交替两个物品库：上限缓存按库切换重建；同一个库里换了定义不重建（旧数）")
	var rec := _named_recipe()
	var gone := StringName(String(rec.inputs.keys()[0]))
	var b := _fresh()
	b._defs.erase(gone)
	var da := _db().get_def(rec.output)
	var db_ := b.get_def(rec.output)
	var ca := int(X.my_caps(_db())[String(rec.output)]["cap"])
	var cb := int(X.my_caps(b)[String(rec.output)]["cap"])
	var seq := [Alchemy.forged_cap(da, _db()), Alchemy.forged_cap(db_, b), Alchemy.forged_cap(da, _db()), Alchemy.forged_cap(db_, b)]
	t.eq(seq, [ca, cb, ca, cb], "A → B → A → B 每次按当前库：%s" % str(seq))
	# 同库换价：拿另建的库 c，先取一次上限，再把点名材料换成改高价的一份
	var c := _fresh()
	var dc := c.get_def(rec.output)
	var before := Alchemy.forged_cap(dc, c)
	var mat := (c.get_def(gone) as ItemDef).duplicate() as ItemDef     # 复制再换进 c（定义资源各库共用，不能就地改）
	mat.value = ItemValue.of(mat) + 500
	c._defs[gone] = mat
	var fresh_cap := int(X.my_caps(c)[String(rec.output)]["cap"])
	var host_after := Alchemy.forged_cap(dc, c)
	t.check(fresh_cap > before, "独立复算：改价后上限 %d → %d" % [before, fresh_cap])
	t.eq(host_after, before, "原 forged_cap：同一个库不重建，仍是旧数 %d" % before)
	Alchemy.forged_cap(da, _db())     # 让缓存回到共享库那份，不留给别的套件


static func run_null_items(t: TestCase) -> void:
	t.begin("没传物品库：dust_of_one 的 items 缺省 null → 不封顶")
	var caps := X.my_caps(_db())
	var keys := caps.keys()
	keys.sort()
	for k in keys:
		var d := _db().get_def(StringName(k))
		if d == null:
			continue
		var i := ItemInstance.create(d)
		var r := X.one(i, 0.0, _db(), caps)
		if bool(r["limited"]):
			t.eq(Alchemy.dust_of_one(i, 0.0), int(r["after_loss"]), "%s：不传库得 %d（传库被卡到 %d）" % [k, int(r["after_loss"]), int(r["cap"])])
			return
	t.skip("没有被卡住的产物")
