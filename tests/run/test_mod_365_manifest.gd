## MOD-365：实验清单与记录行的来源、构建和格式。照原 ExperimentManifest.make / stamp，只在本卡临时目录自造内容与行
extends RefCounted

const M := preload("res://core/run/calibration/experiment_manifest.gd")
const X := preload("res://core/run/mod_365/mod365_manifest.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口 make，不回读；未知键留；存读回一致")
	var cs := [{"tag": "cfg", "config": {"a": 1}, "rows": [{"n": 1}]}]
	var off := X.look(cs, {Mod365Config.KEY: false})
	t.check(String(off["why"]) == "off" and not off.has("rows") and (off["manifests"] as Array).size() == 1, "关：照原入口开清单，不回读")
	t.eq(String(X.look(cs, {Mod365Config.KEY: "yes"})["why"]), "invalid", "写成字符串：只停明细")
	t.eq(String(X.look(cs)["why"]), "", "缺省开")
	var cfg := Mod365Config.from({Mod365Config.KEY: false, "z": 1})
	t.eq(cfg.unknown, {"z": 1}, "未知键原样留")
	t.eq(Mod365Run.restore(JSON.parse_string(JSON.stringify(Mod365Run.save(cfg)))).why(), "off", "存读回：关")
	t.eq(Mod365Run.restore({}).why(), "", "没存过：缺省开")


static func run_split(t: TestCase) -> void:
	t.begin("同样输入开两次：标识不同、时间格式对，构建与引擎同，可复现部分逐键一致；配置深拷贝")
	var dir := X.fresh_dir("split")
	X.tree(dir, {"a.tres": "A", "sub/b.tres": "B"})
	var dirs: Array[String] = [dir]
	var config := {"mode": "fixed", "fights": 4, "nest": {"x": [1, 2]}}
	var a := M.make(M.SYNTHETIC, config, dirs, {"d1": {"hp": 10}})
	var b := M.make(M.SYNTHETIC, config, dirs, {"d1": {"hp": 10}})
	var sa := X.split(a)
	t.eq(sa["missing"], [], "十个键都在")
	t.eq(sa["extra"], [], "没有多出的键")
	t.check(String(a["experiment_id"]) != String(b["experiment_id"]), "两次标识不同")
	var ip := X.id_parts(String(a["experiment_id"]))
	t.check(bool(ip["ok"]) and String(ip["prefix"]) == "exp", "标识格式 exp-<毫秒十六进制>-<八位十六进制>")
	t.check(absf(float(ip["ms"]) - Time.get_unix_time_from_system() * 1000.0) < 60000.0, "标识里的毫秒是现在")
	t.check(X.time_ok(String(a["started_at"])), "时间是 UTC、带 Z")
	var cmp := X.compare(a, b)
	t.eq(cmp["repro"], [], "可复现部分一致")
	t.eq(cmp["env"], [], "构建、引擎一致")
	t.check("experiment_id" in (cmp["per_run"] as Array), "只有每次生成的标识（和可能跨秒的时间）不同")
	t.eq(cmp["extra"], [], "没有别的差异")
	config["nest"]["x"].append(3)
	config["fights"] = 9
	t.eq(a["config"], {"mode": "fixed", "fights": 4, "nest": {"x": [1, 2]}}, "开完再改原配置（嵌套也改），清单里的不跟着变")
	t.eq(String(a["seed_manifest"]), "seeds.json", "种子清单名是写死的 seeds.json")
	t.eq(String(a["build_id"]), BuildInfo.id(), "构建 = BuildInfo.id()")
	t.eq(String(a["engine_version"]), BuildInfo.engine(), "引擎 = BuildInfo.engine()")
	X.clear(dir)


