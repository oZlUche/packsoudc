## MOD-344：战斗低血持续时间与首个资源不足时刻 —— 构造日志覆盖跨阈值再回复、同刻多次变化、低血到终局、缺生命事件、零上限、
## 没有跳过、首刻跳过；真实对战双方逐项和 BattleMetrics.of 对账；未知与零分开
extends RefCounted

const M := preload("res://core/run/calibration/mod_344/mod344_low_health.gd")
const TR := preload("res://tests/battle/test_battle_trace.gd")


static func _f(v: float) -> int:
	return StatMath.from_float(v)


static func _hp(t: float, side: int, cur: float, mx: float = 100.0) -> BattleEvent:
	return BattleEvent.make(BattleEvent.RESOURCE_CHANGED, _f(t), side, {"key": "hp", "current": _f(cur), "max": _f(mx)})


static func _result(dur: float, events: Array, final_hp: Array = []) -> BattleResult:
	var r := BattleResult.new()
	r.winner = -1
	r.duration = _f(dur)
	for e in events:
		r.log.append(e)
	if not final_hp.is_empty():
		r.final = {"sides": [{"resources": {"hp": final_hp[0]}}, {"resources": {"hp": final_hp[1]}}]}
	return r


static func _segs(side: Dictionary) -> Array:
	return (side["segments"] as Array).map(func(s: Dictionary) -> Array: return [snappedf(float(s["from"]), 0.001), snappedf(float(s["to"]), 0.001), s["open"]])


static func _agree(t: TestCase, r: BattleResult, tag: String) -> Array[Dictionary]:
	var mine := M.rebuild(r)
	var cmp := M.compare(mine, BattleMetrics.of(r, r.duration_sec()))
	t.eq(cmp["diffs"], [] as Array[String], "%s：和 BattleMetrics 逐项一致" % tag)
	return mine


static func run_cross_and_recover(t: TestCase) -> void:
	t.begin("MOD-344 · 构造日志：跨阈值再回复、两段低血、同刻多次变化")
	var r := _result(10.0, [_hp(1.0, 0, 50.0), _hp(2.0, 0, 20.0), _hp(4.0, 0, 40.0), _hp(5.0, 0, 10.0), _hp(5.0, 0, 35.0),
		_hp(6.0, 0, 25.0), _hp(8.0, 0, 30.0)], [[_f(30.0), _f(100.0)], [_f(100.0), _f(100.0)]])
	var mine := _agree(t, r, "跨阈值")
	var me := mine[0]
	t.eq(_segs(me), [[2.0, 4.0, false], [5.0, 5.0, false], [6.0, 8.0, false]], "三段：2～4、5 秒同刻进出（零长）、6～8；30% 正好不算低")
	t.eq([snappedf(float(me["low_time"]), 0.001), snappedf(float(me["first_low"]), 0.001), snappedf(float(me["min_hp"]), 0.001)], [4.0, 2.0, 0.1], "累计 4 秒、首次 2 秒、最低 10%（同刻那一下也算）")
	t.eq([me["low_at_end"], M.end_agrees(me)], [false, true], "终局不在低血，和快照 30% 一致")
	t.eq([mine[1]["low_time"], mine[1]["first_low"], mine[1]["min_hp"]], [M.UNKNOWN, M.UNKNOWN, M.UNKNOWN], "对面没有生命事件：三项都是未知")
	t.eq(M.compare(mine, BattleMetrics.of(r, 10.0))["known"], ["1:low_time_unknown"] as Array[String], "已知差别：对面低血时间我写未知、BattleMetrics 写 0")


static func run_low_to_end(t: TestCase) -> void:
	t.begin("MOD-344 · 构造日志：低血到终局、零上限")
	var r := _result(9.0, [_hp(3.0, 1, 20.0), _hp(6.0, 1, 0.0, 0.0)], [[_f(100.0), _f(100.0)], [_f(0.0), _f(0.0)]])
	var mine := _agree(t, r, "低血到终局")
	var foe := mine[1]
	t.eq(_segs(foe), [[3.0, 9.0, true]], "一段从 3 秒开到终局")
	t.eq([snappedf(float(foe["low_time"]), 0.001), foe["min_hp"], foe["zero_max"], foe["hp_end"], M.end_agrees(foe)], [6.0, 0.0, 1, 0.0, true], "零上限：比例 0、计一次；终局 0，和开着的那段一致")


