## 求饶天平跟着存档（修复线 2026-12-16，写作线报告）：逃跑失败接着又输一场合并成的一次天平，
## 存档读档后第二笔（`more`）和战败原因（`defeat`）都还在 —— 不求饶两笔照扣，扣到底报原来的战败原因。
## 原先这两项读在「旧档换算」那一段里（只有老档才读），新档读回来就丢了。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const C256 := preload("res://tests/run/test_characters_256.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "ransom_more"


static func run_flee_then_lose_saved(t: TestCase) -> void:
	t.begin("求饶读档 · 猎手逃跑失败 + 又输一场 = 一次天平两笔；存档读档后第二笔与战败原因原样，不求饶两笔都扣、扣到底报猎手")
	var c := C256._content()
	var f := C256._flow(c, &"andreus", PREFIX)
	if f == null:
		t.check(false, "开不了局")
		return
	var run := f.run
	C256._always_lose(run)
	run.wallet.earn(2000)
	var node := CS._battle_node(run)
	var rng := RandomNumberGenerator.new()
	t.check(not run.events.flee_roll(0.0, 1, rng, EventContext.new(), Callable(), node, node.content, HunterSystem.TYPE), "逃不掉")
	C256._pend(run, node)
	f.start_battle()
	var pending := run.events.pending_ransom.duplicate(true)
	var more: Array = pending.get("more", [])
	t.eq([String(pending.get("type", "")), more.size(), String(pending.get("defeat", ""))], [String(NodeEvents.FLEE), 1, String(HunterSystem.TYPE)],
		"天平上：逃跑那一笔、打输那一笔、战败原因是猎手")
	var battle_cost := maxi(1, int((more[0] as Dictionary).get("cost", 1)) - run.buff_context().loss_discount) if not more.is_empty() else 1
	# 体力正好够两笔：读档后不求饶，两笔都扣才会扣到底
	run.vitality.set_max(run.vitality.maximum, &"probe", true)
	run.vitality.spend(run.vitality.current - (1 + battle_cost), &"probe")
	var v := run.vitality.current
	t.check(f.save(), "存档")
	var f2 := Support.flow(c, PREFIX, 0.0, null, true)
	t.check(f2.continue_run(), "读档")
	t.eq(f2.screen, GameFlow.Screen.RANSOM, "读回来停在天平上")
	var back: Dictionary = f2.run.events.pending_ransom
	t.eq(JSON.stringify([back.get("more", []), back.get("defeat", ""), back.get("price", 0)]),
		JSON.stringify([pending["more"], pending["defeat"], pending["price"]]), "第二笔、战败原因、开价原样")
	t.eq(f2.run.vitality.current, v, "读档后两笔都还没扣")
	var why: Array = []
	f2.run.events.defeated.connect(func(r: StringName): why.append(String(r)))
	t.check(f2.refuse_ransom(), "不求饶")
	t.eq(f2.run.vitality.current, v - 1 - battle_cost, "两笔照扣（1 + %d）" % battle_cost)
	t.eq(why, [String(HunterSystem.TYPE)], "扣到底，报的是猎手")
	Support.cleanup(PREFIX)
