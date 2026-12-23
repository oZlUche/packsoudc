## P07-L2-01 hunt split ([P07HuntSplit], [P07HuntSplitEffect], [P07HuntSplitPractice]) on the real hunt perk, items
## and battle rules: the numbers come from the real data; what counts as a point is the dismantle's own test (DOT,
## extra hits, cancelled, zero damage, too soon, the foe's own hits give none; exactly the gap counts); a split sends
## the second stage's share to the secondary's first stage and never also deepens the primary; a secondary gone by the
## second stage gives the original increment; a stage that takes nothing is not a discovery; no stage comes from
## nothing, repeated points or a replayed list; the practice effect without a secondary is the shared rule itself; the
## judgement agrees with the real fights; the uid counter, the global random stream and user:// stay as they were.
extends RefCounted

const H := preload("res://core/run/faith/p07_hunt_split.gd")
const P := preload("res://core/run/faith/p07_hunt_split_practice.gd")
const E := preload("res://core/run/faith/p07_hunt_split_effect.gd")


## A hit by side 0 on side 1 at [param sec] seconds
static func _hit(sec_fp: int, amount: int = 6, route: int = DamagePacket.Route.ATTACK, uid: int = 1, from: int = 0, on: int = 1, cancelled: bool = false) -> Dictionary:
	return {"t": sec_fp, "from": from, "on": on, "uid": uid, "route": route, "cancelled": cancelled, "amount": amount}


