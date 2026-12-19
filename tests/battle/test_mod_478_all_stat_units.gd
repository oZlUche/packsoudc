## MOD-478：「所有属性 +N%」修饰里的百分比与百分点（[Mod478AllStatUnits]）。
## 六项乘算（amount = N）+ 暴击两项加算（amount = N/100）；正负、零、小数、默认与显式暴击基础、多次改值、两份独立列表；
## 核键 / 模式 / 单位 / 作用次数 / 终值，未列键不动，改列表与已施加结果分开。
extends RefCounted

const M := preload("res://core/run/mod_478/mod478_all_stat_units.gd")
const ONE := StatMath.ONE
const BASE := {"damage": 10.0, "max_hp": 100.0, "max_stamina": 50.0, "regen_stamina": 2.0, "regen_hp": 1.0, "armor": 7.0, "block": 3.0}


static func run_list(t: TestCase) -> void:
	t.begin("MOD-478 · 直接生成：八项键、模式、单位（+20 → 六项 20、暴击两项 0.2）")
	var c := M.check_list(BattleStats.all_stats_mods(20.0), 20.0)
	t.eq(c["problems"], [], "列表对上")
	var crit: Dictionary = c["rows"][6]
	t.eq([crit["stat"], crit["unit"], crit["amount"]], ["crit_chance", "point", 0.2], "暴击率按百分点")


static func run_signs(t: TestCase) -> void:
	t.begin("MOD-478 · 正、负、零、小数：独立复算终值与 apply_to 一致")
	var got := []
	for pct in [20.0, -30.0, 0.0, 0.5, 0.333, -150.0]:
		var mods := BattleStats.all_stats_mods(pct)
		var l := M.check_list(mods, pct)
		var a := M.check_apply(mods, BASE, pct)
		got.append([pct, l["ok"], a["ok"]])
	t.eq(got, [[20.0, true, true], [-30.0, true, true], [0.0, true, true], [0.5, true, true], [0.333, true, true], [-150.0, true, true]], "六种都对上")
	var a2 := M.check_apply(BattleStats.all_stats_mods(20.0), BASE, 20.0)
	var tot := M.totals_of(a2["set"])
	t.eq([tot["damage"], tot["haste"], tot["crit_chance"], tot["crit_damage"]], [12 * ONE, int(1.2 * ONE), int(0.3 * ONE), int(1.7 * ONE)],
		"伤害 10→12、速度 1→1.2、暴击率 10%→30%（加 20 个百分点，不是 ×1.2）、暴伤 150%→170%")
	var neg := M.totals_of(M.check_apply(BattleStats.all_stats_mods(-150.0), BASE, -150.0)["set"])
	t.eq([neg["damage"], neg["haste"], neg["crit_chance"]], [0, 0, int(-1.4 * ONE)], "−150%：乘算项钳到 0；暴击率成了 −140%（加算不钳）")
	var zero := M.check_apply(BattleStats.all_stats_mods(0.0), {}, 0.0)
	t.eq(zero["rows"].map(func(r): return r["created"]), [false, false, false, false, false, false, false, false], "0：一条都不建键")


static func run_crit_base(t: TestCase) -> void:
	t.begin("MOD-478 · 暴击基础：默认 10% / 150% 与显式 25% / 200%")
	var mods := BattleStats.all_stats_mods(10.0)
	var d := M.check_apply(mods, {}, 10.0)
	var e := M.check_apply(mods, {"crit_chance": 0.25, "crit_damage": 2.0}, 10.0)
	t.check(bool(d["ok"]) and bool(e["ok"]), "两种都对上")
	var dt := M.totals_of(d["set"])
	var et := M.totals_of(e["set"])
	t.eq([dt["crit_chance"], dt["crit_damage"], et["crit_chance"], et["crit_damage"]], [int(0.2 * ONE), int(1.6 * ONE), int(0.35 * ONE), int(2.1 * ONE)], "都只加 10 个百分点")


static func run_times(t: TestCase) -> void:
	t.begin("MOD-478 · 作用次数：apply_to 两次（times 2）= 乘算 +40%、暴击 +40 个百分点")
	var mods := BattleStats.all_stats_mods(20.0)
	var a := M.check_apply(mods, BASE, 20.0, 2)
	t.eq(a["problems"], [], "对上")
	var tot := M.totals_of(a["set"])
	t.eq([tot["damage"], tot["crit_chance"]], [14 * ONE, int(0.5 * ONE)], "10 → 14；10% → 50%")
	t.eq(a["rows"].map(func(r): return r["hits"]), [1, 1, 1, 1, 1, 1, 1, 1], "每键各一条")


static func run_reset(t: TestCase) -> void:
	t.begin("MOD-478 · 多次改值：set_all_stats 后与直接生成逐条一致；改列表不影响已施加的属性集")
	var mods := BattleStats.all_stats_mods(20.0)
	var applied := M.check_apply(mods, BASE, 20.0)
	var snap := M.totals_of(applied["set"])
	var seq := []
	for pct in [-10.0, 0.0, 35.5, 20.0]:
		BattleStats.set_all_stats(mods, pct)
		var fresh := BattleStats.all_stats_mods(pct)
		var same := true
		for i in mods.size():
			same = same and mods[i].stat == fresh[i].stat and mods[i].mode == fresh[i].mode and is_equal_approx(mods[i].amount, fresh[i].amount)
		seq.append([pct, M.check_list(mods, pct)["ok"], same])
	t.eq(seq, [[-10.0, true, true], [0.0, true, true], [35.5, true, true], [20.0, true, true]], "四次改值都和直接生成一样")
	BattleStats.set_all_stats(mods, 50.0)
	t.eq(M.totals_of(applied["set"]), snap, "改列表后，之前施加的结果不变")
	t.eq(M.check_apply(mods, BASE, 50.0)["ok"], true, "新施加按新值")


static func run_two_lists(t: TestCase) -> void:
	t.begin("MOD-478 · 两份独立列表：改一份不牵连另一份；一份已施加的不受另一份改值影响")
	var a := BattleStats.all_stats_mods(10.0)
	var b := BattleStats.all_stats_mods(10.0)
	t.check(a[0] != b[0], "不是同一批对象")
	var on_b := M.check_apply(b, BASE, 10.0)
	var snap := M.totals_of(on_b["set"])
	BattleStats.set_all_stats(a, -40.0)
	t.eq([M.check_list(a, -40.0)["ok"], M.check_list(b, 10.0)["ok"]], [true, true], "a 是 −40，b 仍是 10")
	t.eq(M.totals_of(on_b["set"]), snap, "b 已施加的不变")


static func run_untouched(t: TestCase) -> void:
	t.begin("MOD-478 · 未列键不受影响：护甲、格挡原样")
	var a := M.check_apply(BattleStats.all_stats_mods(25.0), BASE, 25.0)
	var s: StatSet = a["set"]
	t.eq([s.total_of(&"armor"), s.total_of(&"block")], [7 * ONE, 3 * ONE], "护甲 7、格挡 3")
	t.eq(a["ok"], true, "对上")
