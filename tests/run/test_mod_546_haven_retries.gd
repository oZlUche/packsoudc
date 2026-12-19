## MOD-546：大型环图重试代价；真实 generate 与逐次自重放对照，按根种子看结局、类别与 #2543 口径
extends RefCounted

const X := preload("res://core/run/mod_546/mod546_retry.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod546Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod546Config.from({"map.haven_retry_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod546Config.from({"map.haven_retry_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod546Config.from({"map.haven_retry_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod546Run.restore(JSON.parse_string(JSON.stringify(Mod546Run.save(c)))).why(), "off", "存读回")


static func run_seed(t: TestCase) -> void:
	t.begin("种子：自算与原 derive_seed 相同")
	for p: Array in [[5301, 0], [5301, 3], [7, 31]]:
		t.eq(X.my_seed(int(p[0]), int(p[1])), MapGenerator.derive_seed(int(p[0]), int(p[1])), "%d 第 %d 次" % [p[0], p[1]])


static func run_classify(t: TestCase) -> void:
	t.begin("归类：每次只归一类，多条拒因不重复计")
	t.eq(X.classify({"built": false, "typed": false, "fails": []}), "建图中止", "没走到类型分配")
	t.eq(X.classify({"built": false, "typed": true, "fails": []}), "类型分配失败", "分配失败")
	var both := [{"rule": &"coverage", "message": "3 个节点距最近的 rest 超过 6 步（最远 8）"}, {"rule": &"quota", "message": "x"},
		{"rule": &"coverage", "message": "1 个节点距最近的 shop 超过 9 步（最远 10）"}]
	t.eq(X.classify({"built": true, "typed": true, "fails": both}), "覆盖拒绝", "覆盖与配额同时失败：只算覆盖拒绝")
	t.eq(X.cov_types(both), ["rest", "shop"], "两种喘气处")
	t.eq(X.rules_of(both), {"coverage": 2, "quota": 1}, "规则按条")
	t.eq(X.classify({"built": true, "typed": true, "fails": [{"rule": &"zone_missing", "message": "x"}]}), "其他校验失败", "其他")
	t.eq(X.classify({"built": true, "typed": true, "fails": []}), "通过", "通过")


static func run_real(t: TestCase) -> void:
	t.begin("实图：generate 与自重放逐次一致；结局与摘要")
	var a := X.real(5301, "large")
	t.eq(a["bad"], [], "5301 large 一致")
	t.eq(a["cats"], ["覆盖拒绝", "覆盖拒绝", "覆盖拒绝", "通过"], "三次覆盖拒绝后通过")
	t.eq(String(a["outcome"]), "重试成功", "重试成功")
	t.eq(a["cov_types"], {"rest": 3}, "都缺休息")
	t.eq(a["tally"], {"coverage": 3}, "failure_tally")
	var b := X.real(5377, "large")
	t.eq(b["bad"], [], "5377 large 一致")
	t.eq(int(b["attempts"]), 18, "最多的一根：18 次")
	var m := X.real(5301, "medium")
	t.eq(m["bad"], [], "5301 medium 一致")
	t.eq(String(m["outcome"]), "首轮通过", "medium 首轮通过")
	var lm := X.limited("large", 5301, 1, 3)
	t.eq((lm["gone"] as Array).size(), 1, "限次副本上限 3：5301 会耗尽")
	t.eq(lm["gone"][0]["cats"], ["覆盖拒绝", "覆盖拒绝", "覆盖拒绝"], "耗尽前三次都是覆盖拒绝")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
