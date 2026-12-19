extends RefCounted
## MOD-528：环图区块生长的候选抢占与停止条件。真实生成器第一次尝试的种子，宿主记录版与独立账逐次生长、收尾对照。

const K := preload("res://core/run/mod_528/mod528_keys.gd")
const B := preload("res://core/run/mod_528/mod528_bench.gd")


static func _case(t: TestCase, name: String, s: int, o: Dictionary = {}) -> Dictionary:
	var b := B.make(s, o)
	var h := b.host()
	var ow := b.own()
	t.check(h.built, name + "：造出图")
	t.eq(B.trim(ow.rows), h.grows, name + "：每次生长的成员数、上限、试连次序与成败、占到的点 = 独立账")
	t.eq(ow.mismatch, [], name + "：每次生长前的成员 = 独立账累计")
	t.eq(ow.zones, h.zones, name + "：收尾后的区块表 = 独立账")
	t.eq(b.unique(), {"dup": [], "wrong": [], "stray": []}, name + "：每个点只属于一片，图上区号一致")
	return {"b": b, "h": h, "o": ow}


static func _whys(rows: Array) -> Array:
	return rows.map(func(r): return [r.head, r.from, r.why])


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.make(1, {}, {K.KEY: false})
	b.host()
	t.eq(b.own(), {}, "关：独立账不出明细")


static func run_contest(t: TestCase) -> void:
	var r := _case(t, "两区抢同一点（7 环种子 4）", 4, {"rings": 7})
	t.eq(r.o.contested, [{"from": "pass 5", "cand": 46, "heads": [1, 2], "taken_by": 2}], "第 5 轮两片的候选都有 46：第 1 片先长、抽到 34；第 2 片再长、占走 46")
	var row1: Dictionary = r.o.rows.filter(func(x): return x.head == 1 and x.from == "pass 5")[0]
	t.eq([row1.frontier, row1.claimed], [[51, 46, 44, 34], 34], "第 1 片第 5 轮候选与结果")
	var row2: Dictionary = r.o.rows.filter(func(x): return x.head == 2 and x.from == "pass 6")[0]
	t.check(not (row2.frontier as Array).has(46), "第 6 轮起 46 已是第 2 片，不再是任何片的候选")
	t.eq(r.h.zones, {1: [34, 43, 50, 55, 56, 57], 2: [36, 44, 45, 46, 52, 58]}, "两片各 6 个，不重叠")
	r = _case(t, "同一点抢三轮（8 环种子 4）", 4, {"rings": 8})
	t.eq(r.o.contested.map(func(c): return [c.from, c.cand, c.taken_by]), [["pass 3", 67, 2], ["pass 4", 67, 2], ["pass 5", 67, 2]], "67 连续三轮同时是两片的候选，第 5 轮被第 2 片占走")


static func run_shared_from(t: TestCase) -> void:
	var r := _case(t, "同区多点指向同一候选（5 环种子 2）", 2)
	t.eq(r.o.shared_from, [{"head": 1, "from": "pass 3", "cand": 36, "members": 2, "came": 31}, {"head": 1, "from": "pass 4", "cand": 36, "members": 3, "came": 31}], "36 被 2 个、3 个成员指着，候选只记一次，来路取第一个成员 31")
	var last: Dictionary = r.o.rows.filter(func(x): return x.from == "pass 4")[0]
	t.eq([last.frontier, last.tries, last.claimed], [[36], [[31, 36]], 36], "第 4 轮只有 36 一个候选，从 31 连过去")


static func run_blocked(t: TestCase) -> void:
	var r := _case(t, "道路受限（5 环种子 3）", 3)
	t.eq(_whys(r.o.rows), [[1, "spawn", "blocked"], [1, "pass 2", "blocked"], [1, "pass 3", "blocked"], [1, "pass 4", "blocked"]], "唯一候选 33 连不上（会交叉），四次都停在这里")
	t.eq(r.o.rows.map(func(x): return x.tries), [[[29, 33]], [[29, 33]], [[29, 33]], [[29, 33]]], "同一对每轮重试一次")
	t.eq(r.o.finalize, [{"head": 1, "size": 1, "absorbed": true, "kept": false, "final": 2}], "收尾：吸收岔出点也只有 2 个，不到最小 3，整片作废")
	t.check(r.h.fails.has(&"zone_missing"), "这一次尝试因缺区作废 %s" % str(r.h.fails))


static func run_stop(t: TestCase) -> void:
	var r := _case(t, "刚达上限（软上限 3）", 1, {"soft_cap": 3})
	t.eq(_whys(r.o.rows), [[1, "spawn", "grew"], [1, "pass 2", "grew"], [1, "pass 3", "cap"], [1, "pass 4", "cap"]], "长到 3 = 上限后每轮都停在上限")
	t.eq(r.o.rows[2].size, r.o.rows[2].cap, "停的那次：成员数 = 上限")
	r = _case(t, "没有候选（默认）", 1)
	t.eq(_whys(r.o.rows), [[1, "spawn", "grew"], [1, "pass 2", "grew"], [1, "pass 3", "no_frontier"], [1, "pass 4", "no_frontier"]], "长到 3 后周围没有空点：停在没有候选")
	t.eq(r.h.zones, {1: [r.o.zones[1][0], r.o.zones[1][1], r.o.zones[1][2]]}, "保留 3 个")
	r = _case(t, "最小规模前停止（最小 5）", 1, {"min_size": 5})
	t.eq(r.o.finalize, [{"head": 1, "size": 3, "absorbed": true, "kept": false, "final": 4}], "3 个加岔出点 4 个，仍不到 5：作废")
	t.eq(r.h.zones, {}, "区块表为空")
	r = _case(t, "吸收后够数（最小 5）", 2, {"min_size": 5})
	t.eq(r.o.finalize, [{"head": 1, "size": 4, "absorbed": true, "kept": true, "final": 5}], "4 个加岔出点正好 5：保留")


static func run_replay(t: TestCase) -> void:
	var a := B.make(4, {"rings": 7})
	var b := B.make(4, {"rings": 7})
	t.eq(a.host(), b.host(), "同一种子重放：每次生长与区块表完全相同")
	var c := B.make(5, {"rings": 7})
	t.check(c.host().grows != a.host().grows, "换种子：生长序列不同")
