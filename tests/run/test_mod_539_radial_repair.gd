## MOD-539：径向补连；独立复算候选与补连目标，对照原 _link_candidates / _repair_inward，并逐点追成图缺边原因与可达
extends RefCounted

const X := preload("res://core/run/mod_539/mod539_radial.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod539Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod539Config.from({"map.radial_repair_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod539Config.from({"map.radial_repair_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod539Config.from({"map.radial_repair_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod539Run.restore(JSON.parse_string(JSON.stringify(Mod539Run.save(c)))).why(), "off", "存读回")
	t.check(X.look().has("rows"), "开时出明细")


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：候选两端、补连目标与结果和原方法一致；缺边原因与可达")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	var core: Dictionary = by["核心"]
	t.eq(core["repair"]["rows"][101]["target"], 0, "第 1 环补连连核心")
	t.eq(String(core["repair"]["rows"][102]["out"]), "补上", "补上")
	t.check(not core["repair"]["rows"].has(103), "区内点不补")
	t.eq(String(core["trace"]["rows"][101]["cause"]), "隔离删除", "删掉后补回：原因记隔离删除")
	t.check(bool(core["trace"]["rows"][101]["final"]), "补回后有直接内边")
	var b15: Dictionary = by["偏移边界 1.5 可连"]
	t.eq(b15["cand"]["near"][201], [101, 102, 104], "偏移 0、1.5、1.5 都够得着，等距按编号")
	t.eq(b15["cand"]["failed"], [[202, 101], [204, 102]], "交叉让路的两条")
	var b20: Dictionary = by["偏移 2.0 够不着"]
	t.eq(b20["cand"]["near"][201], [101], "偏移 2.0 的 102 够不着")
	t.eq(by["等距候选"]["cand"]["got"], [[102, 0], [104, 0], [201, 102]], "等距取编号小的")
	t.eq(by["最近点在区内"]["repair"]["rows"][201]["target"], 102, "最近的 101 在区内，补到 102")
	var cr: Dictionary = by["补路交叉"]
	t.eq(String(cr["repair"]["rows"][201]["out"]), "交叉", "两条交叉：连不上")
	t.eq(cr["trace"]["tally"], {"样本预摆，补连失败（交叉）": 1}, "缺边原因")
	t.check(not bool(cr["trace"]["rows"][201]["reach"]), "孤点到不了核心")
	var rr: Dictionary = by["补路借道"]
	t.eq(rr["repair"]["rows"][201]["res"], [202, 102], "一条交叉：借同环邻居的道")
	t.check(not bool(rr["trace"]["rows"][201]["final"]) and bool(rr["trace"]["rows"][201]["reach"]), "借道后无直接内边但到得了核心")
	var ring: Dictionary = by["同环可到核心无内边"]
	t.eq(ring["trace"]["tally"], {"原来就没有候选，补连失败（无区外候选）": 4}, "四个点原来就没有候选")
	t.check(bool(ring["trace"]["rows"][206]["reach"]), "沿同环弧到得了核心")


static func run_real(t: TestCase) -> void:
	t.begin("实图：候选与补连逐次重放一致；成图缺边点原因与可达")
	var r := X.real(5303, "medium")
	t.eq(r["bad"], [], "5303 medium 一致")
	t.check(bool(r["made"]), "出图")
	var f: Dictionary = r["rows"][-1]["final"]
	t.eq(f["trace"]["tally"], {"隔离删除，补连失败（无区外候选）": 3}, "三个点：内环够得着的全在区里")
	for id in [30, 31, 32]:
		t.check(bool(f["trace"]["rows"][id]["reach"]), "%d 沿路到得了核心" % id)
	t.eq(int(f["edges"]["repair_lost"]), 0, "补连的边没丢")
	var s := X.scan("", 5315, 1)
	t.eq(int(s["bad"]), 0, "5315 一致")
	t.eq(int(s["why"].get("隔离删除，补连失败（交叉）", 0)), 1, "5315：补连遇交叉")
	var l := X.real(5304, "large")
	t.eq(l["bad"], [], "5304 large 多次尝试都一致")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
