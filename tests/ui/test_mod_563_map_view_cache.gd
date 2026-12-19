## MOD-563：已显示地图的区块与岔路口缓存，在校验、改边、改区、换图与镜头变化后是否与新建视图一致
extends RefCounted

const X := preload("res://core/run/mod_563/mod563_cache.gd")
const EDITOR := "res://ui/map_editor/map_editor.tscn"


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod563Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod563Config.from({"map.view_cache_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod563Config.from({"map.view_cache_detail": 2})).get("why", "")), "invalid", "非布尔")
	var c := Mod563Config.from({"map.view_cache_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod563Run.restore(JSON.parse_string(JSON.stringify(Mod563Run.save(c)))).why(), "off", "存读回")


static func run_picks(t: TestCase) -> void:
	t.begin("挑点：原图有区、有三岔路口、两对远点")
	var g := X.original(7)
	var p := X.picks(g)
	t.check(int(p["m"]) >= 0, "区内成员 %d" % int(p["m"]))
	t.check(int(p["z2"]) != int(p["z1"]), "另一个区号")
	t.eq((p["tri"] as Array).size(), 3, "三岔路口")
	t.eq((p["far"] as Array).size(), 2, "两对远点")
	t.check(int(p["plain"]) >= 0, "普通点")
	t.eq(X.without_zones(g).zones, {}, "去区副本没有区")
	t.check(not X.original(7).zones.is_empty(), "原图不受影响")


static func _col(r: Dictionary, k: String) -> Array:
	return (r["rows"] as Array).map(func(x: Dictionary) -> String: return String(x[k]))


static func frame_scenes(t: TestCase, root: Window) -> void:
	t.begin("情形：显示层缓存与新建视图对照")
	var ed = load(EDITOR).instantiate()
	root.add_child(ed)
	var c := X.new()
	c.editor = ed
	c.factory = func() -> Object:
		var v := MapView.new()
		root.add_child(v)
		return v
	var rows := {}
	for sc: Dictionary in X.scenes(7, 11):
		var r: Dictionary = c.run_scene(sc)
		rows[r["name"]] = r
	ed.queue_free()
	t.eq(rows.size(), 10, "10 个情形")
	var a: Dictionary = rows["章节原图·连续校验"]
	t.eq(a["hits"], [1, 2, 3, 4, 5, 7], "原图连续校验：版本不动，两份缓存都命中")
	t.eq(a["stale"], [], "原图无偏差")
	var b: Dictionary = rows["手绘副本含传送·连续校验"]
	t.eq(b["stale"], [], "含传送：无偏差")
	for i in [3, 4, 5, 7]:
		var row: Dictionary = b["rows"][i]
		t.eq(int(row["ver"][1]) - int(row["ver"][0]), 4, "两条传送：每次校验版本 +4（第 %d 步）" % i)
		t.eq([row["zone"], row["junction"]], ["仅缓存重算", "仅缓存重算"], "只是缓存重算（第 %d 步）" % i)
	var s: Dictionary = rows["同版本不同图"]
	t.eq(_col(s, "zone"), ["首次计算", "换图重算", "拓扑改变", "拓扑改变"], "同版本换图都重算")
	t.eq(s["stale"], [], "同版本换图无偏差")
	t.eq(rows["预热后重复校验"]["hits"], [1, 4, 5, 6, 7, 8], "预热后校验命中")
	var cam: Dictionary = rows["缩放平移"]
	t.eq(_col(cam, "zone"), ["首次计算", "镜头重算", "镜头重算", "镜头重算", "镜头重算", "镜头重算", "镜头重算"], "镜头一动区块就重算")
	t.eq(_col(cam, "junction"), ["首次计算", "命中", "命中", "命中", "命中", "命中", "命中"], "路口不随镜头重算")
	var e: Dictionary = rows["改边"]
	t.eq(_col(e, "junction"), ["首次计算", "拓扑改变", "拓扑改变", "命中"], "改边：路口跟着变")
	var z: Dictionary = rows["改区不改边"]
	t.eq(int(z["first"]), 1, "改区：第 1 步就未刷新")
	t.eq(z["stale"], [1, 2, 3, 5, 6], "改区后校验、重画都不刷新，镜头一动才刷新")
	t.eq(_col(z, "junction").count("旧图未刷新"), 0, "改区不影响路口")
	var d: Dictionary = rows["改危险等级（无区图）"]
	t.eq(d["stale"], [1, 2, 4], "无区图改危险等级同样未刷新到镜头变化")
	t.eq(rows["删区内点"]["stale"], [], "删点加版本：刷新")
	var k: Dictionary = rows["直接改边类型"]
	t.eq(k["stale"], [1, 2], "直接改 kind：路口未刷新，校验（传送删了又加）后刷新")
	t.eq(_col(k, "zone").count("旧图未刷新"), 0, "直接改 kind：区块不受影响")
