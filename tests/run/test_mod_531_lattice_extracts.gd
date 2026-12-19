## MOD-531：格阵中途撤离点；独立 BFS 量距并重放最远候选抽取，对照原 _place_extracts / assign，小图枚举区分无解与先选堵死
extends RefCounted

const X := preload("res://core/run/mod_531/mod531_extract.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod531Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod531Config.from({"map.lattice_extract_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod531Config.from({"map.lattice_extract_detail": "on"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod531Config.from({"map.lattice_extract_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod531Run.restore(JSON.parse_string(JSON.stringify(Mod531Run.save(c)))).why(), "off", "存读回")


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：撤离点、note、返回值、随机状态与独立重放一致")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(String(by["空层"]["kind"]), "确实放不下", "空层：没有候选")
	t.check(String(by["空层"]["note"]).contains("只放下 0 个"), "空层 note")
	t.eq(by["首选并列"]["rounds"][0]["pool"], [2, 3, 4, 5, 6], "首轮全部并列（都记最远）")
	t.eq(by["固定点占位"]["rounds"][0]["pool"], [3, 4], "固定点 2 不当候选")
	t.eq(by["距离恰等于下限"]["placed"], [2, 6], "相距正好 4 = 下限：放下")
	var one: Dictionary = by["单向不可达"]
	t.eq(one["placed"], [3, 2], "第二个是从 2 回不到 3 的邻点")
	t.eq(int(one["rounds"][1]["best"]), X.FAR, "到不了记最远")
	t.eq(one["gap"]["close"], [[3, 2, 1]], "3 → 2 只隔 1 步")
	t.eq(one["gap"]["host_fail"], [], "原校验只量 2 → 3（到不了）：没拦下")
	t.eq(one["rounds"][0]["dirs"][0][4], "未选", "首轮：未选")
	var d2: Array = (one["rounds"][1]["dirs"] as Array).filter(func(dv: Array) -> bool: return int(dv[0]) == 2)
	t.eq(d2, [[2, X.FAR, 1, 1, "到不了"]], "第二轮 2：正向到不了、反向 1、较短 1")
	t.eq(one["gap"]["pairs"], [[2, 3, X.FAR, 1, 1]], "成图 2-3：正向到不了、反向 1")
	t.check(X.formal("塔·默认") and not X.formal("塔·双向"), "正式章节与加严配置分开")
	t.eq(String(by["低于目标但达到下限"]["kind"]), "放下（提示：少于目标）", "目标 4 放 2：仍返回 true，只作提示")
	t.eq(String(by["低于目标但达到下限"]["note"]), "", "无 note")
	t.eq(String(by["低于下限"]["kind"]), "确实放不下", "枚举最多 2 个")
	var blk: Dictionary = by["先选导致后续无位"]
	t.eq(String(blk["kind"]), "先选导致后续无位", "枚举能放 3 个，先选 5 堵死")
	t.check(not bool(blk["ok"]), "返回 false")
	t.eq(int(blk["enum"]["max"]), 3, "枚举最多 3 个")
	t.eq(String(by["同组合换种子能放下"]["kind"]), "放下", "同一张图换种子放下")


static func run_real(t: TestCase) -> void:
	t.begin("塔与沙漏：每次分配与独立重放一致；成图撤离点 = 最后一次分配")
	for r: Dictionary in X.look()["real"]:
		t.eq(r["bad"], [], String(r["name"]))
		t.check(bool(r["made"]), String(r["name"]) + " 出图")
	var glass := X.real("沙漏·章节原配置", 5311)
	t.eq(String(glass["rows"][0]["kind"]), "不放", "沙漏章节原配置：没有中途撤离点")
	var s := X.scan("塔·双向", 1, 4)
	t.eq(int(s["bad"]), 0, "塔·双向扫 4 个种子一致")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
