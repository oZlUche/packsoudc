## MOD-393：物品拿放的材质选择与音效表对应（[Mod393MaterialCues]）。归类逐组还原、拿起 / 放下的键分三列查（分类 / 查表 / 文件）；
## 临时表测单跳别名、链式别名、缺目标、空 files 与重载残留。不播放，不改表和素材。
extends RefCounted

const M := preload("res://core/audio/mod_393/mod393_material_cues.gd")
const TMP := "user://mod393_cues_test.json"
const NONE := "user://mod393_music_none.json"


static func _def(id: String, material: String = "", tags: Array = [], bag: bool = false) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(["1"])
	d.material = material
	var tt: Array[StringName] = []
	for x in tags:
		tt.append(StringName(x))
	d.tags = tt
	d.is_bag = bag
	return d


static func _write(d: Dictionary) -> void:
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


static func _clean() -> void:
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))


static func run_order(t: TestCase) -> void:
	t.begin("MOD-393 · 优先顺序：重物兼木质 → 金属、包兼金属 → 金属、无材质 → 布、缺定义 → 布、普通布类 → 布、空包 → 皮")
	var heavy_wood := M.trace(_def("hw", "wood", ["heavy"]))
	t.eq(heavy_wood["chosen"], SfxMaterial.METAL, "重物兼木质：金属")
	t.eq(heavy_wood["hits"], [{"group": "metal", "tag": "heavy", "via": "tag"}, {"group": "leather", "tag": "wood", "via": "material"}],
		"两组都命中：heavy 走标签、wood 走材质字段，金属组在前挡住皮组")
	var metal_bag := M.trace(_def("mb", "metal", [], true))
	t.eq([metal_bag["chosen"], metal_bag["reason"], metal_bag["tag"]], [SfxMaterial.METAL, M.BY_GROUP, "metal"], "包兼金属：按金属，不按包")
	t.eq([M.trace(_def("bare"))["chosen"], M.trace(_def("bare"))["reason"]], [SfxMaterial.CLOTH, M.BY_DEFAULT], "无材质无标签：布（兜底）")
	t.eq([M.trace(null)["chosen"], M.trace(null)["reason"], M.trace(null)["pick"]], [SfxMaterial.CLOTH, M.BY_NULL, &"bag.pick.cloth"], "缺定义：布")
	var cloth := M.trace(_def("c", "cloth"))
	t.eq([cloth["chosen"], cloth["reason"], cloth["hits"]], [SfxMaterial.CLOTH, M.BY_DEFAULT, []], "普通布类：不在任何组，走兜底")
	t.eq([M.trace(_def("b", "", [], true))["chosen"], M.trace(_def("b", "", [], true))["reason"]], [SfxMaterial.LEATHER, M.BY_BAG], "空包：皮")
	t.eq(M.trace(_def("both", "stone", ["stone"]))["hits"][0]["via"], "both", "材质和标签同一个：记 both")
	var mismatch: Array[String] = []
	for d in [_def("hw", "wood", ["heavy"]), _def("mb", "metal", [], true), _def("bare"), null, _def("c", "cloth"), _def("b", "", [], true),
			_def("f", "flesh"), _def("h", "herb", ["leather"]), _def("g", "gem"), _def("cl", "clay", [], true)]:
		var tc := M.trace(d)
		if tc["chosen"] != SfxMaterial.of(d) or tc["pick"] != SfxMaterial.pick_cue(d) or tc["place"] != SfxMaterial.place_cue(d):
			mismatch.append(String(tc["id"]))
	t.eq(mismatch, [] as Array[String], "十种构造和 SfxMaterial 实际结果一致")


static func run_default(t: TestCase) -> void:
	t.begin("MOD-393 · 默认表：6 个拿放键都在、都有文件；全库每件归类和实际一致、两声都能找到")
	var table := CueTable.load_default()
	var grid := M.cue_grid(table)
	t.eq(grid.map(func(g): return g["lookup"]), [M.FOUND, M.FOUND, M.FOUND, M.FOUND, M.FOUND, M.FOUND], "6 个键查表都找到")
	t.check(grid.all(func(g): return bool(g["all_exist"]) and not bool(g["alias"])), "6 个键都是真名、文件都在")
	var db := ItemDatabase.new()
	db.load_dir()
	var cat := M.catalog(db, table)
	t.eq(cat["bad"], [] as Array[String], "全库没有对不上或缺声的")
	var total := 0
	for k in cat["by_class"]:
		total += int(cat["by_class"][k])
	t.eq(total, db.all_ids().size(), "每件都归了一类")
	t.check(int(cat["by_class"].get("metal", 0)) > 0 and int(cat["by_class"].get("leather", 0)) > 0 and int(cat["by_class"].get("cloth", 0)) > 0,
		"三类都有件（%s）" % [cat["by_class"]])
	var gone := M.check(db.get_def(&"mod393_no_such_item"), table)
	t.check(gone["trace"]["reason"] == M.BY_NULL and bool(gone["ok"]), "缺定义的 id：按布，布的两声都在")
	t.eq(M.check(db.get_def(&"mithril_sword"), table)["pick"]["files"][0]["file"], "sfx/bag_pick_metal.ogg", "秘银剑拿起：金属那个文件")


