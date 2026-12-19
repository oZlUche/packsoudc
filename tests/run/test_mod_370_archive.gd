## MOD-370：残缺战斗档案的枚举和回放读回。只在 user://mod370 隔离目录按原格式摆合成战斗；照原 BattleArchive 列与读
extends RefCounted

const A := preload("res://core/battle/battle_archive.gd")
const X := preload("res://core/run/mod_370/mod370_archive.gd")
const BT := preload("res://tests/battle/test_battle_trace.gd")


static func _fight(rng_seed: int) -> Dictionary:
	var pair := BT._pair(BT._items())
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var trace := BattleTrace.new()
	var r := BattleSim.run(pair[0], pair[1], rng, 60.0, null, trace)
	var info := {"run_seed": 5, "chapter": "free_mode", "node": rng_seed, "enemy": "raider", "rng_seed": rng_seed, "time_limit": 60,
		"names": [{1: "我"}, {1: "敌"}], "boards": [{"w": rng_seed}, {}]}
	return {"result": r, "t": X.texts(trace, r, info, "2026-12-19 00:00:%02d" % rng_seed)}


const ALL := {"trace": true, "text": true, "replay": true}


## 一个目录摆齐各种残缺：主干按时间名排，方便核先后
## noisy：连「回放里 result 是普通 JSON」那一份也摆（原 load_replay 对它会让引擎打 ERROR，只在证据工具里摆，测试不摆）
static func _mixed(dir: String, noisy: bool = false) -> Dictionary:
	var f := {}
	var t := {}
	for i in [1, 2, 3, 4]:
		f[i] = _fight(i)
		t[i] = f[i]["t"]
	X.lay(dir, "20261219-000001_5_n1_a_full", t[1], ALL)
	X.lay(dir, "20261219-000002_5_n2_a_logonly", t[2], {"trace": true, "text": true})
	X.lay(dir, "20261219-000003_5_n3_a_replayonly", t[3], {"replay": true})
	X.lay(dir, "20261219-000004_5_n4_a_emptyreplay", t[4], {"trace": true, "text": true, "replay": ""})
	X.lay(dir, "20261219-000005_5_n5_a_cut", t[1], {"trace": true, "replay": (t[1]["replay"] as String).substr(0, 200)})
	X.lay(dir, "20261219-000006_5_n6_a_v2", t[1], {"replay": (t[1]["replay"] as String).replace("\"version\":1", "\"version\":2")})
	X.lay(dir, "20261219-000007_5_n7_a_noresult", t[1], {"replay": JSON.stringify({"version": 1, "when": "x", "node": 7})})
	X.lay(dir, "20261219-000008_5_n8_a_emptyresult", t[1], {"replay": JSON.stringify({"version": 1, "when": "x", "node": 8, "result": JSON.from_native({})})})
	X.lay(dir, "20261219-000009_5_n9_a_resultlist", t[1], {"replay": JSON.stringify({"version": 1, "result": JSON.from_native([1, 2])})})
	if noisy:
		X.lay(dir, "20261219-000015_5_n15_a_plainresult", t[1], {"replay": JSON.stringify({"version": 1, "node": 15, "result": (f[1]["result"] as BattleResult).to_dict()})})
	X.lay(dir, "20261219-000010_5_n10_a_emptytrace", t[2], {"trace": "", "replay": true})
	X.lay(dir, "20261219-000011_5_n11_a_textonly", t[2], {"text": true})
	X.lay(dir, "20261219-000012_5_n12_a_badline", t[3], {"trace": (t[3]["trace"] as String) + "{坏\n", "replay": true})
	X.put(dir.path_join("20261219-000013_x.replay.json.tmp"), "half")
	X.put(dir.path_join("readme.md"), "notes")
	X.put(dir.path_join("20261219-000014_x.json"), "{}")
	return f


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口列，不判定；未知键留；存读回一致")
	var dir := X.fresh_dir("cfg")
	X.lay(dir, "a", _fight(1)["t"], ALL)
	var off := X.look(dir, {Mod370Config.KEY: false})
	t.check(String(off["why"]) == "off" and int(off["listed"]) == 1 and not off.has("rows"), "关：照原入口列，不判定")
	t.eq(String(X.look(dir, {Mod370Config.KEY: "on"})["why"]), "invalid", "写成字符串：只停明细")
	var cfg := Mod370Config.from({Mod370Config.KEY: false, "z": 1})
	t.eq(cfg.unknown, {"z": 1}, "未知键原样留")
	t.eq(Mod370Run.restore(JSON.parse_string(JSON.stringify(Mod370Run.save(cfg)))).why(), "off", "存读回：关")
	X.clear(dir)


