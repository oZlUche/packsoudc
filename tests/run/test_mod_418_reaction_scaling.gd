## MOD-418：元素反应随层数变化的参数往返。通用火冰样例（常量与缩放混排、一条效果两处缩放、封顶、按秒、N/2、整数字段上的 per_stack、负系数），
## 交换效果顺序；零值、缺项、非法字段与预期拒绝；导出再导入两轮比定位与数值。不注册反应、不改系数、不碰百科。
extends RefCounted

const M := preload("res://core/run/mod_418/mod418_reaction_scaling.gd")


static func _one(effect: Dictionary) -> Dictionary:
	return {"id": "fire_ice", "display_name": "x", "elements": ["fire", "ice"], "effects": [effect]}


static func _got(r: Dictionary, effect: int, field: String, n: int) -> Variant:
	for v in r.values:
		if v.effect == effect and v.field == field and v.n == n:
			return v.got
	return "<无>"


static func run_sample(t: TestCase) -> void:
	t.begin("MOD-418 · 样例：定位、各层数实际值与独立计算一致")
	var r := M.check(M.sample())
	t.check(r.first.ok, "导得进：%s" % str(r.first.errors))
	t.eq(r.located, r.own_located, "scaling 定位与独立读一致")
	t.eq(r.located.size(), 7, "7 处随 N 变（第 0 条效果两处）")
	t.eq(r.mismatch, [], "各层数实际值与独立一致")
	var hand := [
		[0, "amount", 3, 6.0, "伤害 N × 2"], [0, "percent", 12, 4, "percent N 封顶 4"], [1, "stacks", 12, 5, "流血 N 封顶 5"],
		[2, "buff.duration_sec", 12, 10.0, "偏斜 N 秒封顶 10"], [3, "stacks", 1, M.REMOVED, "N/2：N = 1 为 0，整条不跑"], [3, "stacks", 3, 1, "N/2：3 → 1"],
		[4, "delta", 1, 1, "整数字段 per_stack 0.5：N = 1 → 0.5 四舍五入成 1"], [4, "delta", 3, 2, "N = 3 → 1.5 → 2（N/2 写法是 1）"],
		[5, "amount", 3, -15.0, "负系数照乘"], [0, "amount", 0, M.REMOVED, "N = 0：0 不跑"],
	]
	for h in hand:
		t.eq(_got(r, h[0], h[1], h[2]), h[3], h[4])
	t.eq((r.first.def.effects[0] as DealDamage).amount, 1.0, "原效果里留的是占位 1.0")


static func run_round_trip(t: TestCase) -> void:
	t.begin("MOD-418 · 往返：导出写回内联，再导入定位与数值都一样")
	var r := M.check(M.sample())
	t.check(r.no_scaling_key, "导出里没有 scaling 键")
	t.check(r.second.ok, "第二轮导得进")
	t.check(r.same_place, "两轮定位一致")
	t.check(r.same_scaling, "两轮 scaling 行完全一致")
	t.check(r.same_values, "两轮各层数值一致")
	t.eq(r.dumped.effects[0].percent, {"stacks": "n", "max": 4.0}, "整数 max 4 写回成 4.0")
	t.eq(r.dumped.effects[3].stacks, {"stacks": "n/2"}, "n/2 写回")
	t.eq(r.dumped.effects[2].duration_sec, {"seconds": "n", "max": 10.0}, "时长写回在效果上")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-418 · 交换效果顺序：序号跟着换，字段、写法与数值不变")
	var a := M.check(M.sample())
	var b := M.check(M.swapped(M.sample()))
	t.check(b.first.ok and b.mismatch.is_empty() and b.same_scaling, "倒序也导得进、值对、往返一致")
	var count: int = a.located.size()
	t.eq(b.located.size(), count, "同样 7 处")
	var effs: int = (M.sample().effects as Array).size()
	var moved := []
	for x in a.located:
		moved.append([effs - 1 - int(x[0]), x[1], x[2]])
	moved.sort()
	var got: Array = b.located.duplicate()
	got.sort()
	t.eq(got, moved, "序号 i → %d − i" % (effs - 1))
	t.eq(_got(b, 5, "amount", 3), 6.0, "原第 0 条在第 5 条：仍是 N × 2")


static func run_rejects(t: TestCase) -> void:
	t.begin("MOD-418 · 预期拒绝：报错写明哪一处")
	var cases := [
		[{"type": "apply_status", "buff": "deflect", "duration_sec": {"seconds": "n"}}, "effects[0].duration_sec", "max", "按秒缺 max"],
		[{"type": "deal_damage", "damage_stat": "", "amount": {"per_stack": "x"}}, "effects[0].amount", "per_stack", "per_stack 不是数"],
		[{"type": "deal_damage", "damage_stat": "", "nope": {"per_stack": 1.0}}, "effects[0].nope", "nope", "效果没有的字段"],
		[{"type": "apply_status", "buff": "bleed", "duration_sec": {"seconds": "n", "max": 3.0}}, "effects[0].duration_sec", "永续", "可叠层状态没有时长"],
		[{"type": "deal_damage", "damage_stat": "", "amount": {"stacks": "2n"}}, "effects[0].amount", "应为数字", "不认识的写法交给普通字段（报它自己的错）"],
	]
	for c in cases:
		var r := M.load_one(_one(c[0]))
		t.check(not r.ok, "%s：拒绝" % c[3])
		var hit := false
		for e in r.errors:
			if String(e[0]).begins_with(c[1]) and String(e[1]).contains(c[2]):
				hit = true
		t.check(hit, "%s：报在 %s（%s）" % [c[3], c[1], str(r.errors)])
	var own := M.own_rows(_one(cases[0][0]))
	t.eq(own[0].why, "按秒没写 max", "独立也认出缺 max")
	var none := M.load_one({"id": "fire_ice", "display_name": "x", "elements": ["fire", "ice"], "effects": []})
	t.check(not none.ok and str(none.errors).contains("得有效果"), "没有效果：拒绝")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-418 · 零值与参数错配：导得进，但与写法字面意思不一致的地方列出")
	var zero_cap := M.check(_one({"type": "apply_status", "buff": "bleed", "stacks": {"stacks": "n", "max": 0}}))
	t.check(zero_cap.first.ok, "max 0 导得进")
	t.eq(_got(zero_cap, 0, "stacks", 3), 3, "原实现 max ≤ 0 当不封顶：N = 3 叠 3 层")
	t.eq(zero_cap.mismatch.size(), 6, "独立按字面封到 0（不跑）：除 N = 0 外 6 个层数对不上")
	var text_cap := M.check(_one({"type": "apply_status", "buff": "bleed", "stacks": {"stacks": "n", "max": "abc"}}))
	t.check(text_cap.first.ok, "max 写成字串也导得进，不报错")
	t.eq(text_cap.dumped.effects[0].stacks, {"stacks": "n", "max": 0.0}, "导出时变成 max 0.0")
	t.check(text_cap.same_values, "两轮数值一样（都不封顶）")
	var zero_x := M.check(_one({"type": "deal_damage", "damage_stat": "", "amount": {"per_stack": 0}}))
	t.check(zero_x.first.ok, "per_stack 0 导得进，不提醒")
	t.eq(_got(zero_x, 0, "amount", 5), M.REMOVED, "任何层数都是 0：这条效果永远不跑")
	var buff_dict := M.own_rows(_one({"type": "apply_status", "buff": {"stacks": "n"}}))
	t.eq(buff_dict, [], "buff 字段的表不当缩放（独立也跳过）")
