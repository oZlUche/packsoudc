## MAP05-D 冰封渡口两名首领：白角鹿王（顶角打完你还剩护甲就卡住 1.5 秒，最多 4 次）、霜冠（每 7 秒冷风给 4 层【寒冷】，护甲 = 你的层数 × 6）。
## 战斗规则用手搭的对手验时间线；首领数据、二选一、迹象、战前敌情、读档、首杀从正式开局验
extends RefCounted

const H := preload("res://tests/battle/test_effect_system.gd")
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Mine := preload("res://tests/map/test_map04_sunken_mine.gd")
const U := StatMath.ONE
const FORD := &"frozen_ford"
const ANTLER := 7
const HOOF := 8


static func _rows(result: BattleResult, effect: StringName) -> Array:
	var out := []
	for e: BattleEvent in result.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == effect:
			out.append(e)
	return out


static func _player(armor: float, items: Array = []) -> CombatantSpec:
	var me := H._spec(100000, items)
	me.baseline = StatSet.new()
	if armor > 0.0:
		me.baseline.ensure(BattleStats.MAX_ARMOR).add_flat(StatMath.from_float(armor))
	return me


static func _elk() -> CombatantSpec:
	var antler := H._compiled(ANTLER, "elk_king_antler", {}, [H._rule(OnSchedule.new(), H._cooldown(3.2), [H._damage(38.0)])])
	var hoof := H._compiled(HOOF, "elk_king_hoof", {}, [H._rule(OnSchedule.new(), H._cooldown(1.6), [H._damage(12.0)])])
	var boss := H._spec(100000, [antler, hoof])
	boss.elk_antler = ANTLER
	return boss


static func _run(me: CombatantSpec, boss: CombatantSpec, secs: float) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return BattleSim.run(me, boss, rng, secs)


static func _fires(res: BattleResult, side: int) -> Array:
	return res.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == side)


static func run_elk_rule(t: TestCase) -> void:
	t.begin("MAP05-D 鹿王：顶角打完你还剩护甲，角卡住 1.5 秒什么都做不了，整场最多 4 次；没护甲不卡；战记写明")
	var thick := _run(_player(100000.0), _elk(), 40.0)
	var stuck := _rows(thick, ElkAntler.EFFECT)
	t.eq(stuck.size(), ElkAntler.MAX_STUCK, "护甲一直在：卡满 4 次就不再卡")
	t.eq(StatMath.to_float(stuck[0].time) if not stuck.is_empty() else -1.0, 3.2, "第一下顶角（3.2 秒）就卡住")
	var quiet := true
	for e: BattleEvent in stuck:
		for f: BattleEvent in _fires(thick, 1):
			if f.time > e.time and f.time < e.time + ElkAntler.STUCK:
				quiet = false
	t.check(quiet, "卡住的 1.5 秒里鹿王一下都没出手")
	var antler_fires := _fires(thick, 1).filter(func(f: BattleEvent) -> bool: return f.get_int(&"uid") == ANTLER)
	t.check(antler_fires.size() >= 2 and antler_fires[1].time - antler_fires[0].time == StatMath.from_float(3.2) + ElkAntler.STUCK, "下一下顶角推后 1.5 秒（%.2f 秒间隔）" % (StatMath.to_float(antler_fires[1].time - antler_fires[0].time) if antler_fires.size() >= 2 else 0.0))
	var plain := _run(_player(100000.0), _no_rule(_elk()), 40.0)
	t.check(_fires(plain, 1).size() > _fires(thick, 1).size(), "没这条规则时出手更多（%d → %d）" % [_fires(plain, 1).size(), _fires(thick, 1).size()])
	var bare := _run(_player(0.0), _elk(), 40.0)
	t.eq(_rows(bare, ElkAntler.EFFECT).size(), 0, "没护甲：一次都不卡")
	var thin := _run(_player(30.0), _elk(), 40.0)
	t.eq(_rows(thin, ElkAntler.EFFECT).size(), 0, "护甲 30 被 38 的顶角打穿：不卡")
	var text := ElkAntler.message(stuck[0]) if not stuck.is_empty() else ""
	t.check(text.contains("卡") and text.contains("第 1 次"), "战记：%s" % text)
	var rules: Array[AbilityRule] = []
	t.eq(BattleInputCodec.decode(BattleInputCodec.encode(_elk(), rules, {}), rules).elk_antler, ANTLER, "回放：顶角编号留着")


static func _no_rule(spec: CombatantSpec) -> CombatantSpec:
	spec.elk_antler = -1
	return spec


static func _crown() -> CombatantSpec:
	var icicle := H._compiled(9, "crown_icicle", {}, [H._rule(OnSchedule.new(), H._cooldown(2.2), [H._damage(22.0)])])
	var boss := H._spec(100000, [icicle])
	boss.frost_crown = true
	return boss