static func run_full(t: TestCase) -> void:
	t.begin("完整三件：列得出、还原得了；事件条数、胜方、时长与写入的那一场和日志头一致；名字棋盘还原成写入时的类型")
	var dir := X.fresh_dir("full")
	var f := _fight(11)
	X.lay(dir, "20261219-000011_5_n11_free_mode_raider", f["t"], ALL)
	var c := X.look(dir)
	var r := X.row(c, "20261219-000011_5_n11_free_mode_raider")
	var res: BattleResult = f["result"]
	t.eq(r["has"], ["trace", "text", "replay"], "三份都在")
	t.check(bool(r["listed"]) and bool(r["restored"]) and String(r["why"]) == "", "列得出、还原得了")
	t.eq([int(r["winner"]), int(r["duration"]), int(r["events"])], [res.winner, res.duration, res.log.size()], "胜方、时长、事件条数 = 写入的那一场")
	t.check(bool(r["same_as_trace"]), "与日志文件头的胜方、时长一致")
	var rep := A.load_replay(dir.path_join("20261219-000011_5_n11_free_mode_raider" + A.REPLAY_EXT))
	t.check((rep["names"] as Array)[0].has(1) and String((rep["names"] as Array)[0][1]) == "我", "名字表还原成 int 键")
	t.eq(int((rep["boards"] as Array)[0]["w"]), 11, "棋盘还原")
	var back := A.result_of(rep)
	t.eq(back.log.map(func(e: BattleEvent) -> String: return JSON.stringify(e.to_dict())), res.log.map(func(e: BattleEvent) -> String: return JSON.stringify(e.to_dict())), "事件逐条相同")
	t.check(bool(c["same_bytes"]), "读前读后文件字节不变")
	X.clear(dir)


static func run_mixed(t: TestCase) -> void:
	t.begin("残缺并列：存在、列得出、还原得了三者分开；先后顺序；列不出的原因归到那一份；未知后缀不进场次；原件不变")
	var dir := X.fresh_dir("mixed")
	_mixed(dir)
	var c := X.look(dir)
	t.check(bool(c["same_bytes"]), "读前读后文件字节全不变")
	t.eq(int(c["files"]), 23, "23 个文件（测试不摆普通 JSON 结果那一份）")
	t.eq(c["unknown"], ["20261219-000013_x.replay.json.tmp", "20261219-000014_x.json", "readme.md"], "未知后缀三个，不算场次")
	t.eq((c["stems"] as Array).size(), 12, "原 stems 只认三种后缀：12 个主干（测试不摆普通 JSON 结果那一份）")
	t.check(bool(c["order_ok"]), "stems 按名字升序")
	t.check(bool(c["newest_first"]), "list 新的在前")
	var want := {
		"full": ["ok", true, true, ""], "logonly": ["missing", false, false, "no_replay"], "replayonly": ["ok", true, true, ""],
		"emptyreplay": ["empty", false, false, "replay_empty"], "cut": ["bad_json", false, false, "replay_bad_json"],
		"v2": ["bad_version", false, false, "replay_bad_version"], "noresult": ["no_result", false, false, "replay_no_result"],
		"resultlist": ["result_not_object", false, false, "replay_result_not_object"],
		"emptytrace": ["ok", true, true, ""], "plainresult": ["plain_json", false, false, "replay_plain_json"], "textonly": ["missing", false, false, "no_replay"], "badline": ["ok", true, true, ""],
	}
	for r in c["rows"]:
		var key := String(r["stem"]).get_slice("_a_", 1)
		if want.has(key):
			var w: Array = want[key]
			t.eq([r["replay"], r["listed"], r["restored"], r["why"]], w, "%s：回放 %s、列出 %s、还原 %s %s" % [key, w[0], str(w[1]), str(w[2]), w[3]])
			t.check(bool(r["in_stems"]), "%s：原 stems 里有（存在）" % key)
	var lo := X.row(c, "20261219-000002_5_n2_a_logonly")
	t.eq([lo["trace"], int(lo["trace_lines"]) > 0], ["ok", true], "仅日志：日志本身完好、有条目，只是没有回放")
	var et := X.row(c, "20261219-000010_5_n10_a_emptytrace")
	t.check(String(et["trace"]) == "empty" and bool(et["listed"]) and not bool(et["same_as_trace"]), "日志空、回放好：照样列出，与日志对不上（错误归日志）")
	var bl := X.row(c, "20261219-000012_5_n12_a_badline")
	t.check(String(bl["trace"]) == "bad_lines" and int(bl["trace_bad"]) == 1 and bool(bl["listed"]), "日志多一坏行：回放照样列出，坏行归日志")
	X.clear(dir)


