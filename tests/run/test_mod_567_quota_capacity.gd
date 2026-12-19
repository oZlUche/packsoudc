## MOD-567：环配额的只读容量检查 —— 边界情形、全部列举对照、三档原配置、变体配额、单关与只读。
extends RefCounted

const S := preload("res://core/run/mod_567/mod567_quota_survey.gd")
const CAP := preload("res://core/run/mod_567/mod567_quota_capacity.gd")


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-567 · 边界情形：结论与全部列举一致")
	for c in S.cases():
		var ring: Dictionary = c[1]
		var res := CAP.check(ring)
		t.eq(bool(res.feasible), bool(c[2]), "%s：%s" % [c[0], c[3]])
		if bool(res.configured):
			t.eq(CAP.brute(ring), int(res.filled), "%s：不重复分配补上的个数 = 全部列举的最多" % c[0])
	var by := {}
	for c in S.cases():
		by[c[0]] = CAP.check(c[1])
	t.eq(int(by["固定点超上限"].rows.elite.fixed_over), 1, "固定点超上限：超 1 个，改不动")
	t.check(bool(by["非固定超上限"].upper_ok), "非固定的超了：上限守得住")
	t.eq(by["总量不足"].short.nodes, [1, 2], "总量不足：给出能用的全部点")
	t.eq(int(by["总量不足"].short.need), 3, "总量不足：还缺 3")
	var race: Dictionary = by["两类抢同一点且不够"]
	t.eq(int(race.rows.elite.alone), 1, "两类抢：精英单独够")
	t.eq(int(race.rows.shop.alone), 1, "两类抢：商店单独够")
	t.eq(race.short.types, ["elite", "shop"], "两类抢：不足的是这两类一起")
	t.eq(race.short.nodes, [1], "两类抢：它们只能用同一个点")
	var split: Dictionary = by["单类够但两类抢同一点"]
	t.eq(split.sample, {2: "elite", 1: "shop"}, "分得开：给出可行样例（高危的点当精英）")
	var dup: Dictionary = by["已有同类不重复计数"]
	t.eq(int(dup.rows.elite.have), 1, "已有的精英算 1 个")
	t.eq(int(dup.rows.elite.need), 0, "精英不缺")
	t.eq(dup.rows.shop.candidates, [], "它不能再算商店的候选")
	t.check(not bool(by["缺配置"].configured), "没配配额：不检查")
	t.check(bool(CAP.check(S.cases()[0][1], false).off), "单关：什么都不算")


static func run_fuzz(t: TestCase) -> void:
	t.begin("MOD-567 · 随机小环：不重复分配与全部列举逐个比")
	var f := S.fuzz(300, 5)
	t.eq(int(f.agree), int(f.total), "300 个随机小环都对上（其中补不齐的 %d 个）" % int(f.infeasible))
	t.check(int(f.infeasible) > 0 and int(f.infeasible) < int(f.total), "够与不够两边都有")


static func run_configs(t: TestCase) -> void:
	t.begin("MOD-567 · 三档原配置：冻结、检查、与分配器补完的结果比")
	for c in S.configs():
		var res: Dictionary = S.run(c[1], 1, 4)
		var k: Dictionary = res.counts
		t.eq(int(k.maps), 4, "%s：4 张图" % c[0])
		t.eq(int(k.replay_bad), 0, "%s：重放与原生成的类型一样" % c[0])
		t.eq(int(k.off_bad), 0, "%s：单关后分配结果也一样" % c[0])
		t.eq(int(k.readonly_bad), 0, "%s：检查前后随机流与图不变" % c[0])
		t.eq(int(k.agree), int(k.configured), "%s：每环结论与补完后是否守住配额一致" % c[0])
		t.eq(int(k.need_rings), 0, "%s：原配置的下限全是 0，补下限那一步从没真正要补" % c[0])
	var small: Dictionary = S.run(S.configs()[0][1], 1, 5)
	var mixed: Dictionary = small.variants["精英 2、休息 2、商店 1"]
	t.check(int(mixed.short) > 0, "变体：两三类一起不够的环有 %d 个" % int(mixed.short))
	var ex: Dictionary = mixed.example
	var alone_ok := true
	for ty in ex.rows:
		alone_ok = alone_ok and int(ex.rows[ty].alone) >= int(ex.rows[ty].need)
	t.check(alone_ok, "反例里每类单独都够（%s）" % str(ex.rows))
	t.check(int(ex.short.room) < int(ex.short.need), "一起就不够：要 %d，只分得出 %d" % [int(ex.short.need), int(ex.short.room)])
	t.check(int(small.variants["必须型各恰好 1"].fixed_over) > 0, "变体：固定点已经超上限的环")
