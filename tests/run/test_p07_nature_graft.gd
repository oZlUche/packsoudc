## P07-L2-05 graft ([P07NatureGraft], [P07NatureGraftEffect], [P07NatureGraftPractice]) on the nature god's real rule as
## [NatureCyclePerk] compiles it from real cards, real heals (the one heal entry and Health regeneration) and borrowed
## numbers: the fight's first heal that really gives at least two stacks of renewal is grafted, floor(N / 2) of it goes to
## the foe as wither, the rest stays; the heal itself is unchanged; a one-stack heal, a heal with no foe or a heal over
## full does not use the chance; the grafted wither brings no renewal back and adds no status line of its own beyond the
## wither it lands; a foe that takes none is said so; the uid counter, the global random stream and user:// stay put.
extends RefCounted

const C := preload("res://core/run/faith/p07_nature_graft.gd")
const E := preload("res://core/run/faith/p07_nature_graft_effect.gd")
const P := preload("res://core/run/faith/p07_nature_graft_practice.gd")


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


static func _nature(cards: Dictionary) -> NatureCycle:
	return P.nature_in(P.nature_rule(cards))


## The sum of a run's heals (fixed point)
static func _healed(r: Dictionary) -> int:
	var n := 0
	for h in r["heals"]:
		n += int(h[1])
	return n


## Status lines of a run: {buff: [stacked, unstacked]}
static func _status_lines(r: Dictionary) -> Dictionary:
	var out := {}
	for raw in r["log"]:
		var e := raw as BattleEvent
		if e.name != BattleEvent.STATUS_STACKED and e.name != BattleEvent.STATUS_UNSTACKED:
			continue
		var k := "%d:%s" % [e.side, e.get_name(&"buff")]
		var pair: Array = out.get(k, [0, 0])
		pair[0 if e.name == BattleEvent.STATUS_STACKED else 1] += 1
		out[k] = pair
	return out


## Renewal gains after [param t] (fixed point): [[t, delta], ...]
static func _gains_after(r: Dictionary, t: int) -> Array:
	var out: Array = []
	for s in r["renewal"]:
		if int(s[0]) > t and int(s[1]) > 0:
			out.append([int(s[0]), int(s[1])])
	return out


