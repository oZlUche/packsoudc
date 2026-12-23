extends RefCounted
## MOD-405：赐福模板择取与派生物品字段。指定物品与兜底同时命中、同级多条、不可赐福、缺英文、重复标签、稀有度封顶、食材默认价；
## 反复派生两份，在副本上分开共享引用与真正改到原件；全部真实信仰 × 可赐福物品对照择取与字段。不掉落、不合成、不写正式库。

const K := preload("res://core/run/mod_405/mod405_keys.gd")
const D := preload("res://core/run/mod_405/mod405_derive.gd")


static func _rule(items: Array = [], add_tags: Array = [], prefix: String = "赐福的", up: int = 1, mult: float = 1.5, note: String = "") -> Blessing:
	var b := Blessing.new()
	var it: Array[StringName] = []
	for i in items:
		it.append(StringName(i))
	b.items = it
	var at: Array[StringName] = []
	for x in add_tags:
		at.append(StringName(x))
	b.add_tags = at
	b.name_prefix = prefix
	b.rarity_up = up
	b.value_mult = mult
	if note != "":
		var fb := FaithBonus.new()
		fb.note = note
		var arr: Array[FaithBonus] = [fb]
		b.faith_bonuses = arr
	return b


static func _faith(rules: Array) -> FaithDef:
	var f := FaithDef.new()
	f.id = &"qfaith"
	var arr: Array[Blessing] = []
	for r in rules:
		arr.append(r)
	f.blessings = arr
	return f


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _copy(def: ItemDef) -> ItemDef:
	var d := def.duplicate() as ItemDef
	d.tags = def.tags.duplicate()
	d.display_names = def.display_names.duplicate()
	d.eat_trait = def.eat_trait.duplicate()
	return d


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-405 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var knife := _db().get_def(&"knife")
	var f := _faith([_rule()])
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(D.detail(f, knife, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(D.detail(f, knife)["fields"]["bad"], [], "缺键：照常出表，字段一致")


static func run_pick(t: TestCase) -> void:
	t.begin("MOD-405 · 择取：指定物品压过排在前面的兜底；同级多条取第一条；不可赐福不取")
	var db := _db()
	var knife := db.get_def(&"knife")
	var f := _faith([_rule([], [], "兜底一"), _rule(["knife"], [], "指定一"), _rule([], [], "兜底二"), _rule(["knife"], [], "指定二")])
	var p := D.pick(f, knife)
	t.eq([p["want"], p["got"], p["same"], p["both"], p["tie_items"], p["tie_fallback"]], [1, 1, true, true, true, true], "指定与兜底同时命中：取第一条指定（下标 1）")
	var only_fb := D.pick(_faith([_rule([], [], "兜底一"), _rule([], [], "兜底二")]), knife)
	t.eq([only_fb["got"], only_fb["tie_fallback"]], [0, true], "只有兜底：取第一条")
	var miss := D.pick(_faith([_rule(["axe_q"])]), knife)
	t.eq([miss["got"], miss["same"]], [-1, true], "只写了别的物品：不取")
	var bag_id: StringName = &""
	for id in db.all_ids():
		if db.get_def(id).is_bag:
			bag_id = id
			break
	var bag := D.pick(_faith([_rule()]), db.get_def(bag_id))
	t.eq([bag["eligible"], bag["got"], bag["hits"].size() > 0], [false, -1, true], "包（%s）命中模板但不可赐福：不取" % bag_id)
	var held: StringName = &""
	for id in db.all_ids():
		if db.get_def(id).is_blessed():
			held = id
			break
	t.eq(D.pick(_faith([_rule()]), db.get_def(held))["got"], -1, "已经是赐福版（%s）：不取" % held)


static func run_fields(t: TestCase) -> void:
	t.begin("MOD-405 · 字段：缺英文、重复标签、稀有度封顶、普通物品价格、食材默认价与特性")
	var db := _db()
	var knife := _copy(db.get_def(&"knife"))
	var f := _faith([_rule()])
	var r := D.fields(f, knife, f.blessings[0])
	t.eq(r["bad"], [], "小刀：全部字段一致（%s）" % str(r["rows"]["name"]))
	var no_en := _copy(knife)
	no_en.display_names = {}
	var ne := D.fields(f, no_en, f.blessings[0])
	t.eq([ne["bad"], ne["rows"]["name_en"][1], ne["rows"]["name_en"][2]], [[], null, "missing_en"], "缺英文：赐福版也没有英文名（英文界面回落中文带前缀）")
	var dup_rule := _rule([], ["faith:qfaith", String(knife.tags[0]), "q_extra", "q_extra"])
	var dt := D.fields(_faith([dup_rule]), knife, dup_rule)
	t.eq([dt["bad"], (dt["rows"]["tags"][1] as Array).count(&"q_extra"), (dt["rows"]["tags"][1] as Array).count(&"faith:qfaith")], [[], 1, 1], "重复标签：各只一个")
	var top := _copy(knife)
	top.rarity = 5
	var tp := D.fields(f, top, f.blessings[0])
	t.eq([tp["bad"], tp["rows"]["rarity"][1], tp["rows"]["rarity"][2]], [[], 5, "capped"], "稀有度 5 + 1：封顶 5")
	var zero := _copy(knife)
	zero.value = 0
	var zv := D.fields(f, zero, f.blessings[0])
	t.eq([zv["bad"], zv["rows"]["value"][1], zv["rows"]["value"][2]], [[], 0, "base_zero_kept"], "普通物品没写价：价格字段仍为 0")
	t.check(zv["price_after"] > zv["price_before"], "没写价的普通物品：实际售价随稀有度 +1 按每格价算（%d → %d，不是 ×1.5，只记）" % [zv["price_before"], zv["price_after"]])
	var ing_id: StringName = &""
	for id in db.all_ids():
		var d := db.get_def(id)
		if d.tags.has(Canteen.TAG) and d.value <= 0 and not d.eat_trait.is_empty() and Blessings.eligible(d):
			ing_id = id
			break
	t.check(ing_id != &"", "找到没写价、有特性的食材（%s）" % ing_id)
	var ing := D.fields(f, db.get_def(ing_id), f.blessings[0])
	t.eq([ing["bad"], ing["rows"]["value"][2], ing["rows"]["eat_trait"][2]], [[], "ingredient_default_x_mult", "x BLESSED_MULT"], "食材：默认价 ×1.5，特性 ×1.5（%s → %s）" % [ing["price_before"], ing["rows"]["value"][1]])
	var cheap := D.fields(_faith([_rule([], [], "赐福的", 1, 0.01)]), db.get_def(ing_id), _rule([], [], "赐福的", 1, 0.01))
	t.eq(cheap["rows"]["value"][1], 1, "食材价至少 1")


static func run_sharing(t: TestCase) -> void:
	t.begin("MOD-405 · 反复派生两份：共享引用与真正改到原件分开")
	var db := _db()
	var knife := db.get_def(&"knife")
	var rule := _rule([], ["q_extra"], "赐福的", 1, 1.5, "赐福一句")
	var f := _faith([rule])
	var s := D.sharing(f, knife, rule)
	t.eq([s["shared"]["tags"], s["shared"]["names"], s["shared"]["eat_trait"], s["shared"]["bonus_array"]], [false, false, false, false], "标签、名字表、特性、赐福效果数组：各是新的")
	t.eq(s["shared"]["bonus_items"], true, "赐福效果里的条目：两份与模板共用同一个（共享引用）")
	t.eq([s["arrays_leak"], s["def_same"], s["rule_same"]], [false, true, true], "在副本上改数组：另一份与原件不变；原件、模板都没被改")
	t.eq(s["bonus_leak_via_shared"], true, "通过副本改共享的赐福效果：模板跟着变（已恢复；正常流程不改它，只记）")
	t.eq(D.sharing(f, knife, rule)["rule_same"], true, "恢复后再查一次模板不变")
	print("  · " + "形状与战斗定义是否共用：%s" % str([s["shared"]["shape"], s["shared"]["combat"]]))


static func run_real(t: TestCase) -> void:
	t.begin("MOD-405 · 真实全部信仰 × 可赐福物品：择取与字段都与独立算的一致")
	var db := _db()
	var faiths := FaithDef.load_all()
	var n := 0
	var bad: Array = []
	var kinds := {"items": 0, "fallback": 0, "both": 0, "tie": 0, "missing_en": 0, "capped": 0, "ingredient": 0, "zero_value": 0}
	var fids := faiths.keys()
	Ids.sort(fids)
	for id in db.all_ids():
		var def := db.get_def(id)
		if not Blessings.eligible(def):
			continue
		for fid in fids:
			var f: FaithDef = faiths[fid]
			var p := D.pick(f, def)
			if not p["same"]:
				bad.append([id, fid, "pick", p["want"], p["got"]])
			if p["got"] < 0:
				continue
			n += 1
			kinds["items" if f.blessings[p["got"]].items.size() > 0 else "fallback"] += 1
			kinds["both"] += 1 if p["both"] else 0
			kinds["tie"] += 1 if p["tie_items"] or p["tie_fallback"] else 0
			var r := D.fields(f, def, f.blessings[p["got"]])
			if not (r["bad"] as Array).is_empty():
				bad.append([id, fid, r["bad"]])
			kinds["missing_en"] += 1 if r["rows"]["name_en"][2] == "missing_en" else 0
			kinds["capped"] += 1 if r["rows"]["rarity"][2] == "capped" else 0
			kinds["ingredient"] += 1 if r["ingredient"] else 0
			kinds["zero_value"] += 1 if r["rows"]["value"][2] == "base_zero_kept" else 0
			var v := db.get_def(Blessings.variant_id(id, fid))
			if v != null and str(D.fields(f, def, f.blessings[p["got"]])["rows"]["tags"][1]) != str(Array(v.tags)):
				bad.append([id, fid, "registered_tags"])
	t.check(n > 0, "派生 %d 份" % n)
	t.eq(bad.slice(0, 5), [], "全部一致（%d 处不一致）" % bad.size())
	print("  · " + "分布：%s" % str(kinds))
