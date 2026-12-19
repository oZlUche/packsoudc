## MOD-353：处决武器的生命门槛与实际追加出手（[Mod353ExecutionCheck]）。
## 沿 ExecutionPhase.player / _fight 用同一对手、种子、时限再打一遍挂日志的，逐次核：出手前生命、普通伤害、判定时生命、门槛、追加、谁打死；
## 实战和不死木桩分开；开关两边胜负与时长都对上 ExecutionPhase._fight。只读，不调武器。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const C := preload("res://core/run/calibration/mod_353/mod353_execution_check.gd")

static var _items: ItemDatabase = null
static var _ctx: Dictionary = {}


static func _setup() -> void:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
		_ctx = C.context(_items)


static func _pair(target: StringName, tier: int, i: int, phase: float) -> Dictionary:
	_setup()
	var c := C.case_of(_ctx, 1, tier, i, target)
	if c.is_empty():
		return {}
	return C.pair(_items, c["content"], _ctx, phase, c["state"], c["s"], float(_ctx["time_limit"]), _ctx["overtime"])


## 每一行一致：门槛预测 = 实际过没过；比例 ≤ 29% 与门槛过一致；判定时生命 = 出手前 − 普通伤害
static func _rows_ok(t: TestCase, rows: Array, tag: String) -> void:
	var bad: Array = []
	for r in rows:
		if r["chain"] == C.NONE:
			continue
		var jh: Array = r["judge_hp"]
		if bool(r["gate"]) != (r["chain"] == C.FIRED):
			bad.append("门槛 %s" % r["t"])
		if bool(r["gate"]) != (float(r["judge_ratio"]) <= 0.29 + 1e-9):
			bad.append("比例 %s" % r["t"])
		if int(jh[0]) != maxi(0, int(r["hp_before"][0]) - int(r["main_damage"])):
			bad.append("生命 %s" % r["t"])
	t.eq(bad, [], tag + "：逐次一致（门槛 / 比例 / 判定时生命）")


static func run_real_phases(t: TestCase) -> void:
	t.begin("MOD-353 · 实战 cave_bear 档 1：满血一下打不进门槛、60% 一下进门槛由追加打死、29% 普通一下打死后照样判过")
	var full := _pair(&"cave_bear", 1, 0, 1.0)
	t.check(not full.is_empty(), "造得出对手")
	var r0: Dictionary = full["on"]["rows"][0]
	t.eq(r0["chain"], C.SKIPPED, "满血：第一下后对手还在门槛以上，处决没过")
	t.check(float(r0["judge_ratio"]) > 0.29, "满血：判定时比例 %.3f > 0.29" % float(r0["judge_ratio"]))
	t.eq(r0["killed_by"], C.NONE, "满血：第一下没打死")
	t.eq(r0["extra_damage"], 0, "没过就没有追加伤害")
	_rows_ok(t, full["on"]["rows"], "满血")
	var mid := _pair(&"cave_bear", 1, 0, 0.6)
	var r1: Dictionary = mid["on"]["rows"][0]
	t.eq(r1["chain"], C.FIRED, "60%：普通一下把对手打到门槛下，处决过")
	t.check(float(r1["judge_ratio"]) <= 0.29 and int(r1["judge_hp"][0]) > 0, "60%：判定时对手还活着且在门槛下")
	t.eq(r1["killed_by"], C.EXTRA, "60%：追加那一下打死")
	t.eq(r1["extra_damage"], int(r1["judge_hp"][0]), "追加伤害 = 判定时剩的生命（打死为止）")
	_rows_ok(t, mid["on"]["rows"], "60%")
	var low := _pair(&"cave_bear", 1, 0, 0.29)
	var r2: Dictionary = low["on"]["rows"][0]
	t.eq(r2["killed_by"], C.MAIN, "29%：普通一下已打死")
	t.eq(r2["chain"], C.FIRED, "29%：打死后处决那条照样判过（对手生命 0 ≤ 门槛）")
	t.eq(int(r2["judge_hp"][0]), 0, "判定时对手生命 0")
	t.eq(low["on"]["counts"]["fired_dead"], 1, "计入「打死后才判」")
	t.eq(r2["extra_damage"], 0, "追加打在尸体上不掉血")
	for p in [full, mid, low]:
		t.check(bool(p["on"]["agrees"]) and bool(p["off"]["agrees"]), "两边胜负与时长都对上 ExecutionPhase._fight")


static func run_switch_off(t: TestCase) -> void:
	t.begin("MOD-353 · 去掉处决：同一对手、种子，没有判定行；60% 开场有处决更快打死")
	var mid := _pair(&"cave_bear", 1, 0, 0.6)
	var off: Dictionary = mid["off"]
	t.eq(off["counts"][C.FIRED] + off["counts"][C.SKIPPED], 0, "去掉后一次也没判")
	t.eq(off["counts"][C.NONE], off["counts"]["main"], "每一下普通出手都记「没判」")
	t.eq(off["max_percent"], -1, "去掉后找不到门槛那条")
	t.eq(mid["on"]["max_percent"], 29, "有处决时门槛 29")
	t.eq([mid["on"]["win"], off["win"]], [1.0, 1.0], "两边都打死")
	t.check(float(mid["on"]["duration"]) < float(off["duration"]), "有处决 %.2f 秒 < 去掉 %.2f 秒" % [mid["on"]["duration"], off["duration"]])
	t.eq(off["rows"][0]["hp_before"], mid["on"]["rows"][0]["hp_before"], "第一下出手前生命两边一样（同一对手同一开场）")
	t.eq(off["rows"][0]["main_damage"], mid["on"]["rows"][0]["main_damage"], "第一下普通伤害两边一样")


