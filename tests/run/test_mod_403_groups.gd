extends RefCounted
## MOD-403：信仰浮窗的赐福之物分组与来源。合成小库（同名异件、多个赐福版、重复行、空加成、空项、别的神）+ 真实全部信仰，
## 中英两种语言、两种入库顺序；核分组、去重、灰显与丢行，分开同名合并与错归神。无物品库不出段。

const K := preload("res://core/run/mod_403/mod403_keys.gd")
const G := preload("res://core/run/mod_403/mod403_groups.gd")


static func _bonus(note: String, dmg: float = 0.0) -> FaithBonus:
	var b := FaithBonus.new()
	if dmg != 0.0:
		var m := StatModifier.new()
		m.stat = BattleStats.DAMAGE
		m.amount = dmg
		b.mods = [m] as Array[StatModifier]
	b.note = note
	return b


static func _item(base: ItemDef, id: String, name: String, en: String, faith: String, bonuses: Array, blessed_of: String = "") -> ItemDef:
	var d := base.duplicate() as ItemDef
	d.id = StringName(id)
	d.display_name = name
	d.display_names = {"en": en}
	var tags: Array[StringName] = [StringName("faith:" + faith)]
	d.tags = tags
	var fb: Array[FaithBonus] = []
	for b in bonuses:
		fb.append(b)
	d.faith_bonuses = fb
	d.blessed_of = StringName(blessed_of)
	return d


static func _defs() -> Array:
	var real := ItemDatabase.new()
	real.load_dir()
	var knife := real.get_def(&"knife")
	var b1 := _bonus("", 3.0)
	return [
		_item(knife, "qa", "同名刀", "Twin Blade", "qfaith", [b1]),
		_item(knife, "qb", "同名刀", "Other Blade", "qfaith", [_bonus("第二把的话")]),
		_item(knife, "qc1", "刀甲", "Blade A", "qfaith", [b1], "qa"),
		_item(knife, "qc2", "刀乙", "Blade B", "qfaith", [b1, _bonus("赐福多一句")], "qb"),
		_item(knife, "qd", "没加成", "No Bonus", "qfaith", []),
		_item(knife, "qe", "空加成", "Empty Bonus", "qfaith", [FaithBonus.new()]),
		_item(knife, "qg", "空项", "Null Bonus", "qfaith", [null]),
		_item(knife, "qf", "别神刀", "Foreign Blade", "qother", [b1]),
	]


static func _db(reverse: bool = false) -> ItemDatabase:
	var db := ItemDatabase.new()
	var defs := _defs()
	if reverse:
		defs.reverse()
	for d in defs:
		db.register(d)
	return db


static func _faith(id: String) -> FaithDef:
	var f := FaithDef.new()
	f.id = StringName(id)
	f.display_name = "测试神"
	return f


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-403 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: null}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(G.detail(_faith("qfaith"), _db(), "zh", {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(G.detail(_faith("qfaith"), _db(), "zh")["on"], "缺键：照常出表")


static func run_groups(t: TestCase) -> void:
	t.begin("MOD-403 · 分组：同名异件合并、赐福版合成一组并去重、空加成写（无）、空项与无加成不出组、别的神不进")
	var c := G.compare(_faith("qfaith"), _db(), "zh")
	t.eq(c["items"], 7, "这位神 7 件（别神那件不算）")
	t.eq(c["no_bonus"], 1, "没加成的 1 件")
	t.eq(c["merged"], [["同名刀", ["qa", "qb"], "same_name_merge"], ["赐福的道具", ["qc1", "qc2"], "blessed_merge"]], "同名异件合并与赐福版合并分开记")
	t.eq(c["dup_removed"], 1, "赐福版同一句只列一次（去掉 1 行）")
	t.eq(c["none_lines"], 1, "空加成：写「（无）」一行")
	t.eq(c["null_bonuses"], 1, "空项：宿主跳过")
	t.eq([c["dropped"], c["foreign"]], [[], []], "不丢行、没有错归神")
	t.eq(c["group_count"], c["expected_names"], "组数 = 有加成的不同名字数（%d）" % c["group_count"])
	var names: Array = G.host(_faith("qfaith"), _db(), "zh").map(func(g: Dictionary) -> String: return g["name"])
	t.check(not names.has("空项") and not names.has("没加成") and not names.has("别神刀"), "空项、没加成、别神的都不出组（%s）" % str(names))


static func run_lang_order(t: TestCase) -> void:
	t.begin("MOD-403 · 换语言：英文名不同就不再合并；换入库顺序分组不变")
	var en := G.compare(_faith("qfaith"), _db(), "en")
	t.eq(en["merged"], [["Blessed items", ["qc1", "qc2"], "blessed_merge"]], "英文：两把刀名字不同，各成一组")
	t.eq([en["dropped"], en["foreign"]], [[], []], "英文不丢行、没有错归神")
	t.eq(G.final(_faith("qfaith"), _db(), "en")["plain"].count("Blessed items"), 2, "英文段标题与赐福组名同为「Blessed items」（只记）")
	for lang in ["zh", "en"]:
		t.eq(G.host(_faith("qfaith"), _db(true), lang), G.host(_faith("qfaith"), _db(), lang), "%s：倒序入库，分组与行一样" % lang)
	t.eq(UiText.lang, "zh", "语言已恢复")


static func run_final(t: TestCase) -> void:
	t.begin("MOD-403 · 最终段落：每组名字与每行都在；联系中断整段灰；无物品库不出段")
	for lang in ["zh", "en"]:
		var f := G.final(_faith("qfaith"), _db(), lang)
		t.eq([f["has_section"], f["missing"], f["fg"], f["dim"]], [true, [], true, false], "%s：段在、不缺、正常色" % lang)
	var off := G.final(_faith("qfaith"), _db(), "zh", &"lost")
	t.eq([off["has_section"], off["missing"], off["fg"], off["dim"]], [true, [], false, true], "联系中断：同样的行，整段灰")
	t.eq(G.host(_faith("qfaith"), null), [], "无物品库：没有分组")
	t.eq(G.final(_faith("qfaith"), null)["has_section"], false, "无物品库：不出段")
	t.eq(G.host(null, _db()), [], "无信仰：没有分组")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-403 · 真实全部信仰中英：不丢行、不错归神、段落齐全")
	var db := ItemDatabase.new()
	db.load_dir()
	var faiths := FaithDef.load_all()
	var stats: Array = []
	var bad: Array = []
	for fid in faiths:
		var f: FaithDef = faiths[fid]
		for lang in ["zh", "en"]:
			var c := G.compare(f, db, lang)
			var fin := G.final(f, db, lang)
			if not (c["dropped"] as Array).is_empty() or not (c["foreign"] as Array).is_empty() or not (fin["missing"] as Array).is_empty() or (c["group_count"] > 0) != fin["has_section"]:
				bad.append([fid, lang, c["dropped"], c["foreign"], fin["missing"]])
			if lang == "zh":
				stats.append("%s:%d件/%d组/合并%d/去重%d/无%d" % [fid, c["items"], c["group_count"], (c["merged"] as Array).size(), c["dup_removed"], c["none_lines"]])
			if lang == "en" and (c["merged"] as Array).size() != (G.compare(f, db, "zh")["merged"] as Array).size():
				stats.append("%s 中英合并数不同" % fid)
	t.check(faiths.size() > 0, "信仰 %d 个" % faiths.size())
	t.eq(bad, [], "全部一致")
	print("  · " + "各神：%s" % str(stats))
