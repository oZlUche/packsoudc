extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")


## 每趟之间真的过几帧：换下来的页要到帧末才放掉，二十一趟挤在一帧里会吃到五个 G
static func wait_quick(t: TestCase, root: Window) -> void:
	t.hold()
	t.begin("Q119 · 结算回营再出征")
	var game = Fixture._game(root, "q119", false)
	var f: GameFlow = game.flow
	var s = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var samples := [[], []]
	for i in 21:
		var quick := i % 2 == 1
		var start := Time.get_ticks_usec()
		var old := f.run
		if i > 0:
			f.store_all()
			f.finish_result()
			var b: ExpeditionBoard = game.base().expedition_board()
			if quick:
				if b.quick_btn == null:
					print("Q119 no button ", f.has_save(), f.meta.history[0].keys())
					t.check(false, "快捷入口")
					break
				b.quick_btn.pressed.emit()
				b.quick_btn.pressed.emit()
			else:
				b.start_btn.pressed.emit()
			s = game.base()
		if not quick:
			s.next_page()
			s.next_page()
		if s._page != 2:
			print("Q119 fallback ", s._page, " ", s.meal_unconfirmed(), " ", s._pending.size(), " ", s.scale_id, " ", f.meta.history[0].get("scale"), " ", s.chapter().id)
			t.check(false, "直接选点")
			break
		s.set_run_seed(5)
		if s.needs_spawn():
			s.pick_spawn(s.preview().entry_ids()[0])
		var funds := f.meta.funds
		var tickets := f.meta.tickets.duplicate()
		if not Support.depart(s) or f.run == old:
			t.check(false, "新局")
			break
		Support.skip_opening_pick(game.base(), f.run)
		t.check(f.run.travel.available_moves().size() > 0, "可以移动")
		if i > 0:
			t.check(old.run_id != f.run.run_id, "不同局")
			samples[int(quick)].append(Time.get_ticks_usec() - start)
		t.check(f.meta.funds == funds and f.meta.tickets == tickets, "未付费")
		if quick:
			t.check(not s.depart(), "不能双发")
		var goal := -1
		for id in f.run.map.node_ids():
			var node := f.run.map.get_node(id)
			if NodeEvents.effective_type(node) == &"extract" and PaidExtracts.fee_of(node) == 0:
				goal = id
				break
		print("Q119 ", i, " ", f.run.chapter.id, " phase ", f.run.phase, " goal ", goal, " start ", f.run.travel.current_id)
		if goal >= 0:
			f.run.travel.start_at(f.run.map.neighbors(goal)[0])
			t.check(f.step_to(goal), "移动至出口")
		if not f.extract():
			t.check(false, "撤离")
			break
		await root.get_tree().process_frame
		await root.get_tree().process_frame
	print("Q119 us ", samples)
	t.eq(samples[1].size(), 10, "十次快捷")
	t.eq(samples[0].size(), 10, "十次普通")
	game.free()
	Support.cleanup("q119")
	t.release()
