## LOSS-01 看看这一场（并进回放簿）：出力、等耐力的数和战记逐条加起来一样；拖时间线两张棋盘跟着变；没有伤害、没有对手棋盘、超时、旧日志各看一次；
## 两个入口（战败结算、回放簿）；打开不到 0.3 秒
extends RefCounted

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const N272 := preload("res://tests/battle/test_battle_narrator_272.gd")
const PREFIX := "loss_01"
const SLOTS := "user://test_loss_01_slots"
const KIT := [[&"longsword", 1, 0], [&"hardwood_spear", 5, 0], [&"knife", 2, 0], [&"whetstone", 3, 1], [&"rope_coil", 4, 0], [&"round_shield", 0, 4]]


## 在雷鸣山径上打一场精英，返回开着的游戏；[param hp] 小就输，体力只剩一格，输了这一局就完
static func fight(root: Window, hp: float) -> Node:
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	f.slots = SaveSlots.new(SLOTS)
	f.slot = 1
	var why := NodeTrial.enter(f, {"kind": "elite", "id": "tusk_boar", "chapter": "thunder_ridge", "seed": 3, "vitality": 1, "strength": 6})
	if why != "":
		push_error(why)
	var rs := f.run
	rs.board.clear()
	for x in [0, 3]:
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 0))
		rs.board.place(ItemInstance.create(rs.items.get_def(&"bag_leather")), Vector2i(x, 3))
	for row in KIT:
		rs.board.place(ItemInstance.create(rs.items.get_def(row[0])), Vector2i(row[1], row[2]))
	rs.player_baseline = CombatantBaseline.with_hp(hp)
	rs.player_baseline.base_stats["max_stamina"] = 30.0     # 三把武器抢着用，总有等的
	f.start_battle()
	return game


static func last_doc(f: GameFlow) -> Dictionary:
	var dir := f.replays_dir()
	return RunReplays.read(RunReplays.path_of(dir, RunReplays.count(dir)))


static func done(game: Node) -> void:
	game.queue_free()
	S.cleanup(PREFIX)
	RunReplays.keep_only(SLOTS + "/1", "")


static func frame_numbers(t: TestCase, root: Window) -> void:
	t.begin("LOSS-01 · 三样的数：和日志逐条加起来一样，任何一刻都是；等耐力的次数和战记那几行一样")
	var game := fight(root, 90.0)
	var f: GameFlow = game.flow
	var doc := last_doc(f)
	var r := RunReplays.result_of("", doc, f.buff_defs)
	t.eq(r.winner, 1, "输了这场")
	var recap := FightRecap.of(r)
	for part: float in [0.35, 1.0, 0.6, 0.0]:     # 来回拖
		var at := int(r.duration * part)
		var dealt := [0, 0]
		var by := [{}, {}]
		for e in r.log:
			if e.name == BattleEvent.DAMAGE and e.time <= at and e.get_int(&"amount") >= 0:
				var src := e.get_int(&"source_side", -1)
				if src == e.side or (src < 0 and e.get_int(&"uid") == 0 and not e.payload.has("origin") and not e.payload.has("reaction") and DamagePacket.route_of_event(e) != DamagePacket.Route.DOT):
					continue
				var n := e.get_int(&"amount") + maxi(0, e.get_int(&"absorbed"))
				dealt[1 - e.side] += n
				if e.get_int(&"uid") != 0 and not e.payload.has("reaction") and DamagePacket.route_of_event(e) != DamagePacket.Route.DOT:
					by[1 - e.side][e.get_int(&"uid")] = int(by[1 - e.side].get(e.get_int(&"uid"), 0)) + n
		for side in 2:
			var m := recap.meter(side, at)
			var shred := 0
			for ty in [DamageMeter.ARMOR_TYPE, DamageMeter.HEAL_CUT_TYPE]:
				shred += int(m.by_type.get(String(ty), 0))
			t.eq(m.total - shred, dealt[side], "第 %d 成，%s打出的总数" % [part * 10, "我方" if side == 0 else "对手"])
			for row in m.rows(DamageMeter.ITEM):
				var plain := int(row["amount"]) - int(row["types"].get(String(DamageMeter.ARMOR_TYPE), 0))
				t.eq(plain, int(by[side].get(row["key"], 0)), "这一件")
	var first := {}
	var sum := {}
	for e in r.log:
		if e.side == 0 and e.name == BattleEvent.ITEM_SKIPPED and String(e.payload.get(RuleEngine.SHORT, "")) == "stamina" and not first.has(e.get_int(&"uid")):
			first[e.get_int(&"uid")] = e.time
		elif e.side == 0 and e.name == BattleEvent.ITEM_FIRED and first.has(e.get_int(&"uid")):
			var u := e.get_int(&"uid")
			sum[u] = int(sum.get(u, 0)) + e.time - int(first[u])
			first.erase(u)
	for u in first:
		sum[u] = int(sum.get(u, 0)) + r.duration - int(first[u])
	t.check(not sum.is_empty(), "这一场真有等耐力的")
	t.eq(recap.waited(r.duration), sum, "等了几秒")
	var top := recap.heaviest(r.duration)
	t.check(not top.is_empty() and int(top[2]) <= recap.meter(1, r.duration).total, "有最重的一下")
	done(game)


