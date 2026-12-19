## MOD-372：诊断包固定留存与观看记录分开清理。只在 user://mod372 隔离目录；照原 BattleDiagnostics，入口都显式给目录
extends RefCounted

const D := preload("res://core/battle/battle_diagnostics.gd")
const P := preload("res://core/battle/battle_diag_pack.gd")
const X := preload("res://core/run/mod_372/mod372_pin.gd")
const DP := preload("res://tests/battle/test_diag_pack.gd")


static func _pack(k: int) -> BattleDiagPack:
	var db := DP._items()
	var me := BattleCompiler.compile_board(DP._board(["knife"], Vector2i(4, 4), db), CombatantBaseline.with_hp(50.0))
	var foe := DP._foe(db)
	var rng := DP._rng(k)
	var pack := BattleDiagPack.capture(me, foe, rng, 10.0, null, {"battle_id": "mod372:%d" % k})
	pack.expected = BattleDiagPack.summary(BattleSim.run(me, foe, DP._rng(k), 10.0, null))
	return pack


static func _view(k: int) -> Dictionary:
	return {"battle_id": "mod372:%d" % k, "watched_ms": 1000 * k}


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口做，不记明细；未知键留；存读回一致")
	var dirs := X.fresh("cfg")
	var off := X.look(dirs, [{"op": "write", "pack": _pack(1), "record": _view(1), "stem": "s1", "keep": 2}], {Mod372Config.KEY: false})
	t.check(String(off["why"]) == "off" and not off.has("end") and not (off["rows"][0] as Dictionary).has("after"), "关：不记明细")
	t.check(FileAccess.file_exists(String(off["rows"][0]["pack_path"])), "关时原入口照写")
	t.eq(String(X.look(dirs, [], {Mod372Config.KEY: 2})["why"]), "invalid", "写成数字：只停明细")
	var cfg := Mod372Config.from({Mod372Config.KEY: false, "z": 1})
	t.eq(cfg.unknown, {"z": 1}, "未知键原样留")
	t.eq(Mod372Run.restore(JSON.parse_string(JSON.stringify(Mod372Run.save(cfg)))).why(), "off", "存读回：关")
	X.clear(dirs["root"])


static func run_keep_two(t: TestCase) -> void:
	t.begin("上限二连写三场：两种后缀同名主干；先固定第一场再轮换；原件删掉、固定副本留着可读回且重跑一致；全局设置不动")
	var dirs := X.fresh("three")
	var packs := [_pack(1), _pack(2), _pack(3)]
	var steps: Array = [{"op": "write", "pack": packs[0], "record": _view(1), "stem": "20261219-000001_mod372_1", "keep": 2}]
	var first := X.look(dirs, steps)
	var p1 := String(first["rows"][0]["pack_path"])
	t.eq(p1.get_file(), "20261219-000001_mod372_1" + P.EXT, "诊断包文件名 = 主干 + .diag.tres")
	t.eq(String(first["rows"][0]["view_path"]).get_file(), "20261219-000001_mod372_1" + D.VIEWING_EXT, "观看记录同一主干 + .viewing.json")
	t.eq(first["rows"][0]["delta"], {"written": 2, "failures": 0}, "写成功：written +2、failures 不变")
	var pin := X.pin_one(p1, dirs["pinned"])
	t.check(String(pin["dst"]) != "" and bool(pin["same_bytes"]) and not bool(pin["existed"]), "固定：新副本，字节与源相同")
	t.check(bool(pin["readable"]) and (pin["problems"] as Array).is_empty() and bool(pin["rerun_same"]), "固定副本读得回、能重跑、与抓时摘要一致")
	var rest := X.look(dirs, [
		{"op": "write", "pack": packs[1], "record": _view(2), "stem": "20261219-000002_mod372_2", "keep": 2},
		{"op": "write", "pack": packs[2], "record": _view(3), "stem": "20261219-000003_mod372_3", "keep": 2}])
	var end: Dictionary = rest["end"]
	t.eq((end["battles"] as Dictionary).keys().size(), 2, "诊断包只留两份")
	t.check(not FileAccess.file_exists(p1), "最旧一份原件已删")
	t.eq(end["list_packs"], X.expect_keep((end["battles"] as Dictionary).keys(), P.EXT, 2), "原 list = 独立算的应留两份")
	t.eq(end["list_views"], ["20261219-000002_mod372_2" + D.VIEWING_EXT, "20261219-000003_mod372_3" + D.VIEWING_EXT], "观看记录也只留后两份（各自目录各自清）")
	t.eq(end["list_pinned"], ["20261219-000001_mod372_1" + P.EXT], "固定目录不清：第一场还在")
	t.eq(rest["pairs"], {"both": ["20261219-000002_mod372_2", "20261219-000003_mod372_3"], "pack_only": [], "view_only": []}, "两目录主干一一对上")
	var again := D.load_pack(dirs["pinned"].path_join("20261219-000001_mod372_1" + P.EXT))
	t.check(again != null and P.compare(again.expected, P.summary(again.rerun())).is_empty(), "轮换之后固定包照样读回、重跑一致")
	t.check(bool(rest["globals_same"]), "enabled / target_dir / viewing_dir 没被动过")
	t.eq(D.prune(dirs["battles"], 2), 0, "再清一次：删 0 份")
	t.eq(D.prune(dirs["viewing"], 2, D.VIEWING_EXT), 0, "观看记录再清：删 0 份")
	X.clear(dirs["root"])


