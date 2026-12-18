## MOD-251 普通武器的冷却快照与再次出手（[Mod251Config] [Mod251Clock] [Mod251Tap] [Mod251Table] [Mod251Run]）：
## 原 CooldownCadence + RuleEngine.fire_scheduled + BattleSim 推进；首次排定、实际尝试、中途急速、出手前受寒（真实寒冷，减半）、
## 缺耐跳过后恢复、两件同名武器、不吃急速、冷却下限；跳过也重新排期、无补打；预览不写状态；关明细战果相同。
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")


static func _s(v: float) -> int:
	return StatMath.from_float(v)


static func _weapon(uid: int, cd: float, stats: Dictionary = {}, costs: Array = [], use_haste: bool = true) -> CompiledItem:
	var c := H._cooldown(cd)
	c.use_haste = use_haste
	var it := H._compiled(uid, "sword", stats.merged({"damage": 1.0}), [H._rule(OnSchedule.new(), c, [H._damage()], costs)])
	it.tags.append(&"weapon")
	return it


static func _ctx(items: Array, stamina: float = 0.0, regen: float = 0.0) -> BattleContext:
	var me := H._spec(1000.0, items)
	if stamina > 0.0:
		me.baseline = StatSet.new()
		me.baseline.set_base(BattleStats.MAX_STAMINA, _s(stamina))
		me.baseline.set_base(BattleStats.REGEN_STAMINA, _s(regen))
	var ctx := H._battle(me, H._spec(100000.0, []))
	ctx.overtime = OvertimeRules.or_default(null)
	return ctx


static func _chill() -> BuffDef:
	return ContentLibrary.buffs()[&"chill"]


static func _quicken() -> BuffDef:
	var b := BuffDef.new()
	b.id = &"quicken"
	b.mods = [H._mod(BattleStats.HASTE, 100)] as Array[StatModifier]
	return b


static func _ats(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> int: return int(r["at"]))


static func run_config(t: TestCase) -> void:
	t.begin("MOD-251 · 开关：缺省开，关 / 非布尔只停明细，存读")
	t.eq(Mod251Config.from({}).why(), "", "缺省开")
	t.eq(Mod251Config.from({"cooldown.detail": false}).why(), "off", "关")
	t.eq(Mod251Config.from({"cooldown.detail": "on"}).why(), "invalid", "非布尔")
	t.eq(Mod251Run.restore(Mod251Run.save(Mod251Config.from({"cooldown.detail": false}))).why(), "off", "存读")
	t.eq(Mod251Run.restore({}).why(), "", "旧档：开")


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-251 · 普通一把：开战排在 1 秒；1 / 2 / 3 秒出手，每次在原排定时刻、下次 = 此刻 + 1 秒")
	var ctx := _ctx([_weapon(1, 1.0)])
	var out := Mod251Table.fight(ctx, 3.05)
	t.eq(out["first"], [{"side": 0, "uid": 1, "order": 0, "ready_at": _s(1.0)}], "首次排定 1 秒")
	var rows := Mod251Table.of_item(out["tap"], 0, 1)
	t.eq(_ats(rows), [_s(1.0), _s(2.0), _s(3.0)], "三下")
	t.eq(rows.map(func(r: Dictionary) -> int: return int(r["gap"])), [_s(1.0), _s(1.0), _s(1.0)], "每轮 1 秒")
	t.eq(Mod251Table.check(rows), [], "对账无差")
	t.eq(Mod251Table.at(out["tap"], 0, _s(2.0)).size(), 1, "按时刻查到 2 秒那下")


static func run_mid_haste_preview(t: TestCase) -> void:
	t.begin("MOD-251 · 中途加速：0.5 秒 +100% 急速 → 已排定的 1 秒不变（快照），之后每轮 0.5 秒；预览不写状态")
	var ctx := _ctx([_weapon(1, 1.0)])
	var tap := Mod251Tap.attach(ctx)
	H._advance_to(ctx, 0.5)
	ctx.sides[0].apply_buff(_quicken(), 1, ctx.now)
	var before := JSON.stringify((Mod251Clock.rules_of(ctx.sides[0])[0]["rt"] as RuleRuntime).state)
	var pk := Mod251Clock.peek(ctx, 0, 1)
	t.eq([int(pk[0]["ready_at"]), int(pk[0]["period"]), int(pk[0]["if_fired_now"])], [_s(1.0), _s(0.5), _s(1.0)], "预览：仍排 1 秒，此刻一轮 0.5")
	t.eq(JSON.stringify((Mod251Clock.rules_of(ctx.sides[0])[0]["rt"] as RuleRuntime).state), before, "预览不写 READY_AT")
	H._advance_to(ctx, 2.05)
	var rows := Mod251Table.of_item(tap, 0, 1)
	t.eq(_ats(rows), [_s(1.0), _s(1.5), _s(2.0)], "1.0 → 1.5 → 2.0")
	t.eq(int(rows[0]["haste"]), _s(2.0), "1 秒那下的急速 ×2")
	t.eq(Mod251Table.check(rows), [], "对账无差")


