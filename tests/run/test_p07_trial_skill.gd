## P07-T05 skill trial ([P07TrialSkill]) on the L2-06 practice: the player picks two weapons, which goes first and the
## starting stamina; the same start is run twice by the practice (plain, and the first giving way to the second); the
## goal is judged from the two fights' own turns, combo ledger and the yield's lines at the instant judged. Positive and
## negative pairs, other picks that also meet it (no fixed answer), the yield's own reasons, the boundary samples, the
## two-level hints, the time display, and nothing written or drawn.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_skill.gd")
const C := preload("res://core/run/faith/p07_skill_yield.gd")
const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## The turns at the instant judged with the uids written as short names: [[short, what, kind, paid]]
static func _turns(a: Dictionary, mode: String) -> Array:
	var out := []
	for x in (a["turns"] as Dictionary)[mode]:
		out.append([T.short_of(a[mode], int(x[0])), String(x[1]), String(x[2]), int(x[3])])
	return out


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T05 · A1 先手耗 2、后手耗 5、可用 5：先手让出照常冷却，后手实付 5 剩 0；原样断连；没有多出手")
	var at := _fp(P.COOLDOWN)
	var a := T.attempt(T.S_RACK, "knife", "sword", 5)
	t.check(bool(a["ok"]) and bool(a["met"]) and (a["why"] as Array).is_empty(), "达标，无差距")
	t.eq([a["sample"], a["scene"], a["choice"]], [T.S_RACK, "a1_five", {"first": "knife", "second": "sword", "stamina": 5}], "样本、所用演练样本与选择原样带出")
	t.eq(int(a["at"]), at, "判定时刻 = 调度器原始时刻 1 秒（让手那一刻）")
	t.eq(_turns(a, "base"), [["knife", "fired", "auto", _fp(2.0)], ["sword", "skipped", "stamina", 0]], "原样：匕首先出手付 2，短剑缺耐")
	t.eq(_turns(a, "trial"), [["knife", "yield", "", 0], ["sword", "fired", "auto", _fp(5.0)]], "所选：匕首让出不付，短剑自己的回合付 5")
	var d: Dictionary = a["diff"]
	t.eq(d["left"], [_fp(3.0), 0], "剩耐力：原样 3、所选 0")
	t.eq([d["combo"], d["breaks"], d["cleared"]], [[0, 1], [1, 0], [1, 0]], "连击：原样断连清 1 层，所选 1 层不断")
	t.eq([d["fires"], d["paid"]], [[1, 1], [_fp(2.0), _fp(5.0)]], "这一刻出手数 1 对 1：没有多给一次")
	t.eq(a["next"]["first"], [_fp(2.0), _fp(2.0)], "先手照常进入冷却：下一次就绪与原样同为 2 秒")
	t.eq(int(a["next"]["second"][1]), _fp(2.0), "接手方出手后下一次 2 秒")
	t.check(int(a["next"]["second"][0]) < _fp(2.0), "原样里短剑缺耐后下一次早于 2 秒（%s）" % T.secs(int(a["next"]["second"][0])))
	t.check(bool(a["short"]), "原样里接手的那件这一刻缺耐")
	var line: Dictionary = a["line"]
	t.eq([String(line["act"]), int(line["have"]), int(line["ny"]), int(line["nr"]), int(line["next"])], [C.A_YIELD, _fp(5.0), _fp(2.0), _fp(5.0), _fp(2.0)],
		"让手行：有 5、先手要 2、后手要 5，先手下一次 2 秒")
	var v: Dictionary = a["verdict"]
	t.eq([String(v["act"]), int(v["paid"]), int(v["left"])], [C.A_FOUND, _fp(5.0), 0], "原模块的发现行：真付 5、剩 0")
	t.check(int(a["gave_up"]) > 0 and int(a["gave_up"]) == int((a["base"]["dealt"] as Dictionary).get(int(a["uids"]["knife"]), 0)), "代价：匕首这一刻那一击让掉了")
	t.eq(a["changed"].map(func(c) -> String: return String(c["short"])), ["knife", "sword"], "改变的事件：两件的这一回合都变了")
	t.eq(String(a["base"]["sig"]), String(P.run("a1_five", P.MODE_BASE, P.SEED, T.tune_for(T.S_RACK, "knife", "sword", 5))["sig"]), "原样由演练原模块计算，挑战只读")
	t.eq(String(T.example()["trial"]["sig"]), String(a["trial"]["sig"]), "只读示例就是这一组")

	for row in [[7, C.R_BOTH, "耐力 7：两件都付得起，没人缺耐"], [3, C.R_SHORT_RECEIVER, "耐力 3：后手单独也付不起"], [1, C.R_SHORT_YIELDER, "耐力 1：先手自己都付不起"]]:
		var n := T.attempt(T.S_RACK, "knife", "sword", int(row[0]))
		t.check(bool(n["ok"]) and not bool(n["met"]), "%s：不达标" % row[2])
		t.eq(n["why"], [String(row[1])], "%s：原判定原因" % row[2])
		t.eq(int(n["at"]), at, "%s：判定在两件同时就绪那一刻" % row[2])
		t.eq(String(n["trial"]["sig"]), String(n["base"]["sig"]), "%s：不让，所选与原样逐行一样" % row[2])
		t.eq(String((n["line"] as Dictionary).get("act", "")), C.A_PASS, "%s：读到的是不让行" % row[2])
	var seven := T.attempt(T.S_RACK, "knife", "sword", 7)
	t.eq(_turns(seven, "base"), [["knife", "fired", "auto", _fp(2.0)], ["sword", "fired", "auto", _fp(5.0)]], "耐力 7：原样两件都出手")
	t.check(not bool(seven["short"]) and seven["diff"]["breaks"] == [0, 0], "耐力 7：原样没人缺耐、没断连")