static func run_no_hp_events(t: TestCase) -> void:
	t.begin("MOD-344 · 构造日志：缺生命事件、没有跳过、没打出伤害（未知和没有分开）")
	var r := _result(5.0, [])
	var mine := _agree(t, r, "空日志")
	t.eq([mine[0]["low_time"], mine[0]["min_hp"], mine[0]["hp_end"]], [M.UNKNOWN, M.UNKNOWN, M.UNKNOWN], "没有生命事件、没有快照：未知")
	t.eq([mine[0]["first_damage"], mine[0]["first_skip"], mine[0]["first_short"], mine[0]["skips"]], [M.NONE, M.NONE, M.NONE, 0], "没打出伤害、没有跳过：写「没有」，次数 0")
	t.eq(M.end_agrees(mine[0]), null, "量不出来的不判终局一致")
	var calm := _result(5.0, [_hp(1.0, 0, 80.0)])
	var cm := _agree(t, calm, "有生命事件没低过")
	t.eq([cm[0]["low_time"], cm[0]["first_low"], snappedf(float(cm[0]["min_hp"]), 0.001)], [0.0, M.NONE, 0.8], "量得出、没低过：低血时间 0、首次低血「没有」")


static func run_skips(t: TestCase) -> void:
	t.begin("MOD-344 · 构造日志：首刻跳过、资源不足与其他原因分开、首次伤害（取消的不算）")
	var r := _result(5.0, [
		BattleEvent.make(BattleEvent.ITEM_SKIPPED, 0, 0, {"uid": 3, "ready_at": _f(1.0)}),
		BattleEvent.make(BattleEvent.ITEM_SKIPPED, _f(1.0), 0, {"uid": 3, "ready_at": _f(2.0), RuleEngine.SHORT: "stamina"}),
		BattleEvent.make(BattleEvent.ITEM_SKIPPED, _f(2.0), 0, {"uid": 4, "ready_at": _f(3.0), RuleEngine.SHORT: "mana"}),
		BattleEvent.make(BattleEvent.DAMAGE, _f(0.5), 1, {"amount": -_f(5.0), "source_side": 0, "uid": 3, "cancelled": true}),
		BattleEvent.make(BattleEvent.DAMAGE, _f(1.5), 1, {"amount": -_f(5.0), "source_side": 0, "uid": 3}),
	])
	var mine := _agree(t, r, "跳过")
	var me := mine[0]
	t.eq([me["first_skip"], me["skips"]], [0.0, 3], "首刻（0 秒）就跳过，一共 3 次")
	t.eq([me["first_short"], me["first_short_key"], me["short_skips"]], [1.0, "stamina", 2], "首次资源不足 1 秒、缺耐力；资源不足 2 次（0 秒那次不是缺资源）")
	t.eq([me["first_damage"], mine[1]["first_damage"]], [1.5, M.NONE], "首伤 1.5 秒（0.5 秒那下被取消）；对面没打出伤害")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-344 · 真实对战：毒刀长剑短剑对小刀药膏（耐力见底），三个种子双方逐项和 BattleMetrics 对账")
	var db := TR._items()
	for s in [117, 344, 4242]:
		var pair := TR._pair(db)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var res := BattleSim.run(pair[0], pair[1], rng, 60.0)
		var mine := _agree(t, res, "种子 %d" % s)
		t.check(int(mine[0]["short_skips"]) > 0 and mine[0]["first_short_key"] == "stamina", "种子 %d：我方耐力见底跳过（首次 %s 秒）" % [s, mine[0]["first_short"]])
		var ends: Array = [M.end_agrees(mine[0]), M.end_agrees(mine[1])]
		t.check(not ends.has(false), "种子 %d：终局快照和最后一段一致（%s）" % [s, ends])
		var segs_ok := true
		for side in mine:
			var last := -1.0
			for seg in side["segments"]:
				if float(seg["from"]) < last or float(seg["to"]) < float(seg["from"]):
					segs_ok = false
				last = float(seg["to"])
		t.check(segs_ok, "种子 %d：分段按时间排、不倒退" % s)
