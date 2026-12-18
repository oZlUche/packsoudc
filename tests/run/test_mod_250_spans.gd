extends RefCounted
## MOD-250：限时状态续期、倒数和到期效果。弹开（格挡轴 +8）的内存副本（时长 3.6 秒、每秒回血 +10、到期回 5 点）挂在挨打方身上让小刀打：
## 同刻续期、到期那一刻的出手不再吃格挡、最后一段回血按状态速率补、到期效果跑一次；菌血叠两次按层倒数到 0、不跑到期效果；
## 提前清除；到期同刻再施加是新区间；中途续期推迟到期；回看一样；开关只去明细、不额外结算。

const K := preload("res://core/run/mod_250/mod250_keys.gd")
const M := preload("res://core/run/mod_250/mod250_spans.gd")
const ONE := 10000


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _spec(db: ItemDatabase, ids: Array, hp: float) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for id in ids:
		g.place(ItemInstance.create(db.get_def(id)), Vector2i(0, 0), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(hp)))


## 弹开的内存副本：只改时长、加回血与到期效果（原数据不动）
static func _shield_buff() -> BuffDef:
	var d := (load("res://data/buffs/deflect.tres") as BuffDef).duplicate() as BuffDef
	d.id = &"deflect_probe"
	d.duration_sec = 3.6
	var m := StatModifier.new()
	m.stat = BattleStats.REGEN_HP
	m.amount = 10.0
	var mods: Array[StatModifier] = [m]
	d.mods = mods
	var fx := ChangeResource.new()
	fx.amount = 5.0
	var ex: Array[CombatEffect] = [fx]
	d.on_expire = ex
	return d


## [ctx, 挨打方]：小刀打一个空手、先掉 100 血的 200 血单位
static func _ctx(db: ItemDatabase) -> Array:
	var a := CombatantRuntime.from_spec(_spec(db, [&"knife"], 300.0), 0)
	var b := CombatantRuntime.from_spec(_spec(db, [], 200.0), 1)
	var ctx := BattleContext.create(a, b, RandomNumberGenerator.new())
	b.resources.change(BattleStats.RES_HP, -100 * ONE, BattleEvent.REASON_DAMAGE)
	return [ctx, b]


static func _give(ctx: BattleContext, who: CombatantRuntime, def: BuffDef, n: int = 1) -> void:
	ApplyStatus.give(RuleContext.create(ctx, ctx.sides[0], RuleRuntime.create(null, 0, null, 0)), who, def, n)


static func _result(ctx: BattleContext) -> BattleResult:
	var r := BattleResult.new()
	r.log = ctx.log.duplicate()
	r.duration = ctx.now
	r.buffs = ctx.seen_buffs
	return r


static func run_absolute(t: TestCase) -> void:
	t.begin("MOD-250 · 绝对到期：同刻续期、到期那一刻出手不吃格挡、最后一段回血、到期效果一次")
	var db := _db()
	var s := _ctx(db)
	var ctx := s[0] as BattleContext
	var b := s[1] as CombatantRuntime
	var def := _shield_buff()
	_give(ctx, b, def)
	_give(ctx, b, def)
	var r := BattleSim.run_context(ctx, 6.0)
	r.buffs = ctx.seen_buffs
	var v := M.spans(r, 1)
	var sp: Array = (v["spans"] as Array).filter(func(x: Dictionary) -> bool: return x["buff"] == "deflect_probe")
	t.eq(sp.size(), 1, "一个区间")
	t.eq([sp[0]["start"], sp[0]["end"], sp[0]["end_kind"], sp[0]["on_time"]], [0, 36000, "absolute", true], "0 → 3.6 秒，绝对到期，正点")
	t.eq([sp[0]["applies"], sp[0]["refreshes"], sp[0]["expiry_effects"]], [1, 1, 1], "上身一次、同刻续期一次、到期效果一条")
	var heal_at_end := 0
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 1 and String(e.payload.get("effect", "")) == "change_resource" and e.time == 36000:
			heal_at_end += 1
	t.eq(heal_at_end, 1, "原始日志：到期那一刻回 5 点跑了一次")
	var hits: Array = r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 1)
	var before: Array = hits.filter(func(e: BattleEvent) -> bool: return e.time < 36000)
	var after: Array = hits.filter(func(e: BattleEvent) -> bool: return e.time >= 36000)
	t.check(before.size() > 0 and before.all(func(e: BattleEvent) -> bool: return e.get_int(&"block") > 0), "到期前每下都被格挡（%d 下）" % before.size())
	t.check(after.size() > 0 and after.all(func(e: BattleEvent) -> bool: return e.get_int(&"block") == 0), "到期起（含那一刻）不再格挡（%d 下）" % after.size())
	t.check(hits.any(func(e: BattleEvent) -> bool: return e.time == 36000), "正好有一下在到期那一刻")
	t.eq([M.active_at(v, "deflect_probe", 35999), M.active_at(v, "deflect_probe", 36000)], [true, false], "区间左闭右开：到期那一刻已不在")
	var regen := 0
	var late := 0
	for e in r.log:
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 1 and String(e.payload.get("reason", "")) == "regen":
			if e.time <= 36000:
				regen += e.get_int(&"delta")
			else:
				late += e.get_int(&"delta")
	t.eq([regen, late], [36 * ONE, 0], "回血：到期那一刻先按状态速率补完最后一段（共 36），之后为 0")


