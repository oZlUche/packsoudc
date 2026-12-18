## MOD-334 物品标签的父类推导与展示取舍（[Mod334Tags] [Mod334Config] [Mod334Run]）：全部实物逐件分列原标签、直接父类、隐藏项、
## 各类别代表与依据，与原 first_per_category 比；隔离定义覆盖多子共父、重复、未知、内部、同类顺序交换、食材与素材并存、归属与信仰并存；
## 中英文查名、类别顺序、可见集合与玩法匹配（has_tag），重复查看不改原数组或注册表。
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _tag(id: String, cat: String, parents: Array = [], internal := false, en := "") -> TagDef:
	var d := TagDef.new()
	d.id = StringName(id)
	d.category = cat
	d.internal = internal
	d.display_name = "测" + id.trim_prefix("mod334_")
	if en != "":
		d.display_names = {"en": en}
	for p in parents:
		d.parents.append(StringName(p))
	return d


static func _iso() -> Array:
	return [_tag("mod334_child", "affiliation", ["mod334_pa", "mod334_pb"]), _tag("mod334_child2", "affiliation", ["mod334_pa"]),
		_tag("mod334_pa", "kind", [], false, "Pa"), _tag("mod334_pb", "kind"), _tag("mod334_secret", "kind", [], true)]


static func _sn(a: Array) -> Array:
	var out: Array = []
	for x in a:
		out.append(StringName(String(x)))
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-334 开关：缺省开；false 停明细；非布尔只停这一项（invalid）；未知键原样留；存读来回")
	t.eq(Mod334Config.from({}).why(), "", "缺省开")
	t.eq(Mod334Config.from({"items.tag_display_detail": false}).why(), "off", "关")
	t.eq(Mod334Config.from({"items.tag_display_detail": "on"}).why(), "invalid", "字符串 = invalid")
	var c := Mod334Config.from({"items.tag_display_detail": false, "a.b": 1})
	t.eq(c.unknown, {"a.b": 1}, "未知键留着")
	t.eq(Mod334Run.restore(Mod334Run.save(c)).to_dict(), c.to_dict(), "存读来回")
	t.eq(Mod334Run.restore({"mod334": []}).why(), "", "坏的一项 = 缺省开")
	t.check(Mod334Run.HOST_POINTS.size() >= 5, "宿主接点列了")


static func run_real_items(t: TestCase) -> void:
	t.begin("MOD-334 全部实物：代表与原 first_per_category 逐类一致、按类别名次排；上级都写在 tags 里，玩法过滤认得上级；看两次不改定义与注册表")
	var db := _db()
	var s := Mod334Tags.scan(db)
	t.check((s["items"] as Array).size() > 100, "实物 %d 件" % (s["items"] as Array).size())
	t.eq(s["mismatch"], [], "代表一致、顺序对")
	t.eq(s["missing_parents"], [], "上级都写了（导入器拦）")
	t.eq(s["filter_gap"], [], "has_tag 认得每个推出来的上级")
	t.eq(s["changed"], [], "看前看后原数组、注册表一样，两次一样")


static func run_real_samples(t: TestCase) -> void:
	t.begin("MOD-334 实物样本：狼腿（血肉 → 素材 + 食材，食材压素材）、猎神长弓（神 + 内部射程）、铁木树苗（神压种子）")
	var db := _db()
	var wolf := Mod334Tags.of_item(db.get_def(&"wolf_shank"))
	t.eq(wolf["implied"], _sn(["material", "ingredient"]), "狼腿：直接父类素材、食材")
	t.eq(_sn(wolf["picked"]), _sn(["ingredient", "nature", "beast_part"]), "狼腿：食材 / 自然 / 兽材")
	t.eq(wolf["why"]["kind"], "ingredient_over_material", "类别轴：食材压过先写的素材")
	t.eq(wolf["why"]["affiliation"], "first_of_2", "归属轴：兽材、血肉取先写的兽材")
	t.eq(wolf["dropped"], {&"material": "same_category_kind", &"blood_flesh": "same_category_affiliation"}, "可见但不列：素材、血肉")
	t.eq(wolf["filter"], {&"material": true, &"ingredient": true}, "玩法过滤：素材、食材都认")
	var bow := Mod334Tags.of_item(db.get_def(&"blessed_longbow"))
	t.eq(bow["hidden"], _sn(["ranged", "rapid"]), "长弓：射程、连射隐藏")
	t.eq(_sn(bow["picked"]), _sn(["weapon", "faith:hunt"]), "长弓：武器 / 信仰")
	t.eq(bow["filter"], {&"ranged": true, &"rapid": true}, "隐藏的照样过滤得到")
	t.eq(bow["names"][&"faith:hunt"]["cat"], "affiliation", "神的标签归归属轴")
	var sap := Mod334Tags.of_item(db.get_def(&"ironwood_sapling"))
	t.eq(_sn(sap["picked"]), _sn(["trinket", "nature", "faith:nature"]), "树苗：饰物 / 自然 / 信仰（神先写）")
	t.eq(sap["dropped"], {&"seed": "same_category_affiliation"}, "种子可见不列")
	t.eq(wolf["names"][&"material"]["zh"], "素材", "中文名素材")
	t.eq(wolf["names"][&"material"]["en"], "Material", "英文名 Material")
	t.eq(wolf["names"][&"material"]["rank"], 0, "类别轴名次 0")
	t.eq(wolf["names"][&"beast_part"]["rank"], 3, "归属轴名次 3")


