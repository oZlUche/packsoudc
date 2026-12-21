extends RefCounted

const Reactions := preload("res://tests/battle/test_reactions_175.gd")
const Intel := preload("res://ui/game/core_intel_preview.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Nodes := preload("res://tests/ui/test_node_screens.gd")
const Guard := preload("res://tests/run/test_difficulty_a12_360.gd")
const Fog := preload("res://tests/run/test_difficulty_a11_360.gd")


static func _core(run: RunState) -> MapNode:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"core":
			return n
	return null


static func _read(t: TestCase, run: RunState, node: MapNode) -> String:
	var before := JSON.stringify(run.to_dict())
	var uid := ItemInstance._next_uid
	var text := Intel.describe(run, node)
	t.eq(ItemInstance._next_uid, uid, "不消耗实物编号")
	t.eq(JSON.stringify(run.to_dict()) == before, true, "不改变存档")
	t.eq(Intel.describe(run, node), text, "重复查看")
	return text


static func run_fog(t: TestCase) -> void:
	var keep := UiText.lang
	for chapter in ["free_mode", "clockwork_hourglass"]:
		var c := TestSupport.load_content(chapter, ["events", "buffs"])
		for d in [Fog._eleven(), Guard._twelve()]:
			t.begin("Q31 · %s %s" % [chapter, d.id])
			var run := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null, [], d)
			run.pick_spawn(run.map.entry_ids[0])
			var core := _core(run)
			NodeTooltip.text_for(run, run.chapter, core)
			for lang in ["zh", "en"]:
				UiText.lang = lang
				t.eq(_read(t, run, core), "", "未见")
			run.intel_seen[core.id] = true
			for lang in ["zh", "en"]:
				UiText.lang = lang
				var text := _read(t, run, core)
				print("Q31 ", chapter, " ", d.id, " ", lang, " ", core.content.get("enemy"), " ", text)
				t.check(text != "", "已见")
				var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
				t.eq(_read(t, back, _core(back)), text, "重载")
			var r: Dictionary = core.content.get(EnemyKit.REINFORCE_KEY, {})
			if not r.is_empty():
				var guard := run.map.get_node(r.guard)
				run.events._guard_won(guard, guard.content, {"treasure": []})
				t.check(not _read(t, run, core).contains("50%"), "撤销增援")
	UiText.lang = keep


static func run_route(t: TestCase) -> void:
	for chapter in ["free_mode", "clockwork_hourglass"]:
		var c := TestSupport.load_content(chapter, ["loadouts", "events", "buffs"])
		for detour in [false, true]:
			var original := _trip(t, c, detour, false)
			t.eq(_trip(t, c, detour, true), original, "同路线战斗与掉落不变")


