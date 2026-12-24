extends RefCounted

const Ref := preload("res://tests/ui/test_q30_ruins.gd")
const S := Ref.S
const Q := Ref.Q


static func frame_rewards(t: TestCase, root: Window) -> void:
	t.begin("Q30 核心回报")
	for chapter in [&"free_mode", &"clockwork_hourglass"]:
		for seed_value in ([2, 5, 11, -5, -2] if chapter == &"clockwork_hourglass" else [2, 5]):
			var game = Ref.Setup._game(root, "q30reward")
			_trip(t, game, chapter, seed_value)
			game.free()
			S.cleanup("q30reward")


static func _trip(t: TestCase, game, chapter: StringName, value: int) -> void:
	var f: GameFlow = game.flow
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(f.enemies)     # RUINS-BOSS-03：看的是守卫和导师那套核心奖励
	f.meta.core_clears.append(chapter)
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == chapter:
			s.choose_chapter(i)
	s.next_page()
	s.next_page()
	s.choose_difficulty(0)
	s.set_run_seed(absi(value))
	if s.needs_spawn():
		s.pick_spawn(s.preview().entry_ids()[0])
	if not S.depart(s):
		t.check(false, "准备页")
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	var n := Q._core(r)
	t.check(CoreRewards.valid(r, r.core_reward), "正式抽选")
	r.player_baseline = CombatantBaseline.with_hp(10000)
	for weapon in [&"chana", &"shortsword"]:
		var inst := ItemInstance.create(f.items.get_def(weapon))
		t.check(r.storage.admit(inst) and r.equip(inst.uid), "辅助配装")
	if not Ref.Trip._walk(f, n.id) or f.screen != GameFlow.Screen.PREBATTLE:
		t.check(false, "核心待战")
		return
	if value == -2:
		t.check(r.events.smite_pending_battle(), "脚本代胜")
		t.check(not r.core_reward.spent and r.core_reward_box == null, "代胜没有专属回报")
		return
	if not f.start_battle():
		t.check(false, "到达并开战")
		return
	print("REWARD ", value, " ", r.travel.history, " ", r.core_reward, " loot=", r.pending_loot != null)
	t.check(r.core_reward.get("spent", false), "战胜消费机会")
	t.check(not r.events.last_battle.has("core_reward"), "胜利凭据消费")
	var ticket := r.events.boss_ticket
	if ticket != &"":
		t.eq(r.tally.get(NodeEvents.TICKET_TALLY + String(ticket), 0), 1, "原核心券只发一次")
	var screen = game.overlay()
	screen._end_intro()
	screen.view().skip_to_end()
	screen.proceed()
	var item_case := chapter == &"clockwork_hourglass" and absi(value) == 5
	if item_case or value == 11:
		t.eq(f.screen, GameFlow.Screen.LOOT, "正式拾取入口")
		var before: Variant = JSON.parse_string(JSON.stringify(r.core_reward.result))
		t.check(f.save_and_quit() and f.continue_run(), "拾取前存退")
		r = f.run
		if r == null or r.pending_loot == null:
			t.check(false, "续玩有战利品")
			return
		t.eq(JSON.parse_string(JSON.stringify(r.core_reward.get("result", {}))), before, "存退不重抽")
		t.check(r.core_reward_box == r.pending_loot, "同一容器")
		print("BOX ",value," ",r.core_reward," ",f.screen)
		var original_box := r.pending_loot
		r.pending_loot = GridInventory.new(Vector2i(2, 2), 0, false)
		t.check(not r.to_dict().core_reward.pending, "换箱不继承显示资格")
		r.pending_loot = original_box
		var invalid := r.core_reward.duplicate(true)
		invalid.spent = false
		var kept := r.core_reward
		r.core_reward = {}
		CoreRewards.restore(r, invalid)
		t.check(r.core_reward.is_empty(), "已胜不能恢复机会")
		CoreRewards.restore(r, null)
		t.check(r.core_reward.is_empty(), "无标记不补建")
		r.core_reward = kept
		var overlay = game.overlay()
		var tag = overlay.find_child("CoreReward", true, false)
		t.check(tag != null and not tag.visible, "未揭示不显示")
		overlay.loot_view().skip()
		t.check(tag != null and tag.visible, "揭示结果")
		if item_case:
			t.eq(r.core_reward.result.get("old"), "mainspring", "原普通主发条")
			t.eq(r.core_reward.result.get("item"), "brass_gear", "黄铜齿轮")
			var uid := -1
			for inst in r.pending_loot.items():
				if inst.def.id == &"brass_gear":
					uid = inst.uid
			t.check(uid >= 0, "装袋黄铜齿轮")
			if value == 5:
				t.check(f.take_loot(uid), "实拾齿轮")
				t.check(InventoryService.transfer_auto(r.storage, uid, original_box), "主动放回")
				t.eq(JSON.parse_string(JSON.stringify(r.core_reward.result)), before, "放回不重发")
				t.check(f.take_loot(uid), "取回同一件")
			else:
				f.discard_loot()
	S.settle(f)
	t.check(f.result != null and f.result.is_extracted(), "撤离")
	if item_case:
		var count := 0
		for inst in f.meta.warehouse.items() + f.meta.board.items():
			if inst.def.id == &"brass_gear":
				count += 1
		print("BACK ",value," gears=",count)
		t.eq(count, 1 if value == 5 else 0, "实际带回")
		t.check(f.meta.core_clues.is_empty(), "实物不附送线索")
	if value == 11:
		t.check(" ".join(Ref.Journal.entries(f)).contains("齿轮中继摆法图解"), "营地见闻可重看")
	print("CAMP ", f.meta.core_clues)
