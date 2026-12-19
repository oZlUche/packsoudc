## MOD-421：作者 JSON 与运行资产逐项对照；样例只在 user://mod421 临时副本里改，正式目录只读
extends RefCounted

const X := preload("res://core/run/mod_421/mod421_parity.gd")

static var _c: Dictionary = {}


static func _cases() -> Dictionary:
	if _c.is_empty():
		_c = X.cases("t")
	return _c


static func _kinds(row: Dictionary) -> Array:
	return (row["diffs"] as Array).map(func(d: Dictionary) -> String: return String(d["kind"]))


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原检查照跑；未知键留；存读回")
	var on := X.look()
	t.check(on["why"] == "" and on.has("real"), "缺省开")
	var off := X.look({"content.asset_parity_detail": false})
	t.check(off["why"] == "off" and not off.has("real") and int(off["host"]) == 0, "关：原检查照跑")
	t.eq(String(X.look({"content.asset_parity_detail": 1})["why"]), "invalid", "非布尔")
	var c := Mod421Config.from({"content.asset_parity_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod421Run.restore(JSON.parse_string(JSON.stringify(Mod421Run.save(c)))).why(), "off", "存读回")


static func run_real(t: TestCase) -> void:
	t.begin("正式目录只读：原 check_kind 与本模块同步骤问题数一致")
	for kind: String in X.SAMPLES:
		var r := X.real_kind(kind)
		t.check(int(r["files"]) > 0, "%s 有 %d 份" % [kind, int(r["files"])])
		t.eq(int(r["mine"]), int(r["host"]), "%s：原检查 %d 条，本模块 %d 份" % [kind, int(r["host"]), int(r["mine"])])


static func run_clean(t: TestCase) -> void:
	t.begin("临时副本原样：两边都有，全部一致，文本也一致")
	var c: Dictionary = _cases()["clean"]
	t.eq(int(c["problems"]), 0, "无问题")
	for r: Dictionary in c["rows"]:
		t.check(r["verdict"] == "same" and (r["diffs"] as Array).is_empty() and bool(r["text_same"]), "%s 一致" % r["id"])
	t.check(String(_cases()["base"]).begins_with("user://mod421/"), "只在临时目录")


static func run_sides(t: TestCase) -> void:
	t.begin("单边缺项与孤儿：双向清单两边各认出一份")
	var s: Dictionary = _cases()["sides"]
	var by := {}
	for r: Dictionary in s["inventory"]:
		by[r["id"]] = r["side"]
	t.eq(String(by.get("mod421_extra", "")), "json_only", "只有 JSON")
	t.eq(String(by.get("mod421_orphan", "")), "asset_only", "孤儿资产")
	t.eq(int(s["problems"]), 2, "两份问题，其余一致")
	var v := {}
	for r: Dictionary in s["rows"]:
		v[r["id"]] = r["verdict"]
	t.check(v["mod421_extra"] == "missing_asset" and v["mod421_orphan"] == "orphan" and v["fire"] == "same", "结论")


static func run_key_order(t: TestCase) -> void:
	t.begin("键序变化：内容一样，原检查判一致；文本已不同")
	var r: Dictionary = _cases()["key_order"]
	t.check(r["verdict"] == "same" and (r["diffs"] as Array).is_empty(), "判一致")
	t.check(not bool(r["text_same"]), "文本不同（按字节比会误报）")


static func run_arrays(t: TestCase) -> void:
	t.begin("数组：顺序对调算差异；长度变化原检查只报件数，不报从哪一件起不同")
	var o: Dictionary = _cases()["array_order"]
	t.eq(String(o["host_path"]), "entries[0].bag", "对调：首差 entries[0].bag")
	t.check((o["diffs"] as Array).size() >= 2, "全部差异 %d 条" % (o["diffs"] as Array).size())
	var n: Dictionary = _cases()["nested_len"]
	t.check(String(n["host_first"]).contains("件数不同"), "删中间一件：原检查 %s" % n["host_first"])
	t.eq(String(n["host_path"]), "entries", "路径停在数组本身")
	var after := (n["diffs"] as Array).filter(func(d: Dictionary) -> bool: return String(d["path"]).begins_with("entries[2]"))
	t.check(not after.is_empty(), "全部差异里看得到 entries[2] 起错位")
	var sl: Dictionary = _cases()["string_len"]
	t.eq(_kinds(sl), ["size"], "字符串数组少末件：只有件数一条")
	t.check(agrees(o) and agrees(n) and agrees(sl), "首差与原检查一致")


static func agrees(row: Dictionary) -> bool:
	return X.agrees(row)


static func run_defaults(t: TestCase) -> void:
	t.begin("默认值：JSON 显式写默认值（内容一样）与资产改回默认值（内容不一样）原检查报成同一种")
	var j: Dictionary = _cases()["default_in_json"]
	t.eq(String(j["host_path"]), "difficulty_bonus", "JSON 写默认值：报 difficulty_bonus")
	t.check(String(j["host_first"]).contains("只在 JSON 里有"), "说法：只在 JSON 里有")
	var a: Dictionary = _cases()["default_in_asset"]
	t.eq(String(a["host_path"]), "treasure_chance", "资产改回默认：报 treasure_chance")
	t.check(String(a["host_first"]).contains("只在 JSON 里有"), "说法也是：只在 JSON 里有")
	t.check(not (a["dumped"] as Dictionary).has("treasure_chance") and not (j["dumped"] as Dictionary).has("difficulty_bonus"), "导出都省掉默认值")


static func run_multi(t: TestCase) -> void:
	t.begin("多处差异：原检查只报第一处，全部差异列出每一处")
	var m: Dictionary = _cases()["multi"]
	var paths := (m["diffs"] as Array).map(func(d: Dictionary) -> String: return String(d["path"]))
	t.eq(String(m["host_path"]), "display_name", "原检查：display_name")
	t.check(paths.has("display_name") and paths.has("entries"), "全部：%s" % ", ".join(paths))
	t.check(paths.has("entries[3].weight") or paths.size() >= 3, "也看得到改的权重或错位")
	t.check(agrees(m), "首差一致")


static func run_type_approx(t: TestCase) -> void:
	t.begin("类型不同算差异；相对 1e-5 以内的数原检查放过")
	var ty: Dictionary = _cases()["type"]
	t.eq(String(ty["host_path"]), "entries[0].weight", "字符串 vs 数")
	t.eq(_kinds(ty), ["type"], "种类 type")
	var ap: Dictionary = _cases()["approx"]
	t.eq(String(ap["verdict"]), "same", "6.00001 vs 6：原检查判一致")
	t.eq(_kinds(ap), ["approx"], "本模块标 approx")
	t.check(agrees(ap), "去掉 approx 后与原检查一致")


static func run_bad(t: TestCase) -> void:
	t.begin("坏文件：JSON 不是对象 / 资产文件不在（语法坏的两种只在证据工具里造，免得引擎报错）")
	t.eq(String(_cases()["parse_fail"]["verdict"]), "parse_fail", "解析不了")
	t.eq(String(_cases()["load_fail"]["verdict"]), "load_fail", "装不进")


static func run_cleanup(t: TestCase) -> void:
	t.begin("清理临时副本；正式目录没动")
	X.wipe(String(_cases()["base"]))
	X.wipe(String(_cases()["sides_base"]))
	t.check(not DirAccess.dir_exists_absolute(String(_cases()["base"])), "临时目录已删")
	t.eq(ContentCheck.check_kind("bag_pools").size(), 0, "正式 bag_pools 仍一致")
	t.check(not FileAccess.file_exists("res://data/authoring/damage_types/mod421_extra.json"), "正式目录没有样例文件")


static func run_supplement(t: TestCase) -> void:
	t.begin("补件（dispatch425）：长度不同记首个差异下标；整数另核精确值，浮点保留原值与容差")
	var n: Dictionary = _cases()["nested_len"]
	var size_row: Dictionary = (n["diffs"] as Array).filter(func(d: Dictionary) -> bool: return d["kind"] == "size")[0]
	t.eq(int(size_row["first_index"]), 2, "删第 3 件：首个差异下标 2")
	var sl: Dictionary = _cases()["string_len"]
	t.eq(int(sl["diffs"][0]["first_index"]), 5, "少末件：共有部分一样，下标 = 较短一边长度 5")
	var ia: Dictionary = _cases()["int_approx"]
	t.eq(String(ia["verdict"]), "same", "1000001 vs 1000000：原检查判一致")
	t.eq(_kinds(ia), ["int_approx"], "本模块按整数精确值记 int_approx")
	t.eq(_kinds(_cases()["approx"]), ["approx"], "6.00001 vs 6 仍按浮点记 approx，保留原值")
	t.eq(float(_cases()["approx"]["diffs"][0]["json"]), 6.00001, "原值保留")