static func run_empty_result(t: TestCase) -> void:
	t.begin("坏档不能当正常空战斗：result 为空对象的回放被原入口列出、还原成零事件、平局、零时长")
	var dir := X.fresh_dir("er")
	_mixed(dir)
	var c := X.look(dir)
	var er := X.row(c, "20261219-000008_5_n8_a_emptyresult")
	t.eq(String(er["replay"]), "result_empty", "独立判定：结果是空对象")
	t.check(bool(er["listed"]), "差异：原 list 照样列出")
	t.check(bool(er["restored"]) and int(er["events"]) == 0 and int(er["winner"]) == -1 and int(er["duration"]) == 0, "差异：result_of 还原成零事件、平局（winner -1）、零时长")
	t.check(bool(er["looks_normal_empty"]), "本卡标为「看着像正常空战斗」")
	var entry: Dictionary = (A.list(dir) as Array).filter(func(e: Dictionary) -> bool: return String(e["stem"]).ends_with("emptyresult"))[0]
	t.eq([int(entry["winner"]), int(entry["duration"]), int(entry["node"])], [-1, 0, 8], "列表里看到的就是平局、0 秒")
	var normal := 0
	for r in c["rows"]:
		if bool(r["looks_normal_empty"]):
			normal += 1
	t.eq(normal, 1, "全目录只有这一份被误当成正常")
	X.clear(dir)


static func run_missing_dir(t: TestCase) -> void:
	t.begin("缺目录 / 空目录：三者都空，不报错；一份空回放加一份完整回放只列一场")
	var none := X.ROOT.path_join("no_such")
	t.eq([A.stems(none).size(), A.list(none).size()], [0, 0], "缺目录：空")
	t.eq(A.load_replay(none.path_join("x.replay.json")), {}, "缺文件：空")
	t.check(A.result_of({}) == null, "空回放 → result_of 回 null")
	var dir := X.fresh_dir("one")
	t.eq((X.look(dir)["rows"] as Array).size(), 0, "空目录：没有行")
	X.lay(dir, "b", _fight(2)["t"], {"replay": ""})
	X.lay(dir, "a", _fight(3)["t"], ALL)
	t.eq(A.list(dir).map(func(e: Dictionary) -> String: return String(e["stem"])), ["a"], "空回放跳过，只列 a")
	X.clear(dir)


static func run_two_rounds(t: TestCase) -> void:
	t.begin("两轮隔离：同一目录读两遍结果相同；另一目录各自独立")
	var d1 := X.fresh_dir("r1")
	var d2 := X.fresh_dir("r2")
	_mixed(d1)
	X.lay(d2, "z", _fight(9)["t"], ALL)
	var a := X.look(d1)
	var b := X.look(d1)
	t.eq(JSON.stringify(a["rows"]), JSON.stringify(b["rows"]), "读两遍逐行相同")
	t.eq(X.look(d2)["listed"], ["z"], "另一目录只有自己的一场")
	X.clear(d1)
	X.clear(d2)
	t.check(not DirAccess.dir_exists_absolute(d1), "隔离目录清掉")
