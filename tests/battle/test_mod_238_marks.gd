## MOD-238 多种元素印并存时的反应选择与消耗（[Mod238Config] [Mod238Marks] [Mod238Run]），真实印状态与反应表、原 ApplyStatus / ReactionResolver：
## 同元素、异元素并列（按 ELEMENTS 顺序破平局）、来量高于 / 低于旧印、带保底；纯元素伤害不盖印；
## 核每次 N、实际扣层与余量，余量不再触发第二次；固定对手交换两件施印先后的实战；关记录结果不变。
extends RefCounted

const R := preload("res://tests/battle/test_reactions_175.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const S := preload("res://tests/battle/test_status_synergy.gd")


## 开好一场（不打），对手身上先挂 [param present]（[[id, 层, 保底], …]）
static func _foe(present: Array) -> BattleContext:
	var ctx := R._run([])
	for p in present:
		ctx.sides[1].apply_buff(R._b(String(p[0])), int(p[1]), ctx.now)
		if p.size() > 2:
			ctx.sides[1].find_buff(StringName(String(p[0]))).guard = int(p[2])
	return ctx


static func _obs(ctx: BattleContext, id: String, n: int, cfg: Mod238Config = null) -> Dictionary:
	return Mod238Marks.observe(ctx, ctx.sides[1], R._b(id), n, func() -> void: R._apply(id, n).apply(R._rc(ctx)), cfg)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-238 · 开关：缺省开，关 / 非布尔只停记录，未知键留着，存读")
	t.eq(Mod238Config.from({}).why(), "", "缺省开")
	t.eq(Mod238Config.from({"reaction.detail": false}).why(), "off", "关")
	t.eq(Mod238Config.from({"reaction.detail": "x"}).why(), "invalid", "非布尔")
	t.eq(Mod238Config.from({"a.b": 1}).unknown, {"a.b": 1}, "未知键留")
	t.eq(Mod238Run.restore(Mod238Run.save(Mod238Config.from({"reaction.detail": false}))).why(), "off", "存读")
	t.eq(Mod238Run.restore({}).why(), "", "旧档：开")


static func run_same(t: TestCase) -> void:
	t.begin("MOD-238 · 同元素：灼伤 2 再来 3 → 照常叠到 5，不反应")
	var ctx := _foe([["scorch", 2]])
	var o := _obs(ctx, "scorch", 3)
	t.eq(o["predict"]["kind"], Mod238Marks.K_STACK, "预测：照常叠")
	t.eq(o["reactions"], [], "实际没反应")
	t.eq(o["after"]["by_element"], {"fire": 5}, "火 5")
	t.eq(int(o["leftover_added"]), 3, "加 3")


static func run_low_high(t: TestCase) -> void:
	t.begin("MOD-238 · 来量低于 / 高于旧印：N = min；旧印扣 N、余量照常叠")
	# 来量高于旧印：寒冷 2，来灼伤 3 → N 2，寒冷清光，灼伤余 1
	var a := _foe([["chill", 2]])
	var o := _obs(a, "scorch", 3)
	t.eq([o["predict"]["kind"], o["predict"]["present"], int(o["predict"]["N"]), int(o["predict"]["leftover"])], [Mod238Marks.K_REACT, "ice", 2, 1], "预测：冰、N 2、余 1")
	t.eq(o["reactions"].size(), 1, "实际一次反应")
	t.eq(int(o["reactions"][0]["N"]), 2, "实际 N 2")
	t.eq(o["unstacked"], [{"buff": "chill", "delta": -2, "left": 0}], "寒冷实扣 2 剩 0")
	t.eq(int(o["leftover_added"]), 1, "余量灼伤 1 叠上")
	t.eq(int(o["after"]["by_element"].get("ice", 0)), 0, "冰清光")
	t.check(bool(o["once"]), "只反应一次")
	# 来量低于旧印：寒冷 5，来灼伤 2 → N 2，寒冷剩 3，灼伤余 0
	var b := _foe([["chill", 5]])
	var o2 := _obs(b, "scorch", 2)
	t.eq([int(o2["predict"]["N"]), int(o2["predict"]["leftover"])], [2, 0], "预测：N 2、余 0")
	t.eq(o2["unstacked"], [{"buff": "chill", "delta": -2, "left": 3}], "寒冷实扣 2 剩 3")
	t.eq(int(o2["after"]["by_element"].get("ice", 0)), 3, "冰剩 3")
	t.eq(int(o2["reactions"][0]["N"]), int(o2["predict"]["N"]), "预测 N = 实际 N")


static func run_tie(t: TestCase) -> void:
	t.begin("MOD-238 · 异元素并列：寒冷 3 + 麻痹 3，来中毒 2 → 平局按 ELEMENTS 顺序取冰；麻痹不动；余量不从麻痹再触发")
	var ctx := _foe([["chill", 3], ["numb", 3]])
	var o := _obs(ctx, "poison", 2)
	var p: Dictionary = o["predict"]
	t.eq(p["tied"], ["ice", "lightning"], "并列：冰、雷")
	t.eq(p["basis"], Mod238Marks.BASIS_ORDER, "依据：同层按元素顺序")
	t.eq(p["present"], "ice", "取冰")
	t.eq(o["reactions"].size(), 1, "实际一次")
	t.eq(o["reactions"][0]["elements"], ["ice", "poison"], "冰 × 毒")
	t.eq(int(o["after"]["by_element"].get("lightning", 0)), 3, "麻痹 3 不动")
	t.eq(int(o["leftover_added"]), 0, "余 0：中毒 2 来自凝毒的保底，不是余量")
	# 余量不再触发：寒冷 1 + 麻痹 1，来中毒 5 → 冰 N 1，余 4 层中毒照叠，不和麻痹再反应
	var c2 := _foe([["chill", 1], ["numb", 1]])
	var o2 := _obs(c2, "poison", 5)
	t.eq(o2["reactions"].size(), 1, "余量 4 层不再引发第二次")
	t.eq(int(o2["after"]["by_element"].get("lightning", 0)), 1, "麻痹 1 留着")
	t.eq(int(o2["predict"]["leftover"]), 4, "预测余 4")
	t.check(int(o2["after"]["by_element"].get("poison", 0)) >= 4, "中毒至少 4（%s）" % [o2["after"]["by_element"]])
	# 层数最多：寒冷 1 + 麻痹 4 → 取雷
	var c3 := _foe([["chill", 1], ["numb", 4]])
	var p3 := Mod238Marks.predict(c3, c3.sides[1], R._b("scorch"), 2)
	t.eq([p3["present"], p3["basis"]], ["lightning", Mod238Marks.BASIS_MOST], "层数多的雷")


static func run_guard(t: TestCase) -> void:
	t.begin("MOD-238 · 带保底：中毒 5（保底 3），来灼伤 5 → N 按 5 算，实扣 2，剩 3")
	var ctx := _foe([["poison", 5, 3]])
	var o := _obs(ctx, "scorch", 5)
	var p: Dictionary = o["predict"]
	t.eq(int(p["N"]), 5, "预测 N 5（保底的层也算）")
	t.eq(p["deduct"], [{"buff": "poison", "counted": 5, "actual": 2, "guard": 3}], "计入 5、实扣 2")
	t.eq(int(o["reactions"][0]["N"]), 5, "实际 N 5")
	t.eq(o["unstacked"], [{"buff": "poison", "delta": -2, "left": 3}], "实际扣 2 剩 3")
	t.eq(int(p["leftover"]), 0, "余 0")
	t.eq(int(o["leftover_added"]), 0, "这次施加不再加层（之后的灼伤来自爆燃效果）")


static func run_pure_damage(t: TestCase) -> void:
	t.begin("MOD-238 · 纯元素伤害不施印：寒冷 2 上打 5 点火焰伤害 → 不反应、印不变；不是印的状态不问反应")
	var ctx := _foe([["chill", 2]])
	var before := Mod238Marks.marks(ctx.sides[1])
	var from := ctx.log.size()
	R._hit(DamageTypes.FIRE, 5.0).apply(R._rc(ctx))
	var reacted := 0
	for i in range(from, ctx.log.size()):
		if (ctx.log[i] as BattleEvent).name == BattleEvent.EFFECT_RESOLVED and String((ctx.log[i] as BattleEvent).payload.get("effect", "")) == "reaction":
			reacted += 1
	t.eq(reacted, 0, "没反应")
	t.eq(Mod238Marks.marks(ctx.sides[1]), before, "印不变")
	var plain := S._buff("plain_probe")
	t.eq(Mod238Marks.predict(ctx, ctx.sides[1], plain, 2)["kind"], Mod238Marks.K_NOT_MARK, "不带元素：not_mark")
	ctx.reacting = 1
	t.eq(Mod238Marks.predict(ctx, ctx.sides[1], R._b("scorch"), 2)["kind"], Mod238Marks.K_REACTING, "反应中：不再反应")
	ctx.reacting = 0


static func run_off(t: TestCase) -> void:
	t.begin("MOD-238 · 关记录：返回空，施加、反应、扣层与开着时逐项相同")
	var on := _foe([["chill", 3], ["numb", 3]])
	_obs(on, "poison", 2)
	var off := _foe([["chill", 3], ["numb", 3]])
	t.eq(_obs(off, "poison", 2, Mod238Config.from({"reaction.detail": false})), {}, "关：不记")
	t.eq(Mod238Marks.marks(off.sides[1]), Mod238Marks.marks(on.sides[1]), "印相同")
	t.eq(ReactionResolver.reactions_in(off.log), ReactionResolver.reactions_in(on.log), "反应相同")
	t.eq(S._hp(off, 1), S._hp(on, 1), "生命相同")
	var bad := _foe([["chill", 3]])
	t.eq(_obs(bad, "scorch", 1, Mod238Config.from({"reaction.detail": 1})), {}, "非布尔：不记")


## 固定对手，两件开战施印：[a, b] 按 uid 先后（编译顺序）
static func _duel(first: Array, second: Array) -> BattleContext:
	var r1 := S._opener([R._apply(String(first[0]), int(first[1]))])
	var r2 := S._opener([R._apply(String(second[0]), int(second[1]))])
	var ctx := H._battle(H._spec(100.0, [H._compiled(1, "a", {}, [r1]), H._compiled(2, "b", {}, [r2])]),
		H._spec(100.0, [H._compiled(9, "foe", {}, [])]))
	S._start(ctx)
	return ctx


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-238 · 交换两件施印先后（固定对手）：先灼伤 3 后寒冷 2 → 火在先、N 2、火剩 1；反过来 → 冰在先、N 2、冰清光、灼伤余 1")
	var a := _duel(["scorch", 3], ["chill", 2])
	var ra := Mod238Marks.from_log(a)
	t.eq(ra.size(), 1, "先火：一次反应")
	t.eq([ra[0]["present"], ra[0]["incoming"], int(ra[0]["N"])], ["fire", "ice", 2], "火在先、冰来、N 2")
	t.eq(ra[0]["unstacked"], [{"buff": "scorch", "delta": -2, "left": 1}], "灼伤实扣 2 剩 1")
	var b := _duel(["chill", 2], ["scorch", 3])
	var rb := Mod238Marks.from_log(b)
	t.eq(rb.size(), 1, "先冰：一次反应")
	t.eq([rb[0]["present"], rb[0]["incoming"], int(rb[0]["N"])], ["ice", "fire", 2], "冰在先、火来、N 2")
	t.eq(rb[0]["unstacked"], [{"buff": "chill", "delta": -2, "left": 0}], "寒冷实扣 2 剩 0")
	t.eq(String(ra[0]["reaction"]), String(rb[0]["reaction"]), "同一种反应")
	t.check(a.sides[1].stacks_of(&"scorch") >= 1 and b.sides[1].stacks_of(&"scorch") >= 1, "两边都还有灼伤（先火剩 1 / 先冰余量 1）")
	t.eq(a.sides[1].stacks_of(&"chill"), 0, "先火：寒冷全吃掉（来 2、N 2、余 0）")
