## QA-Faithless-Scout (L1-07 hide, first HP loss): the hide ledger keeps three "first" records apart. first_hit is the foe's
## first direct hit (kept even when armor or block took all of it), first_ward is the segment Hiding Place absorbed (kept
## even when it absorbed the whole segment and nothing was lost), first_hp is the first segment that really took HP (any
## source). Same-instant segments keep their log order (seq). Before the fix first_hp was the warded segment with 0 lost
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const P := preload("res://tests/battle/test_damage_pipeline.gd")


static func _fx(v: float) -> int:
	return StatMath.from_float(v)


## The player (side 0) with [param stats] and Hiding Place [param ward]; the foe is side 1. Hits are dealt by hand
static func _ctx(stats: Dictionary = {}, ward := 18.0) -> BattleContext:
	var ctx := H._battle(P._defender(stats), P._attacker(1.0))
	P._start(ctx)
	ctx.sides[0].hit_ward = _fx(ward)
	return ctx


## One segment on the player at [param sec] (route attack from the foe unless told)
static func _hit(ctx: BattleContext, sec: float, amount: float, route: int = DamagePacket.Route.ATTACK, from := 1) -> void:
	ctx.now = maxi(ctx.now, _fx(sec))
	DamageResolver.deal(ctx, ctx.sides[0], _fx(amount), DamageTypes.PHYSICAL, from, 9, route)


static func _ledger(ctx: BattleContext) -> Dictionary:
	var res := BattleResult.new()
	for ev in ctx.log:
		res.log.append(ev)
	return P07AndreusScoutRun.ledger(res)


## [at, amount, warded] of a record, or [] for none
static func _brief(seg: Dictionary) -> Array:
	if seg.is_empty():
		return []
	return [int(seg["at"]), int(seg["amount"]), int(seg["warded"])]


static func run_whole_ward(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 账：第一下 11 整下被藏身抵掉（实扣 0）→ 首次抵消记它，首次掉血是后面真正扣血的那一下")
	DamageTypes.reset_to_builtins()
	var ctx := _ctx()
	_hit(ctx, 1.2, 11.0)
	_hit(ctx, 2.4, 11.0)
	var le := _ledger(ctx)
	t.eq(_brief(le["first_hit"]), [_fx(1.2), 0, _fx(11.0)], "对方第一下：1.2 秒，实扣 0，抵消 11")
	t.eq(_brief(le["first_ward"]), [_fx(1.2), 0, _fx(11.0)], "首次抵消：同一段")
	t.eq(_brief(le["first_hp"]), [_fx(2.4), _fx(11.0), 0], "首次掉血：2.4 秒那一下，实扣 11（不是 1.2 秒实扣 0 的那一下）")
	t.eq([int(le["hp_lost"]), int(le["warded"]), int(le["lost"])], [_fx(11.0), 0, 0], "整场实扣 11；没挂开战规则，抵消写在伤害事件里")


static func run_same_instant(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 账：同一刻三段 7（第一段整段抵掉）→ 三条都在 1.0 秒，按段序：抵消在前、掉血是第二段")
	DamageTypes.reset_to_builtins()
	var ctx := _ctx()
	_hit(ctx, 1.0, 7.0)
	_hit(ctx, 1.0, 7.0)
	_hit(ctx, 1.0, 7.0)
	var le := _ledger(ctx)
	var hit: Dictionary = le["first_hit"]
	var ward: Dictionary = le["first_ward"]
	var hp: Dictionary = le["first_hp"]
	t.eq([_brief(hit), _brief(ward), _brief(hp)], [[_fx(1.0), 0, _fx(7.0)], [_fx(1.0), 0, _fx(7.0)], [_fx(1.0), _fx(7.0), 0]], "同一刻：第一段抵掉 7，第二段实扣 7")
	t.eq([int(hit["seq"]) == int(ward["seq"]), int(hp["seq"]) > int(ward["seq"])], [true, true], "段序：首击就是抵消那段，首次掉血排在它后面")
	t.eq(int(le["hp_lost"]), _fx(14.0), "整场实扣 14")


static func run_full_block(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 账：第一下被护甲全挡（不用藏身）也记成首击；藏身留到第二下；首次掉血是第三下")
	DamageTypes.reset_to_builtins()
	var ctx := _ctx({"max_armor": 20.0})
	_hit(ctx, 1.0, 15.0)     # armor 20 → 5, nothing reaches HP
	_hit(ctx, 2.0, 20.0)     # armor 5 takes 5, 15 to HP, all warded
	_hit(ctx, 3.0, 9.0)
	var le := _ledger(ctx)
	var hit: Dictionary = le["first_hit"]
	t.eq([_brief(hit), int(hit["absorbed"])], [[_fx(1.0), 0, 0], _fx(15.0)], "首击：1.0 秒，护甲吸 15，实扣 0、没抵消")
	t.eq(_brief(le["first_ward"]), [_fx(2.0), 0, _fx(15.0)], "首次抵消：2.0 秒，抵 15")
	t.eq(_brief(le["first_hp"]), [_fx(3.0), _fx(9.0), 0], "首次掉血：3.0 秒，实扣 9")


static func run_other_source(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 账：首击前先吃了持续伤害 → 首次掉血按实扣记那一下（不是直接命中），藏身仍抵对方第一下")
	DamageTypes.reset_to_builtins()
	var ctx := _ctx()
	_hit(ctx, 0.5, 3.0, DamagePacket.Route.DOT, -1)
	_hit(ctx, 1.0, 20.0)
	var le := _ledger(ctx)
	var hp: Dictionary = le["first_hp"]
	t.eq([_brief(hp), bool(hp["direct"])], [[_fx(0.5), _fx(3.0), 0], false], "首次掉血：0.5 秒持续伤害 3")
	t.eq(_brief(le["first_hit"]), [_fx(1.0), _fx(2.0), _fx(18.0)], "首击：1.0 秒，20 抵 18 实扣 2")
	t.eq(_brief(le["first_ward"]), [_fx(1.0), _fx(2.0), _fx(18.0)], "首次抵消：同一段")


static func run_no_hide(t: TestCase) -> void:
	t.begin("QA-Faithless-Scout L1-07 · 账：没有藏身 → 没有首次抵消；首击与首次掉血是同一段")
	DamageTypes.reset_to_builtins()
	var ctx := _ctx({}, 0.0)
	_hit(ctx, 1.2, 11.0)
	var le := _ledger(ctx)
	t.eq([_brief(le["first_hit"]), _brief(le["first_ward"]), _brief(le["first_hp"])], [[_fx(1.2), _fx(11.0), 0], [], [_fx(1.2), _fx(11.0), 0]], "首击 = 首次掉血，没有抵消")
	t.eq(P07AndreusScoutRun.ledger(null)["first_hp"], {}, "没有战斗结果：空")
