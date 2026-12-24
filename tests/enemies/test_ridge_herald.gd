## RIDGE-BOSS-03：喊山的人（设计稿 docs/plans/2026-12-24-echoing-herald.md）——
## 回声按先后还、3 秒和 2 秒、四成；同名武器在前后半秒里出手就抵掉弹回；半秒最多三下；持续伤害、宠物没有回声；
## 战前那条线和实打一致；三位首领机会一样；会答话的号
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Ridge := preload("res://tests/map/test_map03_thunder_ridge.gd")
const Bosses := preload("res://tests/enemies/test_map03_ridge_bosses.gd")
const Matriarch := preload("res://tests/enemies/test_ridge_matriarch.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const Signs := preload("res://ui/game/core_signs.gd")
const BOSS := &"echo_herald"
const SEC := StatMath.ONE
const TIER := 3


## 一场停在手里的仗：两边都不会自己出手，喊山的人 [param hp] 生命
static func _still(t: TestCase, c: TestSupport.Content, kit: Array, hp := 90000.0) -> BattleContext:
	var foe := Trio._player(c, [], hp)
	foe.trick = &"valley_echo"
	var ctx := BattleContext.new()
	ctx.sides = [CombatantRuntime.from_spec(Bosses._compile(Bosses._board(t, c, kit), 9000.0), 0), CombatantRuntime.from_spec(foe, 1)] as Array[CombatantRuntime]
	return ctx


## 第 [param uid] 件在 [param at] 秒打中他一下
static func _hit(ctx: BattleContext, uid: int, at: float, amount := 100, route := DamagePacket.Route.ATTACK) -> void:
	ctx.now = StatMath.from_float(at)
	DamageResolver.deal(ctx, ctx.sides[1], amount * SEC, DamageTypes.PHYSICAL, 0, uid, route)


## 走到 [param at] 秒，到点的都结算；返回这一路上 [时刻, 哪一件, 还是抵]
static func _walk(ctx: BattleContext, at: float) -> Array:
	var seen := ctx.log.size()
	while true:
		var next := FoeTrick.next_due(ctx)
		if next < 0 or next > StatMath.from_float(at):
			break
		ctx.now = maxi(ctx.now, next)
		FoeTrick.resolve_due(ctx)
	ctx.now = StatMath.from_float(at)
	var out := []
	for e in ctx.log.slice(seen):
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == &"valley_echo":
			out.append([roundi(StatMath.to_float(e.time) * 100.0) / 100.0, e.get_int(&"weapon"), String(e.payload["phase"])])
	return out


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _uids(ctx: BattleContext) -> Array:
	return ctx.sides[0].item_defs.keys()


const TRIO := [["knife", Vector2i(0, 0)], ["longsword", Vector2i(2, 0)], ["hardwood_spear", Vector2i(4, 0)]]


static func run_order(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 三件先后打中，3 秒后照先后一件一件还，每下四成；格挡照减；同一件连着打只还后一下，隔着别的就都还")
	var c := _c()
	var ctx := _still(t, c, TRIO)
	var u := _uids(ctx)
	_hit(ctx, u[1], 1.0)
	_hit(ctx, u[0], 1.2)
	_hit(ctx, u[2], 1.9)
	var hp := ctx.sides[0].resources.current(BattleStats.RES_HP)
	t.eq(_walk(ctx, 3.9), [], "没到 3 秒不还")
	t.eq(_walk(ctx, 9.0), [[4.0, u[1], "back"], [4.2, u[0], "back"], [4.9, u[2], "back"]], "先后")
	t.eq(StatMath.to_int(hp - ctx.sides[0].resources.current(BattleStats.RES_HP)), 120, "三下各四成")
	ctx = _still(t, c, TRIO)
	u = _uids(ctx)
	_hit(ctx, u[0], 1.0)
	_hit(ctx, u[0], 2.0)
	_hit(ctx, u[1], 2.5)
	_hit(ctx, u[0], 3.0)
	t.eq(_walk(ctx, 9.0), [[5.0, u[0], "back"], [5.5, u[1], "back"], [6.0, u[0], "back"]], "1 秒那下被 2 秒那下顶掉")
	var shield := _still(t, c, [["knife", Vector2i(0, 0)], ["round_shield", Vector2i(2, 0)]])
	var block := shield.sides[0].stat(BattleStats.BLOCK)
	hp = shield.sides[0].resources.current(BattleStats.RES_HP)
	_hit(shield, _uids(shield)[0], 1.0)
	_walk(shield, 5.0)
	t.eq(hp - shield.sides[0].resources.current(BattleStats.RES_HP), 40 * SEC - block, "盾照挡（格挡 %s）" % StatMath.to_float(block))


static func run_half(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 他一半生命以后改成 2 秒；之前的那几下不变，后打中的也不插队")
	var c := _c()
	var ctx := _still(t, c, TRIO, 1000.0)
	var u := _uids(ctx)
	_hit(ctx, u[0], 1.0, 300)
	_hit(ctx, u[1], 1.5, 300)
	t.eq(_walk(ctx, 4.6), [[4.0, u[0], "back"], [4.5, u[1], "back"]], "照 3 秒还")
	_hit(ctx, u[2], 4.6, 10)
	t.eq(_walk(ctx, 9.0), [[6.6, u[2], "back"]], "头两下打的时候还没过半")
	ctx = _still(t, c, TRIO, 1000.0)
	u = _uids(ctx)
	_hit(ctx, u[0], 1.0, 400)
	_hit(ctx, u[1], 1.1, 200)
	_hit(ctx, u[2], 1.2, 10)
	t.eq(_walk(ctx, 9.0), [[4.0, u[0], "back"], [4.1, u[1], "back"], [4.1, u[2], "back"]], "过半以后 2 秒，排在前两下后面")


static func run_meet(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 同名的武器在前后半秒里出手（要另一把，3 秒一次）：抵掉、四成弹回给他；差一点点就不算；一次出手抵一下；别的武器不算")
	var c := _c()
	var twin := [["knife", Vector2i(0, 0)], ["knife", Vector2i(1, 0)], ["longsword", Vector2i(4, 0)]]
	for row: Array in [[3.5, true], [3.49, false]]:     # 回声 4.0 到：早的一侧
		var ctx := _still(t, c, twin)
		var u := _uids(ctx)
		_hit(ctx, u[0], 1.0)
		_walk(ctx, row[0])
		ctx.now = StatMath.from_float(row[0])
		var foe_hp := ctx.sides[1].resources.current(BattleStats.RES_HP)
		ctx.sides[1].trick.item_fired(ctx, 0, u[1], true)
		var got := _walk(ctx, 9.0)
		t.eq(got, [[row[0], u[0], "met"]] if row[1] else [[4.0, u[0], "back"]], "早 %.2f 秒" % (4.0 - row[0]))
		t.eq(StatMath.to_int(foe_hp - ctx.sides[1].resources.current(BattleStats.RES_HP)), 40 if row[1] else 0, "弹回去的四成")
	for row: Array in [[4.5, true], [4.52, false]]:     # 晚的一侧：排着的那把就在半秒以内，回声先等它
		var ctx := _still(t, c, twin)
		var u := _uids(ctx)
		for rt: RuleRuntime in ctx.sides[0].rules:
			rt.state[CooldownCadence.READY_AT] = StatMath.from_float(row[0] if rt.source_uid == u[1] else 60.0)
		_hit(ctx, u[0], 1.0)
		var before := _walk(ctx, minf(row[0], 4.5))
		t.eq(before, [] if row[1] else [[4.0, u[0], "back"]], "排在 %.2f" % row[0])
		ctx.sides[1].trick.item_fired(ctx, 0, u[1], true)
		t.eq(_walk(ctx, 9.0), [[4.5, u[0], "met"]] if row[1] else [], "晚 %.2f 秒" % (row[0] - 4.0))
	var late := _still(t, c, twin)
	var v := _uids(late)
	for rt: RuleRuntime in late.sides[0].rules:
		rt.state[CooldownCadence.READY_AT] = StatMath.from_float(4.3 if rt.source_uid == v[1] else 60.0)
	_hit(late, v[0], 1.0)
	t.eq(_walk(late, 9.0), [[4.5, v[0], "back"]], "等的那把没打出来：半秒一过照还")
	var other := _still(t, c, twin)
	v = _uids(other)
	_hit(other, v[0], 1.0)
	other.now = 4 * SEC
	other.sides[1].trick.item_fired(other, 0, v[2], true)
	t.eq(_walk(other, 9.0), [[4.0, v[0], "back"]], "长剑抵不了匕首的")
	var fast := _still(t, c, twin)
	v = _uids(fast)
	for i in 5:
		_hit(fast, v[i % 2], 1.0 + i)
	var seen := []
	for i in 6:     # 4、5、6、7、8 秒各到一下，每次都正好有另一把出手
		seen.append_array(_walk(fast, 3.99 + i))
		fast.sides[1].trick.item_fired(fast, 0, v[(i + 1) % 2], true)
	seen.append_array(_walk(fast, 12.0))
	t.eq(seen.map(func(x: Array) -> String: return x[2]), ["met", "back", "back", "met", "back"], "同一种武器 3 秒里只抵一下 %s" % str(seen))
	var own := _still(t, c, twin)
	v = _uids(own)
	_hit(own, v[0], 1.0)
	own.now = 4 * SEC
	own.sides[1].trick.item_fired(own, 0, v[0], true)
	t.eq(_walk(own, 9.0), [[4.0, v[0], "back"]], "同一把自己抵不了自己的")
	var one := _still(t, c, twin)
	v = _uids(one)
	_hit(one, v[0], 1.0)
	_hit(one, v[1], 1.2)
	one.now = 4 * SEC
	one.sides[1].trick.item_fired(one, 0, v[1], true)
	t.eq(_walk(one, 9.0), [[4.0, v[0], "met"], [4.2, v[1], "back"]], "一次出手只抵先到的那一下")


static func run_crowd(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 半秒里最多还三下，多的往后排，先后不乱")
	var c := _c()
	var ctx := _still(t, c, TRIO)
	var u := _uids(ctx)
	for i in 9:
		_hit(ctx, u[i % 3], 1.0 + i * 0.05, 10)
	var got := _walk(ctx, 12.0)
	t.eq(got.map(func(r: Array) -> int: return r[1]), [u[0], u[1], u[2], u[0], u[1], u[2], u[0], u[1], u[2]], "九下都还，先后照旧")
	for i in got.size() - 3:
		t.check(got[i + 3][0] - got[i][0] >= 0.5 - 0.001, "第 %d 下起半秒里不超过三下 %s" % [i, str(got)])


static func run_silent(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 持续伤害、效果伤害、宠物、不是武器的都没有回声；弹回去的那一下也没有")
	var c := _c()
	var ctx := _still(t, c, [["knife", Vector2i(0, 0)], ["round_shield", Vector2i(2, 0)], ["pet_ember_pup", Vector2i(5, 0)]])
	var u := _uids(ctx)
	_hit(ctx, u[0], 1.0, 50, DamagePacket.Route.DOT)
	_hit(ctx, u[0], 1.1, 50, DamagePacket.Route.EFFECT)
	_hit(ctx, u[1], 1.2)
	_hit(ctx, u[2], 1.3)
	_hit(ctx, 0, 1.4)
	t.eq(_walk(ctx, 9.0), [], "一下都没有")


static func run_fight(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 真打一场：每下回声都对得上一次出手，等 3 或 2 秒（等同名武器、排队时晚一点）；战记写得出；重放一致")
	var c := _c()
	var board := Bosses._board(t, c, TRIO + [["knife", Vector2i(1, 0)]])
	var me := Bosses._compile(board, 2000.0)
	var foe := Bosses._foe(c, BOSS, TIER, 0)
	t.eq(foe.trick, &"valley_echo", "会回声")
	var pack := BattleDiagPack.capture(me, foe, Trio._rng("echo"), 60.0, null)
	var r := BattleSim.run(me, foe, Trio._rng("echo"), 60.0)
	pack.expected = BattleDiagPack.summary(r)
	t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "战斗包重跑一致")
	var line := ValleyEcho.read(r.log, me)
	var kinds := {}
	for e: Dictionary in line["echoes"]:
		kinds[e["met"]] = true
		t.check(e["at"] - e["hit"] >= 1.49 and e["at"] - e["hit"] <= 4.6, "%s" % str(e))
		t.check((line["fires"] as Array).any(func(f: Dictionary) -> bool: return f["uid"] == e["uid"] and absf(f["at"] - e["hit"]) < 0.001), "来自一次出手 %s" % str(e))
	t.eq(kinds.size(), 2, "十秒里有还的也有抵掉的 %s" % str(line["echoes"]))
	var names := {}
	for item in board.items():
		names[item.uid] = item.def.display_name
	var text := "\n".join(BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "喊山的人"], [names]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l)))
	t.check(text.contains("回声用长剑还了一下") and text.contains("匕首的回声被抵掉"), "战记")


static func run_horn(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 会答话的号：挨着的武器命中 3 秒后再打四成，每件 6 秒一次；不挨着的没有；他必掉雷殿核，一半掉号")
	var c := _c()
	var horn := 0
	for i in 40:
		var loot: Array = Trio._build(c, BOSS, TIER, i)["content"].get("spoils", [])
		t.check(loot.has("storm_core"), "雷殿核")
		horn += int(loot.has("answering_horn"))
	t.check(horn >= 10 and horn <= 30, "号 %d / 40" % horn)
	for near: bool in [true, false]:
		var board := Bosses._board(t, c, [["longsword", Vector2i(0, 0)], ["answering_horn", Vector2i(1 if near else 5, 0)]])
		var r := BattleSim.run(Bosses._compile(board, 9000.0), Trio._player(c, [], 90000.0), Trio._rng(3), 20.0)
		var hits := {}
		var answers: Array[BattleEvent] = []
		var expect := false
		for e in r.log:
			if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"phase") == &"answer":
				expect = true
			elif e.name == BattleEvent.DAMAGE and e.side == 1:
				if expect:
					answers.append(e)
				else:
					hits[e.time] = e.get_int(&"amount")
				expect = false
		t.eq(answers.is_empty(), not near, "挨着才有")
		for i in answers.size():
			var from: int = answers[i].time - 3 * SEC
			t.check(hits.has(from) and absi(StatMath.mul(hits[from], StatMath.from_percent(40)) - answers[i].get_int(&"amount")) <= 1, "3 秒前那一下的四成")
			t.check(i == 0 or answers[i].time - answers[i - 1].time >= 6 * SEC, "隔 6 秒")


static func run_run(t: TestCase) -> void:
	t.begin("RIDGE-BOSS-03 · 正式开局：三位首领机会一样；迹象和敌情写得出；战前那条线和真打的头十秒一模一样，挪动就重算")
	var c := Base._content()
	var seen := {}
	var kept: GameFlow = null
	for s in 90:
		var f := Matriarch._start(c, 100 + s)
		var boss := RidgeCore.boss_of(f.run)
		seen[boss] = int(seen.get(boss, 0)) + 1
		if boss == BOSS and kept == null:
			kept = f
			continue
		f.run.dispose()
	t.eq(seen.size(), 3, "三位都出现 %s" % str(seen))
	for k in seen:
		t.check(int(seen[k]) >= 18 and int(seen[k]) <= 44, "%s：%d / 90" % [k, seen[k]])
	var r := kept.run
	var core := Matriarch._core(r)
	t.check(Signs.message(r, core, 1).contains("咳了一声") or Signs.message(r, core, 1).contains("有人在山那边喊"), Signs.message(r, core, 1))
	t.check(Signs.message(r, core, 2).contains("喊山的人"), "第二条写名字")
	r.player_baseline = CombatantBaseline.with_hp(100000)
	for id: StringName in [&"war_pack", &"longsword", &"knife", &"knife"]:
		S.activate(r, id)
	r.travel.start_at(core.id)
	r.events.pending_battle = {"node": core.id, "type": "core", "content": core.content, "kind": "node"}
	var spec := r.events.pending_battle_spec()
	t.check(FoeTrick.intel(spec).contains("弹回给他"), "敌情")
	var line := r.events.echo_preview(spec)
	t.check(not (line["fires"] as Array).is_empty() and not (line["echoes"] as Array).is_empty(), "线上有东西 %s" % str(line))
	var knife: ItemInstance = null
	for item in r.board.items():
		if item.def.id == &"knife":
			knife = item
	knife.set_benched(true)
	t.check(str(r.events.echo_preview(spec)) != str(line), "换下一把就变")
	knife.set_benched(false)
	t.eq(str(r.events.echo_preview(spec)), str(line), "放回来一样")
	var fought: Array = []
	r.events.battle_finished.connect(func(_n: MapNode, done: BattleResult, _w: bool) -> void: fought.append(done))
	r.events.start_pending_battle()
	t.eq(ValleyEcho.read(fought[0].log, r.events.last_battle["player"]), line, "真打的头十秒")
	r.dispose()
	S.cleanup(Ridge.SLOT)