static func run_isolated(t: TestCase) -> void:
	t.begin("MOD-334 隔离定义：多子共父去重、重复、未知、内部、同类顺序交换、食材与素材并存、归属与信仰并存；看完注册表还原")
	var before := Mod334Tags.registry_print()
	var r: Dictionary = Mod334Tags.with_defs(_iso(), func() -> Dictionary:
		return {
			"share": Mod334Tags.look([&"mod334_child", &"mod334_child2", &"mod334_pa", &"mod334_pb"]),
			"dup": Mod334Tags.look([&"weapon", &"weapon", &"fire"]),
			"ghost": Mod334Tags.look([&"weapon", &"mod334_ghost"]),
			"secret": Mod334Tags.look([&"mod334_secret", &"shield"]),
			"ws": Mod334Tags.look([&"weapon", &"shield"]),
			"sw": Mod334Tags.look([&"shield", &"weapon"]),
			"mi": Mod334Tags.look([&"material", &"ingredient"]),
			"im": Mod334Tags.look([&"ingredient", &"material"]),
			"af": Mod334Tags.look([&"beast_part", &"faith:hunt"]),
			"ff": Mod334Tags.look([&"faith:hunt", &"faith:skill"]),
			"ff2": Mod334Tags.look([&"faith:skill", &"faith:hunt"]),
			"en": TagRegistry.name_of(&"mod334_pa", "en"), "en_missing": TagRegistry.name_of(&"mod334_pb", "en"),
		})
	t.eq(r["share"]["implied"], _sn(["mod334_pa", "mod334_pb"]), "两个子类共父：上级去重")
	t.eq(r["share"]["missing_parents"], [], "上级都在")
	t.eq(_sn(r["share"]["picked"]), _sn(["mod334_pa", "mod334_child"]), "类别取先写的 pa，归属取先写的 child")
	t.check(r["share"]["same"], "隔离：代表与原一致")
	t.eq(r["dup"]["dupes"], _sn(["weapon"]), "重复：记下")
	t.eq((r["dup"]["shown"] as Array).size(), 3, "可见集合保留重复（原 shown 不去重）")
	t.eq(_sn(r["dup"]["picked"]), _sn(["weapon", "fire"]), "代表各一个")
	t.eq(r["ghost"]["unknown"], _sn(["mod334_ghost"]), "未知：记下")
	t.check((r["ghost"]["shown"] as Array).has(&"mod334_ghost"), "未知标签留在可见集合（一键出售会列）")
	t.eq(_sn(r["ghost"]["picked"]), _sn(["weapon"]), "未知标签不进悬浮窗代表")
	t.eq(r["ghost"]["dropped"], {&"mod334_ghost": "no_category"}, "依据：没归类")
	t.eq(r["ghost"]["names"][&"mod334_ghost"]["zh"], "mod334_ghost", "未知中文名 = 原词")
	t.eq(r["ghost"]["names"][&"mod334_ghost"]["en"], "mod334_ghost", "未知英文名 = 原词")
	t.eq(r["secret"]["hidden"], _sn(["mod334_secret"]), "内部旗标的类别标签也隐藏")
	t.eq(_sn(r["secret"]["picked"]), _sn(["shield"]), "内部的不当代表")
	t.eq(_sn(r["ws"]["picked"]), _sn(["weapon"]), "武器先写取武器")
	t.eq(_sn(r["sw"]["picked"]), _sn(["shield"]), "交换顺序取盾")
	t.eq(_sn(r["mi"]["picked"]), _sn(["ingredient"]), "素材、食材：食材")
	t.eq(_sn(r["im"]["picked"]), _sn(["ingredient"]), "交换后仍是食材")
	t.eq(r["im"]["why"]["kind"], "first_of_2", "食材先写就是第一个")
	t.eq(_sn(r["af"]["picked"]), _sn(["faith:hunt"]), "兽材先写，神压过")
	t.eq(r["af"]["why"]["affiliation"], "faith_over_beast_part", "依据：神压兽材")
	t.eq(_sn(r["ff"]["picked"]), _sn(["faith:hunt"]), "两位神取先写的")
	t.eq(_sn(r["ff2"]["picked"]), _sn(["faith:skill"]), "交换后取另一位")
	for k in ["share", "dup", "ghost", "secret", "ws", "sw", "mi", "im", "af", "ff", "ff2"]:
		t.check(r[k]["same"] and r[k]["order_ok"] and r[k]["untouched"], "%s：一致、顺序对、原数组没动" % k)
	t.eq(r["en"], "Pa", "隔离英文名")
	t.eq(r["en_missing"], "测pb", "没写英文名退回中文名")
	t.eq(Mod334Tags.registry_print(), before, "看完注册表还原")
	t.is_null(TagRegistry.get_def(&"mod334_child"), "临时定义拿掉了")


static func run_override_restore(t: TestCase) -> void:
	t.begin("MOD-334 隔离定义盖掉真定义（素材改成内部）时只在里面生效，出来后真定义放回")
	var fake := _tag("material", "kind", [], true)
	var inside: bool = Mod334Tags.with_defs([fake], func() -> bool: return TagRegistry.is_internal(&"material"))
	t.check(inside, "里面素材是内部")
	t.check(not TagRegistry.is_internal(&"material"), "出来后不是")
	t.eq(TagRegistry.name_of(&"material", "zh"), "素材", "名字也回来了")