static func run_rules(t: TestCase) -> void:
	t.begin("P07-L2-05 · 接枝的纯规则：拆半、整点计数、拒绝原因、治疗判定、护佑与收割换算、两条规则围住自然规则")
	t.eq([C.split(10), C.split(5), C.split(2), C.split(1), C.split(0)],
		[{"keep": 5, "move": 5}, {"keep": 3, "move": 2}, {"keep": 1, "move": 1}, {"keep": 1, "move": 0}, {"keep": 0, "move": 0}],
		"转走 N/2 向下取整、其余留下；不到两层不转")
	t.eq([C.gained_of(0, _fp(10.0)), C.gained_of(_fp(0.5), _fp(7.5)), C.gained_of(0, _fp(0.5)), C.gained_of(_fp(0.5), _fp(0.5)), C.gained_of(_fp(3.0), 0)],
		[10, 8, 0, 1, 0], "按自然规则自己的整点计数：只算这一笔新跨过的整点")
	t.eq(C.refusal(null), C.R_NO_NATURE, "没有自然规则：关闭")
	t.eq(C.refusal(_nature({})), C.R_OK, "裸自然规则：可以")
	var heal := BattleEvent.make(BattleEvent.RESOURCE_CHANGED, 0, 0, {"key": BattleStats.RES_HP, "delta": _fp(10.0), "reason": BattleEvent.REASON_HEAL})
	var regen := BattleEvent.make(BattleEvent.RESOURCE_CHANGED, 0, 0, {"key": BattleStats.RES_HP, "delta": _fp(2.5), "reason": BattleEvent.REASON_REGEN})
	var other := BattleEvent.make(BattleEvent.RESOURCE_CHANGED, 0, 0, {"key": BattleStats.RES_HP, "delta": _fp(10.0), "reason": BattleEvent.REASON_MAX_CHANGED})
	var stamina := BattleEvent.make(BattleEvent.RESOURCE_CHANGED, 0, 0, {"key": BattleStats.RES_STAMINA, "delta": _fp(10.0), "reason": BattleEvent.REASON_HEAL})
	var lost := BattleEvent.make(BattleEvent.RESOURCE_CHANGED, 0, 0, {"key": BattleStats.RES_HP, "delta": -_fp(10.0), "reason": BattleEvent.REASON_HEAL})
	t.eq([C.is_heal(heal, 0), C.is_heal(regen, 0), C.is_heal(heal, 1), C.is_heal(other, 0), C.is_heal(stamina, 0), C.is_heal(lost, 0)],
		[true, true, false, false, false, false], "治疗与生命回复算；对方的、生命上限变化、耐力、扣血都不算")
	var g := _nature({"guard": 1})
	t.eq([C.guard_of(g, 10), C.guard_of(g, 5), C.guard_of(_nature({}), 10)],
		[{"n": 10, "armor": _fp(5.0)}, {"n": 5, "armor": _fp(2.5)}, {}], "护佑：10 层换 5 护甲、5 层换 2.5；没有护佑为空")
	t.eq([C.harvest_of(_nature({"reap": 1}), 105), C.harvest_of(_nature({}), 105)], [52, -1], "收割：105 层枯萎收 52；没有收割为 -1")
	var rules: Array[AbilityRule] = [P.nature_rule({})]
	t.check(C.attach(rules), "有自然规则：挂上")
	var order: Array[String] = []
	for r in rules:
		var o := E.of(r)
		order.append("nature" if C.nature_effect(r) != null else ("look" if o != null and o.role == E.LOOK else ("act" if o != null else "other")))
	t.eq(order, ["look", "nature", "act"], "看的一条在前、交的一条在后")
	var none: Array[AbilityRule] = []
	t.check(not C.attach(none) and none.is_empty(), "没有自然规则：不挂")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-L2-05 · A1 药物：额定 10 实回 10 由 10 改 5 与 5；只缺 1 不转；已满无新生；实回 5 留 3 转 2；一笔不够不耗掉后面的机会")
	var ten := P.play("a1_ten")
	var b: Dictionary = ten["base"]
	var gr: Dictionary = ten["graft"]
	t.eq([_healed(b), _healed(gr)], [_fp(10.0), _fp(10.0)], "实回 10，两边一样")
	t.eq([P.gained_at(b, "renewal", _fp(1.0)), P.gained_at(gr, "renewal", _fp(1.0)), P.gained_at(gr, "wither", _fp(1.0))], [10, 5, 5],
		"原样得 10 层新生；接枝留 5、敌方枯萎 5")
	var line := P.line(gr, E.A_GRAFT)
	t.eq([int(line.get("n", 0)), int(line.get("keep", 0)), int(line.get("move", 0)), int(line.get("landed", 0)), int(line.get("t", -1))],
		[10, 5, 5, 5, _fp(1.0)], "接枝一行：得 10、留 5、转 5、实际落下 5，在 1 秒")
	t.eq([int(line.get("heal", 0)), String(line.get("reason", ""))], [_fp(10.0), String(BattleEvent.REASON_HEAL)], "按哪一笔：实回 10 的治疗")
	t.eq(int(P.line(gr, E.A_FOUND).get("landed", -1)), 5, "发现：实际落下 5 层")
	t.eq(String(gr["account"]["end"].get("why", "")), C.E_FOUND, "收尾：满足")
	t.eq(gr["sig"], b["sig"], "伤害、治疗、出手一模一样")
	t.eq([gr["my_hp"], gr["foe_hp"]], [b["my_hp"], b["foe_hp"]], "双方生命一样（枯萎不是伤害）")

	var one := P.play("a1_one")
	t.eq(_healed(one["graft"]), _fp(1.0), "只缺 1：实回 1")
	t.eq([P.lines(one["graft"], E.A_GRAFT).size(), P.lines(one["graft"], E.A_SKIP).size()], [0, 1], "不转，说一次只得一层")
	t.eq(String(P.line(one["graft"], E.A_SKIP).get("why", "")), C.G_ONE, "原因：只有一层")
	t.eq(String(one["graft"]["account"]["end"].get("why", "")), C.E_ONE, "收尾：只有一层")
	t.eq(one["graft"]["renewal"], one["base"]["renewal"], "新生与原样相同")
	t.eq(one["graft"]["wither"], one["base"]["wither"], "没有多出枯萎")

	var full := P.play("a1_full")
	t.eq([_healed(full["graft"]), int(full["graft"]["fired"])], [0, 1], "已满：药照样用了，没有实回")
	t.eq(P.lines(full["graft"], E.A_GRAFT).size(), 0, "不转")
	t.eq(String(full["graft"]["account"]["end"].get("why", "")), C.E_FULL, "收尾：生命已满")

	var five := P.play("a1_five")
	var l5 := P.line(five["graft"], E.A_GRAFT)
	t.eq([int(l5.get("n", 0)), int(l5.get("keep", 0)), int(l5.get("move", 0)), int(l5.get("landed", 0))], [5, 3, 2, 2], "实际 5 层：留 3、转 2")
	t.eq([P.gained_at(five["graft"], "renewal", _fp(1.0)), P.gained_at(five["graft"], "wither", _fp(1.0))], [3, 2], "身上 3 层新生、敌方 2 层枯萎")

	var later := P.play("a1_later")
	var lg: Dictionary = later["graft"]
	t.eq(String(P.line(lg, E.A_SKIP).get("why", "")), C.G_ONE, "第一笔只得一层：不转")
	var ll := P.line(lg, E.A_GRAFT)
	t.eq([int(ll.get("t", -1)), int(ll.get("n", 0)), int(ll.get("keep", 0)), int(ll.get("move", 0))], [_fp(3.0), 10, 5, 5], "机会留着：3 秒那笔 10 层改 5 与 5")
	t.eq(String(lg["account"]["end"].get("why", "")), C.E_FOUND, "收尾：满足")


