## MOD-352：战斗状态的层数均值与持续占比 —— 短日志测开局带层、同刻增减、清空后再施加、跨到终局、并存、无定义、没有有效时段；
## 核分类依据、分母、逐段面积、缺测与有效零值；真实战斗和 AssumptionStats 逐项一致，结果不写回原日志
extends RefCounted

const M := preload("res://core/run/calibration/mod_352/mod352_status_uptime.gd")
const TR := preload("res://tests/battle/test_battle_trace.gd")


static func _f(v: float) -> int:
	return StatMath.from_float(v)


static func _def(id: String, stackable: bool) -> BuffDef:
	var d := BuffDef.new()
	d.id = StringName(id)
	d.stackable = stackable
	return d


static func _st(t: float, side: int, id: String, stacks: int) -> BattleEvent:
	return BattleEvent.make(BattleEvent.STATUS_STACKED, _f(t), side, {"buff": id, "stacks": stacks, "delta": 1})


static func _un(t: float, side: int, id: String, stacks: int) -> BattleEvent:
	return BattleEvent.make(BattleEvent.STATUS_UNSTACKED, _f(t), side, {"buff": id, "stacks": stacks, "delta": -1})


static func _result(dur: float, events: Array, defs: Array = [], start: Array = [{}, {}]) -> BattleResult:
	var r := BattleResult.new()
	r.duration = _f(dur)
	r.initial = {"sides": [{"buffs": start[0], "resources": {}}, {"buffs": start[1], "resources": {}}]}
	for e in events:
		r.log.append(e)
	for d in defs:
		r.buffs[(d as BuffDef).id] = d
	return r


static func _segs(row: Dictionary) -> Array:
	return (row["segments"] as Array).map(func(s: Dictionary) -> Array: return [snappedf(float(s["from"]), 0.001), snappedf(float(s["to"]), 0.001), s["stacks"]])


static func _same(t: TestCase, r: BattleResult, tag: String) -> Dictionary:
	var before := M.log_print(r)
	var cmp := M.compare(r)
	t.eq(cmp["diffs"], [] as Array[String], "%s：和 AssumptionStats 一致" % tag)
	t.eq(M.log_print(r), before, "%s：原日志没被改" % tag)
	return cmp["mine"]


static func run_start_and_end(t: TestCase) -> void:
	t.begin("MOD-352 · 开局带层、跨到终局：逐段面积与分母")
	var r := _result(10.0, [_st(4.0, 1, "bleed", 3)], [_def("bleed", true)], [{}, {"bleed": 2}])
	var mine := _same(t, r, "开局带层")
	var row: Dictionary = M.spans(r, 1)["bleed"]
	t.eq(_segs(row), [[0.0, 4.0, 2], [4.0, 10.0, 3]], "开战 2 层到 4 秒，3 层到终局")
	t.eq([snappedf(float(row["area"]), 0.001), snappedf(float(row["present"]), 0.001), row["by"], row["start"]], [26.0, 10.0, M.BY_DEF, 2], "面积 26、在场 10 秒；按定义分类；开局 2 层")
	t.eq(snappedf(float(mine["assumed_stacks"]), 0.001), 2.6, "平均层数 26 / 10 = 2.6")
	t.eq(mine["persist_share"], M.UNKNOWN, "我方没有不可叠层状态：缺测（不是 0）")


static func run_same_instant_and_reapply(t: TestCase) -> void:
	t.begin("MOD-352 · 同刻增减、清空后再施加")
	var r := _result(6.0, [_st(1.0, 1, "poison", 2), _st(2.0, 1, "poison", 5), _un(2.0, 1, "poison", 2), _un(3.0, 1, "poison", 0), _st(5.0, 1, "poison", 1)],
		[_def("poison", true)])
	var mine := _same(t, r, "同刻增减")
	var row: Dictionary = M.spans(r, 1)["poison"]
	t.eq(_segs(row), [[1.0, 2.0, 2], [2.0, 3.0, 2], [5.0, 6.0, 1]], "2 秒同刻 5 层又回 2 层：零长那一下不算；清空到 5 秒再上 1 层")
	t.eq([snappedf(float(row["present"]), 0.001), snappedf(float(row["area"]), 0.001), row["peak"]], [3.0, 5.0, 5], "在场 3 秒、面积 5；最高记 5（同刻那一下）")
	t.eq(snappedf(float(mine["assumed_stacks"]), 0.001), snappedf(5.0 / 3.0, 0.001), "平均 5/3 层")


