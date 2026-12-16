## P07-L2-06 yield ([P07SkillYield], [P07SkillYieldCadence], [P07SkillYieldEffect], [P07SkillYieldPractice]) on the
## scheduler's own order, the skill god's real combo as [SkillMomentumPerk] compiles it and borrowed weapon numbers:
## the named yielder lets one turn go at an instant both are due on their own, it comes first, each could pay alone and
## not both, and nothing else is due; it starts its next cooldown as usual, pays nothing, fires nothing and is no stamina
## miss; the receiver pays and fires as always; once a fight; every other case leaves the fight exactly as it was; the
## item definitions, the uid counter, the global random stream and user:// stay put.
extends RefCounted

const C := preload("res://core/run/faith/p07_skill_yield.gd")
const K := preload("res://core/run/faith/p07_skill_yield_cadence.gd")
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


static func _u(r: Dictionary, short: String) -> int:
	return int((r["uids"] as Dictionary).get(short, 0))


## [uid, what, kind] at [param t] with the uids written as short names
static func _turns(r: Dictionary, t: int) -> Array:
	var names := {}
	for k in r["uids"]:
		names[int(r["uids"][k])] = String(k)
	var out := []
	for x in P.turns_at(r, t):
		out.append([String(names.get(int(x[0]), str(x[0]))), String(x[1]), String(x[2])])
	return out


static func _acts(r: Dictionary) -> Array:
	var out := []
	for l in r["lines"]:
		out.append(String((l as Dictionary).get("act", "")))
	return out


## A fight of your own: [param defs] placed in this order (uids from the practice base), the skill rule unless
## [param skill] is false, [param stamina] to start with; the trial names defs[y] → defs[r] (r < 0 = a uid that is not
## on the board). Returns the yield run's lines
static func _own_fight(defs: Array, stamina: float, y: int, r: int, skill: bool = true) -> Array[Dictionary]:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = P.UID_BASE
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var uids: Array[int] = []
	var x := 0
	for d in defs:
		var inst := ItemInstance.create(d as ItemDef)
		b.place(inst, Vector2i(x, 0), 0)
		uids.append(inst.uid)
		x += 1
	ItemInstance._next_uid = saved
	var base := CombatantBaseline.with_hp(P.ME_HP)
	base.base_stats[String(BattleStats.MAX_STAMINA)] = stamina
	base.base_stats[String(BattleStats.REGEN_STAMINA)] = 0.0
	var rules: Array[AbilityRule] = []
	if skill:
		rules.append(P.skill_rule({}))
	var spec := BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules)
	C.attach(spec, uids[y], uids[r] if r >= 0 else P.UID_BASE + 99)
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var res := BattleSim.run(spec, P.foe_spec(), rng, P.SECONDS)
	return C.lines_of(res.log)