static func run_countdown(t: TestCase) -> void:
	t.begin("MOD-250 · 按层倒数：菌血 3 层再叠 2 层，第 5 秒倒到 0，不跑到期效果")
	var db := _db()
	var s := _ctx(db)
	var ctx := s[0] as BattleContext
	var b := s[1] as CombatantRuntime
	var fungal := load("res://data/buffs/fungal_blood.tres") as BuffDef
	_give(ctx, b, fungal, 3)
	_give(ctx, b, fungal, 2)
	t.eq(b.find_buff(&"fungal_blood").seconds_left, 5, "剩余 5 秒（每层 1 秒）")
	var r := BattleSim.run_context(ctx, 8.0)
	r.buffs = ctx.seen_buffs
	var sp: Array = (M.spans(r, 1)["spans"] as Array).filter(func(x: Dictionary) -> bool: return x["buff"] == "fungal_blood")
	t.eq([sp.size(), sp[0]["applies"], sp[0]["stacks_max"]], [1, 2, 5], "一个区间、叠两次、最多 5 层")
	t.eq([sp[0]["end"], sp[0]["end_kind"], sp[0]["expiry_effects"]], [5 * ONE, "countdown", 0], "第 5 秒按层倒数到期，不跑到期效果")


static func run_remove_and_renew(t: TestCase) -> void:
	t.begin("MOD-250 · 提前清除；到期同刻再施加是新区间；中途续期推迟到期")
	var db := _db()
	var s := _ctx(db)
	var ctx := s[0] as BattleContext
	var b := s[1] as CombatantRuntime
	var def := _shield_buff()
	_give(ctx, b, def)
	ctx.now = ONE
	var rm := RemoveStatus.new()
	rm.buff_id = def.id
	rm.stacks = 0
	rm.apply(RuleContext.create(ctx, b, RuleRuntime.create(null, 0, null, 1)))
	var v := M.spans(_result(ctx), 1)
	t.eq([v["spans"][0]["end"], v["spans"][0]["end_kind"], v["spans"][0]["expiry_effects"]], [ONE, "removed", 0], "第 1 秒清除：主动移除，不跑到期效果")
	ctx.now = 2 * ONE
	_give(ctx, b, def)
	ctx.now = 56000
	BattleSim._resolve_instant(ctx)
	_give(ctx, b, def)
	v = M.spans(_result(ctx), 1)
	t.eq((v["spans"] as Array).map(func(x: Dictionary) -> Array: return [x["start"], x["end"], x["end_kind"]]), [[0, ONE, "removed"], [2 * ONE, 56000, "absolute"], [56000, 56000, "battle_end"]], "第 2 秒再上、5.6 秒到期；同刻再施加另起一段")
	ctx.now = 70000
	_give(ctx, b, def)
	ctx.now = 92000
	BattleSim._resolve_instant(ctx)
	v = M.spans(_result(ctx), 1)
	var last: Dictionary = (v["spans"] as Array).back()
	t.eq([last["start"], last["refreshes"], last["last_expires_at"], last["end"], last["end_kind"]], [56000, 1, 106000, 92000, "battle_end"], "7 秒续期：到期推到 10.6 秒，9.2 秒时还在")


static func run_replay_and_switch(t: TestCase) -> void:
	t.begin("MOD-250 · 回看一样、不重放；开关只去明细")
	var db := _db()
	var s := _ctx(db)
	var ctx := s[0] as BattleContext
	_give(ctx, s[1], _shield_buff())
	var r := BattleSim.run_context(ctx, 6.0)
	r.buffs = ctx.seen_buffs
	var raw := JSON.stringify(r.to_dict())
	var v := M.spans(r, 1)
	var back := BattleResult.from_dict(JSON.parse_string(raw), r.buffs)
	t.eq(M.spans(back, 1)["spans"], v["spans"], "回看（读回）：区间一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 3}]:
		var x := M.spans(r, 1, cfg)
		res.append([x["on"], x["why"], x.has("spans")])
	t.eq(res, [[true, "default", true], [false, "set", false], [false, "bad_value", false]], "开有明细，关 / 坏值没有")
	t.eq(JSON.stringify(r.to_dict()), raw, "读后原战报不变（没有额外结算）")