static func run_other_picks(t: TestCase) -> void:
	t.begin("P07-T05 · 换选择：别的组合也能达标、答案随费用变化，不是写死的匕首 + 短剑 + 5")
	var at := _fp(P.COOLDOWN)
	var sk := T.attempt(T.S_RACK, "sword", "knife", 5)
	t.check(bool(sk["met"]), "短剑先、匕首接，耐力 5：达标")
	t.eq(_turns(sk, "trial"), [["sword", "yield", "", 0], ["knife", "fired", "auto", _fp(2.0)]], "短剑让出，匕首付 2")
	t.eq(sk["diff"]["left"], [0, _fp(3.0)], "剩耐力：原样 0、所选 3")
	var kt := T.attempt(T.S_RACK, "knife", "third", 3)
	t.check(bool(kt["met"]), "匕首先、淬火匕首接，耐力 3：达标")
	t.eq(_turns(kt, "trial"), [["knife", "yield", "", 0], ["third", "fired", "auto", _fp(3.0)]], "淬火匕首付 3")
	t.eq(T.attempt(T.S_RACK, "knife", "third", 5)["why"], [String(C.R_BOTH)], "同一对、耐力 5：合计 5 付得起，不让")
	t.check(bool(T.attempt(T.S_RACK, "third", "sword", 7)["met"]), "淬火匕首先、短剑接，耐力 7：达标（合计 8 付不起）")
	t.eq(T.attempt(T.S_RACK, "third", "sword", 8)["why"], [String(C.R_BOTH)], "耐力 8：合计付得起")
	var met := 0
	var total := 0
	for first in T.RACK:
		for second in T.RACK:
			if first == second:
				continue
			for st in range(T.STAMINA_MIN, T.STAMINA_MAX + 1):
				var a := T.attempt(T.S_RACK, first, second, st)
				total += 1
				var f := T.facts(T.S_RACK)
				var ny := int(T.weapon_of(f, first)["cost"])
				var nr := int(T.weapon_of(f, second)["cost"])
				var have := _fp(float(st))
				var want := have >= ny and have >= nr and have < ny + nr
				if bool(a["met"]) != want:
					t.check(false, "%s → %s · %d：达标 %s，按费用应为 %s" % [first, second, st, a["met"], want])
				if bool(a["met"]):
					met += 1
					t.eq(int(a["at"]), at, "%s → %s · %d：在 1 秒" % [first, second, st])
	t.eq([met, total], [14, 54], "货架 6 种先后 × 9 档耐力：14 种达标（与两件各自付得起、合计付不起一致）")


