extends RefCounted

const Loadout := preload("res://core/battle/star_loadout.gd")
const Schedule := preload("res://core/battle/star_schedule.gd")
const Trial := preload("res://core/inventory/star_trial.gd")
const Scene := preload("res://ui/game/star_trial.tscn")


static func _events(fight: BattleResult, key: StringName, side: int) -> Array:
	return fight.log.filter(func(e): return e.name == key and e.side == side)


static func run_compiled(t: TestCase) -> void:
	t.begin("星轨编译实装与调度，确认邻接、规则隔离和首击")
	var db := ItemDatabase.new()
	db.load_dir()
	t.check(Loadout.compile_side(db, 2, &"knife", true, true, true) == null, "无效阵营")
	t.check(Loadout.compile_side(db, 0, &"salve", false, false, false) == null, "非武器")
	var plain := Loadout.compile_side(db, 0, &"shortsword", true, false, false)
	var boosted := Loadout.compile_side(db, 0, &"shortsword", true, true, true)
	var foe := Loadout.compile_side(db, 1, &"shortsword", false, false, false)
	var sword := plain.item_of(ItemInstance.PREVIEW_UID_BASE + 1)
	t.eq(sword.stats.total_of(BattleStats.DAMAGE), 8 * StatMath.ONE, "短剑基础")
	t.eq(boosted.item_of(sword.source_uid).stats.total_of(BattleStats.DAMAGE), 9 * StatMath.ONE, "横放邻接")
	var original := sword.rules[0].effects[0]
	var lines := [{"text":"CC","uids":[1,2]}, {"text":"DD","uids":[3,4]}, {"text":"AA","uids":[5,6]}]
	var hits := Trial.new().resolve(lines)
	var fight := Schedule.run(plain, foe, hits, 36, 48)
	t.eq(fight.initial.sides[0].resources.armor[0], 8, "开场护甲")
	var fires := _events(fight, BattleEvent.ITEM_FIRED, 0)
	t.check(fires.size() > 2, "多轮持续攻击")
	t.eq(fires[1].time - fires[0].time, StatMath.ONE, "短剑每秒")
	var strikes := _events(fight, BattleEvent.DAMAGE, 1)
	t.eq(strikes[0].get_int(&"raw"), StatMath.from_float(9.6), "蓄燃首击")
	t.eq(strikes[1].get_int(&"raw"), 8 * StatMath.ONE, "第二击恢复原值")
	var refunds := _events(fight, BattleEvent.RESOURCE_CHANGED, 0).filter(func(e): return e.get_name(&"reason") == &"star_refund")
	t.eq(refunds.size(), 1, "实付只返一次")
	t.check(sword.rules[0].effects[0] == original and original is DealDamage, "共享规则未改")
	var again := Schedule.run(plain, foe, hits, 36, 48)
	t.eq(again.to_dict(), fight.to_dict(), "同布局同种子可复现")
	var base := Schedule.run(plain, foe, [], 36, 48)
	t.eq(base.initial.sides[0].resources.armor[0], 0, "清空星轨不残留")
	t.check(fight.duration > 0 and fight.winner == 0, "开场甲和首击改变胜负")
	var rescue := Schedule.run(plain, foe, Trial.new().resolve([{"text":"BAB","uids":[1,2,3]}]), 36, 48)
	var heals := _events(rescue, BattleEvent.RESOURCE_CHANGED, 0).filter(func(e): return e.get_name(&"reason") == BattleEvent.REASON_HEAL)
	t.eq(heals.size(), 1, "硬撑自动触发一次")
	t.eq(heals[0].get_int(&"delta"), StatMath.from_float(9.6), "敌方第八击后回血")


static func frame_duel(t: TestCase, root: Window) -> void:
	t.begin("试摆桌选匕首并切换磨刀石")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.reset("ruler")
	var first: BattleResult = scene.battle(&"knife")
	var fires := _events(first, BattleEvent.ITEM_FIRED, 0)
	t.eq(fires[1].time - fires[0].time, StatMath.from_float(0.6), "匕首冷却")
	scene.stone_button.button_pressed = true
	scene.toggle_stone()
	var second: BattleResult = scene.battle(&"knife")
	t.check(scene.result.text.contains("剩余生命"), "结果显示")
	t.check(first.final != second.final or first.duration != second.duration, "邻接影响结算")
	scene.free()