static func run_coexist_and_nodef(t: TestCase) -> void:
	t.begin("MOD-352 · 并存与无定义：分类依据、合并分母、我方占比按种类平均")
	var r := _result(10.0, [
		_st(0.0, 1, "bleed", 1), _st(5.0, 1, "bleed", 3),
		_st(2.0, 1, "rune", 2), _un(4.0, 1, "rune", 0),
		_st(0.0, 0, "guard", 1), _un(5.0, 0, "guard", 0),
		_st(2.0, 0, "focus", 1),
		_st(1.0, 0, "oldmark", 1), _un(3.0, 0, "oldmark", 0),
	], [_def("bleed", true), _def("guard", false), _def("focus", false)])
	var mine := _same(t, r, "并存")
	var foe := M.spans(r, 1)
	t.eq([foe["rune"]["by"], foe["rune"]["stackable"], foe["bleed"]["by"]], [M.BY_PEAK, true, M.BY_DEF], "rune 没定义、最高 2 → 算可叠层；bleed 按定义")
	t.eq([snappedf(float(mine["area"]), 0.001), snappedf(float(mine["present"]), 0.001)], [24.0, 12.0], "合并：bleed 5×1+5×3=20、rune 2×2=4；在场 10+2=12")
	t.eq(snappedf(float(mine["assumed_stacks"]), 0.001), 2.0, "平均 24 / 12 = 2")
	var me := M.spans(r, 0)
	t.eq([me["oldmark"]["by"], me["oldmark"]["stackable"]], [M.BY_PEAK, false], "oldmark 没定义、最高 1 → 不可叠层")
	t.eq((mine["persist_used"] as Array).size(), 3, "我方三种不可叠层都进分母")
	t.eq(snappedf(float(mine["persist_share"]), 0.001), snappedf((0.5 + 0.8 + 0.2) / 3.0, 0.001), "占比 (5+8+2)/10 按种类平均 = 0.5")


static func run_no_valid_span(t: TestCase) -> void:
	t.begin("MOD-352 · 没有有效时段、缺测与有效零值")
	var r := _result(5.0, [_st(2.0, 1, "bleed", 2), _un(2.0, 1, "bleed", 0), _st(3.0, 0, "guard", 0)], [_def("bleed", true), _def("guard", false)])
	var mine := _same(t, r, "同刻上下")
	t.eq([mine["assumed_stacks"], mine["persist_share"]], [M.UNKNOWN, M.UNKNOWN], "上过但没有一段有效时段：两个均值都是缺测")
	t.eq(mine["empty"], ["1:bleed", "0:guard"], "记在 empty 里，不进分母")
	var row := AssumptionStats.of(r)
	t.check(not row.has("assumed_stacks") and not row.has("persist_share"), "AssumptionStats 那边不写这两个键（不是写 0）")
	var zero := _result(0.0, [_st(0.0, 1, "bleed", 2)], [_def("bleed", true)])
	t.eq([M.rebuild(zero)["assumed_stacks"], M.rebuild(zero)["persist_share"]], [M.UNKNOWN, M.UNKNOWN], "时长 0：缺测")
	var brief := _result(10.0, [_st(9.99, 0, "guard", 1)], [_def("guard", false)])
	var bm := _same(t, brief, "有效小值")
	t.check(bm["persist_share"] is float and float(bm["persist_share"]) > 0.0 and float(bm["persist_share"]) < 0.01, "终局前 0.01 秒才上：有效小值 %s，不当缺测" % bm["persist_share"])


static func run_real(t: TestCase) -> void:
	t.begin("MOD-352 · 真实战斗：毒刀长剑短剑对小刀药膏，三个种子逐项一致，原日志不变")
	var db := TR._items()
	for s in [117, 352, 4242]:
		var pair := TR._pair(db)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		var res := BattleSim.run(pair[0], pair[1], rng, 60.0)
		var mine := _same(t, res, "种子 %d" % s)
		t.check(mine["assumed_stacks"] is float and (mine["stacks_used"] as Array).has("poison"), "种子 %d：对手身上的毒算进平均层数（%s）" % [s, mine["assumed_stacks"]])
		var ok := true
		for side in 2:
			var all := M.spans(res, side)
			for k in all:
				var last := -1.0
				for seg in all[k]["segments"]:
					if float(seg["from"]) < last or float(seg["to"]) <= float(seg["from"]) or int(seg["stacks"]) <= 0:
						ok = false
					last = float(seg["to"])
		t.check(ok, "种子 %d：每段都按时间排、长度大于 0、层数大于 0" % s)
