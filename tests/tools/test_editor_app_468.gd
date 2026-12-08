## 468：独立编辑器的后台接口（道具；事件、百科共用的那几处）—— 不开窗口、不起 HTTP，直接调接口对象。
## 断言只针对机制：跑在真实数据上；往盘上写的（探针道具、几件道具原样再存一遍）用完都放回，逐字节相同
extends RefCounted

const ITEMS_API := "res://tools/editor_app/items_api.gd"
const PROBE := "zz_items_probe_468"
## 原样再存一遍要逐字节不变：字典先后（armor_piercer 的 base_stats）、写明的空串（bloodbone_spike 的 damage_stat：默认是 damage）、
## 库里构件的引用（arc_coil_core）、装载格（grand_magus_staff）、增益格（whetstone）
const SAMPLES := ["armor_piercer", "bloodbone_spike", "arc_coil_core", "grand_magus_staff", "whetstone"]
## 老文件把 material_slots 写在了最后：存一次挪到导出器的位置（内容不变），所以只比内容
const RECIPES_REORDERED := ["smith_mage_staff", "smith_magus_staff"]


## 后台（backend.gd）给接口的那几样：存过的文件、让别的接口重读、导入新图
class FakeApp extends Node:
	var touched: Dictionary = {}
	var forgot: Array[String] = []

	func forget_others(keep: String) -> void:
		forgot.append(keep)

	func import_assets() -> void:
		pass


static func _api(app: Node) -> Object:
	return (load(ITEMS_API) as GDScript).new(app)


static func _res(url: String) -> String:
	return "res://" + url.trim_prefix("/res/")


static func _body(reply: Variant) -> Dictionary:
	return JSON.parse_string((reply as Dictionary)["body"].get_string_from_utf8())


static func run_items_meta(t: TestCase) -> void:
	t.begin("468 道具接口 · 字段表、库里的构件、悬浮窗外观")
	var app := FakeApp.new()
	var api := _api(app)
	var meta: Dictionary = api.call("meta")
	var schema: Dictionary = meta["schema"]
	t.check((schema["classes"] as Dictionary).has("ItemDef"), "字段表从 ItemDef 反射")
	var names: Array = (schema["classes"]["ItemDef"]["fields"] as Array).map(func(f: Dictionary) -> String: return String(f["name"]))
	t.check(not names.has("id") and not names.has("shape"), "id、形状在页面上专门改，表单里没有")
	t.check(names.has("combat") and names.has("adjacency") and names.has("tags"), "战斗、邻接、标签在表单里")
	var adj: Array = (schema["classes"]["AdjacencyProfile"]["fields"] as Array).map(func(f: Dictionary) -> String: return String(f["name"]))
	for k in ["grant_cells", "receive_cells", "load_cells"]:
		t.check(not adj.has(k), "%s 在画板上画，表单里没有" % k)
	var lib: Dictionary = schema["lib"]
	var effects: Array = lib.get("CombatEffect", [])
	t.check(not effects.is_empty() and effects.all(func(r: Dictionary) -> bool: return String(r["ref"]).begins_with("@") and (r["data"] as Dictionary).has("type")),
		"库里的效果写成 @id 引用，断开时复制出来的那份带 type")
	var buffs: Array = lib.get("BuffDef", [])
	t.check(not buffs.is_empty() and not String(buffs[0]["ref"]).begins_with("@"), "库里的增益按 id 引用")
	var tip: Dictionary = meta["tip"]
	t.eq((tip["frames"] as Array).size(), ItemTooltip.RARITY_NAMES.size(), "每一档稀有度一种悬浮窗外框")
	for url in tip["frames"] + [tip["stone"]]:
		t.check(FileAccess.file_exists(_res(String(url))), "悬浮窗贴图在：" + String(url))
	for kind in meta["board"]["icons"]:
		t.check(FileAccess.file_exists(_res(String(meta["board"]["icons"][kind]))), "%s 格位图标在" % kind)
	t.eq((meta["rarity"] as Array).size(), ItemTooltip.RARITY_NAMES.size(), "稀有度名字与颜色")
	app.free()


