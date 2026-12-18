extends RefCounted
## MOD-349：探索分段与代表棋盘选取。通用开局与小型快照集：阈值前后、空段、末段无上限、等距、不同基线、重复快照；
## 并列顺序、样本数、棋盘来源、重新编译读数；均值与代表样本分开。只用隔离快照。

const K := preload("res://core/run/mod_349/mod349_keys.gd")
const R := preload("res://core/run/mod_349/mod349_rep.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts"])


static func _base(c: TestSupport.Content, hp: float = 60.0) -> Array[Dictionary]:
	return DummyBuilder.from_loadouts(c.loadouts, c.items, CombatantBaseline.with_hp(hp))


static func _with(snap: Dictionary, steps: int, hp: float = -1.0) -> Dictionary:
	var s: Dictionary = snap.duplicate(true)
	s["steps"] = steps
	if hp >= 0.0:
		s["baseline"]["max_hp"] = hp
	return s


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-349 · 明细开关与空集：缺省开、布尔照用、非布尔只停这一项；没有快照")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: {}}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var c := _content()
	var none: Array[Dictionary] = []
	t.eq(R.group(none, c.items, "bucket", 5, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var e := R.group(none, c.items, "brackets", [0, 5])
	t.eq([e["why"], e["segments"], e["empty"]], ["no_snapshots", {}, [0, 1]], "没有快照：两段都空")
	t.eq(DummyBuilder.build_by_brackets(none, c.items, [0, 5] as Array[int]), {}, "原工具没有快照时什么都不出（空段不列）")


static func run_bucket(t: TestCase) -> void:
	t.begin("MOD-349 · 固定段长：阈值前后、段内均值与代表、与原 build 逐段同")
	var c := _content()
	var base := _base(c)
	var snaps: Array[Dictionary] = []
	var steps := [0, 4, 5, 9, 10, 17]
	for i in steps.size():
		snaps.append(_with(base[i % base.size()], steps[i], 40.0 + 10.0 * i))
	var g := R.group(snaps, c.items, "bucket", 5)
	var segs: Dictionary = g["segments"]
	t.eq([segs["0"]["members"], segs["1"]["members"], segs["2"]["members"], segs["3"]["members"]], [[0, 1], [2, 3], [4], [5]], "4 与 5 分在两段，9 与 10 分在两段，17 在第 3 段")
	t.eq(segs["3"]["range"], [15, 19], "第 3 段 15～19 步")
	var built := DummyBuilder.build(snaps, c.items, 5)
	t.eq(built.keys().size(), 4, "原 build 四段")
	for k in built:
		var same := R.same_as(segs[k], built[k], snaps)
		t.check(same["all"], "第 %s 段：样本、均值、代表读数、棋盘与基线、步数区间都与原 build 同 %s" % [k, str(same)])
	var one: Dictionary = segs["2"]
	t.eq([one["samples"], one["pick"], one["pick_dist"]], [1, 4, 0.0], "单份的段：代表就是它，距离 0")
	t.check(absf(float(segs["0"]["avg_hp"]) - 45.0) < 1e-6, "第 0 段均值生命 45（两份 40 / 50 的基线）")
	var neg := R.group([_with(base[0], -1)] as Array[Dictionary], c.items, "bucket", 5)
	t.eq([neg["segments"].keys(), neg["segments"]["0"]["range"], neg["segments"]["0"]["steps_in_range"]], [["0"], [0, 4], false], "步数 -1 落进第 0 段（整除向零），但不在 0～4 里")


static func run_brackets(t: TestCase) -> void:
	t.begin("MOD-349 · 段位阈值：空段、末段无上限、阈值之下；与原 build_by_brackets 同")
	var c := _content()
	var base := _base(c)
	var snaps: Array[Dictionary] = [_with(base[0], 0), _with(base[1 % base.size()], 4), _with(base[0], 12), _with(base[0], 300)]
	var th: Array[int] = [0, 5, 10]
	var g := R.group(snaps, c.items, "brackets", th)
	t.eq([g["empty"], g["segments"].keys().size()], [[1], 2], "第 1 段（5～9 步）没有快照：空段单列")
	t.eq([g["segments"]["2"]["range"], g["segments"]["2"]["members"]], [[10, -1], [2, 3]], "末段 10 步起无上限，12 与 300 都在")
	var built := DummyBuilder.build_by_brackets(snaps, c.items, th)
	t.check(not built.has("1"), "原工具也不出空段")
	for k in built:
		t.check(R.same_as(g["segments"][k], built[k], snaps)["all"], "第 %s 段与原 build_by_brackets 同" % k)
	var late: Array[int] = [3, 8]
	var low := R.group([_with(base[0], 1)] as Array[Dictionary], c.items, "brackets", late)
	t.eq([low["segments"].keys(), low["segments"]["0"]["range"], low["segments"]["0"]["steps_in_range"]], [["0"], [3, 7], false], "步数 1 在第一道阈值 3 之下：照样算第 0 段，但不在 3～7 里")


static func run_ties(t: TestCase) -> void:
	t.begin("MOD-349 · 等距、不同基线、重复快照：并列取先到者，换顺序代表跟着换")
	var c := _content()
	var b := _base(c)[0]
	var pair: Array[Dictionary] = [_with(b, 1, 50.0), _with(b, 2, 70.0)]
	var g := R.group(pair, c.items, "bucket", 5)
	t.eq([g["segments"]["0"]["ties"], g["segments"]["0"]["pick"]], [[0, 1], 0], "两份离均值一样远：并列，取先到的第 0 份")
	var rev: Array[Dictionary] = [pair[1], pair[0]]
	var gr := R.group(rev, c.items, "bucket", 5)
	t.eq(float(DummyBuilder.build(rev, c.items, 5)["0"]["hp"]), float(gr["segments"]["0"]["rows"][0]["hp"]), "换顺序：原工具的代表跟着变成新的第一份")
	var three: Array[Dictionary] = [_with(b, 0, 60.0), _with(b, 1, 100.0), _with(b, 2, 80.0)]
	var g3 := R.group(three, c.items, "bucket", 5)
	t.eq([g3["segments"]["0"]["pick"], g3["segments"]["0"]["ties"]], [2, [2]], "基线 60 / 100 / 80：均值 80，代表是第 2 份")
	t.check(absf(float(g3["segments"]["0"]["avg_hp"]) - float(g3["segments"]["0"]["rows"][2]["hp"])) < 1e-6, "均值恰好等于代表的生命")
	var dup: Array[Dictionary] = [_with(b, 3), _with(b, 3)]
	var gd := R.group(dup, c.items, "bucket", 5)
	t.eq([gd["segments"]["0"]["samples"], gd["segments"]["0"]["ties"], gd["segments"]["0"]["pick"]], [2, [0, 1], 0], "重复快照：两份都算样本，并列取第一份")


static func run_recompile(t: TestCase) -> void:
	t.begin("MOD-349 · 重新编译读数：代表棋盘与代表快照同读数；均值与代表分开；木桩不带快照里的轴层")
	var c := _content()
	var b := _base(c)[0]
	var snaps: Array[Dictionary] = [_with(b, 0, 50.0), _with(b, 1, 90.0), _with(b, 2, 60.0)]
	var built := DummyBuilder.build(snaps, c.items, 5)
	var seg: Dictionary = R.group(snaps, c.items, "bucket", 5)["segments"]["0"]
	var r := R.recompile(built["0"], snaps[int(seg["pick"])], c.items)
	t.eq([r["vs_pick"]["hp"], r["vs_pick"]["dps"], r["dropped"]], [0.0, 0.0, []], "木桩重新编译与代表快照读数相同")
	t.check(absf(float(r["vs_avg"]["hp"])) > 1.0, "均值（%.1f）不是代表的读数：差 %.1f" % [built["0"]["avg_hp"], r["vs_avg"]["hp"]])
	var ax: Dictionary = snaps[0].duplicate(true)
	ax["axes"] = {String(StatAxes.ATTACK_SPEED): 5}
	var one: Array[Dictionary] = [ax]
	var d: Dictionary = DummyBuilder.build(one, c.items, 5)["0"]
	var r2 := R.recompile(d, ax, c.items)
	t.eq(r2["dropped"], ["axes"], "快照带开战轴层：木桩没带")
	t.check(float(d["dps"]) == float(DummyBuilder.metrics(ax, c.items)["dps"]), "木桩记的读数按快照算（含轴层）")
	t.eq(float(r2["vs_pick"]["dps"]), 0.0, "预估 DPS 不读开战轴层：重新编译读数看不出丢了轴层（上场才差）")