static func run_regen(t: TestCase) -> void:
	t.begin("P07-L2-05 · A1 持续回复：按每次结算的一笔计，第一笔够两层的才转；只缺 1、已满同药物")
	var ten := P.play("a1_ten", P.SEED, P.tune_of("a1_ten", P.SOURCE_REGEN, P.SIT_NONE))
	var b: Dictionary = ten["base"]
	var gr: Dictionary = ten["graft"]
	t.check((b["heals"] as Array).size() >= 2, "回复分几次结算")
	t.eq(_healed(gr), _healed(b), "实回总量两边一样")
	t.check((gr["heals"] as Array).all(func(h: Array) -> bool: return String(h[2]) == String(BattleEvent.REASON_REGEN)), "都是生命回复")
	var line := P.line(gr, E.A_GRAFT)
	var at := int(line.get("t", -1))
	var n := P.gained_at(b, "renewal", at)
	t.eq(String(line.get("reason", "")), String(BattleEvent.REASON_REGEN), "接枝的是一笔生命回复")
	t.check(n >= C.MIN_GAIN, "那一笔原样至少两层（%d）" % n)
	t.eq([int(line.get("n", 0)), int(line.get("keep", 0)), int(line.get("move", 0))], [n, C.split(n)["keep"], C.split(n)["move"]], "按那一笔拆：留 %d、转 %d" % [C.split(n)["keep"], C.split(n)["move"]])
	t.eq([P.gained_at(gr, "renewal", at), P.gained_at(gr, "wither", at)], [C.split(n)["keep"], C.split(n)["move"]], "身上留、敌方落")
	t.eq(_gains_after(gr, at), _gains_after(b, at), "之后每笔回复的新生与原样相同")
	t.eq(P.lines(gr, E.A_GRAFT).size(), 1, "只改一笔")
	t.eq(gr["sig"], b["sig"], "伤害、回复、出手一模一样")

	var one := P.play("a1_one", P.SEED, P.tune_of("a1_one", P.SOURCE_REGEN, P.SIT_NONE))
	t.eq([P.lines(one["graft"], E.A_GRAFT).size(), String(one["graft"]["account"]["end"].get("why", ""))], [0, C.E_ONE], "只缺 1：不转，收尾只有一层")
	var full := P.play("a1_full", P.SEED, P.tune_of("a1_full", P.SOURCE_REGEN, P.SIT_NONE))
	t.eq([_healed(full["graft"]), String(full["graft"]["account"]["end"].get("why", ""))], [0, C.E_FULL], "已满：不回，收尾生命已满")