static func run_items_check(t: TestCase) -> void:
	t.begin("468 道具接口 · 校验、悬浮说明、战斗力")
	var app := FakeApp.new()
	var api := _api(app)
	var all: Array = api.call("items")
	t.eq(all.size(), ContentPaths.ids_in(ContentPaths.AUTHORING_ITEMS).size(), "列表就是作者数据目录里的道具")
	var bad: Array[String] = []
	for data in all:
		var r: Dictionary = api.call("check", data)
		if not (r["errors"] as Array).is_empty() or String(r["tip"].get("head", "")) == "" or not String(r["power"].get("head", "")).begins_with("战斗力"):
			bad.append(String(data["id"]))
	t.eq(bad, [] as Array[String], "盘上每件道具都校验通过，有悬浮说明和战斗力")
	var broken: Dictionary = api.call("check", {"id": PROBE, "shape": ["0"]})
	t.check(not (broken["errors"] as Array).is_empty() and (broken["tip"] as Dictionary).is_empty(), "形状是空的：报错，不画悬浮说明")
	var one: Dictionary = api.call("default_weapon", 1)
	var four: Dictionary = api.call("default_weapon", 4)
	t.check(float(four["base_stats"]["damage"]) > float(one["base_stats"]["damage"]), "新建武器的默认伤害随格数变大")
	var weapon: Dictionary = api.call("check", {"id": PROBE, "display_name": "x", "shape": ["1", "1"], "tags": ["weapon"], "combat": api.call("default_weapon", 2)})
	t.eq(weapon["errors"], [], "预填的那套能直接用：武器校验通过")
	t.check(int(weapon["auto"]["value"]) > 0 and int(weapon["auto"]["weight"]) > 0, "价值、重量填 0 时给出自动算的数")
	# 回给页面的 JSON 不排键：字典的先后原样回到盘上（排了的话原样再存，base_stats 里的先后会变）
	var listed := _body(api.call("handle", "GET", "list", {}))
	var ap: Dictionary = (listed["items"] as Array).filter(func(d: Dictionary) -> bool: return d["id"] == "armor_piercer")[0]
	var on_disk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file("items", "armor_piercer")))
	t.eq((ap["combat"]["base_stats"] as Dictionary).keys(), (on_disk["combat"]["base_stats"] as Dictionary).keys(), "列表里字典的键按盘上的先后")
	app.free()


static func run_items_save(t: TestCase) -> void:
	t.begin("468 道具接口 · 原样再存逐字节不变、存删探针")
	var app := FakeApp.new()
	var api := _api(app)
	for id in SAMPLES:
		var sample_file := ContentPaths.authoring_file("items", id)
		var sample_asset := ContentPaths.asset_file("items", id)
		var text := FileAccess.get_file_as_string(sample_file)
		var tres := FileAccess.get_file_as_bytes(sample_asset)
		var again: Dictionary = api.call("save", JSON.parse_string(text))
		t.check(bool(again["ok"]), "%s 存得下" % id)
		t.eq(FileAccess.get_file_as_string(sample_file), text, "%s 原样再存，JSON 逐字节不变" % id)
		_write(sample_file, text.to_utf8_buffer())
		_write(sample_asset, tres)
	t.check(app.forgot.has("items"), "存了道具：别的接口读过的道具库作废")

	var probe := {"id": PROBE, "display_name": "探针", "shape": ["11"], "tags": ["weapon"], "combat": api.call("default_weapon", 2),
		"adjacency": {"grant_cells": [[0, -1]]}}
	var r: Dictionary = api.call("save", probe)
	var file := ContentPaths.authoring_file("items", PROBE)
	var asset := ContentPaths.asset_file("items", PROBE)
	t.check(bool(r["ok"]) and FileAccess.file_exists(file) and FileAccess.file_exists(asset), "新道具存出 JSON 和 .tres")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	t.eq(saved.get("description", null), "", "说明留空给作者写（导出器总写出这个键）")
	var cells: Array = (saved["adjacency"]["grant_cells"] as Array).map(func(c: Array) -> Vector2i: return Vector2i(int(c[0]), int(c[1])))
	t.eq(cells, [Vector2i(0, -1)], "增益格写成相对原点的偏移")
	t.check(app.touched.has(file) and app.touched.has(asset), "存过的两个文件记进待同步")
	t.check(not (api.call("refs", "longsword") as Array).is_empty(), "长剑被别的文件写着（删除前会列出来）")
	t.eq(api.call("refs", PROBE), [], "探针没人用")
	var d: Dictionary = api.call("delete", PROBE)
	t.check(bool(d["ok"]) and not FileAccess.file_exists(file) and not FileAccess.file_exists(asset), "删除拿掉 JSON 和 .tres")
	t.check(not bool((api.call("delete", PROBE) as Dictionary)["ok"]), "删没有的道具：说没有，不动盘")
	for p in [file, asset]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	ContentLibrary.reset()
	app.free()


