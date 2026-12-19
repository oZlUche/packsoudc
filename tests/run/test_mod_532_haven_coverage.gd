## MOD-532：环图休息与商店的步数覆盖补位；独立量超距集合、记分与实际覆盖增量，逐轮对照原 _enforce_coverage / _can_become / validate
extends RefCounted

const X := preload("res://core/run/mod_532/mod532_cover.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod532Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod532Config.from({"map.haven_coverage_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod532Config.from({"map.haven_coverage_detail": "on"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod532Config.from({"map.haven_coverage_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod532Run.restore(JSON.parse_string(JSON.stringify(Mod532Run.save(c)))).why(), "off", "存读回")
	t.check(X.look().has("rows"), "开时出明细")


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：逐轮改型、_can_become 结论与原校验都与独立一致")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(String(by["刚好 K 步"]["kind"]), "无需补位", "刚好 K 步：不改")
	var one: Dictionary = by["超一步"]
	t.eq(one["rounds"].size(), 1, "超一步：改一次")
	t.eq(int(one["rounds"][0]["host"]), 1, "并列取编号最小的 1")
	t.eq(one["rounds"][0]["ties"], [1, 2, 3, 4, 5], "1～5 都记 1 分")
	var ex: Dictionary = by["高危区免算"]
	t.eq(String(ex["kind"]), "无需补位", "高危区的点不算超距")
	t.eq(ex["final"]["rest"]["exempt"], [5], "记为免算")
	t.eq(ex["fails"], [], "校验也放过")
	t.eq(by["等收益并列"]["rounds"][0]["ties"], [4, 5, 6, 7], "四点同分")
	t.eq(int(by["等收益并列"]["rounds"][0]["host"]), 4, "取 4")
	var sq: Dictionary = by["目标类型互相挤占"]
	t.eq(int(sq["rounds"][0]["host"]), 2, "rest 先占中点 2")
	t.eq(sq["rounds"][1]["above"], [{"id": 2, "gain": 5, "why": "已是必须型 rest"}], "shop 最高分的 2 已是 rest")
	t.eq(int(sq["rounds"][1]["host"]), 1, "shop 改次高的 1")
	var fx: Dictionary = by["固定点不改"]
	t.eq(int(fx["rounds"][0]["host"]), 5, "固定的 4 同分不改，改 5")
	t.check(fx["rounds"][0]["refused"].has({"id": 4, "gain": 4, "why": "固定"}), "4 因固定被拒")
	var qa: Dictionary = by["配额已满"]
	t.eq(String(qa["kind"]), "本步未覆盖", "配额满后停")
	t.eq(qa["step_left"], ["rest 3 个（无可改善点）"], "剩 3 个超距")
	t.check(X.cov_fail(qa["fails"]), "校验拒图")
	var no: Dictionary = by["无可改善点"]
	t.eq(String(no["kind"]), "本步未覆盖", "精英都不能改")
	t.check(X.cov_fail(no["fails"]), "校验拒图")
	var ow: Dictionary = by["单向边记分反向"]
	t.eq((ow["rounds"] as Array).map(func(r: Dictionary) -> int: return int(r["host"])), [5, 4, 3], "原逐个改 5、4、3")
	t.eq(int(ow["rounds"][0]["real_best"]), 3, "实际只改 3 就盖住 3 个")
	t.eq(int(ow["rounds"][0]["real_pick"]), 2, "原选 5 实际只盖 2 个")
	var lo: Dictionary = by["后续相邻修正丢失"]
	t.eq(String(lo["kind"]), "后续再次丢失", "覆盖步全覆盖，之后丢失")
	t.eq(lo["tail"], [{"id": 3, "from": "shop", "to": "battle", "stage": "相邻修正"}], "相邻修正改掉商店 3")
	t.eq(lo["lost"], [["shop", 5]], "5 再次超距")
	t.check(X.cov_fail(lo["fails"]), "校验拒图")


static func run_real(t: TestCase) -> void:
	t.begin("实图：每次分配重放与原类型逐点一致，逐轮改型一致")
	for p: Array in [[5321, ""], [5324, "large"]]:
		var r := X.real(int(p[0]), String(p[1]))
		t.eq(r["bad"], [], "%d %s" % [p[0], p[1]])
		t.check(bool(r["made"]), "%d 出图" % int(p[0]))
	var s := X.scan("large", 5301, 3)
	t.eq(int(s["bad"]), 0, "large 扫 3 个种子一致")
	t.eq(int(s["step_left"]), int(s["rej_cov"]), "本步未覆盖 = 覆盖拒图")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