static func _trip(t: TestCase, c: TestSupport.Content, detour: bool, preview: bool) -> Array:
	t.begin("Q31 · %s 实走，绕行 %s" % [c.chapter.id, detour])
	var f := Support.flow(c, "q31")
	f.meta.grant_unlock(Guard._twelve().requires_unlock)
	f.meta.grant_unlock(&"main:clockwork_hourglass")
	var kit := Nodes._kit(c).duplicate() as LoadoutDef
	kit.items = [&"bag_leather", &"bag_leather", &"bag_leather", &"chana", &"shortsword"]
	var run := f.begin(c.chapter, kit, 5, [], null, [], Guard._twelve())
	if run == null:
		t.check(false, "出征")
		return []
	f.pick_spawn(run.map.entry_ids[0])
	var core := _core(run)
	var data: Dictionary = core.content.get(EnemyKit.REINFORCE_KEY, {})
	var guard := int(data.get("guard", -1))
	var fights: Array[BattleResult] = []
	run.events.battle_finished.connect(func(n: MapNode, result: BattleResult, _won: bool):
		if n.id == core.id:
			fights.append(result))
	print("Q31 ", c.chapter.id, " seed=5 detour=", detour, " guard=", guard, " core=", core.id, " spawn=", run.travel.current_id)
	if detour and guard >= 0:
		t.check(Support.walk_to(f, guard), "先打守卫")
		print("after guard ", core.content.get("reinforce"), " screen=", f.screen, " at=", run.travel.current_id)
	var dist := {core.id: 0}
	var queue: Array[int] = [core.id]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		for nb in run.map.neighbors(cur):
			if nb != guard and not dist.has(nb):
				dist[nb] = dist[cur] + 1
				queue.append(nb)
	if detour:
		dist[guard] = 99
	for step in 40:
		var at := run.travel.current_id
		NodeTooltip.text_for(run, run.chapter, core)
		if dist.get(at, 99) <= 1 or run.is_over():
			break
		var best := -1
		for n in run.travel.available_moves():
			if dist.has(n) and (best < 0 or dist[n] < dist[best]):
				best = n
		if best < 0 or not f.step_to(best):
			break
		Support.settle(f)
	var text := _read(t, run, core) if preview else ""
	if preview:
		print("before core ", run.travel.current_id, " screen=", f.screen, " intel=", text)
		t.check(text != "" and text.contains("50%") == (not detour), "当前增援")
	var removed := false
	for item: ItemInstance in run.board.items():
		if item.def.id == &"chana":
			removed = InventoryService.transfer_auto(run.board, item.uid, run.storage) and run.equip(item.uid)
			break
	t.check(removed, "重新摆放刹那")
	t.check(Support.walk_to(f, core.id, GameFlow.Screen.PREBATTLE), "走到核心")
	var enemy := run.events.pending_battle_spec()
	if preview and enemy != null:
		t.eq(Intel.defenses(enemy), text.split("\n首领")[0], "战前读数一致")
		if c.chapter.id == &"clockwork_hourglass":
			var ctx: BattleContext = Reactions._run([])
			ctx.sides[1].immune_buffs = enemy.immune_buffs
			for status in ["poison", "bleed"]:
				Reactions._apply(status, 2).apply(Reactions._rc(ctx))
				t.eq(ctx.sides[1].stacks_of(StringName(status)), 0, "大钟免疫 " + status)
	t.check(f.screen == GameFlow.Screen.PREBATTLE and f.start_battle(), "开战")
	var snapshot := [run.travel.clock.total, run.tally.duplicate(), run.intel_seen.duplicate()]
	if run.pending_loot != null:
		snapshot.append(run.pending_loot.items().map(func(it): return it.def.id))
	t.eq(fights.size(), 1, "核心战斗")
	if not fights.is_empty():
		var block := 0
		var triggers := 0
		for ev in fights[0].log:
			if ev.side == 1 and ev.name == BattleEvent.DAMAGE:
				block = maxi(block, ev.get_int(&"block"))
			if ev.side == 1 and Guard._stacked(ev) and ev.get_name(&"buff") == &"guard_aegis":
				triggers += 1
			if ev.side == 1 and ev.name == BattleEvent.RESOURCE_CHANGED and ev.get_name(&"key") == BattleStats.RES_HP and ev.get_int(&"delta") >= StatMath.from_float(108.0):
				triggers += 1
		t.eq(triggers, 0 if detour else 1, "实战增援次数")
		t.eq(run.tally.boss_won, 1, "核心结算一次")
		t.check(block > 0 and (not preview or text.contains(str(StatMath.to_float(block)))), "实际物理格挡")
		snapshot.append([block, triggers, fights[0].winner, fights[0].log.size()])
		print("Q31 winner=", fights[0].winner, " block=", StatMath.to_float(block), " triggers=", triggers, " events=", fights[0].log.size(), " phase=", run.phase)
	Support.cleanup("q31")
	return snapshot


static func run_exit(t: TestCase) -> void:
	t.begin("Q31 · 看完直接撤离")
	var c := Nodes._content()
	var f := Support.flow(c, "q31_exit")
	var run := f.begin(c.chapter, Nodes._kit(c), 5)
	f.pick_spawn(run.map.entry_ids[0])
	t.check(not _read(t, run, _core(run)).is_empty(), "已看核心")
	var near := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"extract")
	t.check(Support.walk_to(f, int(near.id), GameFlow.Screen.EVENT) and f.extract(), "直接撤离")
	t.check(f.result != null and f.result.is_extracted() and f.meta.boss_kills == 0, "没有核心首胜")
	Support.cleanup("q31_exit")