static func run_reasons(t: TestCase) -> void:
	t.begin("P07-T05 · 选择不成立：同一件、不在架上、耐力出界、未知样本都不跑，说明缺什么")
	for row in [[T.S_RACK, "knife", "knife", 5, T.G_SAME_PICK], [T.S_RACK, "axe", "sword", 5, T.G_BAD_PICK], [T.S_RACK, "knife", "sword", 0, T.G_BAD_STAMINA],
			[T.S_RACK, "knife", "sword", 10, T.G_BAD_STAMINA], ["nowhere", "knife", "sword", 5, T.G_BAD_SAMPLE]]:
		var a := T.attempt(String(row[0]), String(row[1]), String(row[2]), int(row[3]))
		t.check(not bool(a["ok"]) and not bool(a["met"]) and not a.has("base") and not a.has("trial"), "%s：不跑" % row[4])
		t.eq(a["why"], [String(row[4])], "%s：原因" % row[4])
		t.eq(T.hint(a, 1), [], "%s：没有提示" % row[4])


static func run_boundaries(t: TestCase) -> void:
	t.begin("P07-T05 · 边界样本：晚 0.0001 秒不算同时，第三件同刻就绪不让，同场第二次已让过照常")
	var late := T.attempt(T.S_LATE, "knife", "sword", 5)
	t.check(bool(late["ok"]) and not bool(late["met"]) and int(late["at"]) == -1, "晚一步：没有同一刻")
	t.eq(late["why"], [T.G_NOT_TOGETHER], "原因：不同时就绪")
	t.eq([late["times"]["first"], late["times"]["second"]], [[_fp(1.0)], [_fp(1.0001)]], "调度器原始时刻：1.0000 与 1.0001")
	var among := [_fp(1.0), _fp(1.0001)]
	t.eq([T.secs(_fp(1.0)), T.secs(_fp(1.0001))], ["1.00", "1.00"], "只看到百分位时，两刻显示一样")
	t.eq([T.secs(_fp(1.0), among), T.secs(_fp(1.0001), among)], ["1.0000", "1.0001"], "同屏有相近时刻时，按调度步长写出两刻")
	t.eq(String(late["trial"]["sig"]), String(late["base"]["sig"]), "没有同刻：所选与原样逐行一样")
	t.check(bool(T.attempt(T.S_LATE, "knife", "third", 3)["met"]), "同一样本换不晚的一对：达标")

	var crowd := T.attempt(T.S_CROWD, "knife", "sword", 5)
	t.eq(crowd["why"], [String(C.R_THIRD)], "第三件同刻就绪：原因第三件")
	t.eq(_turns(crowd, "base").map(func(x) -> String: return String(x[0])), ["knife", "sword", "third"], "三件都带：调度顺序匕首、短剑、淬火匕首")
	t.eq(T.others_at(crowd), ["third"], "同刻的第三件是淬火匕首")
	for first in T.RACK:
		for second in T.RACK:
			if first != second:
				t.eq(T.attempt(T.S_CROWD, first, second, 5)["why"], [String(C.R_THIRD)], "三件都带 %s → %s：都按第三件不让" % [first, second])

	var again := T.attempt(T.S_AGAIN, "knife", "sword", 5)
	t.check(bool(again["met"]) and int(again["at"]) == _fp(1.0), "回耐 5：1 秒让手达标")
	t.eq(again["passes"], [[_fp(2.0), String(C.R_USED)]], "2 秒再次同时就绪：本场已让过，照常")
	t.eq(int(again["trial"]["account"]["yield_at"]), _fp(1.0), "全场只让一次")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T05 · 按需提示：一级先看两件能否同时付清，二级核对接手的那件单独付不付得起并点出可调的变量；不替玩家选")
	var met := T.example()
	t.eq([T.hint(met, 1), T.hint(met, 2)], [[], []], "达标不给提示")
	var seven := T.attempt(T.S_RACK, "knife", "sword", 7)
	t.eq(T.hint(seven, 0), [], "没点提示：没有")
	t.eq(T.hint(seven, 1), [{"key": "together", "have": _fp(7.0), "ny": _fp(2.0), "nr": _fp(5.0), "ok": true}], "耐力 7 一级：有 7，要 2 + 5，付得清")
	t.eq(T.hint(seven, 2), [{"key": "taker", "short": "sword", "have": _fp(7.0), "need": _fp(5.0), "ok": true}, {"key": "vary", "what": T.V_STAMINA}],
		"耐力 7 二级：短剑单独付得起；可调起始耐力（不给数值）")
	var three := T.attempt(T.S_RACK, "knife", "sword", 3)
	t.eq(T.hint(three, 1), [{"key": "together", "have": _fp(3.0), "ny": _fp(2.0), "nr": _fp(5.0), "ok": false}], "耐力 3 一级：付不清")
	t.eq(T.hint(three, 2)[0], {"key": "taker", "short": "sword", "have": _fp(3.0), "need": _fp(5.0), "ok": false}, "耐力 3 二级：短剑单独也付不起")
	var one := T.attempt(T.S_RACK, "knife", "sword", 1)
	t.eq(T.hint(one, 2).map(func(h) -> String: return String(h["key"])), ["taker", "first", "vary"], "耐力 1 二级：接手的、先手的都付不起，再点出可调的")
	t.eq(T.hint(one, 9), T.hint(one, 2), "最多两级")
	var late := T.attempt(T.S_LATE, "knife", "sword", 5)
	t.eq(T.hint(late, 1), [{"key": "times", "first": _fp(1.0), "second": _fp(1.0001)}], "晚一步一级：两件的调度时刻")
	t.eq(T.hint(late, 2), [{"key": "vary", "what": T.V_PICK}], "晚一步二级：换一对")
	var crowd := T.attempt(T.S_CROWD, "knife", "sword", 5)
	t.eq(T.hint(crowd, 1), [{"key": "third", "others": ["third"]}], "第三件一级：同刻还有淬火匕首")
	t.eq(T.hint(crowd, 2), [{"key": "vary", "what": T.V_SAMPLE}], "第三件二级：换样本")