static func run_rules(t: TestCase) -> void:
	t.begin("P07-L2-06 · 让手的纯规则：一刻的判断按先后排出原因；成对的前置条件；挂上只换让手方那条规则的冷却副本")
	var ok := {"together": true, "receiver_done": false, "third": false, "ny": 2, "nr": 5, "can_y": true, "can_r": true, "can_sum": false, "used": false}
	t.eq(C.instant_why(ok), C.R_OK, "同时就绪、各自付得起、合计付不起、没有第三件、本场没让过：让")
	var cases := [
		[{"together": false}, C.R_NOT_TOGETHER, "不同时就绪"],
		[{"receiver_done": true}, C.R_ORDER, "接手方这一刻已经先动过"],
		[{"third": true}, C.R_THIRD, "第三件同刻就绪"],
		[{"nr": 0}, C.R_ZERO, "接手方零消耗"],
		[{"ny": 0}, C.R_ZERO, "让手方零消耗"],
		[{"can_y": false}, C.R_SHORT_YIELDER, "让手方自己都付不起"],
		[{"can_r": false}, C.R_SHORT_RECEIVER, "接手方自己付不起"],
		[{"can_sum": true}, C.R_BOTH, "合计也付得起"],
		[{"used": true}, C.R_USED, "本场已让过"],
		[{"third": true, "can_r": false, "used": true}, C.R_THIRD, "第三件排在付费之前"],
		[{"can_y": false, "can_r": false}, C.R_SHORT_YIELDER, "两件都付不起：先说让手方"],
		[{"can_sum": true, "used": true}, C.R_BOTH, "合计付得起排在「已让过」之前"],
	]
	for c in cases:
		var info := ok.duplicate()
		info.merge(c[0] as Dictionary, true)
		t.eq(C.instant_why(info), c[1], String(c[2]))
	t.check(C.PAIR_REASONS.size() == 8 and C.INSTANT_REASONS.size() == 6, "前置 8 条、一刻 6 条原因")

	var plain := P.borrowed("knife", 2.0, 1.0)
	var mine := P.me("a1_five", P.MODE_YIELD)
	var spec := mine["spec"] as CombatantSpec
	var y_rules := spec.item_of(int(mine["yielder"])).rules
	var r_rules := spec.item_of(int(mine["receiver"])).rules
	t.check(y_rules.size() == 1 and y_rules[0].cadence is P07SkillYieldCadence, "让手方那条规则换成让手冷却")
	var cad := y_rules[0].cadence as P07SkillYieldCadence
	t.eq([cad.seconds, cad.use_haste, cad.receiver], [P.COOLDOWN, true, int(mine["receiver"])], "冷却秒数、吃急速照旧，记着接手方")
	t.check(r_rules.size() == 1 and not (r_rules[0].cadence is P07SkillYieldCadence) and r_rules[0].cadence is CooldownCadence, "接手方的规则不动")
	var y_def := spec.board.get_item(int(mine["yielder"])).def
	t.check(not (y_def.combat.rules[0].cadence is P07SkillYieldCadence) and y_def.combat.rules[0].cadence is CooldownCadence, "让手方自己的定义不动（挂的是副本）")
	t.check(not (plain.combat.rules[0].cadence is P07SkillYieldCadence), "另借一份也是普通冷却")
	var ledgers := 0
	for r in spec.set_rules:
		if P07SkillYieldEffect.of(r) != null:
			ledgers += 1
	t.eq(ledgers, 1, "账目规则挂在整方规则里一条")
	t.check(C.is_yield_rule(y_rules[0]) and not C.is_yield_rule(r_rules[0]), "认得出哪条带让手")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-L2-06 · A1 借样费用 2、5，耐力 5：原顺序匕首出手、短剑缺耐断连；让手后只付 5、剩 0、连击接上；耐力 7、1、3 都不让")
	var five := P.play("a1_five")
	var b: Dictionary = five["base"]
	var y: Dictionary = five["yield"]
	var at := _fp(P.COOLDOWN)
	t.eq(_turns(b, at), [["knife", "fired", "auto"], ["sword", "skipped", "stamina"]], "原样：匕首先出手，短剑缺耐")
	t.eq([P.stamina_at(b, at), P.combo_at(b, at), b["resets"]], [_fp(3.0), 0, [[at, 1]]], "原样：剩 3，连击 1 层被断掉")
	t.eq(_turns(y, at), [["knife", "yield", ""], ["sword", "fired", "auto"]], "让手：匕首让出，短剑照常出手")
	t.eq(y["stamina"], [[at, -_fp(5.0), 0]], "让手：这一刻只付了短剑的 5，剩 0")
	t.eq([P.combo_at(y, at), y["resets"]], [1, []], "让手：连击 1 层，没有断连")
	var knife := _u(y, "knife")
	var fired_knife := 0
	var skipped_knife := 0
	for raw in y["log"]:
		var e := raw as BattleEvent
		if e.time == at and e.side == 0 and e.get_int(&"uid") == knife:
			if e.name == BattleEvent.ITEM_FIRED:
				fired_knife += 1
			elif e.name == BattleEvent.ITEM_SKIPPED:
				skipped_knife += 1
	t.eq([fired_knife, skipped_knife], [0, 0], "让手方这一刻没有出手行、也没有缺耐行")
	t.eq((y["ready"] as Dictionary).get(knife, []), (b["ready"] as Dictionary).get(knife, []), "让手方照常进入冷却：下一次就绪与原样同刻")
	t.eq(((y["ready"] as Dictionary).get(knife, []) as Array).front(), _fp(2.0), "下一次就绪在 2 秒")
	t.eq([int((y["dealt"] as Dictionary).get(knife, 0)), int((y["dealt"] as Dictionary).get(_u(y, "sword"), 0))], [0, _fp(8.0)], "让手：只有短剑的一击")
	t.eq(_acts(y), [C.A_OPEN, C.A_YIELD, C.A_FOUND, C.A_END], "行：开、让、发现、收尾")
	var yl := C.line_of(y["lines"], C.A_YIELD)
	t.eq([int(yl["t"]), int(yl["have"]), int(yl["ny"]), int(yl["nr"]), int(yl["next"])], [at, _fp(5.0), _fp(2.0), _fp(5.0), _fp(2.0)], "让手一行：有 5、匕首要 2、短剑要 5，匕首下一次 2 秒")
	var fl := C.line_of(y["lines"], C.A_FOUND)
	t.eq([int(fl["t"]), int(fl["paid"]), int(fl["left"])], [at, _fp(5.0), 0], "发现：接手方真付了 5、剩 0")
	t.eq([String(y["account"]["end_why"]), int(y["account"]["together"])], [String(C.E_FOUND), 1], "收尾：满足；同时就绪 1 次")
	t.eq(b["lines"], [], "原样没有让手行")

	for row in [["a1_seven", C.R_BOTH, "耐力 7：两件都付得起"], ["a1_one", C.R_SHORT_YIELDER, "耐力 1：匕首都付不起"], ["a1_three", C.R_SHORT_RECEIVER, "耐力 3：只够较便宜的一件"]]:
		var both := P.play(String(row[0]))
		var rr: Dictionary = both["yield"]
		t.eq(rr["sig"], both["base"]["sig"], "%s，不让：这一场与原样逐行一样" % row[2])
		t.eq(_acts(rr), [C.A_OPEN, C.A_PASS, C.A_END], "%s：开、不让、收尾" % row[2])
		t.eq([String(C.line_of(rr["lines"], C.A_PASS).get("why", "")), String(rr["account"]["end_why"])], [String(row[1]), String(row[1])], "%s：原因" % row[2])
		t.eq(int(rr["account"]["yield_at"]), -1, "%s：没有让手" % row[2])
	var seven := P.play("a1_seven")["base"] as Dictionary
	t.eq(_turns(seven, at), [["knife", "fired", "auto"], ["sword", "fired", "auto"]], "耐力 7：两件照常都出手")


