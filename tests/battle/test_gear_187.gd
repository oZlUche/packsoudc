## CHK-1225-187：【离合】欠着一下、带它的那件又正停着时，战斗要接着往下走，等停完那一刻再补。
## 不修的话这里会一直跑不完，不是报红。
extends RefCounted

const A := preload("res://tests/battle/test_p04_call.gd")
const Link := preload("res://tests/run/test_link_01.gd")
const S := preload("res://tests/run/flow_support.gd")

## 云端78 的 A 档：机关匣在 (0,0)
const LAYOUT := [
	[&"bag_small", Vector2i(6, 0), 0], [&"husk_doll", Vector2i(0, 2), 0],
	[&"ratchet_hammer", Vector2i(1, 0), 0], [&"brass_gear", Vector2i(2, 0), 0], [&"brass_gear", Vector2i(7, 0), 0],
	[&"knife", Vector2i(3, 0), 1], [&"knife", Vector2i(0, 0), 0],
	[&"steam_vent", Vector2i(6, 0), 0], [&"winding_arm", Vector2i(5, 0), 0]]


static func run_wait(t: TestCase) -> void:
	t.begin("CHK-1225-187 · 带它的那件停着：下一刻是停完那时，不是现在")
	var row := A._row([A._callee([A._stamina(8)]), A._driver()])
	var ctx := A._ctx(row.board)
	var me: CombatantRuntime = ctx.sides[0]
	var role := MechanistBattle.of(me)
	role.cards = {"clutch": 1}
	var driver: int = row.uids[1]
	A._put(ctx, BattleStats.RES_STAMINA, 0)
	role.drive(RuleContext.create(ctx, me, RuleEngine._own_rule(me, driver)), [row.uids[0]])
	t.eq(role.pending.size(), 1, "欠着一下")
	A._put(ctx, BattleStats.RES_STAMINA, 20)
	t.eq(role.next_due(ctx, me), ctx.now, "没停：现在就补")
	me.held[driver] = ctx.now + StatMath.ONE
	t.eq(role.next_due(ctx, me), ctx.now + StatMath.ONE, "停着：等停完")
	role.interject(ctx, me)
	t.eq(role.pending.size(), 1, "停着不补")
	me.fallen[driver] = true
	t.eq(role.next_due(ctx, me), -1, "掉到冰下：没有哪一刻")
	me.fallen.clear()
	ctx.now += StatMath.ONE
	role.interject(ctx, me)
	t.check(role.pending.is_empty() and bool(ctx.calls.back().ok), "停完那一刻补上")


static func run_keeper(t: TestCase) -> void:
	t.begin("CHK-1225-187 · 机关师 A 档布局打司拍：开得了战")
	var content := Link._content()
	var flow := Link._flow(t, content, 5, true, &"mechanist")
	if flow.run == null or not _evolve(flow.run, [-1]):
		t.check(false, "第一图进化")
		return
	Link._win(flow)
	t.eq(flow.take_link(flow.chapter_of(Link.NEXT)), "", "去机关沙漏")
	var r := flow.run
	t.check(flow.pick_spawn(r.map.entry_ids[0]), "出生点")
	S.settle(flow)
	t.check(_evolve(r, [-1, 8, 12]), "匣子升到红，两边各宽一列")
	t.check(int(LevelModule.of(r).taken.get("card_mechanist_clutch", 0)) > 0, "拿到了【离合】")
	t.check(S.walk_to(flow, 11, GameFlow.Screen.PREBATTLE) and flow.screen == GameFlow.Screen.PREBATTLE, "走到节点 11 的战前")
	var box := MechanistCase.box_of(r)
	for bags in [false, true]:
		for it: ItemInstance in r.board.items():
			if it != box and it.def.is_bag == bags:
				r.board.remove(it.uid)
	for row: Array in LAYOUT:
		t.check(r.board.place(ItemInstance.create(r.items.get_def(row[0])), row[1], row[2]), "摆上 %s" % row[0])
	var fought: Array = []
	r.events.battle_finished.connect(func(_node: MapNode, result: BattleResult, _won: bool) -> void: fought.append(result))
	flow.start_battle()
	t.check(not fought.is_empty() and (fought[0] as BattleResult).log.any(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == String(BeatClash.EFFECT)), "司拍敲过拍子，战斗打完了")
	S.cleanup(Link.PREFIX)


static func _evolve(r: RunState, choices: Array) -> bool:
	var lv := LevelModule.of(r)
	for choice: int in choices:
		for _i in 30:
			if MechanistCase.can_evolve(lv):
				break
			if lv.pending() == 0:
				lv.gain(lv.rules().cost_at(lv.level()), &"test")
			else:
				lv.pick(0)
		if not MechanistCase.evolve(lv, choice):
			return false
	return true