## [param n] effective hits, [param step_fp] apart
static func _hits(n: int, step_fp: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(_hit(i * step_fp))
	return out


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## The A1 foe: armour max 100, full, regen 10 a second, one rule (a weapon)
static func _a1() -> Dictionary:
	return {"armor_max": _fp(100.0), "armor": _fp(100.0), "regen": _fp(10.0), "rules": 1, "slow": 0, "vuln": 0, "dead": false}


## The cut a percent of [param base] makes, as [method HuntDismantle._reach] computes it
static func _cut(base: int, percent: int) -> int:
	return StatMath.mul(base, StatMath.from_percent(percent))


## The flat regen loss of [param percent] on [param regen], as [method HuntDismantle._reach] computes it
static func _regen_loss(regen: int, percent: int) -> int:
	return StatMath.from_float(maxi(1, ceili(StatMath.to_float(StatMath.mul(regen, StatMath.from_percent(percent))))))


static func _stacks(axis: StringName, percent: int) -> int:
	var step := float(StatAxes.info(axis).get("step", 1.0))
	return maxi(1, roundi(float(percent) / step))


static func _stage(j: Dictionary, i: int) -> Dictionary:
	var stages: Array = j["stages"]
	return stages[i] if i < stages.size() else {}


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_numbers(t: TestCase) -> void:
	t.begin("P07-L2-01 · 数字取自真实狩猎恩赐（hunt 第 0 部分）与它编出的规则")
	var perk := H.hunt_perk()
	t.check(perk != null and perk.part == 0, "取到狩猎恩赐第 0 部分")
	var par := H.params()
	t.eq(par, {"gap": perk.point_gap_sec, "stage1": perk.stage1, "stage2": perk.stage2, "weaken1": perk.weaken1, "weaken2": perk.weaken2,
		"exposed1": perk.exposed1, "exposed2": perk.exposed2}, "点数间隔、两档点数、两档削弱与暴露都照恩赐")
	var fx := P.hunt_effect()
	t.check(fx != null and not (fx is P07HuntSplitEffect), "编出的规则里是共用的拆解效果本身")
	if fx != null:
		t.eq([fx.point_gap_sec, fx.stage1, fx.stage2, fx.weaken1, fx.weaken2, fx.exposed1, fx.exposed2],
			[par["gap"], par["stage1"], par["stage2"], par["weaken1"], par["weaken2"], par["exposed1"], par["exposed2"]], "规则里的数字与恩赐一致")
		var split := E.from(fx, H.ARMOR, H.REGEN)
		t.eq(split.numbers(), par, "分标效果照抄同一组数字")
	t.check(int(par["stage1"]) > 0 and int(par["stage2"]) > int(par["stage1"]) and int(par["weaken2"]) > int(par["weaken1"]), "第二档在第一档之后、削弱更深")
	t.eq([H.stage_total(par, H.ARMOR, 0), H.stage_total(par, H.REGEN, 1), H.stage_total(par, H.TEMPO, 2), H.stage_total(par, H.EXPOSED, 1),
		H.stage_total(par, H.EXPOSED, 2)], [0, par["weaken1"], par["weaken2"], par["exposed1"], par["exposed2"]], "各档累计比例")


static func run_applies(t: TestCase) -> void:
	t.begin("P07-L2-01 · 能拆什么：在真实对手运行体上与 HuntDismantle.applies / recommended 一致")
	for scene in P.SCENES:
		var foe := CombatantRuntime.from_spec(P.foe_spec(scene), 1)
		var f := H.facts_of(foe)
		for m in HuntDismantle.MARKS:
			t.eq(H.applies(m, f), HuntDismantle.applies(m, foe), "%s · %s" % [scene, m])
		t.eq(H.recommended(f), HuntDismantle.recommended(foe), "%s · 推荐目标" % scene)
		t.check(not H.targets(f).has(H.EXPOSED), "%s · 分标候选里没有暴露" % scene)
	var expect := {P.SCENE_ARMORED: [H.ARMOR, H.REGEN, H.TEMPO], P.SCENE_REGEN: [H.REGEN, H.TEMPO], P.SCENE_CLOSE: [H.REGEN, H.TEMPO],
		P.SCENE_SHORT: [H.REGEN, H.TEMPO], P.SCENE_TEMPO: [H.TEMPO], P.SCENE_DUMMY: []}
	for scene in expect:
		var got: Array = []
		got.assign(H.targets(P.foe_facts(scene)))
		t.eq(got, expect[scene], "%s · 真有的可拆目标（原顺序）" % scene)
	t.eq(H.facts_of(null), {}, "没有对手：空")
	t.eq(H.recommended({}), H.EXPOSED, "什么都读不到：只剩暴露")


static func run_plan(t: TestCase) -> void:
	t.begin("P07-L2-01 · 开战前的选择：两个不同、真有、可拆的目标才算分标；暴露只作原版兜底")
	var f := _a1()
	var cases := [
		[&"", &"", H.ARMOR, &"", false, H.P_NONE, "不选：原推荐单目标"],
		[H.REGEN, &"", H.REGEN, &"", false, H.P_NONE, "手选单目标"],
		[H.ARMOR, H.REGEN, H.ARMOR, H.REGEN, true, H.P_OK, "护甲→恢复"],
		[H.REGEN, H.ARMOR, H.REGEN, H.ARMOR, true, H.P_OK, "交换先后：恢复→护甲"],
		[H.REGEN, H.TEMPO, H.REGEN, H.TEMPO, true, H.P_OK, "恢复→攻速"],
		[H.ARMOR, H.ARMOR, H.ARMOR, &"", false, H.P_SAME, "同一目标两次"],
		[H.EXPOSED, H.ARMOR, H.EXPOSED, &"", false, H.P_NOT_SPLITTABLE, "暴露不能分标（照原版单目标）"],
		[H.ARMOR, H.EXPOSED, H.ARMOR, &"", false, H.P_NOT_SPLITTABLE, "暴露不能当副目标"],
		[H.ARMOR, &"bogus", H.ARMOR, &"", false, H.P_NOT_SPLITTABLE, "不认识的目标"],
		[&"", H.REGEN, H.ARMOR, H.REGEN, true, H.P_OK, "主目标留空：推荐的护甲当主目标，分标成立"],
		[&"", H.ARMOR, H.ARMOR, &"", false, H.P_SAME, "主目标留空、副目标就是推荐的那项：同一目标"],
	]
	for c in cases:
		var p := H.plan(c[0], c[1], f)
		t.eq([p["primary"], p["secondary"], p["split"], p["reason"]], [c[2], c[3], c[4], c[5]], c[6])
	var regen_only := {"armor_max": 0, "armor": 0, "regen": _fp(10.0), "rules": 0}
	var p1 := H.plan(H.ARMOR, H.REGEN, regen_only)
	t.eq([p1["primary"], p1["split"], p1["reason"]], [H.REGEN, false, H.P_PRIMARY_MISSING], "主目标对手没有：退回推荐、不分标")
	var p2 := H.plan(H.REGEN, H.TEMPO, regen_only)
	t.eq([p2["primary"], p2["split"], p2["reason"]], [H.REGEN, false, H.P_SECONDARY_MISSING], "副目标对手没有：照原版练")
	t.eq(H.plan(&"", H.TEMPO, regen_only)["reason"], H.P_SECONDARY_MISSING, "主目标留空（推荐恢复）、副目标对手没有：照原版")
	var dummy := P.foe_facts(P.SCENE_DUMMY)
	t.eq(H.plan(&"", H.REGEN, dummy)["reason"], H.P_NOT_SPLITTABLE, "主目标留空、对手只剩暴露：暴露不能分标")
	var p3 := H.plan(&"", &"", dummy)
	t.eq(p3["primary"], H.EXPOSED, "什么都拆不了：原版兜底暴露")
	t.eq(H.plan(H.ARMOR, H.REGEN, dummy)["reason"], H.P_PRIMARY_MISSING, "空对手上分标不成立")
	var one := P.foe_facts(P.SCENE_TEMPO)
	t.eq(H.targets(one).size(), 1, "只有一个目标的对手")
	t.eq(H.plan(H.TEMPO, &"", one)["primary"], H.TEMPO, "只有一个目标仍能练原版")


static func run_points(t: TestCase) -> void:
	t.begin("P07-L2-01 · 有效命中：持续伤害、追加、被取消、零伤害、太快、对手自己的、没有物品的都不给点；恰好隔满间隔算")
	var par := H.params()
	var gap := _fp(float(par["gap"]))
	var rows := H.points([_hit(0), _hit(gap)], 0, float(par["gap"]))
	t.eq(rows.map(func(r): return r["why"]), [H.H_POINT, H.H_POINT], "两次命中恰好隔满一个间隔：两点")
	rows = H.points([_hit(0), _hit(gap - 1)], 0, float(par["gap"]))
	t.eq(rows.map(func(r): return r["why"]), [H.H_POINT, H.H_GAP], "差一刻：第二下不算")
	var mixed := [
		_hit(0, 6, DamagePacket.Route.DOT), _hit(1, 6, DamagePacket.Route.REACTION), _hit(2, 6, DamagePacket.Route.EFFECT),
		_hit(3, 6, DamagePacket.Route.ATTACK, 1, 0, 1, true), _hit(4, 0), _hit(5, 6, DamagePacket.Route.ATTACK, 0),
		_hit(6, 6, DamagePacket.Route.ATTACK, 1, 1, 0), _hit(7, 6, DamagePacket.Route.ATTACK, 1, 0, 0), _hit(8, 6), _hit(9, 6)]
	rows = H.points(mixed, 0, float(par["gap"]))
	t.eq(rows.map(func(r): return r["why"]), [H.H_DOT, H.H_EXTRA, H.H_EXTRA, H.H_CANCELLED, H.H_ZERO, H.H_NO_ITEM, H.H_NOT_MINE,
		H.H_NOT_MINE, H.H_POINT, H.H_GAP], "逐条原因")
	t.eq((rows[rows.size() - 1] as Dictionary)["pt"], 1, "只有一点")
	var no_points: Array = []
	for i in 40:
		no_points.append((mixed[i % 8] as Dictionary).duplicate())
		(no_points[i] as Dictionary)["t"] = i * gap
	var j := H.judge(par, H.plan(H.ARMOR, H.REGEN, _a1()), no_points, 0, _a1())
	t.eq([j["stages"].size(), j["decision"], j["discovered"]], [0, {}, false], "四十下无效命中：一档都没有，凭空不出档")
	rows = H.points(_hits(4, gap), 0, float(par["gap"]), gap)
	t.eq(rows.map(func(r): return r["why"]), [H.H_POINT, H.H_POINT, H.H_DEAD, H.H_DEAD], "对手倒下之后的命中不算")
	var ev := BattleEvent.make(BattleEvent.DAMAGE, 77, 1, {"source_side": 0, "uid": 5, "route": DamagePacket.Route.ATTACK, "amount": 6})
	t.eq(H.hit_of(ev), {"t": 77, "from": 0, "on": 1, "uid": 5, "route": DamagePacket.Route.ATTACK, "cancelled": false, "amount": 6}, "从真实伤害事件读出一下命中")
	var old := BattleEvent.make(BattleEvent.DAMAGE, 1, 1, {"source_side": 0, "uid": 5, "direct": true, "amount": 6})
	t.eq(H.hit_of(old)["route"], DamagePacket.Route.ATTACK, "旧事件按 direct 判途径（与 DamagePacket 同法）")
	t.eq(H.hits_of([ev, BattleEvent.make(BattleEvent.TICK, 1, -1), null, old]).size(), 2, "只取伤害事件")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-L2-01 · A1：护甲上限 100、护甲充足、恢复 10/秒；原版单目标对分标（数字由真实定义算）")
	var par := H.params()
	var gap := _fp(float(par["gap"]))
	var f := _a1()
	var hits := _hits(int(par["stage2"]), gap)
	var w1 := int(par["weaken1"])
	var w2 := int(par["weaken2"])
	var single := H.judge(par, H.plan(H.ARMOR, &"", f), hits, 0, f)
	var s1 := _stage(single, 0)
	var s2 := _stage(single, 1)
	t.eq([s1["stage"], s1["kind"], s1["target"], s1["t"], s1["pt"]], [1, H.D_STAGE1, H.ARMOR, (int(par["stage1"]) - 1) * gap, par["stage1"]], "第一档：护甲，按时间和点数")
	t.eq([s1["before"], s1["after"]], [f["armor"], f["armor"] - _cut(f["armor_max"], w1)], "第一档：护甲减去上限的 weaken1")
	t.eq([s2["stage"], s2["kind"], s2["target"], s2["percent"], s2["why"]], [2, H.D_ORIGINAL, H.ARMOR, w2, H.W_NO_SPLIT], "第二档：原版加深护甲")
	t.eq([s2["before"], s2["after"]], [s1["after"], s1["after"] - _cut(f["armor_max"], w2 - w1)], "第二档：再减去上限的 weaken2 − weaken1")
	t.eq(single["cuts"], {"armor": [f["armor"], f["armor"] - _cut(f["armor_max"], w2)]}, "原版合计：只动护甲")
	t.check(not single["discovered"], "原版不算分标发现")
	var split := H.judge(par, H.plan(H.ARMOR, H.REGEN, f), hits, 0, f)
	t.eq(JSON.stringify(H.judge(par, H.plan(&"", H.REGEN, f), hits, 0, f)["stages"]), JSON.stringify(split["stages"]), "主目标留空（推荐护甲）与写明护甲一样")
	s1 = _stage(split, 0)
	s2 = _stage(split, 1)
	t.eq([s1["target"], s1["before"], s1["after"]], [H.ARMOR, f["armor"], f["armor"] - _cut(f["armor_max"], w1)], "分标第一档与原版一样")
	t.eq([s2["kind"], s2["target"], s2["percent"], s2["delta"]], [H.D_REPLACE, H.REGEN, w1, w1], "分标第二档：改成恢复的第一档")
	t.eq([s2["before"], s2["after"]], [f["regen"], f["regen"] - _regen_loss(f["regen"], w1)], "恢复按 weaken1 至少少 1/秒")
	t.eq(split["cuts"], {"armor": [f["armor"], f["armor"] - _cut(f["armor_max"], w1)], "regen": [f["regen"], f["regen"] - _regen_loss(f["regen"], w1)]},
		"分标合计：护甲只减第一档，恢复减第一档，分开记不相加")
	t.eq([split["decision"]["kind"], split["decision"]["target"]], [H.D_REPLACE, H.REGEN], "交给一线的决定：替换、目标恢复")
	t.check(split["discovered"], "恢复真的少了：算发现")
	t.eq(split["facts"]["armor"], f["armor"] - _cut(f["armor_max"], w1), "主目标没有被第二档加深")
	# the example of the card holds for today's data: armour -10 / regen -1 against -20
	t.eq([StatMath.to_float(f["armor"] - (split["cuts"]["armor"] as Array)[1]), StatMath.to_float(f["regen"] - (split["cuts"]["regen"] as Array)[1]),
		StatMath.to_float(f["armor"] - (single["cuts"]["armor"] as Array)[1])],
		[StatMath.to_float(_cut(f["armor_max"], w1)), float(maxi(1, ceili(10.0 * w1 / 100.0))), StatMath.to_float(_cut(f["armor_max"], w2))], "护甲 −上限×weaken1、恢复 −(10×weaken1 向上取整)/秒，对原版护甲 −上限×weaken2")
	var rt := H.judge(par, H.plan(H.REGEN, H.TEMPO, f), hits, 0, f)
	s2 = _stage(rt, 1)
	t.eq([_stage(rt, 0)["target"], _stage(rt, 0)["after"]], [H.REGEN, f["regen"] - _regen_loss(f["regen"], w1)], "恢复→攻速：第一档恢复")
	t.eq([s2["kind"], s2["target"], s2["before"], s2["after"]], [H.D_REPLACE, H.TEMPO, 0, _stacks(StatAxes.ATTACK_SPEED, w1)], "第二档：攻速减慢第一档的层数")
	var tr_ := H.judge(par, H.plan(H.TEMPO, H.REGEN, f), hits, 0, f)
	t.eq([_stage(tr_, 0)["after"], _stage(tr_, 1)["target"], _stage(tr_, 1)["after"]], [_stacks(StatAxes.ATTACK_SPEED, w1), H.REGEN, f["regen"] - _regen_loss(f["regen"], w1)], "攻速→恢复")
	var one_t := H.judge(par, H.plan(H.TEMPO, &"", f), hits, 0, f)
	t.eq(_stage(one_t, 1)["after"], _stacks(StatAxes.ATTACK_SPEED, w2), "原版攻速第二档按总量折层")
	var short := H.judge(par, H.plan(H.ARMOR, H.REGEN, f), hits, 0, f, {}, (int(par["stage2"]) - 2) * gap)
	t.eq([short["stages"].size(), short["decision"], short["discovered"]], [1, {}, false], "短战：第二档前对手倒下，只有第一档，没有决定")
	var short1 := H.judge(par, H.plan(H.ARMOR, &"", f), hits, 0, f, {}, (int(par["stage2"]) - 2) * gap)
	t.eq(short1["stages"], short["stages"], "短战：原版与分标完全一样")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-L2-01 · A2 边界：同目标、只有暴露、副目标消失、护甲已空、档位反复到达、重放再进入")
	var par := H.params()
	var gap := _fp(float(par["gap"]))
	var f := _a1()
	var hits := _hits(int(par["stage2"]), gap)
	var w1 := int(par["weaken1"])
	var w2 := int(par["weaken2"])
	var same := H.judge(par, H.plan(H.ARMOR, H.ARMOR, f), hits, 0, f)
	var orig := H.judge(par, H.plan(H.ARMOR, &"", f), hits, 0, f)
	t.eq([same["stages"], same["decision"]["kind"]], [orig["stages"], H.D_ORIGINAL], "同一目标两次：就是原版")
	var dummy := {"armor_max": 0, "armor": 0, "regen": 0, "rules": 0, "slow": 0, "vuln": 0}
	var ex := H.judge(par, H.plan(&"", &"", dummy), hits, 0, dummy)
	t.eq([_stage(ex, 0)["target"], _stage(ex, 0)["after"], _stage(ex, 1)["target"], _stage(ex, 1)["after"]],
		[H.EXPOSED, _stacks(StatAxes.DAMAGE_TAKEN, int(par["exposed1"])), H.EXPOSED, _stacks(StatAxes.DAMAGE_TAKEN, int(par["exposed2"]))], "只有暴露：原版两档受伤加深")
	var ex2 := H.judge(par, H.plan(H.ARMOR, H.REGEN, dummy), hits, 0, dummy)
	t.eq([ex2["plan"]["reason"], ex2["stages"]], [H.P_PRIMARY_MISSING, ex["stages"]], "只有暴露时选分标：不成立，走原版")
	var stage2_pt := str(int(par["stage2"]))
	var gone := H.judge(par, H.plan(H.ARMOR, H.REGEN, f), hits, 0, f, {stage2_pt: {"regen": 0}})
	var g2 := _stage(gone, 1)
	t.eq([g2["kind"], g2["target"], g2["percent"], g2["why"]], [H.D_ORIGINAL, H.ARMOR, w2, H.W_GONE], "副目标到第二档时没了：只落原版增量")
	t.eq(gone["cuts"].keys(), ["armor"], "没有两者都落")
	t.eq(g2["after"], f["armor"] - _cut(f["armor_max"], w2), "主目标照原版加深")
	t.check(not gone["discovered"], "不算发现")
	var gone_t := H.judge(par, H.plan(H.REGEN, H.TEMPO, f), hits, 0, f, {stage2_pt: {"rules": 0}})
	t.eq([_stage(gone_t, 1)["kind"], _stage(gone_t, 1)["target"]], [H.D_ORIGINAL, H.REGEN], "攻速副目标没了（没有出手规则）：恢复照原版加深")
	var bare := f.duplicate()
	bare["armor"] = 0
	var a0 := H.judge(par, H.plan(H.ARMOR, &"", bare), hits, 0, bare)
	t.eq([_stage(a0, 0)["real"], _stage(a0, 1)["real"], a0["cuts"]], [false, false, {"armor": [0, 0]}], "护甲已空：两档都到了，但什么都没少")
	var a0s := H.judge(par, H.plan(H.ARMOR, H.REGEN, bare), hits, 0, bare)
	t.check(a0s["discovered"] and not _stage(a0s, 0)["real"], "护甲已空、分标恢复：第一档空，第二档恢复真的少了，算发现")
	var ra := H.judge(par, H.plan(H.REGEN, H.ARMOR, bare), hits, 0, bare)
	t.eq([_stage(ra, 1)["kind"], _stage(ra, 1)["target"], _stage(ra, 1)["real"], ra["discovered"]], [H.D_REPLACE, H.ARMOR, false, false],
		"恢复→护甲、护甲已空：资格还在、替换了，但没有真实削弱，不算发现")
	var many := H.judge(par, H.plan(H.ARMOR, H.REGEN, f), _hits(int(par["stage2"]) * 4, gap), 0, f)
	t.eq(many["stages"].size(), 2, "点数一直涨：两档各只到一次")
	t.eq(many["cuts"], H.judge(par, H.plan(H.ARMOR, H.REGEN, f), hits, 0, f)["cuts"], "多出来的点不再削弱")
	t.eq(int((many["rows"] as Array).back()["pt"]), int(par["stage2"]) * 4, "点数照记")
	var again := H.judge(par, H.plan(H.ARMOR, H.REGEN, f), hits, 0, f)
	t.eq(JSON.stringify(again), JSON.stringify(H.judge(par, H.plan(H.ARMOR, H.REGEN, f), hits, 0, f)), "同一串命中判两次：一样")
	var replay := hits.duplicate(true)
	replay.append_array(hits.duplicate(true))
	var re := H.judge(par, H.plan(H.ARMOR, H.REGEN, f), replay, 0, f)
	t.eq([re["stages"], re["cuts"]], [again["stages"], again["cuts"]], "同一串命中重放再进入（时间倒回）：不多出点数、档位与削弱")
	t.eq((re["rows"] as Array).slice(hits.size()).map(func(r): return r["why"]).count(H.H_GAP), hits.size(), "重放的命中都算太快")
	t.eq(f, _a1(), "传入的对手数字没被改")
	var d1 := H.decide(par, {"primary": H.ARMOR, "secondary": H.REGEN, "split": true}, 1, f)
	t.eq([d1["kind"], d1["target"], d1["percent"]], [H.D_STAGE1, H.ARMOR, w1], "第一档决定：主目标第一档")
	var e0 := H.effect_of({"target": H.REGEN, "percent": w1}, f, {H.REGEN: w1})
	t.eq([e0["delta"], e0["before"], e0["after"], e0["real"]], [0, f["regen"], f["regen"], false], "已经落过的比例不再落")


static func run_effect(t: TestCase) -> void:
	t.begin("P07-L2-01 · 演练效果：不选副目标时就是共用规则本身；替换不动原规则；只落一个决定")
	for scene in [P.SCENE_ARMORED, P.SCENE_REGEN, P.SCENE_SHORT, P.SCENE_TEMPO, P.SCENE_DUMMY]:
		var m := H.recommended(P.foe_facts(scene))
		var real := P.run(scene, m, &"", true)
		var mine := P.run(scene, m, &"")
		t.eq([mine["sig"], mine["marks"], mine["end"], mine["winner"]], [real["sig"], real["marks"], real["end"], real["winner"]], "%s · 单目标：与共用规则同一场" % scene)
	var rule := P.hunt_rule()
	var swapped := E.swap_into(rule, H.ARMOR, H.REGEN)
	t.check(swapped != null and swapped != rule and swapped.effects[0] is P07HuntSplitEffect, "替换位置：规则里的拆解效果换成分标版（副本）")
	t.check(not (rule.effects[0] is P07HuntSplitEffect) and (rule.effects[0] as HuntDismantle).mark == &"", "原规则原样")
	t.eq(E.swap_into(null, H.ARMOR, H.REGEN), null, "没有规则：没有替换")
	var empty := AbilityRule.new()
	t.eq(E.swap_into(empty, H.ARMOR, H.REGEN), null, "规则里没有拆解：没有替换")
	var cases := [[P.SCENE_ARMORED, H.ARMOR, H.REGEN], [P.SCENE_ARMORED, H.REGEN, H.ARMOR], [P.SCENE_REGEN, H.REGEN, H.TEMPO],
		[P.SCENE_REGEN, H.TEMPO, H.REGEN], [P.SCENE_CLOSE, H.REGEN, H.TEMPO], [P.SCENE_SHORT, H.REGEN, H.TEMPO]]
	for c in cases:
		var r := P.run(c[0], c[1], c[2])
		var label := "%s %s→%s" % c
		t.eq([r["plan"]["primary"], r["plan"]["secondary"], r["plan"]["split"]], [String(c[1]), String(c[2]), true], label + " · 开战时定下分标")
		var stage2 := 0
		var both := false
		for raw in r["stages"]:
			var s := raw as Dictionary
			if int(s["stage"]) == 2:
				stage2 += 1
				t.eq([s["kind"], s["target"]], [H.D_REPLACE, String(c[2])], label + " · 第二档改落副目标")
				var prim_field := P._field(String(c[1]))
				both = int((s["before"] as Dictionary)[prim_field]) != int((s["after"] as Dictionary)[prim_field])
		t.check(not both, label + " · 第二档没有再加深主目标")
		t.check(stage2 <= 1, label + " · 第二档最多一次")


static func run_judge_vs_fight(t: TestCase) -> void:
	t.begin("P07-L2-01 · 判定与真实对战一致：同一串事件判出的档位时间、种类、目标一样；预测的前后数值与运行体一样")
	var par := H.params()
	var cases := [[P.SCENE_ARMORED, H.ARMOR, &""], [P.SCENE_ARMORED, H.ARMOR, H.REGEN], [P.SCENE_ARMORED, H.REGEN, H.TEMPO],
		[P.SCENE_REGEN, H.REGEN, &""], [P.SCENE_REGEN, H.REGEN, H.TEMPO], [P.SCENE_REGEN, H.TEMPO, H.REGEN], [P.SCENE_REGEN, H.TEMPO, &""],
		[P.SCENE_CLOSE, H.REGEN, &""], [P.SCENE_CLOSE, H.REGEN, H.TEMPO], [P.SCENE_SHORT, H.REGEN, H.TEMPO], [P.SCENE_DUMMY, &"", &""]]
	for c in cases:
		var label := "%s %s/%s" % c
		var r := P.run(c[0], c[1], c[2])
		var pts := (r["hits"] as Array).filter(func(h): return h["why"] == H.H_POINT)
		var j := H.judge(par, H.plan(c[1], c[2], P.foe_facts(c[0])), r["hits_raw"], 0, P.foe_facts(c[0]), {}, r["dead_at"])
		t.eq(j["rows"], r["hits"], label + " · 逐下命中判法一样")
		var want: Array = []
		var got: Array = []
		for s in r["stages"]:
			want.append([s["stage"], s["t"], s["kind"], s["target"]])
		for s in j["stages"]:
			got.append([s["stage"], s["t"], s["kind"], String(s["target"])])
		t.eq(got, want, label + " · 档位：时间、种类、目标")
		var n := (r["stages"] as Array).size()
		t.check((n < 1 or pts.size() >= int(par["stage1"])) and (n < 2 or pts.size() >= int(par["stage2"])), label + " · 点数够了才有档")
		var had := {}
		for s in r["stages"]:
			var d := {"target": StringName(s["target"]), "percent": s["percent"]}
			var fx := H.effect_of(d, s["before"], had)
			had[StringName(s["target"])] = int(s["percent"])
			var field := P._field(String(s["target"]))
			t.eq([fx["before"], fx["after"]], [int((s["before"] as Dictionary)[field]), int((s["after"] as Dictionary)[field])], label + " · 第 %d 档预测与运行体一样" % int(s["stage"]))


static func run_practice(t: TestCase) -> void:
	t.begin("P07-L2-01 · 演练对照（真实对战）：护甲挡住时不得点；短战不到第二档；接近的一战第二档落哪决定胜负")
	var par := H.params()
	var arm := P.compare(P.SCENE_ARMORED, H.ARMOR, H.ARMOR, H.REGEN)
	var first_pt := -1
	for hit in arm["single"]["hits"]:
		if hit["why"] == H.H_POINT:
			first_pt = int(hit["t"])
			break
	var zero_before := (arm["single"]["hits"] as Array).filter(func(h): return int(h["t"]) < first_pt and h["why"] == H.H_ZERO).size()
	t.check(zero_before > 0, "护甲在时命中被吸收（零伤害）不得点")
	var s1: Dictionary = arm["single"]["stages"][0]
	t.eq([s1["kind"], s1["target"], int(s1["before"]["armor"])], [H.D_STAGE1, String(H.ARMOR), 0], "第一档到时护甲已经打空")
	t.check(arm["split"]["cuts"].has(String(H.REGEN)) and not arm["single"]["cuts"].has(String(H.REGEN)), "分标第二档落在恢复，原版不动恢复")
	t.check(arm["split"]["discovered"], "护甲→恢复：恢复真的少了")
	var ra := P.run(P.SCENE_ARMORED, H.REGEN, H.ARMOR)
	t.check(not ra["discovered"], "恢复→护甲：护甲已空，资格在但没少，不算发现")
	var short := P.compare(P.SCENE_SHORT, H.REGEN, H.REGEN, H.TEMPO)
	t.eq([short["single"]["stages"].size(), short["split"]["stages"].size()], [1, 1], "短战：只到第一档")
	t.eq([short["split"]["sig"], short["split"]["end"], short["split"]["winner"]], [short["single"]["sig"], short["single"]["end"], short["single"]["winner"]], "短战：分标与原版同一场")
	var close := P.compare(P.SCENE_CLOSE, H.REGEN, H.REGEN, H.TEMPO)
	t.eq([close["single"]["cuts"][String(H.REGEN)][1], close["split"]["cuts"][String(H.REGEN)][1]],
		[_fp(10.0) - _regen_loss(_fp(10.0), int(par["weaken1"])) - _regen_loss(_fp(10.0) - _regen_loss(_fp(10.0), int(par["weaken1"])), int(par["weaken2"]) - int(par["weaken1"])),
		_fp(10.0) - _regen_loss(_fp(10.0), int(par["weaken1"]))], "接近的一战：原版恢复两档，分标只一档")
	t.eq(close["split"]["cuts"][String(H.TEMPO)], [0, _stacks(StatAxes.ATTACK_SPEED, int(par["weaken1"]))], "分标第二档：攻速减慢")
	t.check(close["single"]["winner"] != close["split"]["winner"] or close["single"]["end"] != close["split"]["end"], "第二档落在哪改变了这一战的结局")
	var one := P.run(P.SCENE_TEMPO, H.TEMPO, H.REGEN)
	t.eq([one["plan"]["split"], one["plan"]["reason"]], [false, H.P_SECONDARY_MISSING], "只有一个目标：分标不成立，照原版")
	t.eq(one["sig"], P.run(P.SCENE_TEMPO, H.TEMPO, &"")["sig"], "照原版就是原版那一场")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-L2-01 · 隔离：演练跑完，物品编号计数器、全局随机流、user:// 都不变")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(4242)
	var r0 := randi()
	seed(4242)
	for scene in P.SCENES:
		var ts := H.targets(P.foe_facts(scene))
		P.compare(scene, &"", ts[0] if ts.size() > 0 else &"", ts[1] if ts.size() > 1 else &"")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
	var a := P.run(P.SCENE_REGEN, H.REGEN, H.TEMPO)
	var b := P.run(P.SCENE_REGEN, H.REGEN, H.TEMPO)
	t.eq(JSON.stringify(a), JSON.stringify(b), "同一场打两次一样（可重放）")
