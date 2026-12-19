## MOD-443：批量净化（RemoveStatus）的目标集合与系统状态保护 —— 独立按生效前清单列出应移除集合，与实际移除事件、剩余状态对照（核对模块：core/run/mod_443/）
extends RefCounted

const M := preload("res://core/run/mod_443/mod443_cleanse_check.gd")


static func _case(name: String) -> Array:
	for c in M.cases():
		if c[0] == name:
			return c
	return []


static func _run(name: String) -> Dictionary:
	var c := _case(name)
	return M.run(c[1], c[2])


static func _ok(t: TestCase, name: String) -> Dictionary:
	var r := _run(name)
	t.check(r.ok, "%s：移除 %s、剩余 %s、未选的原样 %s、原因 %s" % [name, r.same_removed, r.same_left, r.kept_ok, r.reasons_ok])
	return r


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-443 · 只清增益 / 只清减益 / 两项同开：按增减益分，系统状态（减益或增益）都不动；多层一次清光")
	var r := _ok(t, "只清增益")
	t.eq(r.events.map(func(e: Array) -> Array: return [e[1], e[2], e[3]]), [["might", 3, 0], ["haste", 1, 0]], "增益两项各清光")
	t.eq(r.after[0], {"poison_x": 2, "fatigue_x": 4, "rally_x": 2, "bleed_x": 5}, "减益与两个系统状态原样")
	r = _ok(t, "只清减益")
	t.eq(r.after[0], {"might": 3, "fatigue_x": 4, "haste": 1, "rally_x": 2}, "流血 5 层清光，系统减益「fatigue_x」不动")
	r = _ok(t, "两项同开")
	t.eq(r.after[0], {"fatigue_x": 4, "rally_x": 2}, "只剩两个系统状态")
	t.eq(r.events.size(), 4, "四条移除")


static func run_single_id(t: TestCase) -> void:
	t.begin("MOD-443 · 同时填单一 ID 与层数：开了批量就忽略 ID；单开 ID 按层数拿、0 = 全部；点名系统状态不动")
	var r := _ok(t, "同时填单一 ID 与层数")
	t.eq(r.after[0].get("might"), 3, "填了 might × 1 也不碰它（批量优先）")
	r = _ok(t, "单一 ID 拿 2 层")
	t.eq(r.events, [[0, "bleed_x", 2, 3, "removed"]], "拿 2 层，剩 3 层")
	r = _ok(t, "单一 ID 层数 0 = 全部")
	t.eq(r.events, [[0, "bleed_x", 5, 0, "removed"]], "全部 5 层")
	r = _ok(t, "单一 ID 点名系统状态")
	t.eq(r.events, [], "系统状态不出移除事件")


static func run_sides(t: TestCase) -> void:
	t.begin("MOD-443 · 两侧同名：双方各清各的（先己方后对手）；只清对手时己方同名状态原样")
	var r := _ok(t, "两侧同名 · 双方")
	t.eq(r.events.map(func(e: Array) -> Array: return [e[0], e[1], e[2]]), [[0, "poison_x", 2], [1, "poison_x", 3]], "两边各一条，层数各自")
	t.eq(r.after, [{"might": 1}, {"might": 2}], "增益两边都留着")
	r = _ok(t, "两侧同名 · 只清对手")
	t.eq(r.after, [{"poison_x": 2, "might": 1}, {}], "己方原样、对手清空")


static func run_mixed_and_empty(t: TestCase) -> void:
	t.begin("MOD-443 · 系统状态混排、连续相邻减益：没有漏删；空集合与只有系统状态：不发事件、状态不变")
	var r := _ok(t, "系统状态混排")
	t.eq(r.after[0], {"fatigue_x": 1, "rally_x": 1, "fatigue2_x": 1}, "三个系统状态夹在中间都留下")
	t.eq(r.events.size(), 3, "三条普通的都删了")
	r = _ok(t, "连续相邻减益")
	t.eq([r.events.size(), r.after[0]], [5, {}], "相邻五项一个不漏（先收 id 再删）")
	r = _ok(t, "空集合 · 什么都没有")
	t.eq(r.events, [], "什么都没有：无事件")
	r = _ok(t, "空集合 · 只有系统状态")
	t.eq([r.events, r.after[0]], [[], {"fatigue_x": 2, "rally_x": 1}], "只有系统状态：无事件、原样")


static func run_repeat_and_guard(t: TestCase) -> void:
	t.begin("MOD-443 · 重复施放第二次什么都不做；有保底的多层只拿到保底以上、不清空；保底满的一层都拿不到")
	var r := _ok(t, "重复施放")
	t.eq(r.events.size(), 2, "第二次没有事件")
	r = _ok(t, "多层带保底")
	t.eq(r.events, [[0, "poison_x", 3, 2, "removed"], [0, "might", 4, 0, "removed"]], "中毒 5 层保底 2：拿 3 剩 2；流血保底 3 = 全部，不出事件")
	t.eq(r.after[0], {"poison_x": 2, "bleed_x": 3}, "保底层留着")
	r = _ok(t, "保底与单一 ID")
	t.eq(r.events, [[0, "poison_x", 3, 2, "removed"]], "要 4 层只拿到 3 层")


static func run_relapse(t: TestCase) -> void:
	t.begin("MOD-443 · 清除过程中被触发新加的状态不在这一次的集合里：中毒掉光 → 给自己加 1 层寒冷，寒冷留下")
	var chill := M.buff("chill_x", true)
	var c := _case("只清减益")
	var r := M.run(c[1], c[2], [M.relapse("poison_x", chill)])
	t.check(r.same_removed and r.kept_ok and r.reasons_ok, "移除的仍是生效前清单里的两项")
	t.eq(r.after[0].get("chill_x"), 1, "新加的寒冷留下（之后才施加）")
	t.check(not r.same_left, "剩余比独立集合多一项寒冷")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-443 · 实数据：加时的系统减益「衰竭」+ 内容库的中毒、血怒、流血；两项同开只留衰竭")
	var setup := M.real_setup()
	t.eq(setup[0].size(), 4, "四个状态都在")
	var r := M.run(setup, [M.cleanse(CombatEffect.Target.SELF, true, true)])
	t.check(r.ok, "与独立集合一致（%s）" % [r.events])
	t.eq((r.after[0] as Dictionary).keys(), [String(OvertimeRules.DECAY_ID)], "只剩衰竭")
	t.eq(r.events.map(func(e: Array) -> String: return e[1]), ["poison", "blood_rage", "bleed"], "按身上顺序清三项")
