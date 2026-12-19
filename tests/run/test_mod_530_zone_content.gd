extends RefCounted
## MOD-530：高危区精英和搜索点的实际落位。小图只跑 _assign_zone_content，实图完整跑 assign，宿主与独立账逐区对照，再看最终校验。

const K := preload("res://core/run/mod_530/mod530_keys.gd")
const B := preload("res://core/run/mod_530/mod530_bench.gd")


## 第 1 区成员 1..4（危险 2），区外 5、6；路线 [5, 1, 6]
static func base() -> Dictionary:
	return {"seed": 3,
		"nodes": [[1, 2, "battle", 1, 2], [2, 2, "battle", 1, 2], [3, 2, "battle", 1, 2], [4, 2, "battle", 1, 2], [5, 1, "battle"], [6, 3, "battle"]],
		"edges": [[5, 1], [1, 2], [2, 3], [3, 4], [1, 6]],
		"routes": [[5, 1, 6]],
		"zones": {1: {"members": [1, 2, 3, 4], "gates": [2]}}}


static func _case(t: TestCase, name: String, p: Dictionary) -> Dictionary:
	var b := B.small(p)
	var h := b.host()
	var o := b.own()
	t.eq([o.types, o.fixed], [h.types, h.fixed], name + "：类型与锁定 = 独立账")
	return {"b": b, "h": h, "o": o, "row": o.rows[0]}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var b := B.small(base(), {K.KEY: false})
	b.host()
	t.eq(b.own(), {}, "关：独立账不出明细")


static func run_normal(t: TestCase) -> void:
	var r := _case(t, "普通区", base())
	t.eq(r.row.elite_pool, [2, 3, 4], "精英候选：门 2 在前，成员按序；1 在路线上（被吸收）滤掉")
	t.eq(r.row.elite_dropped, [[1, "route"]], "滤掉原因：路线")
	t.eq(r.row.elites, [2], "精英 = 门 2")
	t.eq(r.row.search_pool.size(), 3, "搜索池 = 未锁定的 1、3、4（路线点可以当搜索点）")
	t.eq([r.row.search.size(), r.row.short], [2, {"elite": 0, "search": 0}], "放 2 个搜索，无缺额")
	t.eq(r.h.fails, {}, "校验通过")


static func run_gate_cases(t: TestCase) -> void:
	var p := base()
	p.zones[1].gates = [1]
	var r := _case(t, "门点在路线中", p)
	t.eq([r.row.elite_pool, r.row.elites], [[2, 3, 4], [2]], "门 1 被吸收滤掉，精英落在第一个成员 2")
	p = base()
	p.zones[1].gates = [3, 2, 3]
	r = _case(t, "门与成员重合、门重复", p)
	t.eq(r.row.elite_pool, [3, 2, 4], "门按门表顺序在前、成员里的同一点不再重复")
	t.eq(r.row.elites, [3], "精英 = 门表第一个 3")
	p = base()
	p.zones[1].gates = [5]
	r = _case(t, "门不在成员里（手搭）", p)
	t.eq([r.row.elites, r.row.outside], [[5], [5]], "门表里的区外点 5 也当精英候选：精英落在区外")
	t.check(r.h.fails.has(&"zone_content"), "区内没有精英，最终校验拦下 %s" % str(r.h.fails))


static func run_fixed(t: TestCase) -> void:
	var p := base()
	p.fixed = [2, 3]
	var r := _case(t, "固定点占位", p)
	t.eq(r.row.elite_dropped, [[2, "locked"], [1, "route"], [3, "locked"]], "先看门 2（锁定），再看成员 1（路线）、3（锁定）")
	t.eq(r.row.elites, [4], "精英 4")
	t.eq([r.row.search_pool, r.row.search, r.row.short], [[1], [1], {"elite": 0, "search": 1}], "搜索池只剩 1：缺 1 个")
	t.check(r.h.fails.has(&"zone_content"), "最终校验报搜索不足 %s" % r.h.text)


static func run_overflow(t: TestCase) -> void:
	var p := base()
	p.min_elites = 2
	p.min_search = 3
	var r := _case(t, "两类最低数之和大于余位", p)
	t.eq([r.row.elites, r.row.search.size(), r.row.short], [[2, 3], 2, {"elite": 0, "search": 1}], "精英先取 2、3；剩 1、4 全当搜索，缺 1")
	t.eq(r.h.fails.get(&"zone_content", 0), 1, "最终校验只报一项")


static func run_skip(t: TestCase) -> void:
	var p := base()
	p.zones[1].members = []
	var r := _case(t, "空区", p)
	t.eq([r.row.get("skip"), r.o.types[2]], ["empty", "battle"], "空区跳过，不动类型")
	p = base()
	for row in p.nodes:
		if row.size() > 4:
			row[4] = 1
	r = _case(t, "危险不到 2", p)
	t.eq(r.row.get("skip"), "not_danger", "跳过")


static func run_adjacent(t: TestCase) -> void:
	var p := base()
	p.nodes.append_array([[7, 2, "battle", 2, 2], [8, 2, "battle", 2, 2], [9, 2, "battle", 2, 2]])
	p.edges.append_array([[4, 7], [7, 8], [8, 9]])
	p.zones[2] = {"members": [7, 8, 9], "gates": [7]}
	var seen := {}
	for s in range(1, 9):
		p.seed = s
		var r := _case(t, "相邻两区（种子 %d）" % s, p)
		var z2: Dictionary = r.o.rows[1]
		t.eq([z2.elites, z2.search_pool.size()], [[7], 2], "种子 %d：第 2 区精英 = 门 7，搜索池 8、9" % s)
		seen[str(r.o.rows[0].search)] = true
	t.check(seen.size() >= 2, "随机数按区依次消耗：第 1 区的搜索点随种子变 %s" % str(seen.keys()))


static func run_real(t: TestCase) -> void:
	for a in [[1, 5], [2, 7], [3, 7], [8, 7]]:
		var b := B.real_map(a[0], a[1])
		var h := b.host()
		var o := b.own()
		var name := "实图种子 %d（%d 环）" % [a[0], a[1]]
		t.eq([o.types, o.fixed, o.start_locked], [h.types, h.fixed, h.fixed_before], name + "：这一步后的类型、锁定与开始时的锁定 = 独立账")
		var aft := b.after(o, h)
		t.check(aft.all(func(x): return x.changed.is_empty()), name + "：放下的精英与搜索后续都没被改型 %s" % str(aft))
		t.check(aft.all(func(x): return x.final.elite >= 1 and x.final.search >= 2), name + "：每区最终至少 1 精英 2 搜索")
		t.check(not h.fails.has(&"zone_content") and not h.gen_fails.has(&"zone_content"), name + "：类型校验与生成器校验都不报高危区内容 %s" % str(h.gen_fails))
	var b3 := B.real_map(3, 7)
	b3.host()
	var z2: Dictionary = b3.own().rows[1]
	t.eq([z2.gates, z2.elite_dropped, z2.elites], [[50], [[50, "route"]], [48]], "实图种子 3：第 2 区唯一的门 50 在路线上，精英落在成员 48")
	t.check((z2.search as Array).has(50), "门 50 当了搜索点")