static func run_canonical(t: TestCase) -> void:
	t.begin("规范摘要：键序互换同值；嵌套配置或样例只变一项就变；独立算法逐个对上；整数与小数、存读回")
	var a := {"b": 1, "a": {"y": [1, {"q": 2, "p": 3}], "x": "s"}}
	var b := {"a": {"x": "s", "y": [1, {"p": 3, "q": 2}]}, "b": 1}
	t.eq(M.canonical_hash(a), M.canonical_hash(b), "顶层与嵌套键序互换：同一个值")
	t.eq(M.canonical_hash(a), X.my_canonical(a), "独立算法对上（递归排键）")
	var c := a.duplicate(true)
	c["a"]["y"][1]["p"] = 4
	t.check(M.canonical_hash(c) != M.canonical_hash(a), "嵌套最深一项变：摘要变")
	var arr := [1, 2]
	t.check(M.canonical_hash(arr) != M.canonical_hash([2, 1]), "数组顺序算数")
	var suite1 := {"d1": {"hp": 10, "items": ["a", "b"]}, "d2": {"hp": 5}}
	var suite2 := suite1.duplicate(true)
	suite2["d2"]["hp"] = 6
	var m1 := M.make(M.SYNTHETIC, {}, [] as Array[String], suite1)
	var m2 := M.make(M.SYNTHETIC, {}, [] as Array[String], suite2)
	t.check(String(m1["suite_hash"]) != String(m2["suite_hash"]), "样例只变一项：suite_hash 变")
	t.eq(X.compare(m1, m2)["repro"], ["suite_hash"], "可复现部分只这一键不同")
	var m3 := M.make(M.SYNTHETIC, {"n": {"k": 1}}, [] as Array[String])
	var m4 := M.make(M.SYNTHETIC, {"n": {"k": 2}}, [] as Array[String])
	t.eq(X.compare(m3, m4)["repro"], ["config"], "嵌套配置只变一项：只 config 不同")
	t.eq(String(m3["suite_hash"]), "", "没给样例：suite_hash 空串")
	t.check(String(M.make(M.SYNTHETIC, {}, [] as Array[String], {})["suite_hash"]) != "", "给了空字典：算出非空摘要（null 与 {} 分开）")
	t.check(M.canonical_hash({"k": 1}) != M.canonical_hash({"k": 1.0}), "整数 1 与小数 1.0 摘要不同")
	var back: Variant = JSON.parse_string(JSON.stringify({"k": 1}))
	t.check(M.canonical_hash(back) != M.canonical_hash({"k": 1}), "差异：存成 JSON 读回后整数变小数，同一配置摘要变了")
	t.eq(M.canonical_hash({&"k": 1}), M.canonical_hash({"k": 1}), "StringName 键与 String 键同值")


static func run_content(t: TestCase) -> void:
	t.begin("内容摘要：空目录 / 缺目录 / 只有 .uid .import；改名、改内容；目录顺序与重复；搬目录；路径和内容拼接")
	var root := X.fresh_dir("content")
	var empty := root.path_join("empty")
	DirAccess.make_dir_recursive_absolute(empty)
	var only := root.path_join("only")
	X.tree(only, {"a.gd.uid": "u", "b.png.import": "i"})
	var none := root.path_join("none")
	t.eq(M.content_hash([empty] as Array[String]), "", "空目录：空串")
	t.eq(M.content_hash([none] as Array[String]), "", "缺目录：也是空串")
	t.eq(M.content_hash([only] as Array[String]), "", "只有 .uid / .import：也是空串")
	t.eq([X.dir_state(empty), X.dir_state(none), X.dir_state(only)], ["empty", "missing", "empty"], "差异：空、缺两种情况清单里分不开（本卡另记目录状态）")
	t.eq(M.content_hash([] as Array[String]), "", "不给目录：空串")
	var one := root.path_join("one")
	X.tree(one, {"a.tres": "A", "s/b.tres": "B", ".h/c.tres": "C", ".dot.tres": "D"})
	var h1 := M.content_hash([one] as Array[String])
	t.eq(h1, String(X.my_content([one] as Array[String])["hash"]), "独立算法对上")
	t.eq((X.my_content([one] as Array[String])["files"] as Array).map(func(f: String) -> String: return f.get_file()), ["a.tres", "b.tres"], "点开头的子目录跳过，点开头的文件也不算（DirAccess 默认不列隐藏文件）")
	X.tree(one, {".dot.tres": "D2"})
	t.eq(M.content_hash([one] as Array[String]), h1, "隐藏文件改了不影响")
	X.tree(one, {".h/c.tres": "C2"})
	t.eq(M.content_hash([one] as Array[String]), h1, "隐藏子目录里改了不影响")
	X.tree(one, {"s/b.tres": "B2"})
	var h2 := M.content_hash([one] as Array[String])
	t.check(h2 != h1, "改一个文件内容：变")
	DirAccess.rename_absolute(one.path_join("s/b.tres"), one.path_join("s/b2.tres"))
	t.check(M.content_hash([one] as Array[String]) != h2, "改名：变")
	var two := root.path_join("two")
	X.tree(two, {"z.tres": "Z"})
	t.eq(M.content_hash([one, two] as Array[String]), M.content_hash([two, one] as Array[String]), "目录顺序互换：同值（全部文件一起排）")
	t.check(M.content_hash([one, one] as Array[String]) != M.content_hash([one] as Array[String]), "差异：同一目录给两次，文件算两遍，摘要变")
	var p1 := root.path_join("p1")
	var p2 := root.path_join("p2")
	X.tree(p1, {"a.tres": "A", "s/b.tres": "B"})
	X.tree(p2, {"a.tres": "A", "s/b.tres": "B"})
	t.check(M.content_hash([p1] as Array[String]) != M.content_hash([p2] as Array[String]), "差异：同样内容放在不同目录，摘要不同（路径带着根目录）")
	t.eq(X.my_content([p1] as Array[String], true)["hash"], X.my_content([p2] as Array[String], true)["hash"], "按相对路径另算：两处同值")
	t.eq(M.content_hash([p1] as Array[String]).length(), 16, "十六位")
	# 路径与内容直接拼：<dir>/ab + "c" 与 <dir>/abc + 空文件同一串字节。同根下比
	var k := root.path_join("k")
	X.tree(k, {"ab": "c"})
	var hk1 := M.content_hash([k] as Array[String])
	DirAccess.remove_absolute(k.path_join("ab"))
	X.tree(k, {"abc": ""})
	t.eq(M.content_hash([k] as Array[String]), hk1, "差异：文件 ab 内容 c 与空文件 abc 摘要相同（路径和内容之间没有分隔）")
	X.clear(root)


