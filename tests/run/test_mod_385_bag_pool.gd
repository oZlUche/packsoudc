## MOD-385：背包候选筛选与抽取后的随机状态。真实道具库 + 真实 standard 包池，加自造行：空库、无效定义、非包、稀有度临界、
## 同包多行、非正权重、部分加权与全体乘零、负倍率。只用本地随机源，不改掉率。
extends RefCounted

const M := preload("res://core/run/mod_385/mod385_bag_pool.gd")
const EPS := 0.000001
## 种子 1 的第一次 randf（Godot 4.7.1 PCG32）
const U1 := 0.3295590877533

static var _db: ItemDatabase = null


static func _items() -> ItemDatabase:
	if _db == null:
		_db = ItemDatabase.new()
		_db.load_dir()
	return _db


static func _e(bag: String, w: float) -> BagPoolEntry:
	var e := BagPoolEntry.new()
	e.bag = StringName(bag)
	e.weight = w
	return e


static func _pool(entries: Array) -> BagPool:
	var p := BagPool.new()
	var arr: Array[BagPoolEntry] = []
	for e in entries:
		arr.append(e)
	p.entries = arr
	return p


static func _ids(a: Array) -> Array:
	var out: Array = []
	for e in a:
		out.append(String(e.bag))
	return out


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _two() -> Array[BagPoolEntry]:
	var out: Array[BagPoolEntry] = [_e("bag_small", 6.0), _e("bag_long", 4.0)]
	return out


static func run_screen(t: TestCase) -> void:
	t.begin("MOD-385 · 筛选：原表序逐行列剔除理由，留下的与 candidates 同序")
	var entries: Array = [_e("bag_small", 6.0), null, _e("bag_long", 0.0), _e("sack", -1.0), _e("no_such_bag", 1.0), _e("", 1.0), _e("earth_crystal", 1.0),
		_e("studded_satchel", 1.0), _e("treasure_satchel", 0.4), _e("bag_small", 4.0)]
	var rows := M.screen(entries, _items(), 2)
	var want := ["", M.WHY_NULL, M.WHY_WEIGHT, M.WHY_WEIGHT, M.WHY_MISSING, M.WHY_MISSING, M.WHY_NOT_BAG, "", M.WHY_RARITY, ""]
	for i in want.size():
		t.eq(rows[i].why, want[i], "第 %d 行：%s" % [i, want[i] if want[i] != "" else "留下"])
	t.eq(rows[7].rarity, 2, "稀有度 2 = 上限 2：留下（含边界）")
	t.eq(rows[8].rarity, 3, "稀有度 3 > 2：剔除")
	var pool := _pool(entries)
	var orig := pool.candidates(_items(), 2)
	t.eq(_ids(M.kept(entries, rows)), _ids(orig), "与原 candidates 同序：%s" % str(_ids(orig)))
	t.eq(_ids(orig), ["bag_small", "studded_satchel", "bag_small"], "同包两行都留，各算各的权重")
	var all := M.screen(entries, _items(), -1)
	t.eq(all[8].why, "", "上限 −1：不限")
	var low := M.screen(entries, _items(), 0)
	t.eq(low[7].why, M.WHY_RARITY, "上限 0：稀有度 2 剔除")


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-385 · 空库与没道具库：没有候选，不掷，随机状态不动")
	var entries: Array = [_e("bag_small", 6.0)]
	var empty_db := ItemDatabase.new()
	t.eq(M.screen(entries, empty_db)[0].why, M.WHY_MISSING, "空库：查不到")
	t.eq(M.screen(entries, null)[0].why, M.WHY_NO_ITEMS, "没给道具库")
	t.eq(_pool(entries).candidates(empty_db).size(), 0, "原 candidates 空")
	t.eq(_pool([]).candidates(_items()).size(), 0, "空表也空")
	var r := _rng(1)
	var s0 := r.state
	var none: Array[BagPoolEntry] = []
	t.eq(BagPool.pick(none, r), &"", "原 pick 空候选返回空")
	t.eq(r.state, s0, "原 pick 空候选不掷")
	var d := M.draw(none, r)
	t.eq(d.mode, M.MODE_EMPTY, "独立：空")
	t.eq(d.rolls, 0, "掷 0 次")
	t.eq(r.state, s0, "状态不动")
	t.check(absf(d.next - U1) < EPS, "下一个随机值仍是种子 1 的第一个 %.6f" % d.next)


