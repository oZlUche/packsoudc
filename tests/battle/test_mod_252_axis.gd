## MOD-252 增减层数相抵与满值转移（[Mod252Config] [Mod252Axis] [Mod252Run]）：真实匕首（暴击率缺省 10%）+ 真实骨阔剑（18%），
## 真实反应【激荡】的改轴效果（锐目满了转致命）；差一层到顶、正好到顶、超过上限、已满、负层抵消、按来源层数放大、无武器；
## 系统层与 buff 携带层分开；以最高那把算空间、溢出只记一次；换场不沿用；关明细属性相同。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const CC := StatAxes.CRIT_CHANCE
const CD := StatAxes.CRIT_DAMAGE


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 0 方带 [param ids] 这些装备（横着放），对手空手
static func _ctx(db: ItemDatabase, ids: Array) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(6, 4), 1, false)
	var uids: Array = []
	var x := 0
	for id in ids:
		var it := ItemInstance.create(db.get_def(id))
		g.place(it, Vector2i(x, 0), 0)
		uids.append(it.uid)
		x += 2
	var spec := BattleCompiler.compile_board(g, CombatantBaseline.with_hp(1000.0))
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(1000.0)
	var ctx := H._battle(spec, BattleCompiler.compile(null, foe_in), 5)
	return {"ctx": ctx, "rc": RuleContext.create(ctx, ctx.sides[0], null), "uids": uids, "board": g}


## 真实【激荡】的改轴效果，delta = 反应层数
static func _surge(n: int) -> ShiftAxis:
	var def := load("res://data/reactions/lightning_bleed.tres") as ReactionDef
	return def.effects_for(n)[0] as ShiftAxis


static func _pre(rc: RuleContext, n: int, system: bool = false) -> void:
	ShiftAxis.shift(rc.battle, rc.owner, CC, n, system)


static func _pct(v: int) -> float:
	return snappedf(StatMath.to_float(v), 0.001)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-252 · 开关：缺省开，关 / 非布尔只停明细，存读")
	t.eq(Mod252Config.from({}).why(), "", "缺省开")
	t.eq(Mod252Config.from({"axis.detail": false}).why(), "off", "关")
	t.eq(Mod252Config.from({"axis.detail": []}).why(), "invalid", "非布尔")
	t.eq(Mod252Run.restore(Mod252Run.save(Mod252Config.from({"axis.detail": false}))).why(), "off", "存读")
	t.eq(Mod252Run.restore({}).why(), "", "旧档：开")