## 手造对手：生命 1000、无护甲；普通一下 300 + 18 = 318
static func _target(hp: float) -> CombatantSpec:
	return H._spec(hp, [])


static func run_threshold_edges(t: TestCase) -> void:
	t.begin("MOD-353 · 门槛两侧：判定时正好 29% 过、高 1 点不过；门槛按整数交叉相乘")
	_setup()
	t.check(C.gate(290, 1000, 29), "290/1000 正好 29% 过")
	t.check(not C.gate(291, 1000, 29), "291/1000 不过")
	t.check(C.gate(0, 1000, 29), "0 过（打死后照样过）")
	var me := ExecutionPhase.player(_items, true)
	var at := C.run_spec(me, _target(1000.0), 0.608, 0, 1, 10.0, null)
	var r: Dictionary = at["rows"][0]
	t.eq(r["main_damage"], StatMath.from_float(318.0), "普通一下 318")
	t.eq(r["judge_hp"], [StatMath.from_float(290.0), StatMath.from_float(1000.0)], "608 − 318 = 290，正好 29%")
	t.eq([r["gate"], r["chain"], r["killed_by"]], [true, C.FIRED, C.EXTRA], "过，追加打死")
	var above := C.run_spec(ExecutionPhase.player(_items, true), _target(1000.0), 0.609, 0, 1, 10.0, null)
	var r2: Dictionary = above["rows"][0]
	t.eq(r2["judge_hp"][0], StatMath.from_float(291.0), "609 − 318 = 291")
	t.eq([r2["gate"], r2["chain"], r2["extra_damage"]], [false, C.SKIPPED, 0], "高 1 点不过、无追加")
	_rows_ok(t, above["rows"], "高 1 点")


static func run_timeout(t: TestCase) -> void:
	t.begin("MOD-353 · 超时：打不死的厚对手，时限内每下都没过门槛")
	_setup()
	var r := C.run_spec(ExecutionPhase.player(_items, true), _target(5000.0), 1.0, 0, 1, 25.0, null)
	# 打到时限没分胜负。BattleMetrics 按时长判超时 / 平局：最后一个事件在 24.8 秒，时长停在那，记作 draw（交件里报了）
	t.check(r["outcome"] in [BattleMetrics.TIMEOUT, BattleMetrics.DRAW], "时限内没分胜负（%s，%.1f 秒）" % [r["outcome"], r["duration"]])
	t.eq(r["win"], 0.0, "不算打死")
	t.eq(r["counts"]["main"], 2, "25 秒内出手两下（第二下等耐力回满 60）")
	t.eq([r["counts"][C.SKIPPED], r["counts"][C.FIRED], r["counts"]["mismatch"]], [2, 0, 0], "两下都没过")
	_rows_ok(t, r["rows"], "超时")


static func run_dummy(t: TestCase) -> void:
	t.begin("MOD-353 · 不死木桩和实战分开：木桩生命永远在高位，处决一次不过；木桩 DPS 开关一样")
	_setup()
	var w := PowerWeights.load_from()
	var r := C.run_spec(ExecutionPhase.player(_items, true), PowerBench._dummy(w.opponent_dps, 1.0), 1.0, 0, 1, w.horizon_sec, null)
	t.check(int(r["counts"]["main"]) > 0, "木桩上普通出手 %d 下" % r["counts"]["main"])
	t.eq([r["counts"][C.FIRED], r["counts"][C.SKIPPED]], [0, r["counts"]["main"]], "每下都判了、都没过")
	var dps := ExecutionPhase.dummy_dps(_items)
	t.eq(dps[0], dps[1], "木桩 DPS 有处决 = 去掉处决")


static func run_silent(t: TestCase) -> void:
	t.begin("MOD-353 · 电系对手：巨刃一下没出手（耐力不够），这场的「打死」来自衰竭；两边仍对上 _fight")
	var p := _pair(&"lightning_spirit", 0, 0, 0.6)
	t.check(not p.is_empty(), "造得出对手")
	t.eq(p["on"]["rows"], [], "没有普通出手")
	t.eq(p["on"]["win"], 1.0, "仍判打死")
	t.check(float(p["on"]["duration"]) > 60.0, "过了衰竭开始的 60 秒才倒（%.1f 秒）" % float(p["on"]["duration"]))
	t.eq(p["on"]["duration"], p["off"]["duration"], "开关两边一样")
	t.check(bool(p["on"]["agrees"]) and bool(p["off"]["agrees"]), "对上 _fight")


static func run_sample(t: TestCase) -> void:
	t.begin("MOD-353 · 小样本：档 3 前 6 种敌人 × 满血 / 60% / 29%，门槛预测与实际零不符，胜负时长全对上 _fight")
	_setup()
	var targets: Array = BalanceExperiment.coverage_targets(_ctx["pool"], _ctx["enemies"]).slice(0, 6)
	var n := 0
	var agree := 0
	var mismatch := 0
	var fired := 0
	var skipped := 0
	for target in targets:
		for phase in ExecutionPhase.PHASES:
			var p := _pair(target, 3, 0, phase)
			if p.is_empty():
				continue
			for side in ["on", "off"]:
				n += 1
				agree += 1 if p[side]["agrees"] else 0
				mismatch += int(p[side]["counts"]["mismatch"])
			fired += int(p["on"]["counts"][C.FIRED])
			skipped += int(p["on"]["counts"][C.SKIPPED])
	t.check(n >= 30, "场次 %d" % n)
	t.eq(agree, n, "全对上 _fight")
	t.eq(mismatch, 0, "零不符")
	t.check(fired > 0 and skipped > 0, "过 %d / 没过 %d 两种都出现" % [fired, skipped])