static func run_crown_rule(t: TestCase) -> void:
	t.begin("MAP05-D 霜冠：每 7 秒冷风给你 4 层【寒冷】，然后护甲 = 你身上【寒冷】层数 × 6；层数消得快护甲就少")
	var still := _run(_player(0.0), _crown(), 22.0)
	var winds := _rows(still, FrostCrown.EFFECT)
	t.eq(winds.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [7.0, 14.0, 21.0], "第 7、14、21 秒吹")
	t.eq(winds.map(func(e: BattleEvent) -> int: return e.get_int(&"stacks")), [4, 8, 12], "不出手、寒冷不消：4 / 8 / 12 层")
	t.check(winds.all(func(e: BattleEvent) -> bool: return e.get_int(&"armor") == StatMath.from_float(e.get_int(&"stacks") * 6.0)), "每次护甲 = 层数 × 6")
	# 出手快：寒冷出手后减半，冷风后的层数少、护甲少
	var quick := H._compiled(3, "dagger", {}, [H._rule(OnSchedule.new(), H._cooldown(0.5), [H._damage(1.0)])])
	quick.tags.append(&"weapon")     # 寒冷只在武器出手时减半
	var fast := _rows(_run(_player(0.0, [quick]), _crown(), 22.0), FrostCrown.EFFECT)
	t.check(fast.size() == 3 and fast[2].get_int(&"armor") < winds[2].get_int(&"armor"), "快攻消寒冷：第三阵护甲更少（%s → %s）" % [StatMath.to_float(winds[2].get_int(&"armor")) if winds.size() > 2 else 0.0, StatMath.to_float(fast[2].get_int(&"armor")) if fast.size() > 2 else 0.0])
	t.check(fast.all(func(e: BattleEvent) -> bool: return e.get_int(&"armor") == StatMath.from_float(e.get_int(&"stacks") * 6.0)), "快攻时也等于层数 × 6")
	t.check(FrostCrown.message(winds[0]).contains("4 层") and FrostCrown.message(winds[0]).contains("24"), "战记：%s" % FrostCrown.message(winds[0]))
	var rules: Array[AbilityRule] = []
	t.check(BattleInputCodec.decode(BattleInputCodec.encode(_crown(), rules, {}), rules).frost_crown, "回放：冷风留着")


## 正式开局（正常难度、小图）；返回空 = 开不了
static func _start(t: TestCase, c: TestSupport.Content, run_seed: int, who: StringName = &"") -> Array:
	var f := Mine._fresh(c)
	f.meta.grant_unlock(&"main:sunken_mine")
	f.meta.grant_unlock(&"main:frozen_ford")
	var ch: CharacterDef = f.character_of(who) if who != &"" else null
	var r := f.begin(f.chapter_of(FORD), null, run_seed, [], ch, [], Mine._normal(f), &"small")
	if r == null:
		t.check(false, "渡口开局 %d" % run_seed)
		return []
	f.pick_spawn(r.map.entry_ids[0])
	S.settle(f)
	return [f, r]


static func run_in_run(t: TestCase) -> void:
	t.begin("MAP05-D 正式开局：首领二选一（各半）、整局固定、读档不换；入图迹象（成对蹄印 / 火盆全灭）")
	var c := Base._content()
	var seen := {}
	for s in 40:
		var got := _start(t, c, 100 + s)
		if got.is_empty():
			continue
		var f: GameFlow = got[0]
		var r: RunState = got[1]
		var boss := FordCore.boss_of(r)
		seen[boss] = int(seen.get(boss, 0)) + 1
		if s == 0:
			t.check(boss in FordCore.BOSSES, "核心点是两名之一（%s）" % boss)
			t.eq(r.sign_enemy, String(boss), "入图迹象指向这一名")
			if f.save() and f.continue_run():
				t.eq(FordCore.boss_of(f.run), boss, "读档不换首领")
		f.run.dispose()
	t.eq(seen.keys().size(), 2, "40 局两名都出现（%s）" % [seen])
	for k in seen:
		t.check(int(seen[k]) >= 10, "%s 出现 %d 次，大约各半" % [k, seen[k]])
	t.check(preload("res://ui/game/core_signs.gd")._clue("white_elk").get("zh", "").contains("蹄印"), "鹿王的迹象：成对的深蹄印")
	t.check(preload("res://ui/game/core_signs.gd")._clue("frost_crown").get("zh", "").contains("火盆"), "霜冠的迹象：火盆全灭")
	S.cleanup(Mine.SLOT)