static func run_stamp(t: TestCase) -> void:
	t.begin("盖章：就地改并返回同一份；旧行补三键；已有字段被覆盖；其它键不动；来源不核")
	var old := {"seed": 7, "version": "1.0"}
	var c1 := X.stamp_case(old, M.HUMAN)
	t.check(bool(c1["same_ref"]), "返回的就是传入那一份")
	t.eq(c1["added"], [M.K_SCHEMA, M.K_SOURCE, M.K_BUILD], "旧行（无格式键）补上 schema / source / build")
	t.check(bool(c1["others_same"]), "其它键不动（含老的 version）")
	t.eq(int(old[M.K_SCHEMA]), M.ROW_SCHEMA, "行格式版本 = ROW_SCHEMA")
	var had := {M.K_SCHEMA: 1, M.K_SOURCE: M.HUMAN, M.K_BUILD: "git:old", "n": 1}
	var c2 := X.stamp_case(had, M.SYNTHETIC)
	t.eq((c2["overwritten"] as Dictionary).keys(), [M.K_SCHEMA, M.K_SOURCE, M.K_BUILD], "已有三键全被覆盖")
	t.eq(c2["overwritten"][M.K_SOURCE], [M.HUMAN, M.SYNTHETIC], "真人行再盖合成：来源被改成合成（不拦）")
	t.eq(c2["overwritten"][M.K_BUILD], ["git:old", BuildInfo.id()], "旧构建被改成现在的构建")
	var again := X.stamp_case(had, M.SYNTHETIC)
	t.eq(again["overwritten"], {}, "同来源再盖一次：无变化")
	var odd := X.stamp_case({}, "playtest")
	t.eq(String(odd["after"][M.K_SOURCE]), "playtest", "差异：五类之外的来源照盖不拦")
	var empty := X.stamp_case({}, "")
	t.eq(String(empty["after"][M.K_SOURCE]), "", "空来源也照盖")


static func run_sources(t: TestCase) -> void:
	t.begin("五类来源分列：落盘回读后各自计数，五类之外与没有来源键分开；混进清单不同来源的行标出")
	var rows: Array = []
	var want := {M.HUMAN: 3, M.AUTHOR: 1, M.AUTO: 2, M.SYNTHETIC: 4, M.TEST: 1}
	for s in want:
		for i in int(want[s]):
			rows.append({"n": i, "row_source": s})
	rows.append({"n": 99, "row_source": "playtest"})
	rows.append({"n": 100, "raw": true})
	var l := X.look([{"tag": "src", "source": M.SYNTHETIC, "config": {"mode": "fixed"}, "rows": rows}])
	var r: Dictionary = l["rows"][0]
	var bs: Dictionary = r["by_source"]
	for s in want:
		t.eq(int(bs[s]), int(want[s]), "来源 %s：%d 行" % [s, int(want[s])])
	t.eq(bs["other"], {"playtest": 1}, "五类之外单列")
	t.eq(int(bs["none"]), 1, "没有来源键的单列")
	var whats := {}
	for p in r["problems"]:
		var w := String(p["what"])
		whats[w] = int(whats.get(w, 0)) + 1
	t.eq(int(whats.get("source_mismatch", 0)), 3 + 1 + 2 + 1 + 1, "和清单来源（合成）不同的行都标出（真人 3、作者 1、自动 2、测试 1、五类外 1）")
	t.eq(int(whats.get("source_unknown", 0)), 1, "五类外的来源标出")
	t.eq(int(whats.get("old_row", 0)), 1, "没盖章的行标为旧行")
	t.eq(int(whats.get("no_source", 0)), 1, "没盖章的行没有来源")
	t.eq(int(whats.get("no_build", 0)), 1, "没盖章的行没有构建")
	t.eq(int(whats.get("build_mismatch", 0)), 0, "同进程盖章：构建与清单一致")


