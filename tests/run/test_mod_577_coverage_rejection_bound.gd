## MOD-577：休息与商店覆盖失败最早可判断的阶段（离线评估）。原生成全程跑完、与原版逐根对齐；四种口径在 13 个步骤点判必败，
## 与原校验的覆盖拒因逐次对比：不许误判，并列出天真口径被后续补位救回的反例
extends RefCounted

const P := preload("res://core/run/mod_577/mod577_profile.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod577Config.from({}).why() == "", "缺省开")
	t.eq(String(P.look(Mod577Config.from({"map.coverage_bound_detail": false})).get("why", "")), "off", "关")
	t.eq(String(P.look(Mod577Config.from({"map.coverage_bound_detail": "yes"})).get("why", "")), "invalid", "非布尔")
	var c := Mod577Config.from({"map.coverage_bound_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod577Run.restore(JSON.parse_string(JSON.stringify(Mod577Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod577Run.restore({"mod577": 3}).why(), "", "坏存档回缺省")


static func run_bound(t: TestCase) -> void:
	t.begin("5377 large（17 次覆盖拒）与 5302 medium：对齐、不误判、首判阶段、写入点前提")
	var large := P.run_root(P.config("large"), P.FOCUS)
	var medium := P.run_root(P.config("medium"), 5302)
	for r: Dictionary in [large, medium]:
		t.eq(r["bad"], [], "%d：原版、两轮副本最终图 / 次数 / 拒因一致，副本最终类型 = 原图" % int(r["seed"]))
	var s := P.summary([large])
	t.eq(int(s["coverage_fails"]), 17, "5377 large：17 次覆盖拒")
	t.check(int(s["attempts"]) >= 18, "到了类型分配的尝试不少于 18")
	for mode: String in Mod577Bound.MODES:
		if mode == "naive":
			continue
		var wrong := 0
		for c: Dictionary in s["per"][mode]:
			wrong += int(c["passed"]) + int(c["other_rule"])
		t.eq(wrong, 0, "%s：判必败的都被原校验以覆盖拒（无误判）" % mode)
	t.eq(int(s["undetected"]["writers"]), 0, "writers：17 次全部判出")
	var cov_at := Mod577Typer.STEPS.find("coverage")
	var early := 0
	for k in s["first"]["writers"]:
		t.check(int(k) <= cov_at, "writers 首判不晚于覆盖补位（%s）" % Mod577Typer.STEPS[int(k)])
		if int(k) < cov_at:
			early += int(s["first"]["writers"][k])
	t.check(early >= 1, "至少一次在覆盖补位之前判出（配额之后的上界）")
	t.eq(int(s["undetected"]["relaxed"]), 17, "relaxed：只锁固定点，太松，一次都判不出")
	var naive_first: Dictionary = s["first"]["naive"]
	t.eq(naive_first.get(0, 0), 17, "naive：道路确定后就「判」—— 那时还没放喘气处")
	var rescued: Dictionary = s["per"]["naive"][0]
	t.eq(int(rescued["passed"]), 1, "naive 反例：道路确定后判必败、最后整张通过的那次（被后续补位救回）")
	t.eq(s["fixed_bad"], [], "固定点之后不再改类型（relaxed 的前提）")
	var after: Array = []
	for key: String in s["made"]:
		var st := key.split("|")[0]
		if Mod577Typer.STEPS.find(st) > cov_at:
			after.append(key)
	t.eq(after, [], "覆盖补位之后没有一步新增休息区或商店（writers 的前提）")
	t.eq(int(s["danger_havens"]), 0, "最终图高危区里没有喘气处")
	var sm := P.summary([medium])
	t.eq(int(sm["coverage_fails"]), 0, "5302 medium：一次通过")
	for mode: String in ["relaxed", "rules", "writers"]:
		var hits := 0
		for c: Dictionary in sm["per"][mode]:
			hits += int(c["hit"])
		t.eq(hits, 0, "5302 medium %s：通过的图不判必败" % mode)