static func run_order(t: TestCase) -> void:
	t.begin("P07-L2-06 · 换顺序：接手方排在前面就不让（整场关闭）；改由排前的短剑让给匕首，则匕首付 2、剩 3、连击接上")
	var at := _fp(P.COOLDOWN)
	var wrong := P.play("a1_five", P.SEED, P.tune_of("a1_five", P.ORDER_SWORD, "knife", P.CARD_NONE))
	t.eq(_turns(wrong["base"], at), [["sword", "fired", "auto"], ["knife", "skipped", "stamina"]], "短剑先放：原样短剑先出手、匕首缺耐")
	t.eq(_acts(wrong["yield"]), [C.A_CLOSED, C.A_END], "匕首让给短剑：关闭")
	t.eq(String(wrong["yield"]["account"]["closed"]), String(C.R_ORDER), "原因：接手方排在前面")
	t.eq(wrong["yield"]["sig"], wrong["base"]["sig"], "这一场与原样一样")
	var right := P.play("a1_five", P.SEED, P.tune_of("a1_five", P.ORDER_SWORD, "sword", P.CARD_NONE))
	var ry: Dictionary = right["yield"]
	t.eq(_turns(ry, at), [["sword", "yield", ""], ["knife", "fired", "auto"]], "短剑让给匕首：匕首出手")
	t.eq([P.stamina_at(ry, at), P.combo_at(ry, at), ry["resets"]], [_fp(3.0), 1, []], "付 2、剩 3、连击 1 层不断")
	t.eq([P.stamina_at(right["base"], at), P.combo_at(right["base"], at)], [0, 0], "原样：短剑付 5、剩 0，匕首缺耐断连")
	t.eq(String(ry["account"]["end_why"]), String(C.E_FOUND), "发现")


