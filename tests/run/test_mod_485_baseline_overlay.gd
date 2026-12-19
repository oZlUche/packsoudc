## MOD-485：通用战斗基线的缺键、倍率与固定加成（[Mod485BaselineOverlay]）。
## 只用通用局内增益（StatBonus），不接神坛 / 角色 / 难度 / 食堂，棋盘空；比基线字典、是否共用对象、编译值、生命上限；
## 空基线、缺键、显式零、倍率默认一、多个正负加成、只有加值 / 只有倍率 / 同时出现（先乘后加）、清空增益，原资源不变。
extends RefCounted

const M := preload("res://core/run/mod_485/mod485_baseline_overlay.gd")
const ONE := StatMath.ONE


static func _base(d: Dictionary) -> CombatantBaseline:
	var b := CombatantBaseline.new()
	b.base_stats = d.duplicate()
	return b


static func _stat(c: Dictionary, k: String) -> Variant:
	for r in c["rows"]:
		if r["stat"] == k:
			return r["got"]
	return null


static func run_none(t: TestCase) -> void:
	t.begin("MOD-485 · 没有增益：原样返回角色基线（同一个对象）；空基线时返回 null，编译走默认三项")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var c := M.check(b, [])
	t.eq([c["shared_got"], c["ok"], c["max_hp"]], [true, true, 40 * ONE], "共用对象，编译 40")
	c = M.check(null, [])
	t.eq([c["eff_null"], c["ok"], c["max_hp"]], [true, true, 25 * ONE], "null → 默认 25")


static func run_add_only(t: TestCase) -> void:
	t.begin("MOD-485 · 只有加值：+10 生命、+2 耐力回复、缺键的生命回复从 0 起 +1.5；复制一份，不共用")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var c := M.check(b, [M.buff("a", [["max_hp", "add", 10.0], ["regen_stamina", "add", 2.0], ["regen_hp", "add", 1.5]])])
	t.eq([c["shared_got"], _stat(c, "max_hp"), _stat(c, "regen_stamina"), _stat(c, "regen_hp")], [false, 50.0, 7.0, 1.5], "50 / 7 / 1.5")
	t.check(bool(c["ok"]), "编译值、生命上限对上")


static func run_mult_only(t: TestCase) -> void:
	t.begin("MOD-485 · 只有倍率：生命 ×1.5；缺键的速度从 1 起 ×1.2；缺键的伤害从 0 起乘还是 0")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var c := M.check(b, [M.buff("m", [["max_hp", "mult", 50.0], ["haste", "mult", 20.0], ["damage", "mult", 30.0]])])
	t.eq([_stat(c, "max_hp"), _stat(c, "haste"), _stat(c, "damage")], [60.0, 1.2, 0.0], "60 / 1.2 / 0")
	t.check(bool(c["ok"]), "对上")


static func run_both(t: TestCase) -> void:
	t.begin("MOD-485 · 同时出现：先乘后加（40 × 1.5 + 10 = 70，不是 (40 + 10) × 1.5 = 75）；两个增益的乘算相加不相乘")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var c := M.check(b, [M.buff("a", [["max_hp", "add", 10.0], ["max_hp", "mult", 30.0]]), M.buff("b", [["max_hp", "mult", 20.0]])])
	t.eq([_stat(c, "max_hp"), c["max_hp"], c["ok"]], [70.0, 70 * ONE, true], "70")


static func run_signs(t: TestCase) -> void:
	t.begin("MOD-485 · 多个正负加成：+15 −5 +0.5 → +10.5；倍率 +40 −60 → −20%")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var c := M.check(b, [M.buff("p", [["max_stamina", "add", 15.0], ["max_stamina", "mult", 40.0]]),
		M.buff("n", [["max_stamina", "add", -5.0], ["max_stamina", "mult", -60.0], ["max_stamina", "add", 0.5]])])
	t.eq([_stat(c, "max_stamina"), c["ok"]], [74.5, true], "80 × 0.8 + 10.5 = 74.5")
	var low := M.check(b, [M.buff("x", [["max_hp", "mult", -150.0]])])
	t.eq([_stat(low, "max_hp"), low["compiled"]["max_hp"], low["max_hp"], low["ok"]], [-20.0, -20 * ONE, 0, true], "−150%：基线字典与属性集都是 −20，编译出的生命上限钳到 0")


static func run_missing_and_zero(t: TestCase) -> void:
	t.begin("MOD-485 · 缺键与显式零：暴击率缺键时倍率从 0.1 起、加值却从 0 起；显式写 0 的从 0 起")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var m := M.check(b, [M.buff("m", [["crit_chance", "mult", 50.0]])])
	var a := M.check(b, [M.buff("a", [["crit_chance", "add", 0.05]])])
	t.eq([snappedf(_stat(m, "crit_chance"), 0.0001), snappedf(_stat(a, "crit_chance"), 0.0001)], [0.15, 0.05], "倍率 0.1×1.5 = 0.15；加值 0 + 0.05 = 0.05（默认 10% 丢了）")
	t.eq([m["compiled"]["crit_chance"], a["compiled"]["crit_chance"]], [int(0.15 * ONE), int(0.05 * ONE)], "编译照字典落值")
	var z := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0, "haste": 0.0})
	var zc := M.check(z, [M.buff("h", [["haste", "mult", 50.0]])])
	t.eq([_stat(zc, "haste"), zc["ok"]], [0.0, true], "显式 0 的速度 ×1.5 仍是 0")
	var empty := M.check(null, [M.buff("e", [["max_hp", "add", 5.0]])])
	t.eq([_stat(empty, "max_hp"), _stat(empty, "max_stamina"), empty["ok"]], [30.0, 100.0, true], "空基线：从默认三项起 25 + 5")
	t.check(bool(m["ok"]) and bool(a["ok"]), "都对上")


static func run_clear(t: TestCase) -> void:
	t.begin("MOD-485 · 清空增益：回到角色基线本身，编译值回原值；原基线资源从头到尾没被改")
	var b := _base({"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0})
	var c := M.check_clear(b, [M.buff("a", [["max_hp", "add", 10.0], ["max_hp", "mult", 30.0]])])
	t.eq([c["problems"], c["ok"]], [[], true], "清空后共用、编译回 40")
	t.eq(b.base_stats, {"max_hp": 40.0, "max_stamina": 80.0, "regen_stamina": 5.0}, "原基线没变")
