## 468：独立编辑器的后台接口（道具；事件、百科共用的那几处）—— 不开窗口、不起 HTTP，直接调接口对象。
## 断言只针对机制：跑在真实数据上；往盘上写的（探针道具、几件道具原样再存一遍）用完都放回，逐字节相同
extends RefCounted

const ITEMS_API := "res://tools/editor_app/items_api.gd"
const PROBE := "zz_items_probe_468"
## 原样再存一遍要逐字节不变：字典先后（armor_piercer 的 base_stats）、写明的空串（bloodbone_spike 的 damage_stat：默认是 damage）、
## 库里构件的引用（arc_coil_core）、装载格（grand_magus_staff）、增益格（whetstone）
const SAMPLES := ["armor_piercer", "bloodbone_spike", "arc_coil_core", "grand_magus_staff", "whetstone"]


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


static func _write(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)
		f.close()
