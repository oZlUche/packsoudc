## MOD-451：并列出手的父事件与根事件还原 —— 只按载荷认主，与 event_meta / parent_chain / root_of 还原的父链与根对照（核对模块：core/run/mod_451/）
extends RefCounted

const M := preload("res://core/run/mod_451/mod451_ancestry_check.gd")


static func _of(rows: Array, who: int, name: String = "") -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return r.owner == who and (name == "" or r.name == name))


static func run_owners(t: TestCase) -> void:
	t.begin("MOD-451 · 每条伤害 / 记号的父链上第一个出手就是它的主人；parent_chain 与独立走的一致；同刻的件互不串链")
	var ctx := M.fight()
	var rows := M.rows(ctx)
	t.check(rows.size() >= 20, "有足够多的事件（%d）" % rows.size())
	t.check(rows.all(func(r: Dictionary) -> bool: return r.own_ok), "全部认主一致")
	t.check(rows.all(func(r: Dictionary) -> bool: return r.chain_same), "parent_chain 与独立走的父链逐项一致")
	t.check(rows.all(func(r: Dictionary) -> bool: return not r.cross), "没有一条的父链经过同刻的别的己方件")
	t.check(rows.all(func(r: Dictionary) -> bool: return r.last == r.root), "沿父链走到头就是 root_of")
	for who in [M.A, M.B, M.C, M.D, M.F]:
		t.check(not _of(rows, who).is_empty(), "%d 有事件" % who)


static func run_same_instant(t: TestCase) -> void:
	t.begin("MOD-451 · 同刻不同件：A、B 开战出手根都是开战那一条、父是各自的出手；C、D 冷却同刻自主出手，各自是根")
	var ctx := M.fight()
	var rows := M.rows(ctx)
	var start: int = rows[0].start
	for who in [M.A, M.B]:
		var mine := _of(rows, who)
		t.check(mine.all(func(r: Dictionary) -> bool: return r.root == start and r.root_name == "battle_start"), "%d：根 = 开战（%d）" % [who, start])
	var fires_c := {}
	var fires_d := {}
	for r in _of(rows, M.C):
		fires_c[r.root] = r.at
	for r in _of(rows, M.D):
		fires_d[r.root] = r.at
	t.eq(fires_c.values(), [1.0, 2.0], "C 在 1 秒、2 秒各一个根")
	t.eq(fires_d.values(), [1.0, 2.0], "D 在 1 秒、2 秒各一个根")
	for root in fires_c:
		t.check(not fires_d.has(root), "C 与 D 的根不同（%d）" % root)
		t.eq(String((ctx.event_meta[root] as Dictionary).get("name", "")), "item_fired", "自主出手：根就是出手事件")
		t.eq(int((ctx.event_meta[root] as Dictionary).get("uid", -1)), M.C, "C 的根是 C 自己的出手")
	# 同刻同名效果按序号分开：A 的两下伤害序号不同、先后有序
	var a_hits := _of(rows, M.A, "damage")
	t.eq(a_hits.size(), 2, "A 两下伤害")
	t.check(a_hits[0].seq < a_hits[1].seq and a_hits[0].at == a_hits[1].at, "同刻两下，按序号先后")


static func run_regen_and_nested(t: TestCase) -> void:
	t.begin("MOD-451 · 独立回复事件不在任何出手里（无元数据、根是自己）；嵌套出手（对手受伤前）之后，外层 A 的第二下仍挂在 A 的出手下")
	var ctx := M.fight()
	var rows := M.rows(ctx)
	var regen := _of(rows, -2)
	t.check(not regen.is_empty(), "有回复事件（%d 条）" % regen.size())
	t.check(regen.all(func(r: Dictionary) -> bool: return r.root == r.seq and r.fires.is_empty()), "回复：自己是根、链上没有出手")
	var o := M.outer_after_nested(ctx)
	t.check(o.ok, "A 两下之间嵌了 %d 次对手出手，第二下的父仍是 A 的出手 %s" % [o.f_between, o.parents])
	# 嵌套出手的根：受伤前那一条被记成自己的根，没有接回外层（现状）
	var nested := _of(rows, M.F, "status_stacked")
	t.check(nested.all(func(r: Dictionary) -> bool: return r.root_name == "before_damage"), "对手受伤前出手：根是受伤前那一条")
	var first: Dictionary = nested[0]
	var bd: Dictionary = ctx.event_meta[first.root]
	t.eq([int(bd.parent), int(bd.root)], [-1, first.root], "受伤前那一条：父 -1、根是自己（不接 A 的出手）")
	t.check(first.root > o.a_fire, "受伤前那一条发生在 A 出手之后（序号 %d > %d）" % [first.root, o.a_fire])


static func run_missing_and_negative(t: TestCase) -> void:
	t.begin("MOD-451 · 缺元数据：父链在缺的那一格停下、不按时间猜配；根用自己记的；负序号：空链、根是自己")
	var ctx := M.fight()
	var o := M.outer_after_nested(ctx)
	var hit: int = o.seqs[0]
	var r := M.without(ctx, [o.a_fire], hit)
	t.eq(r.walk, [hit, o.a_fire], "去掉 A 出手的元数据：走到出手那格就停")
	t.eq(r.chain.map(func(x: Dictionary) -> String: return x.name), ["damage", ""], "出手那格名字为空，不往上猜")
	t.eq(r.root, 0, "这一下自己记的根仍是开战（0）")
	r = M.without(ctx, [hit], hit)
	t.eq([r.walk, r.root], [[hit], hit], "去掉这一下自己的元数据：根是自己，不按同刻配给 A 或 B")
	t.eq(ctx.event_meta.has(hit), true, "还原后元数据还在")
	t.eq(ctx.parent_chain(-1), [] as Array[Dictionary], "负序号：空链")
	t.eq([ctx.root_of(-1), ctx.root_of(-7)], [-1, -7], "负序号：根是自己")
	t.eq(M.walk(ctx.event_meta, -3), [], "独立走负序号也是空")
	# 自环：父指向自己时停
	var keep := ctx.event_meta
	var loop := keep.duplicate(true)
	loop[hit] = {"parent": hit, "root": hit, "name": "damage"}
	ctx.event_meta = loop
	t.eq(ctx.parent_chain(hit).size(), 1, "父指向自己：一格就停")
	ctx.event_meta = keep


static func run_trace(t: TestCase) -> void:
	t.begin("MOD-451 · 追踪明细开关：事件总数、回放日志、元数据都一样")
	var s := M.trace_same()
	t.eq(s.seq[0], s.seq[1], "事件序号总数一样（%d）" % s.seq[0])
	t.check(s.same_log and s.same_meta, "日志与元数据一样")
	t.check(int(s.traced) > 0, "开了的那场确实记了明细（%d 条）" % s.traced)
