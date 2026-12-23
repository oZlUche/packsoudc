## P07-T02 sun trial ([P07TrialSun]) on the sun god's real core rule, real items and [BattleSim]: the goal (the picked
## weapon really dealt more at night than the same hit on the original path) is read from the fight's own trial lines;
## the borrowed sample gives 46 / 80 → 40 / 86; day loss, night gain and the net are apart; another weapon striking
## first that night does not take it; a fight that ends by day, a night hit blocked whole, a weapon that never strikes
## at night all miss, with "never received" kept apart from "received but nothing more"; retries start with nothing
## held; hints come one level at a time and never pick; the uid counter, the global random stream and user:// stay.
extends RefCounted

const S := preload("res://core/run/faith/p07_sun_carry.gd")
const P := preload("res://core/run/faith/p07_sun_carry_practice.gd")
const T := preload("res://core/run/faith/p07_trial_sun.gd")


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


## The day share a raw [param v] carries ([param v] already has the day increment in it)
static func _share(v: float) -> int:
	var basic := S.basic()
	return _fp(v) - _fp(v / (1.0 + basic / 100.0))


static func run_samples(t: TestCase) -> void:
	t.begin("P07-T02 · 样本与可见条件：两件的出手时刻、昼夜分界、对手防御都从真实规则和定义读出；时间线不随选择变化")
	var ph := T.phases()
	var sun := P.sun_effect(P.sun_rule())
	t.eq([(ph[0] as Dictionary)["from"], (ph[1] as Dictionary)["from"], (ph[2] as Dictionary)["from"]], [0, _fp(sun.day_sec), _fp(sun.day_sec + sun.night_sec)], "昼夜分界来自日神规则")
	t.eq(T.night_start(), _fp(sun.day_sec), "入夜时刻")
	var a := T.weapon(T.S_A1, "a")
	var b := T.weapon(T.S_A1, "b")
	t.eq([a["damage"], a["cooldown"], b["damage"], b["cooldown"]], [P.A1_A[0], P.A1_A[1], P.A1_B[0], P.A1_B[1]], "借样两件：40 / 2 秒，80 / 7 秒")
	var tl := T.timeline(T.S_A1)
	t.eq([(tl["a"] as Array).slice(0, 3), (tl["b"] as Array).slice(0, 2)], [[_fp(2.0), _fp(4.0), _fp(6.0)], [0, _fp(7.0)]], "借样原样出手：a 2、4、6 秒…，b 0、7 秒…")
	t.eq(T.keys_of(T.S_DRAINED), ["a"], "耐力见底样本只有一件")
	t.eq(T.foe(T.S_BLOCK)["block"], 38.0, "固定格挡样本 38")
	for s in T.SAMPLES:
		var base := T.run(s, T.keys_of(s)[0], P.MODE_BASE, T.L_LONG)
		var carry := T.run(s, T.keys_of(s)[-1], P.MODE_CARRY, T.L_LONG)
		var window := mini(int(base["end"]), int(carry["end"]))
		for r in [base, carry]:
			if int(r["dead_at"]) >= 0:
				window = mini(window, int(r["dead_at"]))
		t.eq(P._upto(base["fires"], window), P._upto(carry["fires"], window), "%s：借明不改出手时刻" % s)


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T02 · A1：借样无额外减免，原本日击 46、夜击 80，借明后 40、86；白天少打、夜里实增、整场净差分列；换接收者，另一件夜里先中不截走")
	var a := T.attempt(T.S_A1, "b", T.L_NIGHT)
	var d: Dictionary = a["day"]
	var n: Dictionary = a["night"]
	var share := _share(P.A1_A[0] * (1.0 + S.basic() / 100.0))
	t.eq([d["key"], d["t"], d["base"], d["carry"]], ["a", _fp(2.0), _fp(46.0), _fp(46.0) - share], "白昼第一下：钟摆刃 2 秒 46 → 40")
	t.eq([n["key"], n["t"], n["base"], n["carry"]], ["b", _fp(7.0), _fp(80.0), _fp(80.0) + share], "接收者夜里第一下：陨铁大锤 7 秒 80 → 86")
	t.eq([a["lost"], a["gained"], a["net"]], [-share, share, 0], "白天少打 6，夜里实增 6，净差 0（分列，不加码）")
	t.check(a["met"] and (a["gaps"] as Array).is_empty(), "指定件夜里实际多打：达标")
	t.eq(a["passes"], [], "接收大锤时没有别的件在那夜先中")
	var b := T.attempt(T.S_A1, "a", T.L_NIGHT)
	t.eq(b["passes"], [{"t": _fp(7.0), "key": "b"}], "改接收钟摆刃：大锤 7 秒先中，写一次放过")
	t.eq([b["night"]["key"], b["night"]["t"], b["night"]["base"], b["night"]["carry"]], ["a", _fp(8.0), _fp(40.0), _fp(46.0)], "钟摆刃 8 秒取回 40 → 46，不被大锤截走")
	t.eq(T.hit_at(b["carry"], _fp(7.0), "b")["landed"], T.hit_at(b["base"], _fp(7.0), "b")["landed"], "大锤那下与原样相同")
	t.check(b["met"], "换接收者也达标（不是写死答案）")
	var c := T.attempt(T.S_BLOCK, "b", T.L_NIGHT)
	t.check(c["met"] and int(c["net"]) > 0, "固定格挡 38：白昼那下只少掉被挡后剩的，接收大锤净多")
	t.check(T.example()["met"] and T.example()["sample"] == T.S_A1, "只读示例：借样大锤一昼一夜达标")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-T02 · A2：入夜前结束、夜击增量全被挡住都不达标；区分没有接到与接到但实增为零；被打倒的多出不算；重试不继承借额")
	for k in ["a", "b"]:
		var a := T.attempt(T.S_A1, k, T.L_DAY)
		t.eq([a["met"], a["gaps"], a["night"]], [false, [T.G_NO_NIGHT], {}], "借样只打 5 秒（%s）：入夜前结束" % k)
		t.check(int(a["lost"]) < 0 and int(a["gained"]) == 0, "入夜前结束：白天已经少打，夜里没有")
	var sh := T.attempt(T.S_SHORT, "b", T.L_LONG)
	t.eq(sh["gaps"], [T.G_NO_NIGHT], "对手白昼就倒下：同样算入夜前结束")
	var g := T.attempt(T.S_GUARD, "a", T.L_NIGHT)
	t.eq(g["gaps"], [T.G_BLOCKED], "夜里格挡更高：接到了但全被挡住")
	t.check(not (g["night"] as Dictionary).is_empty() and int(g["night"]["change"]) == 0 and int(g["night"]["diff"]) > 0, "接到（取回 >0）但对目标实增为 0")
	var dr := T.attempt(T.S_DRAINED, "a", T.L_NIGHT)
	t.eq([dr["gaps"], dr["night"]], [[T.G_NOT_TAKEN], {}], "耐力见底：夜里没出手，没有接到")
	t.check((dr["account"]["lapses"] as Array).size() > 0 or int(dr["account"]["given"]) > 0, "让出的那笔作废或仍挂着，没有取回")
	var gl := T.attempt(T.S_GUARD, "b", T.L_LONG)
	t.check(gl["met"] and (gl["nights"] as Array).size() >= 2 and int(gl["nights"][0]["change"]) == 0, "同一样本两夜：第一夜挡光、第二夜穿过才达标")
	var short_a := T.attempt(T.S_A1, "b", T.L_NIGHT)
	var short_b := T.attempt(T.S_A1, "b", T.L_NIGHT)
	t.eq(JSON.stringify(short_a), JSON.stringify(short_b), "原条件重试：结果一样")
	var first_open := (short_b["carry"]["lines"] as Array)[0] as Dictionary
	t.eq(String(first_open["act"]), String(S.A_OPEN), "重试的一战从开账开始")
	var gives_before_cash := (short_b["carry"]["lines"] as Array).filter(func(r): return String(r["act"]) == String(S.A_CASH) and int(r["t"]) < _fp(2.0))
	t.eq(gives_before_cash, [], "重试不继承借额：白昼让出之前没有可取的")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T02 · 按需提示：达标没有；第一级说入夜时刻和入夜后谁还能出手；第二级才说所选一击能否穿过防御、可调什么")
	t.eq(T.hint(T.example(), 1), [], "达标：没有提示")
	var d := T.attempt(T.S_A1, "b", T.L_DAY)
	var h1 := T.hint(d, 1)
	t.eq(h1.map(func(h): return h["key"]), ["night_at", "ends_before"], "入夜前结束：第一级说入夜时刻和战斗在那之前结束")
	t.eq(T.hint(d, 2).map(func(h): return h["key"]), ["change_length"], "第二级：可调战斗时长")
	var dr := T.attempt(T.S_DRAINED, "a", T.L_NIGHT)
	t.eq(T.hint(dr, 1).map(func(h): return [h["key"], h.get("weapon", "")]), [["night_at", ""], ["no_strike", "a"]], "没接到：第一级说入夜后这件没出手")
	t.eq(T.hint(dr, 2).map(func(h): return h["key"]), ["change_receiver", "change_length"], "第二级：可调接收者或时长")
	var g := T.attempt(T.S_GUARD, "b", T.L_NIGHT)
	var g1 := T.hint(g, 1)
	t.eq(g1.slice(1).map(func(h): return [h["key"], h["weapon"], h["picked"]]), [["strikes", "a", false], ["strikes", "b", true]], "挡光：第一级列入夜后两件都出手，标出所选")
	var g2 := T.hint(g, 2)
	t.eq(g2.map(func(h): return h["key"]), ["guard", "change_receiver"], "第二级：所选一击穿不过防御")
	t.eq(g2[0]["final"], 0, "那一下落到对手身上是 0")
	t.eq(T.hint(g, 0), [], "第 0 级没有提示")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T02 · 隔离：跑遍样本 × 接收者 × 时长，物品编号计数器、全局随机流、user:// 都不变")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(6262)
	var r0 := randi()
	seed(6262)
	for s in T.SAMPLES:
		for k in T.keys_of(s):
			for length in T.LENGTHS:
				T.attempt(s, k, length)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
