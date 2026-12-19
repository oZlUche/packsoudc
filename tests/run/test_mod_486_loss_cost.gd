## MOD-486：普通节点战败代价的取值与免罚扣减（通用上下文：合成小图 + 仓库真数据；不走求饶、猎手、逃跑）
extends RefCounted

const M := preload("res://core/run/mod_486/mod486_loss_cost.gd")


static func _by_case(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		if not out.has(r.case):
			out[r.case] = []
		out[r.case].append(r)
	return out


static func run_cost_layers(t: TestCase) -> void:
	t.begin("MOD-486 · 代价取值：参数 → 内容 → 核心必死 → 规则表（缺 = 0）→ 没规则 = 1")
	var g := _by_case(M.all_rows("now"))
	t.eq([g["多层同时给值：参数"][0].from, g["多层同时给值：参数"][0].cost], ["param", 3], "参数、内容、表同时给值：取参数 3")
	t.eq([g["多层同时给值：内容"][0].from, g["多层同时给值：内容"][0].cost], ["content", 1], "内容、表同时给值：取内容 1")
	t.eq([g["规则表：普通 / 精英"][0].cost, g["规则表：普通 / 精英"][1].cost], [1, 2], "表：普通 1、精英 2")
	var core: Dictionary = g["核心点：内容压过必死"][0]
	t.check(core.from == "content" and core.spent == 1 and core.ends.is_empty(), "核心点写了内容代价：只扣 1，不终局")
	t.eq([g["缺规则：表里没有这一类"][0].from, g["缺规则：表里没有这一类"][0].spent], ["missing", 0], "表里没这一类：0，不扣")
	t.eq([g["没有规则"][0].from, g["没有规则"][0].spent], ["no_rules", 1], "没有规则：1")
	for c in g:
		for r in g[c]:
			t.check(r.match, "%s · %s：取值、扣费、已免、终局都与独立一致" % [c, r.type])


static func run_quota_and_discount(t: TestCase) -> void:
	t.begin("MOD-486 · 零代价、必败、配额、减免、扣光；胜利组不扣")
	var g := _by_case(M.all_rows("now"))
	var zero: Dictionary = g["零代价"][0]
	t.check(zero.spent == 0 and zero.forgiven == 0, "零代价：不扣、不吃配额")
	t.check(g["负代价（非必死）"][0].spent == 0 and g["负代价（非必死）"][0].ends.is_empty(), "负代价 -3：静默不扣")
	t.eq(g["必败：显式必死"][0].ends, ["fatal_loss"], "显式必死：fatal_loss，不扣体力")
	t.eq(g["必败：核心点"][0].ends, ["boss_lost"], "核心点：boss_lost")
	t.check(g["必败：显式必死"][0].forgiven == 0, "必死不吃配额")
	var q: Array = g["连续两败刚好耗尽配额"]
	t.eq(q.map(func(r: Dictionary) -> int: return r.forgiven), [1, 2, 2], "已免次数 1、2、2")
	t.eq(q.map(func(r: Dictionary) -> int: return r.spent), [0, 0, 2], "第三败才扣 2")
	var d: Array = g["减免大于代价"]
	t.eq(d.map(func(r: Dictionary) -> int: return r.spent), [1, 1], "减免 5 > 代价：仍扣 1")
	var drain: Array = g["扣光体力"]
	t.eq([drain[0].spent, drain[0].v_after, drain[0].ends], [2, 0, ["vitality_depleted"]], "代价 3、只剩 2：扣 2，终局一次")
	t.eq([drain[1].spent, drain[1].ends], [0, ["vitality_depleted"]], "已终局后再输一场：不扣，终局又发一次")
	var empty: Array = g["配额内、体力已是 0"]
	t.check(empty[0].forgiven == 1 and empty[0].spent == 0 and empty[0].ends == ["vitality_depleted"], "体力 0 时免罚：免了也终局")
	for r in g["胜利组"]:
		t.check(r.won and r.spent == 0 and r.flow.is_empty() and r.ends.is_empty() and r.forgiven == 0, "胜利组 %s：不扣、不吃配额、不终局" % r.type)


static func run_now_vs_pending(t: TestCase) -> void:
	t.begin("MOD-486 · 立即开战与停在战前准备后开战：结果一样；暂存只记显式参数")
	var now := M.all_rows("now")
	var later := M.all_rows("pending")
	t.check(M.same_both(now, later), "两种开战每组每场的体力、已免、终局、流水都一样")
	t.check(later.all(func(r: Dictionary) -> bool: return r.match), "暂存后开战也与独立一致")
	var g := _by_case(later)
	t.eq(g["多层同时给值：参数"][0].stored_cost, 3, "显式参数进了暂存")
	t.eq(g["多层同时给值：内容"][0].stored_cost, M.DEFAULT, "没写参数：暂存 -1，开战时再取")
	var change := M.pending_rule_change()
	t.eq([change.at_store, change.stored, change.spent], [1, M.DEFAULT, 4], "暂存时表里是 1，开战前改成 4：按 4 扣")