static func run_negatives(t: TestCase) -> void:
	t.begin("P07-L2-06 · 负例：第三件同刻就绪、差一个调度步、同一件、换了装备、零消耗、第二次机会都不让；不调齐时间、不改速度")
	var at := _fp(P.COOLDOWN)
	var third := P.play("a2_third")
	t.eq(String(third["yield"]["account"]["end_why"]), String(C.R_THIRD), "第三件同刻就绪：不让")
	t.eq(third["yield"]["sig"], third["base"]["sig"], "第三件：与原样一样")
	t.eq(_turns(third["base"], at), [["knife", "fired", "auto"], ["sword", "skipped", "stamina"], ["third", "fired", "auto"]], "第三件照原顺序出手")

	var step := P.play("a2_step")
	t.eq([String(step["yield"]["account"]["end_why"]), int(step["yield"]["account"]["together"])], [String(C.R_NOT_TOGETHER), 0], "差一个调度步：从未同时就绪")
	t.eq(step["yield"]["sig"], step["base"]["sig"], "差一个调度步：与原样一样")
	t.eq([_turns(step["yield"], at), _turns(step["yield"], at + 1)], [[["knife", "fired", "auto"]], [["sword", "skipped", "stamina"]]], "时间不调齐：匕首 1 秒、短剑晚一步")
	t.eq(step["yield"]["account"]["passes"], [], "没有同时就绪就没有「不让」行")

	var same := P.play("a2_same")
	t.eq([String(same["yield"]["account"]["closed"]), _acts(same["yield"])], [String(C.R_SAME), [C.A_CLOSED, C.A_END]], "同一件：关闭")
	t.eq(same["yield"]["sig"], same["base"]["sig"], "同一件：与原样一样")
	var swap := P.play("a2_swap")
	t.eq(String(swap["yield"]["account"]["closed"]), String(C.R_MISSING), "换了装备：指定的那件不在，关闭")
	t.check(_u(swap["yield"], "spare") != _u(swap["yield"], "sword") and _u(swap["yield"], "spare") > 0, "换上的是一件新的（编号不同）")
	t.eq(swap["yield"]["sig"], swap["base"]["sig"], "换了装备：与原样一样")
	var zero := P.play("a2_zero")
	t.eq(String(zero["yield"]["account"]["end_why"]), String(C.R_ZERO), "零消耗：不让")
	t.eq(zero["yield"]["sig"], zero["base"]["sig"], "零消耗：与原样一样")

	var second := P.play("a2_second")
	var sy: Dictionary = second["yield"]
	t.eq([int(sy["account"]["yield_at"]), sy["account"]["passes"], int(sy["account"]["together"])], [at, [[_fp(2.0), String(C.R_USED)]], 2], "第二次同时就绪：本场已让过，不再让")
	t.eq(_turns(sy, _fp(2.0)), [["knife", "fired", "auto"], ["sword", "skipped", "stamina"]], "第二次照原逻辑：匕首出手、短剑缺耐")
	t.eq(sy["resets"], [[_fp(2.0), 2]], "第二次照原逻辑断连")

	var lines := _own_fight([P.borrowed("knife", 2.0, 1.0), P.borrowed("sword", 5.0, 1.0)], 5.0, 0, 1, false)
	t.eq(String(C.line_of(lines, C.A_CLOSED).get("why", "")), String(C.R_NO_SKILL), "没有技巧之神的连击：关闭")
	var potion := P.items().get_def(&"healing_draught")
	lines = _own_fight([P.borrowed("knife", 2.0, 1.0), potion], 5.0, 0, 1)
	t.eq(String(C.line_of(lines, C.A_CLOSED).get("why", "")), String(C.R_NOT_WEAPON), "接手方不是武器：关闭")
	lines = _own_fight([P.borrowed("knife", 2.0, 1.0), P.borrowed("sword", 5.0, 1.0)], 5.0, 0, -1)
	t.eq(String(C.line_of(lines, C.A_CLOSED).get("why", "")), String(C.R_MISSING), "接手方不在这一方：关闭")
	var counted := P.borrowed("sword", 5.0, 1.0)
	var uses := UsesCost.new()
	uses.max_uses = 3
	counted.combat.rules[0].costs.append(uses)
	lines = _own_fight([P.borrowed("knife", 2.0, 1.0), counted], 5.0, 0, 1)
	t.eq(String(C.line_of(lines, C.A_CLOSED).get("why", "")), String(C.R_NOT_PLAIN), "接手方还耗次数：只比耐力，关闭")


