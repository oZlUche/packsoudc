## MOD-426：道具「造成伤害后施加」简写与独立手写的等价规则，各自编译开战后逐条对照（核对模块：core/run/mod_426/）
extends RefCounted

const M := preload("res://core/run/mod_426/mod426_applies_check.gd")

const W := M.UID_FROM
const O := M.UID_FROM + 1


static func _case(name: String) -> Dictionary:
	for c in M.cases():
		if String(c.name) == name:
			return c
	return {}


## 一行施加：[第几次伤害, 伤害方 UID, 施加方 UID, 目标方 1, 状态, 层]
static func _row(nth: int, buff: String, delta: int, by: int = W) -> Array:
	return [nth, by, by, 1, buff, delta]


static func _same(t: TestCase, name: String, applied: Array, stacks: Dictionary, once_short: Array, once_hand: Array) -> Dictionary:
	var r := M.run_case(_case(name))
	t.check(r.ok, "%s：两份对得上（形状 %s 条数 %s 施加 %s 层数 %s 不叠挂 %s）" % [name, r.same_shape, r.same_count, r.same_applied, r.same_stacks, r.no_pile])
	t.eq(r.short.applied, applied, "%s：简写的施加记录" % name)
	t.eq(r.hand.applied, applied, "%s：手写的施加记录" % name)
	t.eq(r.short.stacks, stacks, "%s：对手层数" % name)
	t.eq(r.short.once, once_short, "%s：简写编出的规则条数 / 附加 / 来源" % name)
	t.eq(r.hand.once, once_hand, "%s：手写编出的规则条数 / 附加 / 来源" % name)
	return r


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-426 · 常规：一段一层、一下三层；简写挂一条来源 applies，手写是自己的规则，条数相同")
	var r := _same(t, "常规 · 一段一层", [_row(0, "scorch", 1)], {"scorch": 1}, [[2, 1, ["applies"]]], [[2, 0, []]])
	t.eq(r.short.hits, [[W, 3, 0, false]], "打中一下 3 点")
	t.check(r.shape_short.on_damage and r.shape_short.dealt and r.shape_short.own_only and r.shape_short.landed_only and r.shape_short.always, "简写：这件造成伤害、打中了、每下都施加")
	_same(t, "常规 · 一下三层", [_row(0, "chill", 3)], {"chill": 3}, [[2, 1, ["applies"]]], [[2, 0, []]])


static func run_empty_and_missing(t: TestCase) -> void:
	t.begin("MOD-426 · 空项与缺状态：空表 / 全缺状态不挂规则；空位与缺状态的项跳过，好的照挂")
	var r := _same(t, "空项 · 空表", [], {}, [[1, 0, []]], [[1, 0, []]])
	t.eq(r.shape_short, {}, "空表：不拼规则")
	_same(t, "空项 · 夹空位", [_row(0, "scorch", 2)], {"scorch": 2}, [[2, 1, ["applies"]]], [[2, 0, []]])
	r = _same(t, "缺状态 · 不写 / 查不到", [], {}, [[1, 0, []]], [[1, 0, []]])
	t.eq(r.shape_short, {}, "两项都缺状态：不拼规则")
	_same(t, "缺状态 · 混一项好的", [_row(0, "numb", 1)], {"numb": 1}, [[2, 1, ["applies"]]], [[2, 0, []]])


static func run_stacks(t: TestCase) -> void:
	t.begin("MOD-426 · 非正层数补成 1 层；同状态多项各施加一次、层数相加")
	var r := _same(t, "非正层数 · 0 与 -3", [_row(0, "scorch", 1), _row(0, "scorch", 1)], {"scorch": 2}, [[2, 1, ["applies"]]], [[2, 0, []]])
	t.eq(r.shape_short.effects, [["scorch", 1, int(CombatEffect.Target.OPPONENT)], ["scorch", 1, int(CombatEffect.Target.OPPONENT)]], "简写编译时就改成 1 层、对手")
	# 手写照写 0 层：规则上是 0，施加时 ApplyStatus 再补成 1 —— 形状不同、实战相同（两处都在补正）
	var raw := M.run_case({"hits": [3], "applies": [["scorch", 0]], "hand": [["scorch", 0]]})
	t.check(not raw.same_shape, "手写 0 层：规则形状和简写不同（0 / 1）")
	t.check(raw.same_applied and raw.same_stacks, "手写 0 层：实战一样施加 1 层（施加时再补正）")
	t.eq(raw.hand.applied, [_row(0, "scorch", 1)], "手写 0 层实际 1 层")
	_same(t, "同状态多项", [_row(0, "poison", 1), _row(0, "poison", 2)], {"poison": 3}, [[2, 1, ["applies"]]], [[2, 0, []]])