static func run_chill(t: TestCase) -> void:
	t.begin("MOD-251 · 出手前受寒（真实寒冷，每层 +10%）：3 层 → 这轮 1.3 秒、减半到 1；1 层 → 1.1 秒、减到 0；之后 1 秒")
	var ctx := _ctx([_weapon(1, 1.0)])
	var tap := Mod251Tap.attach(ctx)
	H._advance_to(ctx, 0.5)
	ApplyStatus.give(RuleContext.create(ctx, ctx.sides[1], null), ctx.sides[0], _chill(), 3)
	var pk := Mod251Clock.peek(ctx, 0, 1)
	t.eq([int(pk[0]["ready_at"]), int(pk[0]["if_fired_now"])], [_s(1.0), _s(0.5) + _s(1.3)], "预览：排定不变；此刻出手会排 1.3 秒")
	t.eq(ctx.sides[0].stacks_of(&"chill"), 3, "预览不让寒冷减半")
	H._advance_to(ctx, 4.5)
	var rows := Mod251Table.of_item(tap, 0, 1)
	t.eq(_ats(rows), [_s(1.0), _s(2.3), _s(3.4), _s(4.4)], "1.0 → 2.3 → 3.4 → 4.4")
	t.eq(rows.slice(0, 3).map(func(r: Dictionary) -> Array: return [int(r["chill_before"]), int(r["chill_after"]), bool(r["halved"])]), [[3, 1, true], [1, 0, true], [0, 0, false]], "减半两次")
	t.eq(Mod251Table.check(rows, _chill().per_stack_percent), [], "对账无差")


static func run_stamina_skip(t: TestCase) -> void:
	t.begin("MOD-251 · 缺耐：耐力 10、每秒回 4、每下 6 → 4 秒付不起跳过，冷却照走、排到 5 秒；5 秒恢复出手，没有补打")
	var cost := ResourceCost.new()
	cost.amount = 6.0
	var ctx := _ctx([_weapon(1, 1.0, {}, [cost])], 10.0, 4.0)
	var out := Mod251Table.fight(ctx, 5.05)
	var rows := Mod251Table.of_item(out["tap"], 0, 1)
	t.eq(rows.map(func(r: Dictionary) -> Array: return [StatMath.to_float(int(r["at"])), String(r["kind"])]),
		[[1.0, "fired"], [2.0, "fired"], [3.0, "fired"], [4.0, "skipped:cost"], [5.0, "fired"]], "4 秒跳过、5 秒恢复")
	t.eq(int(rows[3]["ready_at"]), _s(5.0), "跳过也排到 5 秒")
	t.eq(Mod251Table.check(rows), [], "对账无差（不提前、不补打）")


static func run_twins_nohaste_floor(t: TestCase) -> void:
	t.begin("MOD-251 · 两件同名武器各记各的；不吃急速的不受加速；冷却下限 0.01 秒")
	var ctx := _ctx([_weapon(1, 1.0), _weapon(2, 1.0, {}, [], false)])
	var tap := Mod251Tap.attach(ctx)
	H._advance_to(ctx, 0.5)
	ctx.sides[0].apply_buff(_quicken(), 1, ctx.now)
	H._advance_to(ctx, 2.05)
	t.eq(_ats(Mod251Table.of_item(tap, 0, 1)), [_s(1.0), _s(1.5), _s(2.0)], "uid 1 吃急速")
	t.eq(_ats(Mod251Table.of_item(tap, 0, 2)), [_s(1.0), _s(2.0)], "uid 2（不吃急速）仍 1 秒一下")
	t.eq(Mod251Table.check(Mod251Table.of_item(tap, 0, 1)) + Mod251Table.check(Mod251Table.of_item(tap, 0, 2)), [], "各自对账无差")
	var fast := _ctx([_weapon(1, 0.001)])
	var out := Mod251Table.fight(fast, 0.055)
	var rows := Mod251Table.of_item(out["tap"], 0, 1)
	t.eq(int(out["first"][0]["ready_at"]), CooldownCadence.MIN_PERIOD, "首次也按下限 0.01")
	t.check(rows.size() >= 4 and rows.all(func(r: Dictionary) -> bool: return int(r["gap"]) == CooldownCadence.MIN_PERIOD), "每轮都是下限（%d 下）" % rows.size())
	t.eq(Mod251Table.check(rows), [], "对账无差")


static func run_off_same(t: TestCase) -> void:
	t.begin("MOD-251 · 关 / 非布尔：不挂旁听，日志与战果同开着时；已有 trace 时不覆盖")
	var sigs: Array = []
	for cfg in [null, Mod251Config.from({"cooldown.detail": false}), Mod251Config.from({"cooldown.detail": 7})]:
		var cost := ResourceCost.new()
		cost.amount = 6.0
		var ctx := _ctx([_weapon(1, 1.0, {}, [cost]), _weapon(2, 0.7)], 10.0, 4.0)
		var out := Mod251Table.fight(ctx, 5.05, cfg)
		var s: Array = []
		for e in (out["result"] as BattleResult).log:
			s.append([String((e as BattleEvent).name), (e as BattleEvent).time, JSON.stringify((e as BattleEvent).payload)])
		sigs.append([JSON.stringify(s), out["tap"] == null])
	t.eq([sigs[1][0] == sigs[0][0], sigs[2][0] == sigs[0][0]], [true, true], "日志相同")
	t.eq([sigs[0][1], sigs[1][1], sigs[2][1]], [false, true, true], "关 / 非布尔不挂")
	var ctx2 := _ctx([_weapon(1, 1.0)])
	var prev := BattleTrace.new()
	ctx2.trace = prev
	t.eq(Mod251Table.fight(ctx2, 1.05)["tap"], null, "原 trace 在：不挂")
	t.check(ctx2.trace == prev, "原 trace 不被换掉")
