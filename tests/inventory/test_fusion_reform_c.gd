## 合成与锻造改造 C 批（报告 307 第三、四节）：新增六张拼接配方 —— 三张局内限定（成品照旧不进随机来源），三张另加的（成品原来的随机来源照旧）
extends RefCounted

const NEW := {
	&"fuse_flame_fang": [&"bloodbone_spike", &"fire_gland", &"flame_fang"],
	&"fuse_frost_fang": [&"bloodbone_spike", &"frost_gland", &"frost_fang"],
	&"fuse_thunder_heavy_crossbow": [&"heavy_crossbow", &"shock_sac", &"thunder_heavy_crossbow"],
	&"fuse_bloodletter": [&"cleaver", &"beast_fang", &"bloodletter"],
	&"fuse_horn_bow": [&"shortbow", &"antler", &"horn_bow"],
	&"fuse_heavy_crossbow": [&"steel_crossbow", &"hardwood_plank", &"heavy_crossbow"],
}
const LIMITED: Array[StringName] = [&"flame_fang", &"frost_fang", &"thunder_heavy_crossbow"]


static func run_new_pairs(t: TestCase) -> void:
	t.begin("307 C 批 · 六张新拼接配方：配得上、成品放得进棋盘；局内限定的三件不进随机来源，另加的三件照旧在")
	var db := ItemDatabase.new()
	db.load_dir()
	var recipes := RecipeDef.load_all()
	var pool := db.ids()
	for id in NEW:
		var spec: Array = NEW[id]
		var r := RecipeDef.find(recipes, spec[0], spec[1])
		t.check(r != null and r.id == id and r.output == spec[2], "%s：%s + %s → %s" % [id, spec[0], spec[1], spec[2]])
		var board := GridInventory.new(Vector2i(10, 6), 1, false)
		var b := ItemInstance.create(db.get_def(spec[1]))
		board.try_add(b, true)
		board.remove(b.uid)
		t.check(not Fusion.landing(board, [b], db.get_def(spec[2])).is_empty() or board.try_add(ItemInstance.create(db.get_def(spec[2])), true), "%s：成品放得进棋盘" % id)
		t.eq(pool.has(spec[2]), not LIMITED.has(spec[2]), "%s：随机来源%s" % [spec[2], "不出" if LIMITED.has(spec[2]) else "照旧"])


## 310 第四步：「不进随机来源」（原 forged_only）的道具，作者数据里除了道具本身、拼接与铁匠配方，没有别处点名它（事件奖励、集市、商店、敌人、地图、章节开局都不行）。
## 三角色（#2903）起，角色出征借件（`loan_kit`）也是固定来源：角色文件只许在借件里点名它们，别的字段照旧不行
static func run_no_random_source(t: TestCase) -> void:
	t.begin("310 · 不进随机来源：生成池里没有、图鉴照列；作者数据只有道具、配方、铁匠配方提到它们")
	var db := ItemDatabase.new()
	db.load_dir()
	var ids: Array[String] = []
	for id in db.all_ids():
		var d := db.get_def(id)
		if d.is_no_random_source() and not d.is_blessed():
			ids.append(String(id))
	t.eq(ids.size(), 41, "41 件（3 件局内限定 + 15 件材料打造 + 366 的 3 件守卫联动道具和它们的失效版 + 大地之神压缩出的大地结晶 + 458 的 5 档烤肉 + 三角色的 10 件：借件 4、破烂摊废品 3、拆解零件 2、投射背包 1 + 甲胄铺点名的狭缝盾 1）")
	var pool := db.ids()
	var codex := db.ids(true)
	t.check(ids.all(func(id: String) -> bool: return not pool.has(StringName(id)) and codex.has(StringName(id))), "生成池里没有、图鉴照列")
	var hits: Array[String] = []
	_scan("res://data", ids, hits)
	t.eq(hits, [] as Array[String], "别处没点名")
	var loose: Array[String] = []
	for ch: CharacterDef in GameFlow.load_characters():
		var lent := {}
		for row: Dictionary in ch.loan_kit:
			lent[String(row.get("id", ""))] = true
		var text := FileAccess.get_file_as_string("res://data/authoring/characters/%s.json" % ch.id)
		for id in ids:
			if text.contains("\"%s\"" % id) and not lent.has(id):
				loose.append("%s: %s" % [ch.id, id])
	t.eq(loose, [] as Array[String], "角色文件只在出征借件里点名")


## 360 A12：难度表按敌人池点名守卫带的联动道具（只给那一名守卫，不是随机来源）
## 角色文件另查（只许借件点名），这里跳过
## ITEM-SLIT-SHIELD：集市固定摊点名（`extra_ids` / `staple_ids`）也是固定来源，见 [method Market._named_only]
const _ALLOWED_DIRS := ["items", "recipes", "smith_recipes", "tags", "difficulties", "characters", "market_stalls"]


static func _scan(dir_path: String, ids: Array[String], hits: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not _ALLOWED_DIRS.has(sub) and not sub.begins_with("."):
			_scan(dir_path.path_join(sub), ids, hits)
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var text := FileAccess.get_file_as_string(dir_path.path_join(f))
		for id in ids:
			if text.contains("\"%s\"" % id):
				hits.append("%s/%s: %s" % [dir_path, f, id])