static func frame_sheet(t: TestCase, root: Window) -> void:
	t.begin("LOSS-01 · 战败结算有【看看这一场】，点开就是回放簿的出力那一样；拖时间线两张棋盘跟着变；Esc 只关回放簿")
	var game := fight(root, 90.0)
	var f: GameFlow = game.flow
	NodeTrial.play(f)
	t.check(f.result != null and not f.result.is_extracted(), "这一局完了")
	var page = null
	for n in root.find_children("*", "", true, false):
		if n is GameScreen and "recap_key" in n:
			page = n
	t.check(page != null and page.recap_key != null, "有这枚键")
	if page == null or page.recap_key == null:
		done(game)
		return
	page.recap_key.pressed.emit()
	var book: ReplayBookScreen = game.replays()
	t.eq([book.current_path(), book.shown_view], [f.lost_fight(), FightRecap.POWER], "输掉的那一场，先看出力")
	t.check((book.tabs[FightRecap.WAIT] as Button).visible, "等耐力也有")
	t.eq(book.now_at(), book.recap.duration, "停在末尾")
	var bars := func(m: Dictionary) -> int: return m.values().filter(func(v: Dictionary) -> bool: return v.has("bar")).size()
	var full: int = bars.call(book.marks[0].marks)
	t.check(full > 0, "武器上有条")
	for side in 2:
		t.eq(book.marks[side].marks.values().filter(func(m: Dictionary) -> bool: return m.has("ring")).size(), 1, "最重的一下每边只标一件")
	book.curves.moved.emit(0)
	book._process(0.0)
	t.eq(book.now_at(), 0, "拖到头")
	t.check(bars.call(book.marks[0].marks) < full, "开场只有先手的长矛动过：%s" % str(book.marks[0].marks))
	t.check(book.marks[1].marks.is_empty(), "也还没挨打")
	book.show_view(FightRecap.WAIT)
	book.view.skip_to_end()
	book._process(0.0)
	t.check(book.marks[0].marks.values().any(func(m: Dictionary) -> bool: return m.has("text")), "等了几秒写在道具上")
	book.show_view(ReplayBookScreen.PLAY)
	t.eq([book.marks[0].marks, book.marks[1].marks], [{}, {}], "回到回放：棋盘上不画")
	t.check(game.escape() and game.replays() == null, "Esc 关了回放簿")
	t.check(is_instance_valid(page) and not page.is_queued_for_deletion(), "结算还在")
	done(game)


static func frame_odd(t: TestCase, root: Window) -> void:
	t.begin("LOSS-01 · 缺东西的场次：没有伤害、没有对手棋盘、超时、旧日志")
	var game := fight(root, 90000.0)
	t.eq(game.flow.lost_fight(), "", "赢了的不算输掉的一场")
	game.open_replays("")
	var book: ReplayBookScreen = game.replays()
	var board := GridInventory.new(Vector2i(6, 6), 0, true)
	board.loose_cells = true
	var sword := ItemInstance.create(game.flow.items.get_def(&"shortsword"))
	board.place(sword, Vector2i(1, 1))
	var calm := BattleResult.new()
	calm.duration = StatMath.from_float(60.0)
	calm.initial = {"sides": [{"resources": {&"hp": [100, 100], &"stamina": [10, 10]}}, {"resources": {&"hp": [80, 80], &"stamina": [10, 10]}}]}
	calm.log = [BattleEvent.make(BattleEvent.BATTLE_START, 0, -1), BattleEvent.make(BattleEvent.BATTLE_END, calm.duration, -1, {"winner": -1})] as Array[BattleEvent]
	book.show_fight({"boards": [board.to_dict(), board.to_dict()]}, calm)     # 超时、谁也没碰着谁
	book.show_view(FightRecap.POWER)
	t.eq(book.marks[0].marks, {book.view.board_view(0).inventory.items()[0].uid: {"veil": RecapMarks.GREY}}, "没出过手的剑是灰的")
	t.eq(book.curves.lanes().size(), 1, "生命那条线照画")
	t.eq([book.aside(0), book.aside(1)], ["", ""], "没有伤害：一样也没有")
	book.show_view(FightRecap.WAIT)

	var hits: BattleResult = N272._result()
	book.show_fight({"boards": [board.to_dict(), {}], "item_names": [{3: "短剑"}, {9: "毒牙"}]}, hits)
	t.eq(book.shown_view, FightRecap.WAIT if (book.tabs[FightRecap.WAIT] as Button).visible else ReplayBookScreen.PLAY, "这一样没有了就回到回放")
	book.show_view(FightRecap.POWER)
	t.check(book.marks[1].marks.is_empty() or book.view.board_view(1).inventory != null, "没有对手棋盘：不画")
	t.check(book.aside(1).contains("毒牙 10"), "写成一行：%s" % book.aside(1))
	t.eq(book.curves.lanes().size(), 0, "旧日志没有开场的数：曲线不画")

	hits.log.insert(3, BattleEvent.make(BattleEvent.ITEM_SKIPPED, StatMath.from_float(1.0), 0, {"uid": 3, "ready_at": 0}))     # 早先只写「跳过」
	book.show_fight({"boards": [board.to_dict(), board.to_dict()]}, hits)
	t.check(not (book.tabs[FightRecap.WAIT] as Button).visible, "说不清缺什么的，等耐力那一样不摆")
	done(game)
