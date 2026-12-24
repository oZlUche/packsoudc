## P07-L2-04 held rage ([P07BruteDelay], [P07BruteDelayEffect], [P07BruteDelayPractice]) on the brute god's real rage
## rule as [BruteRagePerk] compiles it from real cards, real damage resolution and borrowed numbers: the fight's first
## batch of at least two stacks really gained from damage is split, floor(N / 2) held; the held part comes in T / 2 after
## the gain and lasts T; every other batch keeps its own clock; the gain counts once (gain lines, blood for blood and
## random draws are the same as without the trial); cards that change the clock or bring rage back close it; with no
## per-stack damage source only the stacks change; only a hit after the plain end that the held part really changed is
## a find; a held part that never came in is said so; the uid counter, the global random stream and user:// stay put.
extends RefCounted

const C := preload("res://core/run/faith/p07_brute_delay.gd")
const E := preload("res://core/run/faith/p07_brute_delay_effect.gd")
const P := preload("res://core/run/faith/p07_brute_delay_practice.gd")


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


## The stacks of own hits, in order
static func _stacks(r: Dictionary) -> Array:
	return (r["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["stacks"]))


static func _raws(r: Dictionary) -> Array:
	return (r["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["raw"]))


static func _times(r: Dictionary) -> Array:
	return (r["hits"] as Array).map(func(h: Dictionary) -> int: return int(h["t"]))


## The delta of each hit line, in order
static func _deltas(r: Dictionary) -> Array:
	return P.lines(r, E.A_HIT).map(func(l: Dictionary) -> int: return int(l["delta"]))


static func _rage(cards: Dictionary) -> BruteRage:
	return P.rage_in(P.rage_rule(cards))


static func run_rules(t: TestCase) -> void:
	t.begin("P07-L2-04 · 压怒的纯规则：拆半、时间、无延后时的层数、拒绝原因、增伤来源、两条规则围住怒气规则")
	t.eq([C.split(8), C.split(5), C.split(2), C.split(1), C.split(0)],
		[{"now": 4, "later": 4}, {"now": 3, "later": 2}, {"now": 1, "later": 1}, {"now": 1, "later": 0}, {"now": 0, "later": 0}],
		"延后 N/2 向下取整、其余即时；不到两层不拆")
	t.eq(C.times_of(_fp(1.0), _fp(4.0)), {"t0": _fp(1.0), "now_end": _fp(5.0), "due": _fp(3.0), "end": _fp(7.0)}, "第 1 秒得、持续 4 秒：3 秒进、7 秒走")
	var g := [[_fp(1.0), 8]]
	t.eq([_fp(2.0), _fp(4.0), _fp(6.0)].map(func(x: int) -> int: return C.stacks_at(g, _fp(4.0), x, false)), [8, 8, 0], "原来 8、8、0")
	t.eq([_fp(2.0), _fp(4.0), _fp(6.0)].map(func(x: int) -> int: return C.stacks_at(g, _fp(4.0), x, true)), [4, 8, 4], "压怒 4、8、4")
	t.eq([C.plain_stacks(4, 4, true, false), C.plain_stacks(8, 4, true, true), C.plain_stacks(4, 4, false, true), C.plain_stacks(0, 4, false, false)],
		[8, 8, 0, 0], "无延后时的层数：进场前 +4、并存时相同、原到期后 −4")
	t.eq(C.refusal(null), C.R_NO_RAGE, "没有怒气规则")
	t.eq(C.refusal(_rage({"temper": 1})), C.R_OK, "急躁：可以")
	t.eq(C.refusal(_rage({"temper": 1, "lasting": 1})), C.R_REFRESH, "怒意延绵（每次挨打重新计时）：关闭")
	t.eq(C.refusal(_rage({"temper": 1, "linger": 1})), C.R_LINGER, "余怒（到点再给一笔）：关闭")
	var odd := _rage({})
	odd.duration_sec = 0.0
	t.eq(C.refusal(odd), C.R_NO_TIME, "不持续：关闭")
	var capped := _rage({})
	capped.cap = 10
	t.eq(C.refusal(capped), C.R_CAP, "旧的有上限怒气：关闭")
	t.eq([C.sources_of(_rage({"temper": 1})), C.sources_of(_rage({"sunder": 1})), C.sources_of(_rage({}))],
		[["damage"], ["damage", "armor"], []], "增伤来源：急躁按层加伤害；破甲另加对护甲；裸怒气没有")
	var rules: Array[AbilityRule] = [P.watch_rule(), P.rage_rule({"temper": 1})]
	t.check(C.attach(rules), "有怒气规则：挂上")
	var order: Array[String] = []
	for r in rules:
		var o := E.of(r)
		order.append("rage" if C.rage_effect(r) != null else ("look" if o != null and o.role == E.LOOK else ("act" if o != null else "other")))
	t.eq(order, ["other", "look", "rage", "act"] as Array[String], "看的那条在怒气规则前、动的那条在后")
	var none: Array[AbilityRule] = [P.watch_rule()]
	t.check(not C.attach(none) and none.size() == 1, "没有怒气规则：不挂，规则不变")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-L2-04 · A1：借样第 1 秒得 8 层、持续 4 秒，快手 2、4、6 秒 8、8、0 → 4、8、4；慢手、提前结束、奇数 5 层、无增伤来源")
	var fast := P.play("a1_fast")
	var b: Dictionary = fast["base"]
	var h: Dictionary = fast["held"]
	t.eq(_times(h).slice(0, 3), [_fp(2.0), _fp(4.0), _fp(6.0)], "快手 2、4、6 秒出手")
	t.eq(_stacks(b).slice(0, 3), [8, 8, 0], "原来 8、8、0")
	t.eq(_stacks(h).slice(0, 3), [4, 8, 4], "压怒 4、8、4")
	t.eq(b["gains"], [[_fp(1.0), 8]], "第 1 秒挨 16 掉 16 生命：真实积 8 层（每 2 点一层）")
	t.eq(h["gains"], b["gains"], "原始获得只记一次，延后进场不另记")
	var sp := P.line(h, E.A_SPLIT)
	t.eq([sp.get("n"), sp.get("now"), sp.get("later"), sp.get("t"), sp.get("due"), sp.get("end"), sp.get("now_end"), sp.get("src")],
		[8, 4, 4, _fp(1.0), _fp(3.0), _fp(7.0), _fp(5.0), "hit"], "1 秒拆：即时 4 到 5 秒，延后 4 在 3 秒进、到 7 秒")
	t.eq(int(P.line(h, E.A_ENTER).get("t", -1)), _fp(3.0), "3 秒进场（怒气自己的节拍）")
	t.eq(_deltas(h).slice(0, 3), [-_fp(0.8), 0, _fp(0.8)], "急躁每层 0.5%：2 秒少 0.8，4 秒一样，6 秒多 0.8")
	t.eq(_raws(h).slice(0, 3), [_fp(40.8), _fp(41.6), _fp(40.8)], "实际打出 40.8、41.6、40.8")
	t.eq(_raws(b).slice(0, 3), [_fp(41.6), _fp(41.6), _fp(40.0)], "原来 41.6、41.6、40")
	var f := P.line(h, E.A_FOUND)
	t.eq([f.get("at"), f.get("delta"), f.get("amount"), f.get("lost"), f.get("shield")], [_fp(6.0), _fp(0.8), _fp(40.8), _fp(0.8), 0],
		"发现候选：原到期后 6 秒那一击，延后层多打 0.8，对手实际多掉 0.8 生命（无甲）")
	t.eq(String(P.line(h, E.A_END).get("why")), E.E_FOUND, "结论：有发现候选")
	t.eq(P.lines(h, E.A_FOUND).size(), 1, "只记第一次")
	t.eq(h["rolls"], b["rolls"], "随机抽取逐条相同")

	var slow := P.play("a1_slow")
	t.eq(_times(slow["held"]).slice(0, 2), [_fp(2.6), _fp(5.2)], "慢手 2.6、5.2 秒")
	t.eq([_stacks(slow["base"]).slice(0, 2), _stacks(slow["held"]).slice(0, 2)], [[8, 0], [4, 4]], "慢手：原来 8、0；压怒 4、4（后半笔接上 5.2 秒那下）")
	t.eq(int(P.line(slow["held"], E.A_FOUND).get("at", -1)), _fp(5.2), "慢手 5.2 秒发现")

	var short := P.play("a1_short")
	t.eq([_stacks(short["base"]), _stacks(short["held"])], [[8, 8], [4, 8]], "4.5 秒提前结束：原来 8、8；压怒 4、8")
	t.eq(String(P.line(short["held"], E.A_END).get("why")), E.E_NO_HIT, "延后层进了场，原到期前就结束：战终未兑现，如实写")
	t.check(P.line(short["held"], E.A_FOUND).is_empty(), "不算发现")
	t.eq(int(short["held"]["foe_hp"]) - int(short["base"]["foe_hp"]), _fp(0.8), "短战白白少打 0.8")

	var odd := P.play("a1_odd")
	var osp := P.line(odd["held"], E.A_SPLIT)
	t.eq([osp.get("n"), osp.get("now"), osp.get("later")], [5, 3, 2], "奇数 5 层：即用 3、延后 2")
	t.eq([_stacks(odd["base"]).slice(0, 3), _stacks(odd["held"]).slice(0, 3)], [[5, 5, 0], [3, 5, 2]], "5、5、0 → 3、5、2")
	var odd_short := P.play("a1_odd_short")
	t.eq([_stacks(odd_short["base"]), _stacks(odd_short["held"])], [[5, 5], [3, 5]], "来不及出手：3、5，延后的 2 层没用上")
	t.eq([int(odd_short["held"]["foe_hp"]) - int(odd_short["base"]["foe_hp"]), String(P.line(odd_short["held"], E.A_END).get("why"))],
		[_fp(0.4), E.E_NO_HIT], "真实代价：2 秒那下少 0.4，后面没有补回")

	var bare := P.play("a1_bare")
	t.eq(_stacks(bare["held"]).slice(0, 3), [4, 8, 4], "无增伤来源：层数照样 4、8、4")
	t.eq(_raws(bare["held"]), _raws(bare["base"]), "伤害一下都不变")
	t.eq(_deltas(bare["held"]).filter(func(x: int) -> bool: return x != 0), [], "不写虚构增量")
	t.eq(String(P.line(bare["held"], E.A_END).get("why")), E.E_NO_SOURCE, "结论：只看层数，没有可受影响的效果")
	t.eq(bare["held"]["sig"], bare["base"]["sig"], "除压怒自己的行外，和原路一模一样")


static func run_tunes(t: TestCase) -> void:
	t.begin("P07-L2-04 · 可选节奏：窗口在 A1 样本上选快手 / 慢手、打满 / 提前结束，与预设的同一战一模一样；A2 不可调")
	t.eq(P.picks_of(P.GROUP_A1), ["a1_fast", "a1_odd", "a1_bare"] as Array[String], "A1 窗口样本：8 层、5 层、无增伤牌")
	t.eq(P.picks_of(P.GROUP_A2), P.A2_SCENES, "A2 窗口样本即全部边界样本")
	for row in [["a1_fast", P.RHYTHM_SLOW, P.LENGTH_FULL, "a1_slow"], ["a1_fast", P.RHYTHM_FAST, P.LENGTH_EARLY, "a1_short"],
			["a1_odd", P.RHYTHM_FAST, P.LENGTH_EARLY, "a1_odd_short"], ["a1_fast", P.RHYTHM_FAST, P.LENGTH_FULL, "a1_fast"]]:
		var tune := P.tune_of(String(row[0]), String(row[1]), String(row[2]))
		var a := P.run(String(row[0]), P.MODE_HELD, P.SEED, tune)
		var b := P.run(String(row[3]), P.MODE_HELD)
		t.eq([a["sig"], a["lines"], a["end"]], [b["sig"], b["lines"], b["end"]], "%s + %s / %s = %s" % row)
	var slow_early := P.play("a1_fast", P.SEED, P.tune_of("a1_fast", P.RHYTHM_SLOW, P.LENGTH_EARLY))
	t.eq([_stacks(slow_early["base"]), _stacks(slow_early["held"])], [[8], [4]], "慢手 + 提前结束：只出手一次 8 → 4，延后层来不及用")
	t.eq(String(P.line(slow_early["held"], E.A_END).get("why")), E.E_NO_HIT, "如实写没兑现")
	t.eq(P.tune_of("a2_edge", P.RHYTHM_SLOW, P.LENGTH_EARLY), {}, "A2 样本不调")
	t.eq([P.card_name("temper"), P.card_name("blood")], [Names.of(load("res://data/run_buffs/god_brute_damage.tres")), Names.of(load("res://data/run_buffs/god_brute_blood.tres"))],
		"牌名取真实恩赐")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-L2-04 · A2：全挡、仅一层、第二笔合格、多来源重叠、恰逢进场与到期、阵亡、提前结束、以血还血、冲突牌；获得次数与额外事件不变")
	var block := P.play("a2_block")
	var blows: Array = block["held"]["blows"]
	t.eq([int(blows[0]["lost"]), int(blows[0]["block"])], [0, _fp(16.0)], "1 秒 16 被格挡 20 全挡：没掉生命")
	t.eq(block["held"]["gains"], [[_fp(1.4), 10]], "全挡不积怒；1.4 秒 40 挡掉 20、掉 20：10 层")
	var bsp := P.line(block["held"], E.A_SPLIT)
	t.eq([bsp.get("t"), bsp.get("now"), bsp.get("later"), bsp.get("due")], [_fp(1.4), 5, 5, _fp(3.4)], "拆的是 1.4 秒那笔：5 / 5，3.4 秒进")

	var one := P.play("a2_one")
	t.eq([P.line(one["held"], E.A_SKIP).get("n"), P.line(one["held"], E.A_SKIP).get("why")], [1, C.G_ONE], "只得一层：不拆，写原因")
	t.eq([P.line(one["held"], E.A_SPLIT), String(P.line(one["held"], E.A_END).get("why"))], [{}, E.E_NO_SPLIT], "整场没有合格的一笔")
	t.eq(one["held"]["sig"], one["base"]["sig"], "和原路一模一样")

	var second := P.play("a2_second")
	var s2 := P.line(second["held"], E.A_SPLIT)
	t.eq([P.lines(second["held"], E.A_SKIP).size(), s2.get("t"), s2.get("n"), s2.get("now"), s2.get("later")], [1, _fp(1.4), 6, 3, 3],
		"第一笔 1 层不动，第二笔 6 层才拆：3 / 3")
	t.eq([_stacks(second["base"]).slice(0, 3), _stacks(second["held"]).slice(0, 3)], [[7, 7, 0], [4, 7, 3]], "1 层那笔照自己的钟走")

	var overlap := P.play("a2_overlap")
	t.eq(overlap["held"]["gains"], [[_fp(1.0), 8], [_fp(2.0), 4]], "两件来源各一笔：8、4")
	t.eq([_stacks(overlap["base"]).slice(0, 3), _stacks(overlap["held"]).slice(0, 3)], [[8, 12, 4], [4, 12, 8]],
		"只拆第一笔；第二笔 4 层原样 2～6 秒")
	t.eq(P.lines(overlap["held"], E.A_SPLIT).size(), 1, "每战只动一笔")

	var edge := P.play("a2_edge")
	t.eq(_times(edge["held"]), [_fp(1.0), _fp(2.0), _fp(3.0), _fp(4.0), _fp(5.0), _fp(6.0), _fp(7.0), _fp(8.0)], "每秒一下")
	t.eq([_stacks(edge["base"]), _stacks(edge["held"])], [[0, 8, 8, 8, 8, 0, 0, 0], [0, 4, 4, 8, 8, 4, 4, 0]],
		"同刻顺序：1 秒那下先于挨打、3 秒那下先于进场、5 秒那下先于原到期、7 秒那下先于延后到期")
	t.eq(int(P.line(edge["held"], E.A_FOUND).get("at", -1)), _fp(6.0), "5 秒那下原怒气还在，不算；6 秒才算")

	var dead := P.play("a2_dead")
	t.eq([int(dead["held"]["winner"]), int(dead["held"]["end"])], [1, _fp(2.4)], "2.4 秒阵亡")
	t.eq([String(P.line(dead["held"], E.A_LAPSE).get("why")), P.line(dead["held"], E.A_ENTER), String(P.line(dead["held"], E.A_END).get("why"))],
		[C.L_DEAD, {}, E.E_NOT_IN], "延后时已阵亡：没进场、不算")
	var ended := P.play("a2_end")
	t.eq([int(ended["held"]["winner"]), String(P.line(ended["held"], E.A_LAPSE).get("why")), int(P.line(ended["held"], E.A_LAPSE).get("later", -1))],
		[0, C.L_END, 4], "2 秒打倒对手：延后 4 层没进场，战后不带走")

	var blood := P.play("a2_blood")
	t.eq([blood["base"]["strikes"], blood["held"]["strikes"]], [1, 1], "以血还血（每 30 层）：两边都只在获得时出手一次，延后进场不再算")
	t.eq([_stacks(blood["base"])[0], _stacks(blood["held"])[0], _times(blood["held"])[0]], [30, 30, _fp(1.0)], "获得那一刻的免费出手照原样吃 30 层")
	t.eq([P.line(blood["held"], E.A_SPLIT).get("now"), P.line(blood["held"], E.A_SPLIT).get("later")], [15, 15], "之后拆成 15 / 15")
	t.eq(blood["held"]["rolls"], blood["base"]["rolls"], "随机挑武器那次抽取相同")

	for sc in ["a2_lasting", "a2_linger"]:
		var r := P.play(sc)
		var why := C.R_REFRESH if sc == "a2_lasting" else C.R_LINGER
		t.eq([String(P.line(r["held"], E.A_CLOSED).get("why")), (r["held"]["lines"] as Array).size()], [String(why), 1], "%s：只写一行关闭（%s）" % [sc, why])
		t.eq(r["held"]["sig"], r["base"]["sig"], "%s：和原路一模一样" % sc)

	for sc in P.SCENES:
		var r := P.play(sc)
		t.eq(r["held"]["gains"], r["base"]["gains"], "%s：获得次数与层数相同" % sc)
		t.eq([r["held"]["strikes"], r["held"]["rolls"]], [r["base"]["strikes"], r["base"]["rolls"]], "%s：免费出手与随机抽取相同" % sc)
		t.check(P.lines(r["held"], E.A_SPLIT).size() <= 1 and P.lines(r["held"], E.A_ENTER).size() <= 1, "%s：最多拆一笔、进一次" % sc)


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-04 · 隔离：演练不动物品编号计数器、全局随机流、user:// 文件")
	var uid0 := ItemInstance._next_uid
	seed(20261216)
	var r0 := randi()
	seed(20261216)
	var files := _user_files()
	for sc in P.SCENES:
		P.play(sc)
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files, "user:// 下的文件不动")