static func run_room_best(t: TestCase) -> void:
	t.begin("MOD-252 · 以最高那把算空间：匕首 10% + 骨阔剑 18% → 看阔剑，82 层；没武器看单位自己（缺省 10%）→ 90 层")
	var db := _db()
	var c := _ctx(db, [&"knife", &"bone_broadsword"])
	var rc: RuleContext = c["rc"]
	t.eq(Mod252Axis.best_of(rc.owner, CC), {"uid": c["uids"][1], "value": StatMath.from_float(0.18)}, "最高 = 骨阔剑 18%")
	t.eq(ShiftAxis.room(rc.owner, CC), 82, "空间 82")
	var bare := _ctx(db, [])
	t.eq([ShiftAxis.room((bare["rc"] as RuleContext).owner, CC), Mod252Axis.best_of((bare["rc"] as RuleContext).owner, CC)["uid"]], [90, 0], "无武器：90 层，看单位")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-252 · 到顶边界：差一层到顶 +1 → 全加；正好到顶 +3 → 全加；超过 +5 → 加 2 转 3（致命，一条事件）；已满 +2 → 全转")
	var db := _db()
	for case_ in [[81, 1, 1, 0], [79, 3, 3, 0], [80, 5, 2, 3], [82, 2, 0, 2]]:
		var c := _ctx(db, [&"knife", &"bone_broadsword"])
		var rc: RuleContext = c["rc"]
		_pre(rc, int(case_[0]))
		var res := Mod252Axis.run(rc, _surge(int(case_[1])))
		var r: Dictionary = res["rows"][0]
		var tag := "先 %d 层再 +%d" % [case_[0], case_[1]]
		t.eq([int(r["room"]), int(r["requested"]), int(r["main_added"]), int(r["spill_added"])], [82 - int(case_[0]), int(case_[1]), int(case_[2]), int(case_[3])], tag + "：空间 / 请求 / 实加 / 转移")
		t.eq(int(r["spill_events"]), 1 if int(case_[3]) > 0 else 0, tag + "：溢出至多一条")
		t.eq(Mod252Axis.check(res), [], tag + "：对账无差")
		var items: Dictionary = r["stat_after"]["items"]
		t.eq(_pct(int(items[c["uids"][1]])), snappedf(minf(1.0, 0.18 + (int(case_[0]) + int(case_[2])) * 0.01), 0.001), tag + "：阔剑暴击率")
		t.eq(_pct(int(items[c["uids"][0]])), snappedf(0.10 + (int(case_[0]) + int(case_[2])) * 0.01, 0.001), tag + "：匕首同加（没到 100%）")
		if int(case_[3]) > 0:
			t.eq(int(r["spill_after"]["stacks"]) - int(r["spill_before"]["stacks"]), int(case_[3]), tag + "：致命当场层 +%d" % int(case_[3]))
			var cd0: Dictionary = r["spill_stat_before"]["items"]
			var cd1: Dictionary = r["spill_stat_after"]["items"]
			t.eq(_pct(int(cd1[c["uids"][1]]) - int(cd0[c["uids"][1]])), snappedf(int(case_[3]) * 0.05, 0.001), tag + "：阔剑暴击伤害 +%s" % (int(case_[3]) * 0.05))


static func run_negative(t: TestCase) -> void:
	t.begin("MOD-252 · 负层抵消：先 −5（失准）→ 空间 87；+8 → 全加，当场层合计 +3；直接 −3 不溢出")
	var db := _db()
	var c := _ctx(db, [&"knife", &"bone_broadsword"])
	var rc: RuleContext = c["rc"]
	_pre(rc, -5)
	var res := Mod252Axis.run(rc, _surge(8))
	var r: Dictionary = res["rows"][0]
	t.eq([int(r["room"]), int(r["main_added"]), int(r["spill_added"]), int(r["after"]["stacks"])], [87, 8, 0, 3], "空间 87、加 8、合计 3")
	t.eq(_pct(int(r["stat_after"]["items"][c["uids"][1]])), 0.21, "阔剑 18% + 3% = 21%")
	t.eq(Mod252Axis.check(res), [], "对账无差")
	var minus := ShiftAxis.new()
	minus.axis = CC
	minus.delta = -3
	minus.overflow_to = CD
	res = Mod252Axis.run(rc, minus)
	r = res["rows"][0]
	t.eq([int(r["requested"]), int(r["main_added"]), int(r["spill_added"]), int(r["after"]["stacks"])], [-3, -3, 0, 0], "−3：不溢出，回到 0")
	t.eq(Mod252Axis.check(res), [], "对账无差")


static func run_per_stack(t: TestCase) -> void:
	t.begin("MOD-252 · 按来源层数放大：每层 2 × 反应 3 层 = 6；空间 4 → 加 4 转 2")
	var db := _db()
	var c := _ctx(db, [&"knife", &"bone_broadsword"])
	var rc: RuleContext = c["rc"]
	_pre(rc, 78)
	var e := ShiftAxis.new()
	e.axis = CC
	e.delta = 2
	e.per_stack = true
	e.overflow_to = CD
	rc.reaction_stacks = 3
	var res := Mod252Axis.run(rc, e)
	var r: Dictionary = res["rows"][0]
	t.eq([int(r["mult"]), int(r["requested"]), int(r["room"]), int(r["main_added"]), int(r["spill_added"])], [3, 6, 4, 4, 2], "×3 = 6，加 4 转 2")
	t.eq(Mod252Axis.check(res), [], "对账无差")