static func run_other_weapon(t: TestCase) -> void:
	t.begin("MOD-426 · 同侧其他武器：别的道具打中不施加；两件都打时只跟这件那一下")
	var r := _same(t, "同侧其他武器 · 只有它打", [], {}, [[1, 1, ["applies"]], [1, 0, []]], [[1, 0, []], [1, 0, []]])
	t.eq(r.short.hits.size(), 2, "另一件打中两下")
	t.eq(r.short.hits.map(func(h: Array) -> int: return int(h[0])), [O, O], "两下都是另一件的")
	r = M.run_case(_case("同侧其他武器 · 两边都打"))
	t.check(r.ok, "两边都打：两份对得上")
	var mine := -1
	for i in r.short.hits.size():
		if int(r.short.hits[i][0]) == W:
			mine = i
	t.eq(r.short.hits.size(), 3, "一共三下")
	t.eq(r.short.applied, [_row(mine, "scorch", 1)], "只在这件自己那一下后施加")
	t.eq(r.short.once, [[2, 1, ["applies"]], [1, 0, []]], "另一件没被挂上")


static func run_cancel_armor_multi(t: TestCase) -> void:
	t.begin("MOD-426 · 取消命中不施加；被护甲整个吃掉仍算打中；多段每段各施加一次")
	var r := _same(t, "取消命中", [], {}, [[2, 1, ["applies"]]], [[2, 0, []]])
	t.eq(r.short.hits.map(func(h: Array) -> bool: return bool(h[3])), [true, true], "两下都被取消")
	t.eq(r.short.hp, int(M.FOE_HP), "对手没掉血")
	r = _same(t, "护甲吸收", [_row(0, "chill", 1)], {"chill": 1}, [[2, 1, ["applies"]]], [[2, 0, []]])
	t.eq(r.short.hits, [[W, 0, 3, false]], "3 点全被护甲吸收、没掉血")
	t.eq(r.short.hp, int(M.FOE_HP), "生命不变")
	_same(t, "多段", [_row(0, "bleed", 1), _row(1, "bleed", 1), _row(2, "bleed", 1)], {"bleed": 3}, [[2, 1, ["applies"]]], [[2, 0, []]])


static func run_recompile(t: TestCase) -> void:
	t.begin("MOD-426 · 同一块棋盘编两次：规则条数、附加不叠；道具定义的简写与规则数不被改；物品编号计数还原")
	var keep := ItemInstance._next_uid
	var def := M.weapon("mod426_w", [3], M.entries([["scorch", 1]]), null)
	var c := M.compile([def])
	t.eq(c.once, [[2, 1, ["applies"]]], "第一次：自己一条 + 挂一条")
	t.eq(c.twice, c.once, "第二次一样，没叠挂")
	t.check(c.defs_same, "定义没被改")
	t.eq(def.combat.rules.size(), 1, "定义里仍只有自己那条")
	t.eq(ItemInstance._next_uid, keep, "编号计数还原")
	t.eq(c.uids, [W] as Array[int], "固定起点编号")
	for row in M.cases():
		t.check(M.run_case(row).no_pile, "%s：两份都不叠挂" % row.name)


static func run_import(t: TestCase) -> void:
	t.begin("MOD-426 · 导入这一关（现状记录）：查不到的状态报错；空位丢掉；不写状态、非正层数都导得进，靠编译 / 施加时跳过或补成 1")
	var r := M.import_probe([{"buff": "mod426_none", "stacks": 1}])
	t.check(not r.ok and String(r.text).contains("mod426_none"), "查不到的状态：报错")
	r = M.import_probe([null])
	t.check(r.ok and r.n == 0, "空位：导入时丢掉")
	r = M.import_probe([{"stacks": 1}])
	t.check(r.ok and r.n == 1, "不写状态：导得进、留一项（编译时静默跳过）")
	r = M.import_probe([{"buff": "scorch", "stacks": 0}, {"buff": "scorch", "stacks": -3}])
	t.check(r.ok, "非正层数：导得进、不提醒")
	t.eq(r.stacks, [0, -3], "原值保留，编译时才补成 1")
	r = M.import_probe([{"buff": "scorch"}])
	t.eq(r.stacks, [1], "不写层数：默认 1")
	r = M.import_probe([{"buff": "scorch", "stacks": 1}, {"buff": "scorch", "stacks": 2}])
	t.check(r.ok and r.n == 2, "同状态两项：导得进、各留一项")
