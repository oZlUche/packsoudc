## QA-Hunt-Split（验收 hunt-events，修复线）：演练的逐档明细用演练自己的键（[constant P07HuntSplitEffect.KEY]），
## 不发实战的「hunt_split」；改拆不再报副目标到第二档（不发「hunt_stage2」）；照原加深只记一次到档。
## 演练明细照本方机制计数、交给狩猎三阶的掉落偏向，也不会偏（演练不写掉落、发现、进度）；对照表的目标、前后值与原因照旧。
extends RefCounted

const H := preload("res://core/run/faith/p07_hunt_split.gd")
const P := preload("res://core/run/faith/p07_hunt_split_practice.gd")
const E := preload("res://core/run/faith/p07_hunt_split_effect.gd")

const LIVE_SPLIT := "hunt_split"


## 一场演练的原始战记（和 [method P07HuntSplitPractice.run] 同一套：同对手、同规则、同种子）
static func _log(scene: String, primary: StringName, secondary: StringName) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = P.SEED
	return BattleSim.run(P.me_spec(E.swap_into(P.hunt_rule(), primary, secondary)), P.foe_spec(scene), rng, P.SECONDS).log


## 本方机制次数，和 [method RunState.battle_summary] 记「mechanic」同一个口径
static func _tally(events: Array) -> Dictionary:
	var out := {}
	for raw in events:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("effect", "")) == SkillMomentum.MECHANIC:
			var k := String(e.payload.get("key", ""))
			out[k] = int(out.get(k, 0)) + int(e.payload.get("count", 1))
	return out


static func run_practice_keys(t: TestCase) -> void:
	t.begin("QA-Hunt-Split · 演练明细用演练自己的键；改拆不报副目标到第二档；照原只记一次；交给掉落偏向也不偏；对照表照旧")
	t.check(E.KEY != LIVE_SPLIT and not E.KEY.begins_with("hunt_stage"), "演练明细键不是实战的分标键或到档键（%s）" % E.KEY)
	var perk := HuntDismantlePerk.new()
	perk.part = 3
	var cases := [[P.SCENE_ARMORED, H.ARMOR, H.REGEN], [P.SCENE_ARMORED, H.REGEN, H.ARMOR], [P.SCENE_REGEN, H.REGEN, H.TEMPO],
		[P.SCENE_REGEN, H.TEMPO, H.REGEN], [P.SCENE_CLOSE, H.REGEN, H.TEMPO], [P.SCENE_SHORT, H.REGEN, H.TEMPO]]
	var replaced := 0
	for c in cases:
		var label := "%s %s→%s" % c
		var events := _log(c[0], c[1], c[2])
		var tally := _tally(events)
		var booked := P.run(c[0], c[1], c[2])
		var two: Array = (booked["stages"] as Array).filter(func(s) -> bool: return int((s as Dictionary)["stage"]) == 2)
		var switched := not two.is_empty() and String((two[0] as Dictionary)["kind"]) == H.D_REPLACE
		replaced += 1 if switched else 0
		t.eq(int(tally.get(LIVE_SPLIT, 0)), 0, label + " · 没有实战分标键")
		t.eq(int(tally.get(E.KEY, 0)), (booked["stages"] as Array).size(), label + " · 每档一条演练明细（%d）" % (booked["stages"] as Array).size())
		t.eq(int(tally.get("hunt_stage2", 0)), 1 if not two.is_empty() and not switched else 0,
			label + (" · 改拆：不报副目标到第二档" if switched else " · 到第二档的照原加深记一次，没到不记"))
		var ctx := LootContext.new()
		ctx.battle_notes = tally
		perk.modify_loot(ctx, &"battle")
		t.check(ctx.category_bias.is_empty() if switched or two.is_empty() else not ctx.category_bias.is_empty(),
			label + " · 演练明细交给掉落偏向：%s" % ("不偏" if switched or two.is_empty() else "照原加深那一记照常（共用规则本身）"))
		for raw in booked["stages"]:
			var s := raw as Dictionary
			t.check(s.has("target") and s.has("before") and s.has("after") and s.has("why") and String(s["target"]) != "", label + " · 第 %d 档对照：目标、前后值、原因都在" % int(s["stage"]))
	t.check(replaced > 0, "样例里确有改拆（%d 场）" % replaced)
