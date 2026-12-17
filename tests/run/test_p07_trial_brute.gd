## P07-T03 brute trial ([P07TrialBrute]) on the brute god's real rage rule, real damage resolution and [BattleSim]: the
## goal (after the original rage ran out, a real own hit dealt more because of the held part) is read from the fight's
## own find line and that hit's loss against the same hit on the original path; 8 stacks at 1 s lasting 4 s give 8, 8, 0
## against 4, 8, 4 at 2, 4, 6 s, a slow hand at 5.2 s also meets it, 5 stacks hold 2; a fight over at 4.5 s has no late
## hit, no per-stack source only moves stacks, hits on the beat of an entry or an end use the stacks from before it; not
## holding is the original path; retries give the same; hints come one level at a time and never pick; the uid counter,
## the global random stream and user:// stay.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_brute.gd")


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


static func _col(a: Dictionary, key: String) -> Array:
	return (a["rows"] as Array).map(func(r: Dictionary) -> int: return int(r[key]))


static func _phases(a: Dictionary) -> Array:
	return (a["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["phase"]))


static func run_samples(t: TestCase) -> void:
	t.begin("P07-T03 · 样本与可见条件：怒气数字从真实规则读出，节奏与时长只改武器冷却和战斗长度，出手时刻不随压怒变化")
	var rg := T.rage(T.S_FAST)
	t.eq([rg["hp_per"], rg["dur"], rg["damage_per"], rg["step"]], [2.0, _fp(4.0), 0.5, _fp(0.2)], "每掉 2 点生命 1 层、持续 4 秒、每层伤害 +0.5%、节拍 0.2 秒")
	t.eq(T.rage(T.S_FAST)["sources"], ["damage"], "急躁：按层增伤")
	t.eq(T.rage(T.S_BARE)["sources"], [], "裸怒气：没有按层增伤")
	t.eq(T.tune(T.S_FAST, T.R_SLOW, T.L_EARLY), {"me": [40.0, 2.6], "seconds": 4.5}, "慢手 2.6 秒、4.5 秒结束")
	t.eq(T.strikes(T.S_FAST, T.R_FAST, T.L_FULL), [_fp(2.0), _fp(4.0), _fp(6.0), _fp(8.0)], "快手：2、4、6、8 秒")
	t.eq(T.strikes(T.S_FAST, T.R_SLOW, T.L_FULL), [_fp(2.6), _fp(5.2), _fp(7.8)], "慢手：2.6、5.2、7.8 秒")
	var f := T.facts(T.S_FAST)
	t.eq([f["damage"], f["blows"]], [40.0, [[_fp(1.0), 16.0]]], "你的武器 40、对手第 1 秒打 16")
	for s in T.SAMPLES:
		for r in T.RHYTHMS:
			var a := T.attempt(s, r, T.L_FULL, true)
			t.eq(_col(a, "t"), (a["base"]["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["t"])), "%s %s：压怒不改出手时刻" % [s, r])


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T03 · A1：第 1 秒获 8 层、持续 4 秒，2、4、6 秒原样 8、8、0 对压怒 4、8、4；6 秒那一击原怒气已散，压怒的 4 层让对手实际多掉血，达标")
	var a := T.attempt(T.S_FAST, T.R_FAST, T.L_FULL, true)
	t.eq(_col(a, "base_stacks").slice(0, 3), [8, 8, 0], "原样 8、8、0")
	t.eq(_col(a, "stacks").slice(0, 3), [4, 8, 4], "压怒 4、8、4")
	t.eq(_col(a, "waiting")[0], 4, "第 2 秒那一击有 4 层暂存未进")
	t.eq(_phases(a), ["early", "", "late", ""], "第 2 秒是早段代价，第 6 秒是晚击受益")
	t.eq([a["batch"]["n"], a["batch"]["now"], a["batch"]["later"], a["batch"]["due"], a["batch"]["now_end"], a["batch"]["end"]],
		[8, 4, 4, _fp(3.0), _fp(5.0), _fp(7.0)], "拆 8 → 4 + 4：3 秒进、原怒气 5 秒散、暂存 7 秒散")
	var late: Dictionary = a["rows"][2]
	t.check(int(late["amount"]) > int(late["base_amount"]), "6 秒那一击压怒这边对手掉得更多")
	t.eq(a["found"]["t"], _fp(6.0), "战斗自己的发现行就在 6 秒")
	t.eq(int(a["found"]["change"]), int(late["amount"]) - int(late["base_amount"]), "受益按真实落地差算")
	t.check(a["met"] and a["gaps"].is_empty(), "达标")
	t.eq(int(a["cost"]), -int((a["rows"][0] as Dictionary)["change"]), "早段代价 = 第 2 秒少打的")
	t.eq(int(a["net"]), int(a["got"]) - int(a["cost"]), "净差 = 晚击受益 − 早段代价")
	t.begin("P07-T03 · A1：慢手 2.6 秒，第 5.2 秒那一击原样 0 层、压怒 4 层，也达标")
	var s := T.attempt(T.S_FAST, T.R_SLOW, T.L_FULL, true)
	t.eq(_col(s, "base_stacks"), [8, 0, 0], "原样 8、0、0")
	t.eq(_col(s, "stacks"), [4, 4, 0], "压怒 4、4、0")
	t.eq(s["found"]["t"], _fp(5.2), "5.2 秒受益")
	t.check(s["met"], "达标")
	t.begin("P07-T03 · A1：获 5 层，即用 3、暂存 2")
	var o := T.attempt(T.S_ODD, T.R_FAST, T.L_FULL, true)
	t.eq([o["batch"]["n"], o["batch"]["now"], o["batch"]["later"]], [5, 3, 2], "5 → 3 + 2")
	t.eq([_col(o, "stacks")[0], _col(o, "waiting")[0], _col(o, "stacks")[2]], [3, 2, 2], "第 2 秒 3 层（暂存 2），第 6 秒 2 层")
	t.check(o["met"], "达标")
	t.begin("P07-T03 · A1：不压怒 = 原样那一场，不达标，差距「没有压怒」")
	var n := T.attempt(T.S_FAST, T.R_FAST, T.L_FULL, false)
	t.eq(n["chosen"]["sig"], n["base"]["sig"], "所选那场就是原样")
	t.eq([n["met"], n["gaps"], n["cost"], n["got"]], [false, [T.G_NOT_HELD], 0, 0], "不达标、没有代价也没有受益")
	t.eq(n["batch"]["now_end"], _fp(5.0), "原样仍能看出 8 层会在 5 秒散")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-T03 · A2：第 4.5 秒结束，没有受益的晚击；早段代价照列")
	for r in T.RHYTHMS:
		var a := T.attempt(T.S_FAST, r, T.L_EARLY, true)
		t.eq([a["met"], a["gaps"], a["got"]], [false, [T.G_ENDED], 0], "%s：入原怒气散之前就结束" % r)
		t.check(int(a["cost"]) > 0, "%s：早段已少打" % r)
		t.check(not ("late" in _phases(a)), "%s：没有晚击" % r)
	t.begin("P07-T03 · A2：无增伤来源时只解释层数")
	var b := T.attempt(T.S_BARE, T.R_FAST, T.L_FULL, true)
	t.eq(_col(b, "stacks").slice(0, 3), [4, 8, 4], "层数照样 4、8、4")
	t.eq(_col(b, "change"), [0, 0, 0, 0], "每一击伤害都没变")
	t.eq([b["met"], b["gaps"], b["found"]], [false, [T.G_NO_SOURCE], {}], "不达标，差距「没有按层增伤」，没有发现")
	t.begin("P07-T03 · A2：同刻进入与到期按原节拍记账（每秒一击：3 秒进、5 秒原怒气散、7 秒暂存散，同拍出手用更新前的层数）")
	var q := T.attempt(T.S_FAST, T.R_QUICK, T.L_FULL, true)
	t.eq(_col(q, "t"), [_fp(1.0), _fp(2.0), _fp(3.0), _fp(4.0), _fp(5.0), _fp(6.0), _fp(7.0), _fp(8.0)], "1 到 8 秒每秒一击")
	t.eq(_col(q, "stacks"), [0, 4, 4, 8, 8, 4, 4, 0], "3 秒仍 4 层（暂存未进）、5 秒仍 8 层（原怒气未散）、7 秒仍 4 层（暂存未散）")
	t.eq(_col(q, "base_stacks"), [0, 8, 8, 8, 8, 0, 0, 0], "原样 5 秒仍 8 层、6 秒起 0")
	t.eq(_phases(q), ["", "early", "early", "", "", "late", "late", ""], "5 秒不算晚击，7 秒算")
	t.eq(_col(q, "waiting").slice(1, 3), [4, 4], "2、3 秒都写暂存 4")
	t.check(q["met"] and q["found"]["t"] == _fp(6.0), "第一次受益在 6 秒")
	t.begin("P07-T03 · A2：慢手对上 1.4 秒才得层的对手，5.2 秒在原怒气散（5.4）之前、7.8 秒在暂存散（7.4）之后，没有晚击")
	var k := T.attempt(T.S_BLOCK, T.R_SLOW, T.L_FULL, true)
	t.eq([k["batch"]["t0"], k["batch"]["now_end"], k["batch"]["end"]], [_fp(1.4), _fp(5.4), _fp(7.4)], "1.4 秒得 10 层")
	t.eq([k["met"], k["gaps"]], [false, [T.G_NO_LATE]], "差距「两段之间没有出手」")
	t.eq(T.attempt(T.S_BLOCK, T.R_FAST, T.L_FULL, true)["met"], true, "换快手：6 秒受益")
	t.begin("P07-T03 · A2：另一笔怒气各走各的时钟；以血还血的免费出手吃满一次")
	var v := T.attempt(T.S_OVERLAP, T.R_FAST, T.L_FULL, true)
	t.eq([_col(v, "base_stacks")[2], _col(v, "stacks")[2]], [4, 8], "6 秒：原样还有第二笔 4 层，压怒 8 层")
	t.check(v["met"], "达标")
	var bl := T.attempt(T.S_BLOOD, T.R_FAST, T.L_FULL, true)
	t.eq([_col(bl, "t")[0], _col(bl, "stacks")[0], _col(bl, "base_stacks")[0]], [_fp(1.0), 30, 30], "1 秒免费出手两边都 30 层")
	t.eq(bl["chosen"]["strikes"], bl["base"]["strikes"], "免费出手次数相同")
	t.check(bl["met"], "达标")
	t.begin("P07-T03 · A2：原条件重试逐字一致；原样那场与压不压无关")
	var a1 := T.attempt(T.S_FAST, T.R_FAST, T.L_FULL, true)
	var a2 := T.attempt(T.S_FAST, T.R_FAST, T.L_FULL, true)
	t.eq(JSON.stringify(a1["rows"]) + a1["chosen"]["sig"], JSON.stringify(a2["rows"]) + a2["chosen"]["sig"], "重试一致")
	t.eq(a1["base"]["sig"], T.attempt(T.S_FAST, T.R_FAST, T.L_FULL, false)["base"]["sig"], "原样同初态")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T03 · 提示：第一级先找原本会失去怒气的那一击，第二级看有没有按层增伤与可调的；一次一级，不改选择")
	var n := T.attempt(T.S_FAST, T.R_FAST, T.L_FULL, false)
	var h1 := T.hint(n, 1)
	t.eq(h1, [{"key": "lose_at", "t": _fp(5.0), "n": 8, "t0": _fp(1.0)}, {"key": "late_hit", "t": _fp(6.0), "until": _fp(7.0)}], "第 1 秒的 8 层 5 秒散，6 秒那一击原本没怒气")
	t.eq(T.hint(n, 2).map(func(h): return h["key"]), ["per_stack", "try_hold"], "第二级：每层增伤，可以试压怒")
	var e := T.attempt(T.S_FAST, T.R_FAST, T.L_EARLY, true)
	t.eq(T.hint(e, 1)[1], {"key": "ends_before", "t": int(e["end"])}, "4.5 秒那场：战斗在原怒气散之前就结束")
	t.eq(T.hint(e, 2).map(func(h): return h["key"]), ["per_stack", "change_length"], "第二级：可调时长")
	var b := T.attempt(T.S_BARE, T.R_FAST, T.L_FULL, true)
	t.eq(T.hint(b, 2).map(func(h): return h["key"]), ["no_source", "change_sample"], "裸怒气：这场没有按层增伤")
	var k := T.attempt(T.S_BLOCK, T.R_SLOW, T.L_FULL, true)
	t.eq(T.hint(k, 1)[1], {"key": "no_late_hit", "until": _fp(7.4)}, "慢手：两段之间没有出手")
	t.eq(T.hint(k, 2).map(func(h): return h["key"]), ["per_stack", "change_rhythm"], "第二级：可调节奏")
	t.eq(T.hint(T.example(), 1), [], "已达标没有提示")
	t.eq(T.hint(n, 0), [], "第 0 级没有提示")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T03 · 隔离：跑遍样本 × 节奏 × 时长 × 压不压，物品编号计数器、全局随机流、user:// 都不变")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(6363)
	var r0 := randi()
	seed(6363)
	for s in T.SAMPLES:
		for r in T.RHYTHMS:
			for l in T.LENGTHS:
				for h in [false, true]:
					T.attempt(s, r, l, h)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
