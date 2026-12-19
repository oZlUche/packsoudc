extends RefCounted
## MOD-533：路线校准每轮的试换、胜出节点与停止条件。独立账每轮从全图重算，与宿主增量打分、实际改型逐轮对照。

const K := preload("res://core/run/mod_533/mod533_keys.gd")
const B := preload("res://core/run/mod_533/mod533_bench.gd")


static func _case(t: TestCase, name: String, p: Dictionary) -> Dictionary:
	var b := B.small(p)
	var h := b.host()
	var o := b.own()
	var hr := b.host_rounds()
	var cmp := b.compare(o, hr)
	t.check(cmp.same, name + "：逐轮基准分、路线分与构成、试换分值、胜出节点、停止原因 = 宿主 %s" % str(cmp.first))
	t.eq(o.final, h.final, name + "：独立账最终类型 = 宿主实际改型")
	return {"b": b, "h": h, "o": o, "hr": hr, "cmp": cmp}


static func _picks(o: Dictionary) -> Array:
	return o.rounds.filter(func(r): return r.pick != null).map(func(r): return r.pick)


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.small(B.preset("base"), {K.KEY: false})
	var h := b.host()
	t.eq(b.own(), {}, "关：独立账不出明细")
	t.eq(B.small(B.preset("base")).host().final, h.final, "关明细不改变校准结果")


static func run_base(t: TestCase) -> void:
	var r := _case(t, "基本图", B.preset("base"))
	t.eq([r.hr.stop, r.o.rounds.size()], ["no_gain", 9], "8 轮改型后没有改善，第 9 轮停")
	t.eq(r.o.rounds[0].pick, [1, "elite"], "第 1 轮：combat 的 mix 列了精英，事件点 1 换精英胜出")
	t.eq(r.o.rounds[0].ties.size(), 3, "同分的 2、3、4 没换：只取严格更好的第一个（按节点号、类型序）")
	t.check(float(r.o.residual) > B.EPS and r.h.fails.is_empty(), "校准后还剩违规 %.4f，校验照样放行：尽力而为，不是拒图条件" % r.o.residual)
	t.check(not _picks(r.o).any(func(x): return x[0] == 11), "共用点 11 从不当候选")
	t.check(r.cmp.drift < 1e-12, "增量打分与全图重算的差 < 1e-12（%s）" % r.cmp.drift)


static func run_filters(t: TestCase) -> void:
	var r := _case(t, "锁定点", B.preset("locked"))
	t.check(not _picks(r.o).any(func(x): return [1, 2, 6].has(x[0])), "锁定的 1、2、6 不换 %s" % str(_picks(r.o)))
	t.eq(r.o.rounds[0].trials.size(), 24, "试换从 35 个降到 24 个")
	r = _case(t, "区内点", B.preset("zone"))
	t.check(not _picks(r.o).any(func(x): return [3, 8].has(x[0])), "区内的 3、8 不当候选，也不进构成")
	t.eq(r.o.rounds[0].comps[0], {"event": 3, "battle": 1}, "路线 0 的独占构成不含区内点 3")
	r = _case(t, "多出共用点", B.preset("shared"))
	t.eq(B._comp_eq(r.o.rounds[0].comps[1], {"battle": 2, "event": 1}), true, "路线 1 的构成只数独占点 6、7、10（3、4 共用后不算）")
	t.check(not _picks(r.o).any(func(x): return [3, 4].has(x[0])), "共用的 3、4 不换")


static func run_mandatory(t: TestCase) -> void:
	var r := _case(t, "mix 没列精英", B.preset("no_elite"))
	t.check(not _picks(r.o).any(func(x): return x[1] == "elite"), "必须型精英只进 mix 列了它的路线：一个都不换 %s" % str(_picks(r.o)))
	t.eq(r.o.rounds[0].pick, [1, "battle"], "第 1 轮改为换战斗")
	var b := _case(t, "基本图", B.preset("base"))
	var turned: Array = _picks(b.o).filter(func(x): return x[1] == "elite").map(func(x): return x[0])
	t.check(not turned.is_empty() and not _picks(b.o).any(func(x): return turned.has(x[0]) and x[1] != "elite"), "换成精英的点之后不再动（旧类型是必须型）")