static func run_alias(t: TestCase) -> void:
	t.begin("MOD-393 · 临时表：单跳别名找到、链式别名和缺目标被去掉查不到、文件不在和空 files 分开记")
	_write({
		"bag.pick.metal": {"files": ["sfx/bag_pick_metal.ogg"]},
		"bag.place.metal": {"alias": "bag.pick.metal"},
		"bag.pick.leather": {"alias": "bag.place.metal"},
		"bag.place.leather": {"alias": "bag.nowhere"},
		"bag.pick.cloth": {"files": ["sfx/mod393_nope.ogg"]},
		"bag.place.cloth": {"files": []},
	})
	var table := CueTable.new()
	table.load_files(TMP, NONE)
	var g := M.cue_grid(table)
	t.eq(g.map(func(x): return x["lookup"]), [M.FOUND, M.FOUND, M.MISSING, M.MISSING, M.FOUND, M.EMPTY_FILES], "逐键查表")
	t.check(bool(g[1]["alias"]) and g[1]["resolved"] == &"bag.pick.metal" and bool(g[1]["all_exist"]), "单跳别名：解到真名、文件在")
	t.check(not bool(g[2]["alias"]) and not bool(g[3]["alias"]), "链式、缺目标的别名读表时就去掉了（不再当别名）")
	t.check(not bool(g[4]["all_exist"]) and not bool(g[4]["files"][0]["exists"]), "文件不在：查表找到、文件一列记否")
	t.check(not bool(g[5]["all_exist"]) and (g[5]["files"] as Array).is_empty(), "空 files：单记 empty_files")
	t.eq(table.errors.size(), 2, "读表报两条：链、缺目标（%s）" % [table.errors])
	var bag := M.check(_def("pack", "", [], true), table)
	t.check(bag["agrees"] and not bool(bag["ok"]), "空包：归类对得上，但皮的拿起声查不到 → 不通过")
	_clean()


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-393 · 重载残留：同一个表对象先读临时表再读默认表（反过来也一样），别名、错误、空键都不留")
	_write({"bag.place.metal": {"alias": "bag.pick.metal"}, "bag.pick.metal": {"files": ["sfx/bag_pick_metal.ogg"]}, "x.extra": {"alias": "x.none"}})
	var table := CueTable.new()
	table.load_files(TMP, NONE)
	t.check(table.resolve(&"bag.place.metal") == &"bag.pick.metal" and not table.errors.is_empty(), "临时表：放下金属是别名、有一条错")
	table.load_files(CueTable.CUES_PATH, CueTable.MUSIC_PATH)
	var g := M.cue_grid(table)
	t.check(g.all(func(x): return x["lookup"] == M.FOUND and not bool(x["alias"]) and bool(x["all_exist"])), "换回默认表：6 键都是真名、文件都在")
	t.eq(table.errors, [] as Array[String], "错误清空")
	table.load_files(TMP, NONE)
	t.eq(M.cue_grid(table).map(func(x): return x["lookup"]), [M.FOUND, M.FOUND, M.MISSING, M.MISSING, M.MISSING, M.MISSING], "再读临时表：默认表的皮 / 布键不留")
	t.check(table.music.is_empty(), "配乐也清空（临时配乐表不存在）")
	_clean()


static func run_readonly(t: TestCase) -> void:
	t.begin("MOD-393 · 只读：查表、全库走一遍后表内容和 cues.json 原文都不变")
	var before_text := FileAccess.get_file_as_string(CueTable.CUES_PATH)
	var table := CueTable.load_default()
	var before := JSON.stringify([table.cues, table.aliases, table.errors])
	var db := ItemDatabase.new()
	db.load_dir()
	M.catalog(db, table)
	M.cue_grid(table)
	t.eq(JSON.stringify([table.cues, table.aliases, table.errors]), before, "表对象没变")
	t.eq(FileAccess.get_file_as_string(CueTable.CUES_PATH), before_text, "cues.json 没变")