## 作者 12-08「关于道具的合成，是否也可以编辑？」：「合成」页的两种配方（局内合成、铁匠铺）
static func run_items_recipes(t: TestCase) -> void:
	t.begin("468 道具接口 · 合成配方：列出、校验、原样再存逐字节不变、存改删探针")
	var app := FakeApp.new()
	var api := _api(app)
	var all: Dictionary = api.call("recipes")
	t.eq((all["fuse"] as Array).size(), ContentPaths.ids_in(ContentPaths.dirs_of("recipes")[0]).size(), "局内合成配方全列出来")
	t.eq((all["smith"] as Array).size(), ContentPaths.ids_in(ContentPaths.dirs_of("smith_recipes")[0]).size(), "铁匠铺配方全列出来")
	t.eq(int(all["defaults"]["smith"]["level"]), 1, "默认值从类里读（铁匠铺等级默认 1）")
	var meta: Dictionary = all["smith_meta"]
	t.eq((meta["groups"] as Array).map(func(g: Array) -> String: return g[0]), Array(SmithRecipeDef.GROUPS), "大类和铁匠铺左列同一张表")
	var mats: Array = (meta["materials"] as Array).map(func(m: Array) -> String: return m[0])
	t.check(mats.has("metal") and mats.has("crystal:fire"), "材质格能选材质，也能选一族魔晶石")
	t.check((meta["techs"] as Array).any(func(x: Array) -> bool: return x[0] == "smithy" and int(x[2]) >= 1), "科技带级数上限")

	var unclean: Array[String] = []
	var changed: Array[String] = []
	var reordered: Array[String] = []
	for kind in ["fuse", "smith"]:
		var content := "recipes" if kind == "fuse" else "smith_recipes"
		for raw in all[kind]:
			var rid := String((raw as Dictionary)["id"])
			var c: Dictionary = api.call("recipe_check", kind, raw, rid)
			if not (c["errors"] as Array).is_empty():
				unclean.append(rid)
			var rfile := ContentPaths.authoring_file(content, rid)
			var rasset := ContentPaths.asset_file(content, rid)
			var text := FileAccess.get_file_as_string(rfile)
			var tres := FileAccess.get_file_as_bytes(rasset)
			api.call("recipe_save", kind, JSON.parse_string(text), rid)
			var after := FileAccess.get_file_as_string(rfile)
			if JSON.parse_string(after) != JSON.parse_string(text):
				changed.append(rid)
			elif after != text and not RECIPES_REORDERED.has(rid):
				reordered.append(rid)
			_write(rfile, text.to_utf8_buffer())
			_write(rasset, tres)
	t.eq(unclean, [] as Array[String], "现有配方全部校验干净")
	t.eq(changed, [] as Array[String], "现有配方原样再存，内容不变")
	t.eq(reordered, [] as Array[String], "除了两份老文件，原样再存逐字节不变")

	var dup: Dictionary = api.call("recipe_check", "fuse", {"id": "zz_dup", "inputs": ["hand_axe", "whetstone"], "output": "knife", "adjacent": true}, "")
	t.check((dup["errors"] as Array).any(func(e: Dictionary) -> bool: return String(e["message"]).contains("fuse_battle_axe")), "同样两件已经有拼法：报出是哪条")
	var clash: Dictionary = api.call("recipe_check", "fuse", {"id": "fuse_battle_axe", "inputs": ["knife", "zz_no_such"], "output": "knife", "adjacent": true}, "")
	var paths: Array = (clash["errors"] as Array).map(func(e: Dictionary) -> String: return e["path"])
	t.check(paths.has("id") and paths.has("inputs[1]"), "id 撞了别的配方、道具库里没有：都报")
	var tech: Dictionary = api.call("recipe_check", "smith", {"id": "zz_t", "output": "longsword", "inputs": {"steel_ingot": 1}, "group": "blade", "tech": "smithy", "tech_level": 99}, "")
	t.check((tech["errors"] as Array).any(func(e: Dictionary) -> bool: return String(e["path"]).ends_with("tech_level")), "科技级数超了：照导入器报")

	var beeswax := load(ContentPaths.asset_file("items", "beeswax")) as ItemDef
	var pumpkin := load(ContentPaths.asset_file("items", "big_pumpkin")) as ItemDef
	var fuse := {"id": "zz_probe_fuse", "inputs": ["beeswax", "turnip"], "output": "big_pumpkin", "adjacent": true}
	var r: Dictionary = api.call("recipe_save", "fuse", fuse, "")
	var f1 := ContentPaths.authoring_file("recipes", "zz_probe_fuse")
	var a1 := ContentPaths.asset_file("recipes", "zz_probe_fuse")
	t.check(bool(r["ok"]) and FileAccess.file_exists(f1) and FileAccess.file_exists(a1), "新配方存出 JSON 和 .tres")
	t.check(app.touched.has(f1) and app.touched.has(a1), "存过的配方记进待同步")
	t.check(ItemTooltip.fusions_line(beeswax).contains(Names.of(pumpkin)), "存完游戏的悬浮说明马上认这条（可拼为）")
	fuse["id"] = "zz_probe_fuse2"
	r = api.call("recipe_save", "fuse", fuse, "zz_probe_fuse")
	var f2 := ContentPaths.authoring_file("recipes", "zz_probe_fuse2")
	t.check(bool(r["ok"]) and FileAccess.file_exists(f2) and not FileAccess.file_exists(f1) and not FileAccess.file_exists(a1), "改 id：换文件名，旧的两份删掉")
	r = api.call("recipe_delete", "fuse", "zz_probe_fuse2")
	t.check(bool(r["ok"]) and not FileAccess.file_exists(f2), "删配方")
	t.check(not ItemTooltip.fusions_line(beeswax).contains(Names.of(pumpkin)), "删完悬浮说明里也没了")

	var smith := {"id": "zz_probe_smith", "output": "longsword", "inputs": {"steel_ingot": 2}, "material_slots": [{"material": "crystal:fire", "min": 2, "count": 1}],
		"funds": 10, "group": "blade", "tech": "smithy", "tech_level": 2}
	r = api.call("recipe_save", "smith", smith, "")
	var fs := ContentPaths.authoring_file("smith_recipes", "zz_probe_smith")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(fs)) if FileAccess.file_exists(fs) else {}
	t.check(bool(r["ok"]), "铁匠铺配方存得下（素材、魔晶石格、科技）")
	t.eq(saved.keys(), ["id", "output", "inputs", "material_slots", "funds", "group", "tech", "tech_level"], "照导出器的先后写，默认的等级不写")
	r = api.call("recipe_delete", "smith", "zz_probe_smith")
	t.check(bool(r["ok"]) and not FileAccess.file_exists(fs), "删铁匠铺配方")
	t.check(not bool((api.call("recipe_delete", "smith", "zz_probe_smith") as Dictionary)["ok"]), "删没有的配方：说没有，不动盘")
	for p in [f1, a1, f2, ContentPaths.asset_file("recipes", "zz_probe_fuse2"), fs, ContentPaths.asset_file("smith_recipes", "zz_probe_smith")]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	ItemTooltip.forget_recipes()
	app.free()


static func _write(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)
		f.close()