static func run_kinds(t: TestCase) -> void:
	t.begin("P07-L2-06 · 只有到点的自主出手能让：调用、额外、连带的询问照常放行；没开对子不让")
	var mine := P.me("a1_five", P.MODE_YIELD)
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	var ctx := BattleContext.create(CombatantRuntime.from_spec(mine["spec"], 0), CombatantRuntime.from_spec(P.foe_spec(), 1), rng)
	var owner := ctx.sides[0] as CombatantRuntime
	var y := C.own_rule(owner, int(mine["yielder"]))
	var r := C.own_rule(owner, int(mine["receiver"]))
	t.check(y != null and r != null, "两条自主规则都在")
	var at := int(y.state.get(CooldownCadence.READY_AT, -1))
	t.eq([at, int(r.state.get(CooldownCadence.READY_AT, -1))], [_fp(P.COOLDOWN), _fp(P.COOLDOWN)], "开战排好的就绪：同在 1 秒")
	t.check(r.order > y.order, "原顺序：让手方在前")
	ctx.now = at
	var cad := y.rule.cadence as P07SkillYieldCadence
	var rc := RuleContext.create(ctx, owner, y)
	rc.kind = RuleEngine.KIND_AUTO
	t.check(cad.can_fire(rc, at), "对子还没开（开战前）：照常放行")
	y.state[K.OPEN] = true
	for kind in [RuleEngine.KIND_CALL, RuleEngine.KIND_EXTRA, RuleEngine.KIND_CHAIN, RuleEngine.KIND_ENCHANT]:
		rc.kind = kind
		t.check(cad.can_fire(rc, at), "%s：照常放行" % kind)
	t.check(not y.state.has(K.ARMED) and not y.state.has(K.TOGETHER), "放行的询问不留记号")
	rc.kind = RuleEngine.KIND_AUTO
	t.check(not cad.can_fire(rc, at), "到点的自主出手：这一次让")
	t.eq([int(y.state.get(K.ARMED, -1)), int(y.state.get(CooldownCadence.READY_AT, -1))], [at, at], "只记下这一刻要让；冷却还没动")
	var next := cad.next_time(rc, at)
	t.eq([next, int(y.state.get(K.USED, -1)), y.state.has(K.ARMED)], [_fp(2.0), at, false], "重新排队时照常进入冷却：下一次 2 秒，记为已让")
	t.eq(cad.next_time(rc, at), _fp(2.0), "再问一次排队时刻：不再动")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-06 · 隔离：预览与让手不改原顺序、计次和定义；不动物品编号计数器、全局随机流、user:// 文件")
	var uid0 := ItemInstance._next_uid
	seed(20261216)
	var r0 := randi()
	seed(20261216)
	var files := _user_files()
	var knife := P.items().get_def(&"knife")
	var cad0 := knife.combat.rules[0].cadence
	var fresh := P.run("a1_five", P.MODE_BASE)
	var preview := P.play("a2_preview")
	t.eq(preview["base"]["sig"], fresh["sig"], "先跑一遍让手再跑原样：原样逐行不变")
	t.eq(preview["base"]["order"], fresh["order"], "原顺序不变")
	t.eq(int(preview["yield"]["account"]["yield_at"]), _fp(P.COOLDOWN), "预览之后的让手照样只让一次")
	for sc in P.SCENES:
		P.play(sc)
	t.check(knife.combat.rules[0].cadence == cad0 and not (cad0 is P07SkillYieldCadence), "真匕首的定义不动")
	t.eq((cad0 as CooldownCadence).seconds, 0.6, "真匕首冷却仍是 0.6 秒")
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files, "user:// 下的文件不动")
