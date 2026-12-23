extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Trade := preload("res://tests/run/test_q39_caravan.gd")


static func frame_eve(t: TestCase, root: Window) -> void:
	t.begin("Q41 限时物资")
	for name in [&"free_mode", &"clockwork_hourglass"]:
		var samples := []
		for mode in ["take", "off", "bypass", "leave", "late", "loss"]:
			var game = Setup._game(root, "q41")
			_trip(t, game, name, 17 if name == &"free_mode" else 10, mode, samples)
			game.free()
			S.cleanup("q41")
		t.check(samples.size() == 2 and samples[0] == samples[1], "同种子常规奖励与出口相同")


static func _trip(t: TestCase, game, name: StringName, value: int, mode: String, samples: Array) -> void:
	var f: GameFlow = game.flow
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == name:
			var plain := s._chapters[i].duplicate() as ChapterDef     # HUNTER-02 在固定路线之后才加本地猎手：固定种子照原来的七名走
			plain.local_hunter = &""
			s._chapters[i] = plain
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(12 if name == &"clockwork_hourglass" else 0)
	s.set_run_seed(value)
	s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		t.check(false, "出征")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for weapon in [&"chana", &"shortsword"]:
		if mode == "loss":
			break
		var inst := ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助装备")
	var n: MapNode = null
	var exits := []
	for x: MapNode in r.map.nodes.values():
		if x.content.has("eve"):
			t.check(n == null, "单点")
			n = x
		if x.type == &"extract":
			exits.append([x.id, PaidExtracts.fee_of(x)])
	print("Q41 ", name, " seed=", value, " ", mode, " spawn=", r.travel.current_id, " exits=", exits)
	if n == null:
		t.check(false, "无目标")
		return
	var label: String = game.base()._view.eve_label(n)
	print("Q41 target=", n.id, " ", n.content.eve, " label=", label)
	t.check(Trade._stop(r) == null and not label.is_empty(), "互斥可见")
	if mode == "bypass":
		var ok := Trade._exit(f, n.id)
		print("Q41 bypass ", r.travel.history, " spent=", r.travel.clock.total, " exit=", ok)
		t.check(ok and not r.travel.history.has(n.id) and not n.content.eve.paid, "绕行")
		return
	var item := StringName(n.content.eve.item)
	if mode == "off":
		n.content.erase("eve")
		var old_run := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, f.items, f.enemies, f.sets)
		t.check(old_run != null and not old_run.map.get_node(n.id).content.has("eve"), "旧局不补抽")
	var reached := S.walk_to(f, n.id, GameFlow.Screen.PREBATTLE)
	print("Q41 route ", r.travel.history, " spent=", r.travel.clock.total, " pre=", reached)
	if mode == "late":
		r.travel.clock.spend(DisasterEve.remaining(n, r.travel.clock))
		t.eq(game.base()._view.eve_label(n), "", "归零关闭")
	if mode == "loss":
		r.player_baseline = CombatantBaseline.with_hp(1)
	var wins: int = r.tally.battles_won
	var started := reached and f.start_battle()
	print("Q41 started=", started, " screen=", f.screen, " won=",r.tally.battles_won, " paid=",n.content.get("eve"))
	if mode == "loss":
		t.check(started and r.tally.battles_won == wins and not n.content.eve.paid, "战败无赠品")
		return
	if not started or r.pending_loot == null:
		t.check(false, "未产生战利品")
		return
	var loot := r.pending_loot.items().map(func(v):return [v.def.id, v.charges(), v.rotation])
	print("Q41 victory ", n.content.enemy, " coins=", r.wallet.balance, " loot=", loot, " eve=", n.content.get("eve"))
	if mode == "late":
		t.check(not n.content.eve.paid and loot == samples[0][3], "逾期普通胜利")
		return
	f.resume()
	if mode == "leave":
		var old := r.pending_loot.items().size()
		var restored := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, f.items, f.enemies, f.sets)
		if restored == null or restored.pending_loot == null:
			t.check(false, "战利品读回")
			return
		var copy := restored.map.get_node(n.id)
		t.check(copy.content.eve.paid and not DisasterEve.pay(copy, restored.travel, f.items, restored.pending_loot) and restored.pending_loot.item_count() == old, "读回回访不重发")
		f.discard_loot()
		S.settle(f)
		t.check(n.content.eve.paid and not DisasterEve.pay(n, r.travel, f.items, GridInventory.new()), "放弃不补领")
		return
	if mode == "take":
		var last: ItemInstance = r.pending_loot.items().back()
		t.check(n.content.eve.paid and last.def.id == item, "一次奖励")
		loot.pop_back()
		t.check(f.take_loot(last.uid) and r.equip(last.uid), "拿取并装备")
	samples.append([exits, n.content.enemy, r.wallet.balance, loot])
	if mode == "off":
		return
	f.discard_loot()
	S.settle(f)
	var done := Trade._exit(f, -1)
	print("Q41 return ", r.travel.history, " extracted=", done)
	if not done:
		t.check(false, "无法撤离")
		return
	var count := r.board.items().filter(func(v):return v.def.id == item).size()
	var initial := f.meta.warehouse.items().filter(func(v):return v.def.id == item).size()
	var cargo := f.meta.board.items().filter(func(v):return v.def.id == item).size()
	print("Q41 carried ", item, " board=", count, " returned=", cargo)
	f.store_all()
	f.finish_result()
	var gained := f.meta.warehouse.items().filter(func(v):return v.def.id == item).size() - initial
	print("Q41 warehouse +", gained)
	t.check(gained == cargo and count > 0 and count == cargo and f.result.is_extracted(), "实物入库")


static func run_edges(t: TestCase) -> void:
	t.begin("Q41 无候选及满格")
	var c := TestSupport.load_content("free_mode", ["loadouts", "events"])
	var f := S.flow(c, "q41edges")
	var r := f.begin(c.chapter, preload("res://tests/ui/test_node_screens.gd")._kit(c), 6)
	f.pick_spawn(r.map.entry_ids[0])
	var stop := Trade._stop(r)
	DisasterEve.register(r, [], [])
	t.check(stop != null and Trade._stop(r) == stop, "无候选保留商队")
	var n := r.current_node()
	n.type = &"battle"
	n.state = MapNode.State.UNVISITED
	n.content = {"eve":{"paid":false,"until":r.travel.clock.total + 1,"item":"antler","node":n.id}}
	var full := GridInventory.new(Vector2i(2, 2))
	for x in 2:
		for y in 2:
			full.set_blocked(Vector2i(x, y), true)
	var backpack := full.layout_copy()
	t.check(DisasterEve.pay(n, r.travel, r.items, full) and full.size.y == 4, "满容器加高")
	var inst: ItemInstance = full.items()[0]
	t.check(not InventoryService.transfer_auto(full, inst.uid, backpack) and full.has_item(inst.uid), "背包满保留在战利品")
	t.check(not DisasterEve.pay(n, r.travel, r.items, full) and full.item_count() == 1, "重复回调")
	S.cleanup("q41edges")
