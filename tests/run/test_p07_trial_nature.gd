## P07-T04 nature trial ([P07TrialNature]) on the nature god's real rule, real healing and [BattleSim]: the goal (one heal
## both left renewal with you and made the foe really take wither) is read from the fight's own graft line; the four reads
## (Health really restored, renewal it gave, sent to the foe, the foe really took) are apart; 10 stacks keep 5 and send 5,
## 5 keep 3 and send 2, both meet it; the guard or the reaping on both paths shows the cost and never undoes a graft that
## happened; a heal of 0 or 1 stack keeps the chance; a foe that takes no wither is sent some but takes none; a second
## heal is not grafted again; the rated heal is never taken as stacks; keeping is the original path; retries give the
## same; hints come one level at a time and never pick; the uid counter, the global random stream and user:// stay.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_nature.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(_user_files(dir.path_join(sub)))
	return out


static func _keys(hs: Array) -> Array:
	return hs.map(func(h): return h["key"])


static func run_samples(t: TestCase) -> void:
	t.begin("P07-T04 · 样本与可见条件：治疗、对手出手、对手特性和自然规则的护佑 / 收割从真实规则和定义读出")
	var f := T.facts(T.H_TEN, T.F_PLAIN)
	t.eq([f["heals"], f["source"], f["blows"], f["guard"], f["harvest"], f["immune"]], [[[_fp(1.0), 10.0]], "potion", [[_fp(0.5), 20.0]], {}, {}, false],
		"一瓶 10：第 0.5 秒挨 20，第 1 秒喝 10，没有护佑、收割")
	var g := T.facts(T.H_TEN, T.F_GUARD)
	t.eq([g["guard"]["every"], g["blows"].size()], [10.0, 2], "护佑局面：每 10 秒一次，另加 11 秒一击")
	var h := T.facts(T.H_TEN, T.F_HARVEST)
	t.eq([h["harvest"]["at"], h["harvest"]["percent"], h["foe_hp"]], [10.0, 50.0, 152.0], "收割局面：第 10 秒、50%，对手 152 生命")
	t.check(T.facts(T.H_TEN, T.F_IMMUNE)["immune"], "免疫枯萎")
	t.eq(T.facts(T.H_REGEN, T.F_PLAIN)["source"], "regen", "持续回复")
	t.eq(T.facts(T.H_FULL, T.F_PLAIN)["blows"], [], "满血：对手不先打")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T04 · A1：一瓶 10 实回 10，得 10 层：留 5 转 5，对手实收 5，达标")
	var a := T.attempt(T.H_TEN, T.F_PLAIN, true)
	t.eq(a["grafted"], {"t": _fp(1.0), "heal": _fp(10.0), "n": 10, "keep": 5, "move": 5, "landed": 5}, "治疗 10 · 新生 10 · 留 5 · 转 5 · 实收 5")
	t.eq([a["rows"][0]["base_n"], a["rows"][0]["n"]], [10, 5], "原样留 10，接枝留 5")
	t.eq(a["wither"], [120, 125], "对手枯萎 120 → 125")
	t.check(a["met"] and a["gaps"].is_empty(), "达标")
	t.begin("P07-T04 · A1：一瓶 5 得 5 层：留 3 转 2，达标")
	var b := T.attempt(T.H_FIVE, T.F_PLAIN, true)
	t.eq([b["grafted"]["n"], b["grafted"]["keep"], b["grafted"]["move"], b["grafted"]["landed"]], [5, 3, 2, 2], "5 → 3 + 2")
	t.check(b["met"], "达标")
	t.begin("P07-T04 · A1：护佑局面切回原样比：原样 10 层换 5 护甲，接枝 5 层换 2.5；护佑少了不抹掉已发生的转移")
	var c := T.attempt(T.H_TEN, T.F_GUARD, true)
	t.eq([c["guard"]["base"], c["guard"]["chosen"]], [[[_fp(10.0), 10, _fp(5.0)]], [[_fp(10.0), 5, _fp(2.5)]]], "护佑：10 层 → 5 / 5 层 → 2.5")
	t.check(c["met"], "仍达标")
	t.begin("P07-T04 · A1：收割局面：原样第 10 秒收割 50、第 12 秒才倒；接枝收割 52、第 10 秒就收下")
	var d := T.attempt(T.H_TEN, T.F_HARVEST, true)
	t.eq([d["harvest"]["base"], d["harvest"]["chosen"]], [[_fp(10.0), 50], [_fp(10.0), 52]], "收割 50 → 52")
	t.eq(d["end"], [_fp(12.0), _fp(10.0)], "接枝提早收下")
	t.check(d["met"], "达标")
	t.begin("P07-T04 · A1：持续回复逐笔结算：第一跳实回 2.5 得 2 层，留 1 转 1；其后几跳照常留下")
	var r := T.attempt(T.H_REGEN, T.F_PLAIN, true)
	t.eq([r["grafted"]["t"], r["grafted"]["n"], r["grafted"]["keep"], r["grafted"]["move"]], [_fp(1.5), 2, 1, 1], "1.5 秒 2 → 1 + 1（没有回复的那段时间不补回血）")
	t.eq((r["rows"] as Array).slice(1).map(func(x): return x["move"]), [0, 0, 0], "后几跳不再转")
	t.check(r["met"], "达标")
	t.begin("P07-T04 · A1：保留 = 原样那一场，不达标")
	var k := T.attempt(T.H_TEN, T.F_PLAIN, false)
	t.eq(k["chosen"]["sig"], k["base"]["sig"], "所选那场就是原样")
	t.eq([k["met"], k["gaps"], k["grafted"]], [false, [T.G_KEPT], {}], "不达标，差距「保留了」")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-T04 · A2：新增 0 或 1 层不消耗首次机会")
	var one := T.attempt(T.H_ONE, T.F_PLAIN, true)
	t.eq([one["met"], one["gaps"], one["rows"][0]["n"]], [false, [T.G_ONE], 1], "只实回 1：1 层，不转")
	var full := T.attempt(T.H_FULL, T.F_PLAIN, true)
	t.eq([full["met"], full["gaps"], full["rows"]], [false, [T.G_FULL], []], "满血：实回 0，名义 10 不算层数")
	var later := T.attempt(T.H_LATER, T.F_PLAIN, true)
	t.eq([later["rows"][0]["move"], later["grafted"]["t"], later["grafted"]["move"]], [0, _fp(3.0), 5], "先 1 层不转，机会留给第 3 秒那笔")
	t.check(later["met"], "达标")
	t.begin("P07-T04 · A2：对手免疫时转出不等于落下")
	var im := T.attempt(T.H_TEN, T.F_IMMUNE, true)
	t.eq([im["grafted"]["move"], im["grafted"]["landed"], im["met"], im["gaps"]], [5, 0, false, [T.G_NOT_TAKEN]], "转 5、实收 0，不达标")
	t.begin("P07-T04 · A2：第二笔不重复接枝")
	var tw := T.attempt(T.H_TWICE, T.F_PLAIN, true)
	t.eq((tw["rows"] as Array).map(func(x): return [x["base_n"], x["n"], x["move"]]), [[10, 5, 5], [10, 10, 0]], "第 1 秒留 5 转 5，第 3 秒照留 10")
	t.check(tw["met"], "达标")
	t.begin("P07-T04 · A2：不能把名义治疗值当层数或额外治疗：两场实回一样")
	for h in T.HEALS:
		var a := T.attempt(h, T.F_PLAIN, true)
		t.eq((a["chosen"]["heals"] as Array).map(func(x): return x[1]), (a["base"]["heals"] as Array).map(func(x): return x[1]), "%s：实回逐笔相同" % h)
	t.begin("P07-T04 · A2：原条件重试逐字一致")
	var x1 := T.attempt(T.H_TEN, T.F_GUARD, true)
	var x2 := T.attempt(T.H_TEN, T.F_GUARD, true)
	t.eq(JSON.stringify(x1["rows"]) + x1["chosen"]["sig"], JSON.stringify(x2["rows"]) + x2["chosen"]["sig"], "重试一致")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T04 · 提示：第一级先看哪一笔真的产生足够新生，第二级看对方身上落了几层与可调的；一次一级，不改选择")
	var k := T.attempt(T.H_LATER, T.F_PLAIN, false)
	var h1 := T.hint(k, 1)
	t.eq(h1, [{"key": "heal_row", "t": _fp(1.0), "heal": _fp(1.0), "n": 1, "enough": false}, {"key": "heal_row", "t": _fp(3.0), "heal": _fp(10.0), "n": 10, "enough": true}],
		"第 1 秒实回 1 只 1 层，第 3 秒实回 10 得 10 层（够）")
	t.eq(_keys(T.hint(k, 2)), ["could_take", "try_graft"], "第二级：对手能接收，可以试接枝")
	t.eq(T.hint(k, 2)[0]["wither"], 120, "原样对手身上落了 120 层")
	t.eq(_keys(T.hint(T.attempt(T.H_FULL, T.F_PLAIN, true), 1)), ["no_real"], "满血：没有实回")
	t.eq(_keys(T.hint(T.attempt(T.H_ONE, T.F_PLAIN, false), 2)), ["change_heal"], "只 1 层：保留也好接枝也好都不够，换治疗")
	var im := T.attempt(T.H_TEN, T.F_IMMUNE, true)
	t.eq(T.hint(im, 2), [{"key": "landed", "move": 5, "landed": 0}, {"key": "immune"}, {"key": "change_foe"}], "免疫：转 5 落 0，可换对手特性")
	t.eq(T.hint(T.example(), 1), [], "已达标没有提示")
	t.eq(T.hint(k, 0), [], "第 0 级没有提示")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T04 · 隔离：跑遍治疗 × 对手特性 × 留与接，物品编号计数器、全局随机流、user:// 都不变")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(6464)
	var r0 := randi()
	seed(6464)
	for h in T.HEALS:
		for f in T.TRAITS:
			for g in [false, true]:
				T.attempt(h, f, g)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