static func run_situations(t: TestCase) -> void:
	t.begin("P07-L2-05 · 局面：护佑少换的护甲多挨的血、收割多出的枯萎提早收下")
	var guard := P.play("a1_ten", P.SEED, P.tune_of("a1_ten", P.SOURCE_POTION, P.SIT_GUARD))
	var b: Dictionary = guard["base"]
	var gr: Dictionary = guard["graft"]
	t.eq([b["guards"], gr["guards"]], [[[_fp(10.0), 10]], [[_fp(10.0), 5]]], "10 秒护佑：原样用 10 层、接枝用 5 层")
	t.eq([b["armor"], gr["armor"]], [[[_fp(10.0), _fp(5.0)]], [[_fp(10.0), _fp(2.5)]]], "护甲：5 对 2.5")
	t.eq(int(gr["lost"]) - int(b["lost"]), _fp(2.5), "11 秒那一击多挨 2.5")
	t.eq(_healed(gr), _healed(b), "治疗不变")

	var reap := P.play("a1_ten", P.SEED, P.tune_of("a1_ten", P.SOURCE_POTION, P.SIT_HARVEST))
	var rb: Dictionary = reap["base"]
	var rg: Dictionary = reap["graft"]
	t.eq(int(rg["reaped"]), _fp(10.0), "接枝：10 秒收下")
	t.check(int(rb["reaped"]) != _fp(10.0), "原样：10 秒收不下（%s）" % str(rb["reaped"]))
	t.eq(P.stacks_at(rg, "wither", _fp(10.0)) - P.stacks_at(rb, "wither", _fp(10.0)), 5, "到 10 秒多出 5 层枯萎")
	t.eq([rb["harvest"], rg["harvest"]], [[_fp(10.0), 50], [_fp(10.0), 52]], "收割量：原样 50、接枝 52")
	var shown: Array = rb["harvest_stacks"]
	t.check(not shown.is_empty() and int(shown[0][0]) == _fp(10.0) and int(shown[0][2]) == 50, "原样那一场显示的收割层数就是 50")
	t.eq(rg["harvest_stacks"], [], "接枝那一场当场收下，没有显示收割层数")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-L2-05 · A2：两次只改第一次；带轮回无递归；无护佑；目标不在场；战斗结束；免疫；重放")
	var twice := P.play("a2_twice")
	t.eq(P.lines(twice["graft"], E.A_GRAFT).size(), 1, "两次合格治疗：只改一次")
	t.eq(int(P.line(twice["graft"], E.A_GRAFT).get("t", -1)), _fp(1.0), "改的是第一次")
	t.eq([P.gained_at(twice["base"], "renewal", _fp(3.0)), P.gained_at(twice["graft"], "renewal", _fp(3.0))], [10, 10], "第二次原样 10 层")

	var cyc := P.play("a2_cycle")
	var cb: Dictionary = cyc["base"]
	var cg: Dictionary = cyc["graft"]
	t.check(_nature({"cycle": 1}).cycle_stacks > 0, "带轮回")
	t.eq(P.gained_at(cg, "renewal", _fp(1.0)), 5, "接枝后身上 5 层")
	var cyc_w := P.gained_at(cb, "wither", _fp(1.0))
	t.eq(P.gained_at(cg, "wither", _fp(1.0)), floori(5.0 / _nature({"cycle": 1}).cycle_every) * _nature({"cycle": 1}).cycle_stacks + 5,
		"敌方枯萎 = 留下 5 层的轮回 + 转去 5 层（原样轮回给 %d）" % cyc_w)
	t.eq(_gains_after(cg, _fp(1.0)), _gains_after(cb, _fp(1.0)), "转去的枯萎不经轮回换回新生：之后的新生与原样相同")
	t.eq([P.lines(cg, E.A_GRAFT).size(), P.lines(cg, E.A_UNDO).size()], [1, 0], "只转一次，没有退回")

	var ng := P.play("a2_no_guard")
	t.eq([ng["base"]["guards"], ng["graft"]["guards"]], [[], []], "无护佑：没有护佑")
	t.eq(String(ng["graft"]["account"]["end"].get("why", "")), C.E_FOUND, "照样满足")
	t.eq(ng["graft"]["sig"], ng["base"]["sig"], "其余一模一样（11 秒那一击两边一样）")

	var nt := P.play("a2_no_target")
	var ntg: Dictionary = nt["graft"]
	t.check(_healed(ntg) > 0, "吸血在敌人倒下那一击回了血")
	t.eq(String(P.line(ntg, E.A_SKIP).get("why", "")), C.G_NO_TARGET, "目标不在场：不转")
	t.eq(ntg["renewal"], nt["base"]["renewal"], "新生原样留下，不吞层")
	t.eq(ntg["wither"], nt["base"]["wither"], "敌方枯萎不变")
	t.eq(String(ntg["account"]["end"].get("why", "")), C.E_NO_TARGET, "收尾：没有目标")

	var en := P.play("a2_end")
	t.check(int(en["graft"]["end"]) < _fp(10.0), "护佑前战斗结束")
	t.eq(en["graft"]["guards"], [], "护佑没来得及")
	t.eq([String(en["graft"]["account"]["end"].get("why", "")), P.lines(en["graft"], E.A_END).size()], [C.E_FOUND, 1], "收尾照常一次：满足")

	var im := P.play("a2_immune")
	var isk := P.line(im["graft"], E.A_SKIP)
	t.eq([String(isk.get("why", "")), int(isk.get("n", 0)), int(isk.get("heal", 0))], [C.G_IMMUNE, 10, _fp(10.0)], "QA-Nature-Graft 免疫：这一笔 10 层不转，写明对手不吃")
	t.eq([P.lines(im["graft"], E.A_GRAFT).size(), P.lines(im["graft"], E.A_FOUND).size(), P.lines(im["graft"], E.A_NOT_TAKEN).size()], [0, 0, 0], "不转、不交发现")
	t.eq(im["graft"]["renewal"], im["base"]["renewal"], "新生原样留下 10 层，不吞层")
	t.eq(String(im["graft"]["account"]["end"].get("why", "")), C.E_IMMUNE, "收尾：对手不吃")
	t.eq(im["graft"]["wither"], [], "敌方身上没有枯萎")
	t.eq(im["graft"]["sig"], im["base"]["sig"], "其余一模一样")

	for sc in P.SCENES:
		var again := P.run(sc, P.MODE_GRAFT)
		var first := P.run(sc, P.MODE_GRAFT)
		t.eq([again["lines"], again["sig"], again["renewal"], again["wither"]], [first["lines"], first["sig"], first["renewal"], first["wither"]], "%s：重放一样" % sc)


