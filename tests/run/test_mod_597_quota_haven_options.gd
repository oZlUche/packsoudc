## MOD-597：配额改型时休息与商店覆盖选择如何丢失。冻结拓扑在独立副本上照宿主重放，逐次记改型与覆盖可行性；
## 首次丢覆盖那一次换合法候选重走；四类拒因；小图遍举核完整搜索与子集暴力、单次替换与全树。
extends RefCounted


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(String(Mod597Run.look(Mod597Config.from({})).get("why", "")), "", "缺省开")
	t.eq(String(Mod597Run.look(Mod597Config.from({Mod597Config.KEY: false})).get("why", "")), "off", "关")
	t.eq(String(Mod597Run.look(Mod597Config.from({Mod597Config.KEY: 2})).get("why", "")), "invalid", "非布尔")
	t.eq(Mod597Config.from({Mod597Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod597Run.restore(Mod597Run.save(Mod597Config.from({Mod597Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod597Run.restore({}).why(), "", "旧档缺省开")


static func run_medium_5349(t: TestCase) -> void:
	t.begin("medium 5349 对照：子类生成 = 原生成；四次尝试逐次对齐，分类 = 贪心遗漏 / 其他拒因 / 配额前已无解 / 通过")
	var rr := Mod597Loss.run_root(Mod597Loss.config("medium"), 5349, 4000, false)
	t.check(bool(rr["same"]), "子类生成与原生成同图同次数")
	t.eq(int(rr["attempts"]), 4, "第 4 次成图")
	var kinds: Array = []
	for row: Dictionary in rr["rows"]:
		t.check(bool(row["aligned"]), "第 %d 次：副本重放 = 原图（类型与拒因）" % (int(row["i"]) + 1))
		kinds.append(String(row["kind"]))
		for c: Dictionary in row["orig"]["changes"]:
			t.check(bool(c["feas"]["clean"]), "问可行性不动图与随机数")
	t.eq(kinds, [Mod597Loss.GREEDY, Mod597Loss.OTHER, Mod597Loss.BEFORE, "通过"], "四类")
	t.eq(String(rr["rows"][2]["entry_feas"]["res"]), "none", "第 3 次配额前就不可行")
	t.eq(int(rr["rows"][2]["tree"]["found"]), 0, "第 3 次换哪个配额选点都救不回")
	t.eq(String(rr["rows"][0]["quota_feas"]["res"]), "found", "第 1 次配额后可行，是贪心漏了")


static func run_large(t: TestCase) -> void:
	t.begin("large 5301 / 5303：覆盖被拒的尝试全部对齐；配额只降精英、不动喘气处；构造多一个休息时配额无从选（原休息是固定点）")
	var cfg := Mod597Loss.config("large")
	for sd in [5301, 5303]:
		var rr := Mod597Loss.run_root(cfg, sd)
		t.check(bool(rr["same"]), "%d：子类生成 = 原生成" % sd)
		for row: Dictionary in rr["rows"]:
			t.check(bool(row["aligned"]), "%d 第 %d 次对齐" % [sd, int(row["i"]) + 1])
			t.check(String(row["kind"]) != Mod597Loss.UNKNOWN, "%d 第 %d 次没有超预算" % [sd, int(row["i"]) + 1])
			for c: Dictionary in row["orig"]["changes"]:
				t.eq(String(c["t"]), "elite", "%d：配额只改精英（点 %d）" % [sd, int(c["id"])])
		if sd == 5303:
			var att: Dictionary = rr["tries"][int(rr["orig_at"])]
			var a2 := Mod597Loss.with_extra_rest(cfg, att)
			t.check(not a2.is_empty(), "挑到可加休息的环")
			var s := Mod597Loss.study(cfg, a2)
			var c0: Dictionary = s["orig"]["changes"][0]
			t.eq([String(c0["t"]), String(c0["from"]), (c0["cands"] as Array).size()], ["rest", "rest", 1], "配额降的就是加的那个休息，只有它一个候选")
			t.eq(int(c0["state_before"]), int(c0["state_after"]), "只一个候选时不推进随机数")
			t.eq(String(s["kind"]), "通过", "构造后仍成图")


static func run_swap(t: TestCase) -> void:
	t.begin("替换：随机数照抽，只换选中的点；不在合法候选里不换")
	var cfg := Mod597Loss.config("large")
	var rr := Mod597Loss.run_root(cfg, 5303, 4000, false)
	var row: Dictionary = rr["rows"][int(rr["orig_at"])]
	var chs: Array = row["orig"]["changes"]
	t.check(not chs.is_empty(), "成图那次有改型")
	var c0: Dictionary = chs[0]
	var other := -1
	for c in c0["cands"]:
		if int(c) != int(c0["id"]):
			other = int(c)
	t.check(other >= 0, "那一次不止一个候选")
	var att: Dictionary = rr["tries"][int(rr["orig_at"])]
	var sw := Mod597Loss.variant(cfg, att, false, 0, other)
	t.check(bool(sw["swapped"]), "换了")
	t.eq(int(sw["changes"][0]["id"]), other, "第 0 次改的是替换点")
	t.eq(int(sw["changes"][0]["state_after"]), int(c0["state_after"]), "随机流不变")
	var bad := Mod597Loss.variant(cfg, att, false, 0, 99999)
	t.check(bool(bad["refused"]) and not bool(bad["swapped"]), "不在候选里：不换")
	t.eq(str(bad["types"]), str(row["orig"]["types"]), "不换 = 原图")


static func run_small(t: TestCase) -> void:
	t.begin("小图遍举 60 张：完整搜索 = 子集暴力；单次替换救回的全树一定救回；配额里丢的都被全树核过")
	var sm := Mod597Small.batch(Mod597Loss.config("large"), 1, 60)
	var s: Dictionary = sm["sum"]
	t.eq(int(s["disagree"]), 0, "完整搜索与子集暴力一致")
	t.eq(int(s["cut"]), 0, "全树都走完")
	t.check(int(s["with_changes"]) > 30, "多数小图配额有改型（%d）" % int(s["with_changes"]))
	t.check(int(s["quota_lost"]) > 0, "有配额里丢覆盖的（%d）" % int(s["quota_lost"]))
	for r: Dictionary in sm["rows"]:
		if bool(r["single"]):
			t.check(bool(r["any"]), "种子 %d：单次替换救回 → 全树也有" % int(r["seed"]))
	t.eq(int(s["quota_lost"]), int(s["single_rescue"]) + int(s["tree_only"]) + int(s["tree_none"]), "配额里丢的三类相加")