static func run_edges(t: TestCase) -> void:
	t.begin("缺失源、重复固定、空目录、无关文件；记录错误与成功区分")
	var dirs := X.fresh("edges")
	var miss := X.pin_one(dirs["battles"].path_join("nope" + P.EXT), dirs["pinned"])
	t.check(String(miss["dst"]) == "" and not bool(miss["src_exists"]), "缺失源：固定回空")
	t.eq(miss["delta"], {"written": 0, "failures": 0}, "差异：固定失败不进 failures（只写入失败才数）")
	t.eq([D.list(dirs["battles"]).size(), D.prune(dirs["battles"], 2)], [0, 0], "缺目录：list 空、prune 0")
	DirAccess.make_dir_recursive_absolute(dirs["viewing"])
	t.eq(D.list(dirs["viewing"], D.VIEWING_EXT).size(), 0, "空目录：list 空")
	var w := X.write_one(dirs, _pack(4), _view(4), "a_4", 2)
	var p := String(w["pack_path"])
	var p1 := X.pin_one(p, dirs["pinned"])
	var p2 := X.pin_one(p, dirs["pinned"])
	t.check(bool(p2["existed"]) and not bool(p2["overwrote"]) and String(p2["dst"]) == String(p1["dst"]), "重复固定同一份：同一路径、内容相同")
	var w2 := X.write_one(dirs, _pack(5), {}, "a_4", 2)
	t.check(String(w2["pack_path"]) == p, "差异：同一主干再写一场直接覆盖原件（不加 -2）")
	var p3 := X.pin_one(p, dirs["pinned"])
	t.check(bool(p3["existed"]) and bool(p3["overwrote"]), "差异：再固定会静默覆盖先前固定的那场")
	X.put(dirs["battles"].path_join("notes.txt"), "x")
	X.put(dirs["battles"].path_join("old.tres"), "x")
	X.put(dirs["viewing"].path_join("z.json"), "x")
	var w3 := X.write_one(dirs, _pack(6), _view(6), "b_6", 2)
	var w4 := X.write_one(dirs, _pack(7), _view(7), "c_7", 2)
	var snap := X.snapshot(dirs)
	t.check((snap["battles"] as Dictionary).has("notes.txt") and (snap["battles"] as Dictionary).has("old.tres") and (snap["viewing"] as Dictionary).has("z.json"), "无关文件留着、不占名额")
	t.eq(snap["list_packs"], ["b_6" + P.EXT, "c_7" + P.EXT], "诊断包按名留后两份")
	t.check(bool(w3["pack_kept"]) and bool(w4["pack_kept"]), "这两场写完还在")
	var w5 := X.write_one(dirs, _pack(8), _view(8), "0_early", 2)
	t.check(String(w5["pack_path"]) != "" and not bool(w5["pack_kept"]), "差异：名字排在前面的新一场写完即被清掉，入口仍回它的路径")
	t.eq(w5["delta"]["failures"], 0, "差异：这种情况记成功")
	var junk := X.pin_one(dirs["battles"].path_join("notes.txt"), dirs["pinned"])
	t.check(String(junk["dst"]) != "" and not bool(junk["readable"]), "差异：固定不核是不是诊断包，无关文件也照复制")
	var self_pin := X.write_one({"battles": dirs["pinned"], "viewing": dirs["viewing"]}, _pack(9), {}, "zz_9", 1)
	t.check(not FileAccess.file_exists(dirs["pinned"].path_join("a_4" + P.EXT)), "差异：写入目录指到固定目录时，固定的那几份被当旧件清掉")
	t.check(bool(self_pin["pack_kept"]), "（那一场自己留着）")
	var c0 := D.failures
	put_file_as_dir(dirs["root"].path_join("blocked"))
	t.eq(D.write(_pack(10), "x", dirs["root"].path_join("blocked/sub"), 2), "", "写入失败：回空")
	t.eq(D.failures - c0, 1, "写入失败：failures +1")
	X.clear(dirs["root"])


static func put_file_as_dir(path: String) -> void:
	X.put(path, "file")


static func run_two_rounds(t: TestCase) -> void:
	t.begin("两轮隔离：两套目录各写各清，互不串")
	var a := X.fresh("ra")
	var b := X.fresh("rb")
	X.write_one(a, _pack(1), _view(1), "x_1", 1)
	X.write_one(b, _pack(2), _view(2), "y_2", 1)
	X.write_one(a, _pack(3), _view(3), "x_3", 1)
	t.eq([D.list(a["battles"]), D.list(b["battles"])], [["x_3" + P.EXT], ["y_2" + P.EXT]], "各自只留各自的")
	X.clear(a["root"])
	X.clear(b["root"])
	t.check(not DirAccess.dir_exists_absolute(a["root"]), "隔离目录清掉")