static func run_status_lines(t: TestCase) -> void:
	t.begin("P07-L2-05 · 没有额外状态行：接枝只多一行落下的枯萎，新生只少不多，没有递归")
	var tunes := {}
	for sc in P.SCENES:
		tunes[sc] = {}
	for sc in P.A1_SCENES:
		tunes[sc + "/regen"] = P.tune_of(sc, P.SOURCE_REGEN, P.SIT_NONE)
		tunes[sc + "/guard"] = P.tune_of(sc, P.SOURCE_POTION, P.SIT_GUARD)
	for k in tunes:
		var sc := String(k).get_slice("/", 0)
		var r := P.play(sc, P.SEED, tunes[k])
		var b := _status_lines(r["base"])
		var g := _status_lines(r["graft"])
		var landed := int(P.line(r["graft"], E.A_GRAFT).get("landed", 0))
		var want := b.duplicate(true)
		if landed > 0:
			var w := "1:%s" % NatureCycle.WITHER
			var pair: Array = want.get(w, [0, 0])
			pair[0] += 1
			want[w] = pair
		t.eq(g, want, "%s：状态行 = 原样 + %d 行枯萎" % [k, 1 if landed > 0 else 0])
		t.eq([P.lines(r["graft"], E.A_GRAFT).size() <= 1, P.lines(r["graft"], E.A_UNDO).size()], [true, 0], "%s：最多转一次，没有退回" % k)
		t.eq(P.lines(r["graft"], E.A_END).size(), 1, "%s：收尾一次" % k)
		t.eq(r["base"]["lines"], [], "%s：原样没有接枝行" % k)


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-05 · 隔离：演练不动物品编号计数器、全局随机流、user:// 文件")
	var uid0 := ItemInstance._next_uid
	seed(20261216)
	var r0 := randi()
	seed(20261216)
	var files := _user_files()
	for sc in P.SCENES:
		P.play(sc)
	P.play("a1_ten", P.SEED, P.tune_of("a1_ten", P.SOURCE_REGEN, P.SIT_HARVEST))
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files, "user:// 下的文件不动")
