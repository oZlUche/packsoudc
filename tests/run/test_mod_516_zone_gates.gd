## MOD-516：高危区隔离时保留的口与删边；独立推导强制口、逐轮最远备用口，对照原 _isolate_zones / _gate_spread
extends RefCounted

const X := preload("res://core/run/mod_516/mod516_gates.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod516Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod516Config.from({"map.zone_gate_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod516Config.from({"map.zone_gate_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod516Config.from({"map.zone_gate_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod516Run.restore(JSON.parse_string(JSON.stringify(Mod516Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：路网、保护边、口表、随机状态与独立推导一致")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		t.check(bool(r["rng_same"]), "%s 随机状态一致" % r["name"])
		by[r["name"]] = r
	var three: Dictionary = by["三口抽目标"]["rows"][0]
	t.eq(three["gates"], [1, 4], "三口抽 2：首个取小号，再取最远")
	t.eq(three["removed"], ["3:11"], "删没选上的口")
	var tie: Dictionary = by["候选等距取小号"]["rows"][0]
	t.eq(tie["rounds"][1]["tied"], [3, 4], "等距并列")
	t.eq(int(tie["rounds"][1]["pick"]), 3, "取小号")
	t.eq(by["相邻两区"]["rows"][0]["cut_between"], ["2:5"], "两区之间不受保护的边直接删")
	var guarded: Array = by["保护边跨区"]["rows"]
	t.eq(guarded[0]["forced"], [2], "区 1 必留 2")
	t.eq(guarded[1]["forced"], [5], "区 2 必留 5")
	t.check((by["保护边跨区"]["guard_after"] as Array).has("2:5"), "跨区保护边留着")
	var over: Dictionary = by["强制口超过目标"]["rows"][0]
	t.eq(int(over["want"]), 1, "目标 1")
	t.eq(over["gates"], [1, 3], "两个保护口全留")
	t.eq(over["rounds"], [], "不再挑备用口")
	var empty: Dictionary = by["空保留集"]["rows"][0]
	t.eq(empty["gates"], [], "没有跨界边：口表空")
	t.eq(int(empty["want"]), 1, "目标照抽")
	var multi: Dictionary = by["一口多路"]["rows"][0]
	t.eq(int(multi["lanes"][1]), 2, "口 1 两条跨界边")
	t.eq(by["一口多路"]["guard_after"], ["1:10", "1:11"], "两条全留")
	var inner: Dictionary = by["内部绕行"]["rows"][0]
	t.eq(inner["rounds"][1]["dists"], [1, 4], "只按区内路量距离")
	t.eq(inner["gates"], [1, 5], "留远的 5")
	var cut: Dictionary = by["区内走不到"]["rows"][0]
	t.eq(int(cut["rounds"][1]["pick"]), 3, "原实现选中区内走不到的 3")
	t.eq(cut["rounds"][1]["unreach"], [3], "走不到的候选单列")
	t.check(bool(cut["rounds"][1]["pick_unreach"]), "选中的是走不到的")
	t.eq(cut["unreach_kept"], [3], "因走不到而留的口")
	t.eq(String(cut["why"][3]), "区内走不到", "保留原因单列")
	t.eq(String(cut["why"][1]), "首口取小号", "首口原因")
	t.check(bool(cut["rounds"][0]["first"]) and (cut["rounds"][0]["unreach"] as Array).is_empty(), "首轮还没有口：不算走不到")
	t.eq(by["内部绕行"]["rows"][0]["unreach_kept"], [], "可达的不单列")


static func run_real(t: TestCase) -> void:
	t.begin("正式环图：逐区与独立推导一致；后续补边没改本步口表")
	for r: Dictionary in X.look()["real"]:
		var tag := "%s 种子 %d" % [r["scale"], r["seed"]]
		t.eq(r["bad"], [], tag)
		t.check(not (r["rows"] as Array).is_empty(), tag + " 有高危区")
		t.eq(r["later"], {}, tag + " 成图口表与本步相同")
		for z: Dictionary in r["rows"]:
			t.check((z["gates"] as Array).size() >= mini(1, (z["lanes"] as Dictionary).size()), tag + " 有跨界边就至少一个口")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