static func run_limits(t: TestCase) -> void:
	var r := _case(t, "配额", B.preset("quota"))
	t.eq(r.o.rounds[0].trials.size(), 27, "第 3 环战斗满 2：外环不再试换战斗")
	t.eq(r.h.fails, {}, "配额照守")
	r = _case(t, "禁止相邻", B.preset("adjacent"))
	t.eq(r.o.rounds[0].trials.size(), 31, "挨着战斗点的不试换战斗 / 精英")
	t.eq(r.h.fails, {&"adjacent": 1}, "校准前就有的相邻战斗（共用点 11 与 5）不归校准管，校验照报")
	r = _case(t, "min_share", B.preset("min_share"))
	t.check(not _picks(r.o).any(func(x): return [6, 7, 8, 9].has(x[0])), "calm 战斗至少八成：独占的战斗点一个都换不走")
	t.eq(r.o.rounds[0].trials.size(), 23, "试换少了 12 个")


static func run_stops(t: TestCase) -> void:
	var r := _case(t, "同分", B.preset("tie"))
	t.eq([r.o.rounds[0].pick, r.o.rounds[0].ties.map(func(x): return x[0])], [[1, "elite"], [2]], "1、2 同分：先试的 1 胜出")
	r = _case(t, "改善不足容差", B.preset("tiny"))
	t.eq([r.hr.stop, r.o.rounds.size(), r.o.rounds[0].below, r.o.rounds[0].trials.size()], ["no_gain", 1, 5, 5], "5 个试换都更好，但都不到 1e-6：第 1 轮就停，一个不换")
	r = _case(t, "轮数上限", B.preset("rounds"))
	t.eq([r.hr.stop, r.hr.rounds.size(), _picks(r.o).size()], ["max_rounds", 40, 40], "60 个候选每换一个都更近：换满 40 个停")
	t.check(float(r.o.residual) > B.EPS and r.h.fails.is_empty(), "停在上限时仍有违规，校验放行")
	r = _case(t, "只有一条路线", B.preset("one_route"))
	t.eq([r.hr.stop, r.o.rounds, B.small(B.preset("one_route")).host().final], ["few_routes", [], r.o.final], "不到两条路线：直接返回，一次分也不算")
	r = _case(t, "危险倍率", B.preset("danger"))
	t.eq(r.o.rounds[0].pick, [4, "elite"], "危险 2 的 4 风险 × 1.7：换精英抬得最多，先选它")


static func run_real(t: TestCase) -> void:
	for a in [[1, 5], [7, 5], [2, 7], [11, 7], [3, 4]]:
		var b := B.real_map(a[0], a[1])
		var h := b.host()
		var name := "实图种子 %d（%d 环）" % [a[0], a[1]]
		t.check(h.built and h.same, name + "：同图同随机数状态重跑 = 真实生成（类型与路线分）")
		var o := b.own()
		var hr := b.host_rounds()
		var cmp := b.compare(o, hr)
		t.check(cmp.same, name + "：逐轮对照一致 %s" % str(cmp.first))
		t.eq(o.final, b.typer.after_types, name + "：独立账最终类型 = 宿主校准后")
		t.eq(hr.stop, "no_gain", name + "：停在没有改善")
		var b2 := B.real_map(a[0], a[1])
		b2.host()
		t.eq(b2.own().rounds.map(func(x): return x.pick), o.rounds.map(func(x): return x.pick), name + "：两轮隔离重放一致")
		if float(o.residual) > B.EPS:
			t.check(not h.gen_fails.has(&"route") and not h.fails.has(&"route"), name + "：余下违规 %.4f 不进校验" % o.residual)
