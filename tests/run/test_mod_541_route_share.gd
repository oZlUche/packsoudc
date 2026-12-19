extends RefCounted
## MOD-541：路线独占点的保底份额与余数分配。独立账逐条路线筛候选、算保底与余数、组袋、洗袋洗点，对照宿主这一步的类型与随机数状态。

const K := preload("res://core/run/mod_541/mod541_keys.gd")
const B := preload("res://core/run/mod_541/mod541_bench.gd")


static func _case(t: TestCase, name: String, p: Dictionary, same := true) -> Dictionary:
	var b := B.small(p)
	var h := b.host()
	var o := b.own(h)
	if same:
		t.check(o.same_step, name + "：这一步的类型与随机数状态 = 宿主")
	return {"b": b, "h": h, "o": o, "r0": o.rows[0], "r1": o.rows[1]}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: [1]}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.small(B.preset("base"), {K.KEY: false})
	var h := b.host()
	t.eq(b.own(h), {}, "关：独立账不出明细")
	t.eq(B.small(B.preset("base")).host().final, h.final, "关明细不改变分配结果")


static func run_base(t: TestCase) -> void:
	var r := _case(t, "基本图", B.preset("base"))
	t.eq([r.r0.cand, r.r0.shared], [[1, 2, 3, 4, 5, 6, 7], [13]], "路线 0 候选 7 个，共用的 13 筛掉")
	t.eq([r.r0.counts, r.r0.extra], [{"battle": 5, "elite": 1, "event": 1}, []], "5:1:1 正好整除，不用余数")
	t.eq([r.r1.counts, r.r1.extra], [{"event": 3, "search": 2}, ["event"]], "路线 1：5 个点 2.5 / 2.5，余数同为 0.5，按类型名补 event")
	t.eq(r.r0.landed, r.r0.counts, "实落与分配袋一致")
	t.eq(r.o.draws, 20, "随机数用量 = 两袋 (7−1)+(5−1) + 两次候选 (7−1)+(5−1)")
	var seen := {}
	for s in range(1, 7):
		var rr := _case(t, "基本图（种子 %d）" % s, B.preset("base", s))
		seen[str(rr.r0.put)] = true
	t.check(seen.size() >= 3, "实落位置随种子变 %d 种" % seen.size())


static func run_remainder(t: TestCase) -> void:
	var r := _case(t, "余数", B.preset("remainder"))
	t.eq([r.r0.cand, r.r0.fixed], [[1, 2, 3, 4, 5], [6, 7]], "锁定的 6、7 筛掉")
	t.eq([r.r0.floor, r.r0.extra, r.r0.counts], [{"battle": 3, "elite": 0, "event": 0}, ["elite", "event"], {"battle": 3, "elite": 1, "event": 1}], "取整 3/0/0，余数 0.71 的精英、事件各补一个")
	t.eq([r.r1.extra, r.r1.counts], [["battle"], {"battle": 2, "elite": 1, "event": 1, "search": 1}], "四种同余数只补一个：按类型名给 battle")
	r = _case(t, "区内与共用", B.preset("zone_shared"))
	t.eq([r.r0.cand, r.r0.zone, r.r0.shared], [[1, 2, 5, 6, 7], [3], [4, 13]], "区内 3、两路共用的 4 都筛掉")


static func run_share(t: TestCase) -> void:
	var r := _case(t, "保底类型不在比例表里", B.preset("share_absent"))
	t.eq([r.r1.base, r.r1.counts], [{"elite": 2}, {"elite": 2, "event": 2, "search": 1}], "min_share 精英 0.4×5 向上取整 2，补进类型表；余下 3 个按事件 / 搜索分")
	r = _case(t, "保底之和超过可用数", B.preset("share_over"))
	t.eq([r.r0.base, r.r0.bag.size(), r.r0.n], [{"battle": 5, "event": 5}, 10, 7], "0.7×7、0.6×7 向上取整 5 + 5 = 10 个，只有 7 个点")
	t.eq(r.r0.squeezed.size(), 3, "袋洗过后只用前 7 个：挤掉 3 个，挤掉哪几种随随机数")
	t.check(int(r.r0.landed.get("battle", 0)) < 5 or int(r.r0.landed.get("event", 0)) < 5, "至少一种保底没守住 %s" % str(r.r0.landed))
	var short := 0
	for s in range(1, 11):
		var rr := _case(t, "保底超额（种子 %d）" % s, B.preset("share_over", s))
		if int(rr.r0.landed.get("battle", 0)) < 5 and int(rr.r0.landed.get("event", 0)) < 5:
			short += 1
	t.check(short >= 1, "有种子两种保底都没守住（%d/10）" % short)


static func run_skip(t: TestCase) -> void:
	var r := _case(t, "一条路线全锁定", B.preset("no_candidates"))
	t.eq([r.r1.skip, r.o.draws], ["no_candidates", 12], "路线 1 没有候选：跳过，不耗随机数")
	r = _case(t, "全锁定", B.preset("all_fixed"))
	t.eq([r.r0.skip, r.r1.skip, r.o.draws, r.h.snaps[0].types == r.h.final], ["no_candidates", "no_candidates", 0, true], "两条都跳过，类型与随机数不动")
	r = _case(t, "没有 mix", B.preset("no_mix"))
	t.eq([r.r1.skip, r.o.draws], ["no_mix", 12], "mix 为空：跳过")


static func run_dup(t: TestCase) -> void:
	var r := _case(t, "路线里同一点出现两次", B.preset("dup"), false)
	t.eq([r.r0.cand, r.r0.dups], [[1, 2, 3, 2, 4], 1], "独立账按点去重判共享：2 只在路线 0，当候选（出现两次）")
	t.check(not r.o.same_step, "宿主把在同一路线里出现两次的 2 当成共享点筛掉：这一步结果不同（手搭图才有）")
	t.eq(r.h.final[2], "battle", "宿主没给 2 配类型")


static func run_real(t: TestCase) -> void:
	for a in [[1, 5], [4, 5], [2, 7], [6, 4], [3, 8]]:
		var b := B.real_map(a[0], a[1])
		var h := b.host()
		var name := "实图种子 %d（%d 环）" % [a[0], a[1]]
		t.check(h.built and h.same, name + "：同图同随机数状态重跑 = 真实生成")
		var o := b.own(h)
		t.check(o.same_step, name + "：这一步的类型与随机数状态 = 独立账")
		t.check(o.rows.all(func(x): return x.get("squeezed", []).is_empty() and int(x.get("dups", 0)) == 0), name + "：没有挤掉的类型、没有重复点")
		var lost_ok: bool = o.kept.lost.all(func(l): return ["quota", "adjacency", "extracts", "calibrate", "materials", "coverage"].has(l[2]))
		t.check(lost_ok, name + "：被改走的都在之后的配额 / 相邻 / 撤离点 / 材料 / 校准步骤 %s" % str(o.kept.by_stage))
		var b2 := B.real_map(a[0], a[1])
		t.eq(b2.own(b2.host()).rows, o.rows, name + "：两轮隔离重放一致")
	var b1 := B.real_map(1, 5)
	var o1 := b1.own(b1.host())
	t.eq([o1.rows[1].base, o1.rows[1].counts], [{"search": 4}, {"event": 0, "search": 4}], "种子 1 搜索路线：min_share 0.8×4 向上取整 4，全是搜索，比例表里的事件一个都没有")
	t.eq(o1.kept.by_stage, {"calibrate": 1, "extracts": 1}, "种子 1：14 个里 1 个被撤离点改走、1 个被校准改走")