static func run_intervals(t: TestCase) -> void:
	t.begin("MOD-385 · 区间：按候选顺序累计，左开右闭；部分加权")
	var c := _two()
	var iv := M.intervals(c)
	t.eq(iv.total, 10.0, "6 + 4")
	t.eq([iv.rows[0].lo, iv.rows[0].hi, iv.rows[1].lo, iv.rows[1].hi], [0.0, 6.0, 6.0, 10.0], "(0,6] (6,10]")
	t.eq(M.hit_at(iv, 6.0), 0, "掷点 6 落第一行（右闭）")
	t.eq(M.hit_at(iv, 6.000001), 1, "略过 6 落第二行")
	var r := _rng(1)
	var d := M.draw(c, r)
	t.check(absf(d.u - U1) < EPS, "种子 1 第一次 u = %.6f" % d.u)
	t.check(absf(d.roll - U1 * 10.0) < EPS, "掷点 = u × 10 = %.4f" % d.roll)
	t.eq(d.bag, &"bag_small", "3.30 ≤ 6：小包")
	var boosted := M.intervals(c, [&"bag_long"], 2.0)
	t.eq(boosted.total, 14.0, "长包 × 2：6 + 8")
	t.eq(boosted.rows[1].boosted, true, "长包标为加权")
	var d2 := M.draw(c, _rng(1), [&"bag_long"], 2.0)
	t.check(absf(d2.roll - U1 * 14.0) < EPS, "掷点 = u × 14 = %.4f" % d2.roll)
	t.eq(d2.bag, &"bag_small", "4.61 ≤ 6：仍是小包")
	t.eq(BagPool.pick(c, _rng(1), [&"bag_long"], 2.0), &"bag_small", "原 pick 同")
	var same: Array[BagPoolEntry] = [_e("bag_small", 6.0), _e("bag_small", 4.0)]
	var sv := M.intervals(same, [&"bag_small"], 2.0)
	t.eq(sv.total, 20.0, "同包两行都被加权：12 + 8")
	t.eq(BagPool.pick(same, _rng(1), [&"bag_small"], 2.0), &"bag_small", "同包两行命中哪行都是同一个包")


static func run_zero(t: TestCase) -> void:
	t.begin("MOD-385 · 乘零：部分乘零照常掷；全体乘零照样掷一次取第一件；负倍率")
	var c := _two()
	var part := M.intervals(c, [&"bag_small"], 0.0)
	t.eq([part.rows[0].hi, part.total], [0.0, 4.0], "小包 × 0：(0,0] 与 (0,4]")
	t.eq(M.hit_at(part, 0.0), 0, "掷点恰为 0 会落到加权后为 0 的第一行（randf 恰为 0 时）")
	var dp := M.draw(c, _rng(1), [&"bag_small"], 0.0)
	t.eq(dp.mode, M.MODE_ROLL, "部分乘零：正常掷")
	t.eq(dp.bag, &"bag_long", "u > 0 时只会是长包")
	var r := _rng(1)
	var dz := M.draw(c, r, [&"bag_small", &"bag_long"], 0.0)
	t.eq(dz.mode, M.MODE_ZERO, "全体乘零：合计 0")
	t.eq(dz.rolls, 1, "照样掷一次")
	t.eq(dz.bag, &"bag_small", "取第一件")
	var ref := _rng(1)
	ref.randf()
	t.eq(r.state, ref.state, "抽后状态 = 种子 1 掷过一次")
	var ro := _rng(1)
	t.eq(BagPool.pick(c, ro, [&"bag_small", &"bag_long"], 0.0), &"bag_small", "原 pick 同：第一件")
	t.eq(ro.state, ref.state, "原 pick 也只掷一次")
	var none: Array[BagPoolEntry] = []
	var re := _rng(1)
	BagPool.pick(none, re)
	t.ne(re.state, ref.state, "对照：空表不掷，与全零掷一次状态不同")
	var neg := M.draw(c, _rng(1), [&"bag_small"], -1.0)
	t.eq(neg.total, -2.0, "小包 × −1：−6 + 4 = −2")
	t.eq(neg.mode, M.MODE_ZERO, "合计 ≤ 0：走全零那条")
	t.eq(neg.bag, &"bag_small", "取第一件 = 被乘成负权重的小包")
	t.eq(BagPool.pick(c, _rng(1), [&"bag_small"], -1.0), &"bag_small", "原 pick 同")
	var neg2 := M.draw(c, _rng(1), [&"bag_long"], -0.5)
	t.eq(neg2.total, 4.0, "长包 × −0.5：6 − 2 = 4")
	t.eq(neg2.bag, &"bag_small", "u × 4 = 1.32 ≤ 6：小包（长包区间倒着，永远落不到）")


static func run_stream(t: TestCase) -> void:
	t.begin("MOD-385 · 连续抽取与断点重放：原 pick 与独立 draw 逐次同包同状态；中途只存种子和状态能接上")
	var cands := BagPool.standard().candidates(_items(), -1)
	t.eq(cands.size(), 15, "standard 15 行全留")
	var boost := [&"bag_long", &"quiver"]
	for setting in [[[], 1.0], [boost, 2.0], [boost, 0.0], [boost, -1.0]]:
		var cmp := M.compare(cands, 20263850, 200, setting[0], setting[1])
		t.check(cmp.same, "200 次逐次一致（加权 %s × %s）" % [str(setting[0]), str(setting[1])])
		var rep := M.replay(cands, 20263850, 100, 37, setting[0], setting[1])
		t.check(rep.same, "第 37 次断开、新随机源接上：100 次一致")
	var capped := BagPool.standard().candidates(_items(), 1)
	t.eq(capped.size(), 9, "上限 1：9 行")
	t.check(M.compare(capped, 7, 200).same, "上限 1 下也一致")
	t.check(M.compare(_two(), 1, 50, [&"bag_small", &"bag_long"], 0.0).same, "全体乘零连抽 50 次一致（每次都掷一次、都是小包）")


static func run_global(t: TestCase) -> void:
	t.begin("MOD-385 · 只用本地随机源：全局随机流不动")
	seed(385)
	var want := randi()
	seed(385)
	M.compare(BagPool.standard().candidates(_items(), -1), 3, 100)
	M.replay(_two(), 3, 20, 5)
	M.draw(_two(), _rng(3))
	t.eq(randi(), want, "全局 randi 与之前一样")