static func run_readback(t: TestCase) -> void:
	t.begin("回读：完整一套无问题；缺 seeds.json、坏行、行格式版本不对、构建不同、清单少键、改了来源都标出；配置存读漂移")
	var dir := X.fresh_dir("rb")
	var man := M.make(M.SYNTHETIC, {"mode": "fixed", "fights": 4, "seed": 7}, [] as Array[String], {"d": 1})
	var rows: Array = [M.stamp({"case_id": "c000001"}, M.SYNTHETIC), M.stamp({"case_id": "c000002"}, M.SYNTHETIC)]
	X.write_set(dir, man, rows)
	var ok := X.read_back(dir)
	t.eq(ok["problems"], [], "完整一套：没有不一致")
	t.eq((ok["rows"] as Array).size(), 2, "两行读回")
	t.eq(X.split(ok["manifest"])["per_run"]["experiment_id"], man["experiment_id"], "标识读回不变")
	var drift := X.roundtrip_drift(man, ok["manifest"])
	t.check(drift.has("config") and drift.has("schema_version"), "差异：配置与格式版本里的整数读回成小数，规范摘要变了")
	t.check(not drift.has("suite_hash") and not drift.has("content_hash") and not drift.has("build_id"), "字符串字段读回不漂")
	DirAccess.remove_absolute(dir.path_join("seeds.json"))
	var p1 := X.read_back(dir)
	t.eq((p1["problems"] as Array).map(func(p: Dictionary) -> String: return String(p["what"])), ["seed_file_missing"], "缺 seeds.json：标出")
	var r3 := M.stamp({"case_id": "c3"}, M.SYNTHETIC)
	r3[M.K_SCHEMA] = 9
	var r4 := M.stamp({"case_id": "c4"}, M.SYNTHETIC)
	r4[M.K_BUILD] = "git:other"
	var bent := man.duplicate(true)
	bent.erase("engine_version")
	bent["note"] = "x"
	bent["source"] = "playtest"
	bent["started_at"] = "2026-12-18 10:00:00"
	X.write_set(dir, bent, [rows[0], r3, r4])
	var f := FileAccess.open(dir.path_join("cases.jsonl"), FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string("{坏行\n")
	f.close()
	var p2 := X.read_back(dir)
	var got: Array = (p2["problems"] as Array).map(func(p: Dictionary) -> String: return "%s:%s" % [p["at"], p["what"]])
	for w in ["manifest:missing", "manifest:extra", "manifest:source_unknown", "manifest:time_format", "row 2:row_schema", "row 3:build_mismatch", "row 4:unreadable", "row 1:source_mismatch"]:
		t.check(w in got, "标出 %s" % w)
	t.eq(p2["bad_lines"], [4], "坏行行号")
	var mf := FileAccess.open(dir.path_join("manifest.json"), FileAccess.WRITE)
	mf.store_string("")
	mf.close()
	t.eq(String(X.read_back(dir)["problems"][0]["what"]), "unreadable", "清单空文件：读不出")
	X.clear(dir)


static func run_two_rounds(t: TestCase) -> void:
	t.begin("两轮隔离：各自目录开清单、写、回读，互不串；第二轮内容只变一个文件，只 content_hash 不同")
	var d1 := X.fresh_dir("round1")
	var d2 := X.fresh_dir("round2")
	var c := X.fresh_dir("rcontent")
	X.tree(c, {"items/a.tres": "A", "enemies/e.tres": "E"})
	var dirs: Array[String] = [c.path_join("items"), c.path_join("enemies")]
	var m1 := M.make(M.AUTO, {"n": 2}, dirs)
	X.write_set(d1, m1, [M.stamp({"i": 1}, M.AUTO)])
	X.tree(c, {"enemies/e.tres": "E2"})
	var m2 := M.make(M.AUTO, {"n": 2}, dirs)
	X.write_set(d2, m2, [M.stamp({"i": 1}, M.AUTO)])
	var b1 := X.read_back(d1)
	var b2 := X.read_back(d2)
	t.eq([b1["problems"], b2["problems"]], [[], []], "两轮各自无不一致")
	t.eq(X.compare(b1["manifest"], b2["manifest"])["repro"], ["content_hash"], "可复现部分只差内容摘要")
	t.check(String(b1["manifest"]["experiment_id"]) != String(b2["manifest"]["experiment_id"]), "两轮标识不同")
	t.eq(String(b1["manifest"]["content_hash"]), String(m1["content_hash"]), "第一轮读回的还是第一轮的摘要（不串）")
	for d in [d1, d2, c]:
		X.clear(d)
	t.check(not DirAccess.dir_exists_absolute(X.ROOT.path_join("round1")), "临时目录清掉")