static func run_layers_bare(t: TestCase) -> void:
	t.begin("MOD-252 · 系统层与携带层：都算进空间，但这一下只动当场层；无武器：单位 10% + 95 → 加 90 转 5")
	var db := _db()
	var c := _ctx(db, [&"knife", &"bone_broadsword"])
	var rc: RuleContext = c["rc"]
	_pre(rc, 10, true)
	var keen := BuffDef.new()
	keen.id = &"probe_keen"
	var ba := BuffAxis.new()
	ba.axis = CC
	ba.stacks = 5
	keen.axes = [ba] as Array[BuffAxis]
	rc.owner.apply_buff(keen, 2, 0)
	var res := Mod252Axis.run(rc, _surge(70))
	var r: Dictionary = res["rows"][0]
	t.eq(r["before"], {"stacks": 0, "system": 10, "carried": 10, "total": 20}, "改前：当场 0、系统 10、携带 10")
	t.eq([int(r["room"]), int(r["main_added"]), int(r["spill_added"])], [62, 62, 8], "空间 82 − 20 = 62：加 62 转 8")
	t.eq(r["after"], {"stacks": 62, "system": 10, "carried": 10, "total": 82}, "改后：只当场层动")
	t.eq(Mod252Axis.check(res), [], "对账无差")
	var bare := _ctx(db, [])
	res = Mod252Axis.run(bare["rc"], _surge(95))
	r = res["rows"][0]
	t.eq([int(r["room"]), int(r["main_added"]), int(r["spill_added"]), (r["stat_after"]["items"] as Dictionary).size()], [90, 90, 5, 0], "无武器：加 90 转 5，没有武器行")
	t.eq(_pct(int(r["stat_after"]["unit"])), 1.0, "单位暴击率 100%")
	t.eq(Mod252Axis.check(res), [], "对账无差")


static func run_next_battle_off(t: TestCase) -> void:
	t.begin("MOD-252 · 换场不沿用：同一套装备新开一场，层数全 0、空间回 82；关 / 非布尔：层数与属性同开着时")
	var db := _db()
	var c := _ctx(db, [&"knife", &"bone_broadsword"])
	Mod252Axis.run(c["rc"], _surge(90))
	var spec := BattleCompiler.compile_board(c["board"], CombatantBaseline.with_hp(1000.0))
	var fresh := CombatantRuntime.from_spec(spec, 0)
	t.eq([Mod252Axis.layers(fresh, CC)["total"], Mod252Axis.layers(fresh, CD)["total"], ShiftAxis.room(fresh, CC)], [0, 0, 82], "新一场：0 / 0 / 82")
	var outs: Array = []
	for cfg in [null, Mod252Config.from({"axis.detail": false}), Mod252Config.from({"axis.detail": 1})]:
		var k := _ctx(db, [&"knife", &"bone_broadsword"])
		var rc: RuleContext = k["rc"]
		_pre(rc, 80)
		var res := Mod252Axis.run(rc, _surge(5), cfg)
		outs.append([JSON.stringify(Mod252Axis.layers(rc.owner, CC)), JSON.stringify(Mod252Axis.layers(rc.owner, CD)), JSON.stringify(Mod252Axis.stats_of(rc.owner, CC)), JSON.stringify(Mod252Axis.stats_of(rc.owner, CD)), String(res["why"])])
	t.eq(outs[1].slice(0, 4), outs[0].slice(0, 4), "关：层数与属性相同")
	t.eq(outs[2].slice(0, 4), outs[0].slice(0, 4), "非布尔：相同")
	t.eq([outs[1][4], outs[2][4]], ["off", "invalid"], "原因")
