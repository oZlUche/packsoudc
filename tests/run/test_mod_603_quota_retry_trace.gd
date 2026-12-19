## MOD-603：环图补缺只剩原类型时停止本轮补缺（生成器副本），后续照常、按最终校验重试；中途缺口与最终缺口分开记，原流程可结束才对照随机状态。
extends RefCounted


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(Mod603Config.from({}).why(), "", "缺省开")
	t.eq(String(Mod603Run.look(Mod603Config.from({Mod603Config.KEY: false}), null, 1)["why"]), "off", "关")
	t.eq(String(Mod603Run.look(Mod603Config.from({Mod603Config.KEY: "1"}), null, 1)["why"]), "invalid", "非布尔")
	t.eq(Mod603Config.from({Mod603Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod603Run.restore(Mod603Run.save(Mod603Config.from({Mod603Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod603Run.restore({}).why(), "", "旧档缺省开")


static func _host_same(t: TestCase, att: Dictionary, tag: String) -> void:
	t.check(not bool(att["stopped"]) and not bool(att["guard"]), "%s：副本没停过" % tag)
	t.check(bool(att["host_run"]), "%s：原流程可结束，跑了对照" % tag)
	if bool(att["host_run"]):
		var h: Dictionary = att["host"]
		t.check(bool(h["attempts_same"]) and bool(h["state_same"]) and bool(h["graph_same"]) and bool(h["tally_same"]), "%s：尝试次数、每次随机状态、最终图、拒因 = 原流程" % tag)


static func run_terminating(t: TestCase) -> void:
	t.begin("可结束的配置：副本 = 原流程（原配置、三类各 1 含重试后成功、休息下限 2 没停过的种子）")
	var keep := str((load(Mod603Run.CHAPTER) as ChapterDef).map_source.generator_config.rings.map(func(s: RingSpec) -> Dictionary: return s.quota))
	var m := Mod603Run.trace(Mod603Run.real(&"medium"), 1)
	_host_same(t, m, "原配置 medium 种子 1")
	t.check(bool(m["ok"]) and int(m["attempts"]) == 2, "原配置 medium 种子 1：第 2 次出图")
	var tg := Mod603Run.trace(Mod603Run.tight(), 3)
	_host_same(t, tg, "三类各 1 种子 3")
	t.check(bool(tg["ok"]) and int(tg["attempts"]) == 3, "三类各 1 种子 3：第 3 次出图（重试后成功）")
	var gaps := 0
	for att: Dictionary in tg["tries"]:
		for gp: Dictionary in att["gaps"]:
			gaps += 1
			t.eq(String(gp["why"]), Mod603Typer.STOP_EMPTY, "三类各 1：缺口是候选为空（原来就合法的退出）")
			t.eq(String(gp["kind"]), Mod603Run.REJECT, "三类各 1：缺口最终仍缺、按配额拒图")
	t.check(gaps > 0, "三类各 1 种子 3：有中途缺口")
	var rs := Mod603Run.trace(Mod603Run.mk({"rest": [2, 2], "elite": [0, 2], "shop": [0, 1]}), 1)
	_host_same(t, rs, "休息下限 2 种子 1")
	var after := str((load(Mod603Run.CHAPTER) as ChapterDef).map_source.generator_config.rings.map(func(s: RingSpec) -> Dictionary: return s.quota))
	t.eq(after, keep, "章节资产的配额没被改")


static func run_stopped(t: TestCase) -> void:
	t.begin("会卡住的配置只进副本：只剩原类型就停，后续照常，最终校验拒图换种子；重试后成功与 32 次用尽")
	var e2 := Mod603Run.trace(Mod603Run.mk({"elite": [2, 2], "rest": [0, 1], "shop": [0, 1]}), 3)
	t.check(bool(e2["stopped"]) and not bool(e2["host_run"]), "精英下限 2 种子 3：停过，不跑原流程")
	t.check(bool(e2["ok"]) and int(e2["attempts"]) == 9, "精英下限 2 种子 3：第 9 次出图")
	var first: Dictionary = e2["tries"][0]
	t.check(bool(first["built"]) and bool(first["stopped_same"]), "第 1 次：造出图、补缺在只有原类型处停")
	t.check(not (first["tally"] as Dictionary).is_empty(), "第 1 次：最终校验拒了")
	t.check((first["tally"] as Dictionary).has(&"quota"), "第 1 次：拒因里有配额")
	t.check(int(first["seed"]) == MapGenerator.derive_seed(3, 0) and int(e2["tries"][8]["seed"]) == MapGenerator.derive_seed(3, 8), "派生种子照原规则")
	t.check((e2["tries"][8]["fails"] as Array).is_empty(), "第 9 次通过")
	var st := Mod603Run.trace(Mod603Run.stall(), 1)
	t.check(not bool(st["ok"]) and int(st["attempts"]) == MapGenerator.MAX_ATTEMPTS, "精英下限 3 种子 1：32 次用尽")
	t.check(bool(st["stopped"]) and not bool(st["host_run"]) and not bool(st["guard"]), "精英下限 3：停过，只进副本，保护上限没触发")
	var same := 0
	var remedy := 0
	for att: Dictionary in st["tries"]:
		for gp: Dictionary in att["gaps"]:
			if String(gp["why"]) == Mod603Typer.STOP_SAME:
				same += 1
			if String(gp["kind"]) == Mod603Run.REMEDY:
				remedy += 1
			t.check(int(gp["final"]) <= int(gp["need"]), "缺口最终个数不超过下限")
	t.check(same > 0, "精英下限 3：有只有原类型的停")
	t.eq(remedy, 0, "精英下限 3：后续改型没有补上过")
	t.check(String(st["last_text"]) != "", "末次诊断有字")
	var cr := Mod603Run.trace(Mod603Run.crowd(), 1)
	t.check(not bool(cr["ok"]) and int(cr["attempts"]) == MapGenerator.MAX_ATTEMPTS, "多类型抢位种子 1：32 次用尽")
	var types := {}
	for att: Dictionary in cr["tries"]:
		for gp: Dictionary in att["gaps"]:
			types[String(gp["type"])] = true
	t.check(types.size() >= 2, "多类型抢位：不止一种类型有缺口")


static func run_typer(t: TestCase) -> void:
	t.begin("副本分配器：抽取照原池与原顺序；停的原因只在缺口时出现")
	var gen := Mod603Gen.new()
	gen.generate(Mod603Run.mk({"elite": [2, 2], "rest": [0, 1], "shop": [0, 1]}), 3, 1)
	t.eq(gen.tries.size(), 1, "只跑一次")
	for f: Dictionary in gen.tries[0]["fills"]:
		var picks: Array = f["picks"]
		t.eq(picks.size(), int(f["draws"]), "逐次抽取都记了")
		for p: Dictionary in picks:
			t.check(int(p["eff"]) > 0 and int(p["pool"]) >= int(p["eff"]), "抽之前池里有能抬个数的点（混合池保留）")
		t.eq(String(f["why"]) == Mod603Typer.STOP_FULL, int(f["gap"]) == 0, "补够 ⇔ 没缺口")