static func _with_boss(t: TestCase, c: TestSupport.Content, want: StringName, who: StringName = &"") -> Array:
	for s in 60:
		var got := _start(t, c, 300 + s, who)
		if got.is_empty():
			continue
		if FordCore.boss_of(got[1]) == want:
			return got
		(got[1] as RunState).dispose()
	t.check(false, "找不到首领是 %s 的种子" % want)
	return []


static func run_boss_numbers(t: TestCase) -> void:
	t.begin("MAP05-D 首领数值（正常难度核心点）：鹿王生命约 600、格挡约 2，顶角 38 / 蹄 12；霜冠生命约 540、格挡约 4，冰棱 22")
	var c := Base._content()
	for want: StringName in FordCore.BOSSES:
		var got := _with_boss(t, c, want)
		if got.is_empty():
			continue
		var r: RunState = got[1]
		var spec := EnemyKit.spec_of(FordCore.core_node(r).content, r.enemies, r.pool, r.items, true)
		var rt := CombatantRuntime.from_spec(spec, 1)
		var hp := StatMath.to_float(spec.max_hp)
		var block := StatMath.to_float(rt.stat(BattleStats.BLOCK))
		var dmg := {}
		for it: CompiledItem in spec.items:
			dmg[String(it.def_id)] = StatMath.to_float(it.stats.total_of(BattleStats.DAMAGE)) if it.stats != null else 0.0
		t.eq(dmg, {"elk_king_antler": 38.0, "elk_king_hoof": 12.0} if want == &"white_elk" else {"crown_icicle": 22.0}, "天生武器伤害")
		if want == &"white_elk":
			t.check(absf(hp - 600.0) <= 30.0, "鹿王生命 %s" % hp)
			t.check(absf(block - 2.0) <= 0.5, "鹿王格挡 %s" % block)
			t.check(spec.elk_antler >= 0 and spec.item_of(spec.elk_antler).def_id == &"elk_king_antler", "鹿王的角会卡（%s）" % [dmg])
		else:
			t.check(absf(hp - 540.0) <= 27.0, "霜冠生命 %s" % hp)
			t.check(absf(block - 4.0) <= 0.5, "霜冠格挡 %s" % block)
			t.check(spec.frost_crown, "霜冠会吹冷风（%s）" % [dmg])
		r.dispose()
	S.cleanup(Mine.SLOT)


static func run_intel_and_clear(t: TestCase) -> void:
	t.begin("MAP05-D 战前敌情：霜冠写现在寒意几级、开场带几层，寒意一变立刻变；两名都有敌情说明；首杀计入渡口核心胜利")
	var c := Base._content()
	var got := _with_boss(t, c, &"frost_crown")
	if got.is_empty():
		return
	var r: RunState = got[1]
	var core := FordCore.core_node(r)
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	var Pre := preload("res://ui/game/prebattle_screen.gd")
	var level := [3]
	if not r.hooks.has(&"cold_level"):
		r.hooks.register(&"cold_level", func() -> int: return int(level[0]))
	var hint := Pre.crown_hint(r, r.events.pending_battle_spec())
	t.check(hint.contains("寒意 3 级") and hint.contains("带 6 层"), "寒意 3 级：%s" % hint)
	level[0] = 1     # 烤过火
	var after := Pre.crown_hint(r, r.events.pending_battle_spec())
	t.check(after.contains("寒意 1 级") and after.contains("带 2 层"), "烤火降到 1 级，立刻变：%s" % after)
	t.eq(FrostCrown.opening(3), 6, "每级 2 层")
	var Signs := preload("res://ui/game/core_signs.gd")
	t.check(String(Signs._fact(r, r.events.pending_battle_spec(), core).get("zh", "")).contains("寒冷"), "霜冠敌情说明")
	t.eq(Pre.colossus_hint(r, r.events.pending_battle_spec()), "", "不是巨像：没有称包那句")
	r.dispose()
	var elk := _with_boss(t, c, &"white_elk")
	if elk.is_empty():
		return
	var f2: GameFlow = elk[0]
	var r2: RunState = elk[1]
	var core2 := FordCore.core_node(r2)
	t.check(String(Signs._fact(r2, EnemyKit.spec_of(core2.content, r2.enemies, r2.pool, r2.items, true), core2).get("zh", "")).contains("护甲"), "鹿王敌情说明")
	t.eq(Pre.crown_hint(r2, EnemyKit.spec_of(core2.content, r2.enemies, r2.pool, r2.items, true)), "", "鹿王没有寒意那句")
	r2.travel.start_at(core2.id)
	r2.events._settle_won(core2, &"core", core2.content)
	t.check(r2.boss_cleared, "首杀记为打掉首领")
	f2.resume()
	t.check(f2.meta.core_clears.has(FORD), "首杀计入渡口核心胜利")
	r2.dispose()
	S.cleanup(Mine.SLOT)