static func run_time(t: TestCase) -> void:
	t.begin("P07-T05 · 时刻：下一次就绪写到百分位，相近而不同刻时写到调度步长")
	t.eq([T.secs(_fp(1.9708)), T.secs(_fp(2.0)), T.secs(_fp(1.99))], ["1.97", "2.00", "1.99"], "1.9708 → 1.97")
	t.eq(T.secs(_fp(1.9708), [_fp(1.9712)]), "1.9708", "两个时刻百分位相同：多写两位")
	t.eq(T.secs(_fp(2.0), [_fp(2.0), _fp(1.99)]), "2.00", "同一刻不算相近")


static func run_facts(t: TestCase) -> void:
	t.begin("P07-T05 · 起点：从演练样本读费用、就绪、回耐与时长，不用示例常量")
	var f := T.facts(T.S_RACK)
	t.eq((f["weapons"] as Array).map(func(w) -> Array: return [w["short"], w["cost"], w["ready"]]),
		[["knife", _fp(2.0), _fp(1.0)], ["third", _fp(3.0), _fp(1.0)], ["sword", _fp(5.0), _fp(1.0)]], "货架：2 / 3 / 5，都在 1 秒就绪")
	t.eq(int(T.weapon_of(T.facts(T.S_LATE), "sword")["ready"]), _fp(1.0001), "晚一步：短剑 1.0001 秒")
	t.eq([int(T.facts(T.S_AGAIN)["regen"]), int(T.facts(T.S_AGAIN)["seconds"])], [_fp(5.0), _fp(2.5)], "回耐：每秒 5、2.5 秒")
	t.check(bool(T.facts(T.S_CROWD)["carry_all"]) and not bool(f["carry_all"]), "只有第三件样本把未选的也带上")
	t.eq(T.tune_for(T.S_CROWD, "sword", "knife", 4)["order"], ["sword", "knife", "third"], "三件都带：选的两件在前，未选的排最后")
	for s in T.SAMPLES:
		var st: Dictionary = T.START[s]
		t.eq(T.choice_why(s, String(st["first"]), String(st["second"]), int(st["stamina"])), "", "%s：开局选择可跑" % s)


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T05 · 隔离：连跑两次结果一样；不动物品编号计数器、全局随机流、user:// 文件和真物品定义")
	var uid0 := ItemInstance._next_uid
	seed(20261217)
	var r0 := randi()
	seed(20261217)
	var files := _user_files()
	var knife := P.items().get_def(&"knife")
	var cad0 := knife.combat.rules[0].cadence
	var one := T.attempt(T.S_RACK, "knife", "sword", 5)
	var two := T.attempt(T.S_RACK, "knife", "sword", 5)
	t.eq([String(one["base"]["sig"]), String(one["trial"]["sig"]), one["diff"], one["met"]], [String(two["base"]["sig"]), String(two["trial"]["sig"]), two["diff"], two["met"]],
		"同一选择连跑两次：两场与差值一样")
	for s in T.SAMPLES:
		T.attempt(s, "knife", "sword", 5)
	t.check(knife.combat.rules[0].cadence == cad0 and not (cad0 is P07SkillYieldCadence), "真匕首的定义不动")
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files, "user:// 下的文件不动")
