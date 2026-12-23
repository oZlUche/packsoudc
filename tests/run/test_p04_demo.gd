## P04-4 · 「试试留空」演示（A10 前半）：草稿局隔离、演示副本手算、入口条件、体验状态存读
extends RefCounted

const Flow := preload("res://tests/run/test_p04_flow.gd")
const Trial := preload("res://core/run/layout_trial.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["faiths"])


static func _blk(trial: Trial, uid: int) -> int:
	var values: Dictionary = trial.measure().values
	return roundi(StatMath.to_float(values.get(uid, {}).get(BattleStats.BLOCK, -999 * StatMath.ONE)))


static func run_build_isolated(t: TestCase) -> void:
	t.begin("P04-4 · 演示草稿局：实盘存档、编号、随机数、时钟一样不动")
	var c := _content()
	var s := Flow._start(c, 7, true)
	t.not_null(s, "开局")
	if s == null:
		return
	var before := s.to_dict()
	var next_uid := ItemInstance._next_uid
	var rng := s.rng.to_dict()
	var scratch := EmptySlotDemo.build(s)
	t.not_null(scratch, "四件都在就建得出来")
	if scratch == null:
		s.dispose()
		return
	t.eq(ItemInstance._next_uid, next_uid, "编号计数器拨回")
	t.eq(s.rng.to_dict(), rng, "随机数没动")
	t.eq(s.to_dict(), before, "实盘存档逐字节不变")
	var ids := EmptySlotDemo.uids(scratch)
	t.eq(ids.size(), 4, "四件演示副本")
	for key in ids:
		t.check(int(ids[key]) >= EmptySlotDemo.UID_BASE, "%s 用借来的编号" % key)
		t.check(not s.board.has_item(int(ids[key])) and not s.storage.has_item(int(ids[key])), "%s 不在实盘" % key)
	t.check(scratch.board.has_item(ids["pack"]) and scratch.board.has_item(ids["shield"]), "孤王行囊和盾在草稿棋盘")
	t.eq(scratch.board.bag_of(ids["shield"]), ids["pack"], "盾在孤王行囊里")
	t.check(scratch.storage.has_item(ids["satchel"]) and scratch.storage.has_item(ids["filler"]), "挎包和纱布在暂存")
	t.eq(scratch.board.size, s.board.size, "棋盘同尺寸")
	var trial := Trial.new(scratch, true)
	t.eq(_blk(trial, ids["shield"]), 8, "起点格挡 8（6 格包占 2、空 4：4 + 4）")
	t.check(not trial.confirm(), "演示不能确认")
	t.eq(trial.reason, "trial.demo_refuse", "拒绝原因")
	t.eq(s.to_dict(), before, "试过之后实盘仍不变")
	s.dispose()


static func run_demo_moves(t: TestCase) -> void:
	t.begin("P04-4 · 演示手算：加纱布 8→4、拿走回 8、换挎包 6、挎包加纱布仍 6、旋转、撤销")
	var c := _content()
	var s := Flow._start(c, 9, true)
	if s == null:
		t.check(false, "开局")
		return
	var scratch := EmptySlotDemo.build(s)
	var ids := EmptySlotDemo.uids(scratch)
	var trial := Trial.new(scratch, true)
	var shield: int = ids["shield"]
	t.eq(_blk(trial, shield), 8, "独占 8")
	var spot := Vector2i(2, 0)
	t.check(trial.move(ids["filler"], spot, 0), "纱布放进孤王行囊")
	t.eq(_blk(trial, shield), 4, "第二件进包 4")
	t.check(trial.move(ids["filler"], Vector2i.ZERO, 0, [], true), "纱布挪回暂存")
	t.eq(_blk(trial, shield), 8, "拿走回 8")
	t.check(trial.undo(), "撤销")
	t.eq(_blk(trial, shield), 4, "撤销回到 4")
	t.check(trial.undo(), "再撤销")
	t.eq(_blk(trial, shield), 8, "回到起点 8")
	# 换包：铆钉挎包整个顶替孤王行囊（盾跟着进新包）
	t.check(trial.move(ids["satchel"], Vector2i.ZERO, 0), "铆钉挎包换上")
	t.check(not trial.board.has_item(ids["pack"]), "孤王行囊回暂存")
	t.eq(trial.board.bag_of(shield), ids["satchel"], "盾在挎包里")
	t.eq(_blk(trial, shield), 6, "挎包 6")
	var free := Vector2i(-1, -1)
	for y in trial.board.size.y:
		for x in trial.board.size.x:
			if free.x < 0 and trial.board.bag_at(Vector2i(x, y)) == ids["satchel"] and trial.board.cell_uid(Vector2i(x, y)) == GridInventory.EMPTY_UID:
				free = Vector2i(x, y)
	t.check(free.x >= 0, "挎包里还有空格")
	t.check(trial.move(ids["filler"], free, 0), "挎包加纱布")
	t.eq(_blk(trial, shield), 6, "加纱布仍 6")
	# 旋转：盾转 90° 仍在包里，效果不变
	t.check(trial.undo() and trial.undo(), "撤回到孤王")
	var at := trial.board.get_item(shield).origin
	t.check(trial.move(shield, at, 1) or trial.move(shield, Vector2i(0, 0), 1), "盾旋转")
	t.eq(trial.board.get_item(shield).rotation, 1, "转过来了")
	t.eq(_blk(trial, shield), 8, "旋转后仍独占 8")
	s.dispose()


static func run_offer_rules(t: TestCase) -> void:
	t.begin("P04-4 · 入口条件：只在新版废墟普通搜索正常结算后，处理过就不再给")
	var c := _content()
	var s := Flow._start(c, 11, true)
	if s == null:
		t.check(false, "开局")
		return
	var meta := MetaState.new()
	t.check(EmptySlotDemo.should_offer(meta, s, true, &"left"), "自己走：给")
	t.check(EmptySlotDemo.should_offer(meta, s, true, &"exhausted"), "搜满走：给")
	t.check(not EmptySlotDemo.should_offer(meta, s, true, &"encounter"), "遭遇：不给")
	t.check(not EmptySlotDemo.should_offer(meta, s, true, &"slipped"), "脱身：不给")
	t.check(not EmptySlotDemo.should_offer(meta, s, false, &"left"), "不是普通搜索：不给")
	t.check(not EmptySlotDemo.should_offer(null, s, true, &"left"), "没有账号：不给")
	var off := Flow._start(c, 11, false)
	if off != null:
		var off_node := Flow._search_node(off)
		var session := SearchSession.new(off_node, off.node_rules.search, c.items, RandomNumberGenerator.new())
		t.check(not EmptySlotDemo.is_normal_search(off, off_node, session), "旧路径的局不算")
		off.dispose()
	var node := Flow._search_node(s)
	t.not_null(node, "有普通搜索点")
	var rules := s.node_rules.search
	var curve := rules.encounter_curve.duplicate()
	rules.encounter_curve = [0.0] as Array[float]
	var opened := []
	s.events.search_opened.connect(func(n: MapNode, ses: SearchSession): opened.append(EmptySlotDemo.is_normal_search(s, n, ses)))
	s.events._open_search(node)
	rules.encounter_curve = curve
	t.eq(opened, [true], "开普通搜索：算")
	var res_node: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if ResourceNodes.is_resource(n):
			res_node = n
			break
	if res_node != null:
		t.check(not EmptySlotDemo.is_normal_search(s, res_node, s.events.current_search), "资源点：不算")
	else:
		t.skip("这张图没有资源点")
	var chest := SearchSession.new(node, s.node_rules.search, c.items, RandomNumberGenerator.new())
	chest.kind = SearchSession.KIND_CHEST
	t.check(not EmptySlotDemo.is_normal_search(s, node, chest), "宝箱 / 发掘：不算")
	t.check(not EmptySlotDemo.handled(meta), "没处理过")
	t.check(EmptySlotDemo.mark(meta, false), "跳过：状态变了")
	t.check(EmptySlotDemo.handled(meta) and not EmptySlotDemo.done(meta), "处理过、没真摆")
	t.check(not EmptySlotDemo.should_offer(meta, s, true, &"left"), "处理过：不再给")
	t.check(EmptySlotDemo.mark(meta, true), "后来从背包重看并完成：记真摆过")
	t.check(not EmptySlotDemo.mark(meta, true), "重复记不变")
	var back := MetaState.from_dict(meta.to_dict(), c.items)
	t.check(EmptySlotDemo.handled(back) and EmptySlotDemo.done(back), "存读后还记得")
	var fresh := MetaState.from_dict(MetaState.new().to_dict(), c.items)
	t.check(EmptySlotDemo.should_offer(fresh, s, true, &"left"), "没处理就存读：下次还给")
	s.dispose()


const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")


static func _game(root: Window, run_seed: int) -> Node:
	var c := NodeScreens._route_content()
	var p := Support.paths("p04demo")
	Support.cleanup("p04demo")
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.begin(c.chapter, NodeScreens._kit(c), run_seed)
	var map = game.base()
	if map.rules_open():
		map.close_rules()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	return game


## 在 [param node] 上真开一次普通搜索：搜一下、走人（遭遇关掉）
static func _search_once(s: RunState, node: MapNode) -> void:
	var rules := s.node_rules.search
	var curve := rules.encounter_curve.duplicate()
	rules.encounter_curve = [0.0] as Array[float]
	s.events._open_search(node)
	var session := s.events.current_search
	if session != null:
		if session.can_search():
			session.search()
		session.leave()
	rules.encounter_curve = curve


static func _windows(host: Node) -> Array:
	return host.find_children("*", "Window", true, false).filter(func(w): return w.get(&"demo") == true)


static func frame_map_offer(t: TestCase, root: Window) -> void:
	t.begin("P04-4 · 地图上：第一次普通搜索结算后出入口卡；跳过记处理过、给来源提示；再搜不再给；试试 → 演示窗、完成记真摆过，实盘不动")
	var game := _game(root, 7)
	var flow: GameFlow = game.flow
	var s := flow.run
	var map = game.base()
	t.check(s != null and s.build_sample, "新版废墟新局")
	if s == null:
		game.queue_free()
		return
	t.is_null(map.demo_offer(), "还没搜：没有入口卡")
	var first := Flow._search_node(s)
	_search_once(s, first)
	t.check(s.events.current_search == null, "搜索结算了")
	var card: EmptySlotOffer = map.demo_offer()
	t.not_null(card, "结算后出入口卡")
	if card == null:
		game.queue_free()
		return
	t.check(not EmptySlotDemo.handled(flow.meta), "卡在：还没记处理过")
	var rect := card.get_global_rect()
	var screen := Rect2(Vector2.ZERO, map.size)
	t.check(screen.encloses(rect), "卡整个在屏内")
	t.check(rect.position.x > screen.size.x * 0.4 and rect.position.y > screen.size.y * 0.5, "在右下角")
	t.eq(card.label.text, UiText.t("trial.demo_offer"), "卡上的话")
	t.check(game.overlay() == null or game.overlay().screen != GameFlow.Screen.EVENT, "不压着弹窗（非阻塞）")
	card.skip_button.pressed.emit()
	t.is_null(map.demo_offer(), "跳过：卡收起")
	t.check(EmptySlotDemo.handled(flow.meta) and not EmptySlotDemo.done(flow.meta), "记处理过、没真摆")
	var saved := MetaSave.read(s.items, game.meta_path)
	t.check(saved != null and EmptySlotDemo.handled(saved), "账号存档里也有")
	var shown: Array[String] = []
	for n in map.notice_widget().find_children("*", "Label", true, false):
		shown.append((n as Label).text)
	t.check(shown.any(func(x: String) -> bool: return x.contains(Names.of(s.items.get_def(EmptySlotDemo.PACK)))), "告示卷有来源提示（孤王行囊在哪找）")
	var second: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and n != first and not n.is_visited() and not ResourceNodes.is_resource(n):
			second = n
			break
	if second != null:
		_search_once(s, second)
		t.is_null(map.demo_offer(), "处理过：再搜不再给")
	else:
		t.skip("没有第二个普通搜索点")
	# 账号状态清掉（模拟没处理就存读），下一次合格搜索又给；这次「试试」
	flow.meta.coach_seen.erase(EmptySlotDemo.SEEN)
	var third: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and n != first and n != second and not n.is_visited() and not ResourceNodes.is_resource(n):
			third = n
			break
	if third == null:
		t.skip("没有第三个普通搜索点")
		game.queue_free()
		Support.cleanup("p04demo")
		return
	_search_once(s, third)
	card = map.demo_offer()
	t.not_null(card, "没处理：又给")
	if card == null:
		game.queue_free()
		Support.cleanup("p04demo")
		return
	var before := s.to_dict()
	var next_uid := ItemInstance._next_uid
	card.try_button.pressed.emit()
	t.is_null(map.demo_offer(), "试试：卡收起")
	var wins := _windows(map)
	t.eq(wins.size(), 1, "开了演示窗")
	if wins.size() == 1:
		var w = wins[0]
		t.check(w.trial.sandbox, "草稿局")
		t.eq(w.title, UiText.t("trial.demo_title"), "标题")
		var texts: Array[String] = []
		for b in w.find_children("*", "Button", true, false):
			texts.append((b as Button).text)
		t.check(not texts.has(UiText.t("trial.apply")), "没有「确认摆放」")
		t.check(texts.has(UiText.t("trial.demo_done")), "有「完成」")
		t.check(w._report.text.begins_with(w.demo_hint()) and w.demo_hint().contains(Names.of(s.items.get_def(EmptySlotDemo.SHIELD))), "右栏开头那句点名盾")
		var ids := EmptySlotDemo.uids(w._run)
		t.check(w.trial.move(ids["filler"], Vector2i(2, 0), 0), "放纱布")
		w._refresh()
		t.check(w._report.text.contains("8  ↓  4"), "右边写 8 ↓ 4")
		w._finish()
		t.check(EmptySlotDemo.handled(flow.meta) and EmptySlotDemo.done(flow.meta), "完成：处理过 + 真摆过")
	t.eq(s.to_dict(), before, "演示前后实盘存档不变")
	t.eq(ItemInstance._next_uid, next_uid, "编号没动")
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("p04demo")


static func frame_bag_review(t: TestCase, root: Window) -> void:
	t.begin("P04-4 · 背包窗里留着「试试留空」重看入口；旧路径的局没有")
	var game := _game(root, 9)
	var flow: GameFlow = game.flow
	var map = game.base()
	map.toggle_bag()
	var wins: Array = map._bag.find_children("*", "", true, false).filter(func(n): return n is BagWindow)
	t.eq(wins.size(), 1, "背包窗开着")
	if wins.size() == 1:
		var bw: BagWindow = wins[0]
		t.not_null(bw.demo_button, "有重看入口")
		t.eq(bw.demo_flow, flow, "带着账号")
		if bw.demo_button != null:
			t.eq(bw.demo_button.text, UiText.t("trial.demo_open"), "按钮字")
			bw.demo_button.pressed.emit()
			var demos := _windows(bw)
			t.eq(demos.size(), 1, "开了演示窗")
			if demos.size() == 1:
				demos[0]._close()
				t.check(EmptySlotDemo.handled(flow.meta) and not EmptySlotDemo.done(flow.meta), "关掉：记处理过")
	map.toggle_bag()
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("p04demo")
	var c := _content()
	var off := Flow._start(c, 9, false)
	t.check(off != null and not off.build_sample, "旧路径的局")
	if off != null:
		var bw := BagWindow.new()
		root.add_child(bw)
		bw.setup_bag(off, null, func(): pass)
		t.is_null(bw.demo_button, "旧路径：没有重看入口")
		bw.queue_free()
		off.dispose()


## 背包窗里开演示窗（重看入口），返回演示窗；开不了 null
static func _open_from_bag(map) -> Window:
	if map._bag == null:
		map.toggle_bag()
	var bags: Array = map._bag.find_children("*", "", true, false).filter(func(n): return n is BagWindow)
	if bags.is_empty() or (bags[0] as BagWindow).demo_button == null:
		return null
	(bags[0] as BagWindow).demo_button.pressed.emit()
	var demos := _windows(bags[0])
	return demos[-1] if not demos.is_empty() else null


static func _reset(flow: GameFlow) -> void:
	flow.meta.coach_seen.erase(EmptySlotDemo.SEEN)
	flow.meta.coach_done.erase(EmptySlotDemo.DONE)
	flow.save_meta()


static func _disk(flow: GameFlow) -> MetaState:
	return MetaSave.read(flow.items, flow.meta_path)


static func frame_done_by_change(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 A9（Codex 7d45d69db）· 「真摆过」= 这次成功改变过布局，和完成 / 关窗无关：空点完成、无效拖放只记处理过；动过再关、动过撤销再关记真摆过；重看不清历史；读回账号一致")
	var game := _game(root, 9)
	var flow: GameFlow = game.flow
	var map = game.base()
	var cases := [
		["空点完成", "finish", [], false],
		["无效拖放后完成", "finish", ["bad"], false],
		["放下纱布后关窗", "close", ["move"], true],
		["放下又撤销后关窗", "close", ["move", "undo"], true],
		["放下后完成", "finish", ["move"], true],
	]
	for row in cases:
		_reset(flow)
		var w = _open_from_bag(map)
		t.not_null(w, "%s：开了演示窗" % row[0])
		if w == null:
			continue
		var ids := EmptySlotDemo.uids(w._run)
		for step in row[2]:
			match step:
				"bad":
					t.check(not w.trial.move(ids["filler"], Vector2i(99, 99), 0), "%s：拖到棋盘外被拒" % row[0])
				"move":
					t.check(w.trial.move(ids["filler"], Vector2i(2, 0), 0), "%s：纱布放进包" % row[0])
				"undo":
					t.check(w.trial.undo(), "%s：撤销" % row[0])
		if row[1] == "finish":
			w._finish()
		else:
			w._close()
		var want: bool = row[3]
		t.check(EmptySlotDemo.handled(flow.meta), "%s：记处理过" % row[0])
		t.eq(EmptySlotDemo.done(flow.meta), want, "%s：真摆过 = %s" % [row[0], want])
		var back := _disk(flow)
		t.check(back != null and EmptySlotDemo.handled(back) and EmptySlotDemo.done(back) == want, "%s：读回账号一致" % row[0])
	# 重看：已经真摆过，这次空点关掉，历史不清
	var again = _open_from_bag(map)
	if again != null:
		again._close()
	t.check(EmptySlotDemo.done(flow.meta) and EmptySlotDemo.done(_disk(flow)), "重看空点关掉：真摆过仍在")
	if map._bag != null:
		map.toggle_bag()
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("p04demo")


static func frame_save_failure(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 A9 · 记体验状态时存不上：可写档写入失败撤回标记、留重试；只读档不写；恢复后落盘；都不挡游玩、不动实盘")
	var game := _game(root, 9)
	var flow: GameFlow = game.flow
	var s := flow.run
	_reset(flow)
	var board0 := JSON.stringify(s.board.to_dict())
	var notes: Array[String] = []
	var note := func(text: String): notes.append(text)
	# 可写档，写入失败
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局外档写入")
	t.check(not EmptySlotOffer.settle(flow, s, true, note), "写入失败：报没存上")
	t.check(not EmptySlotDemo.handled(flow.meta) and not EmptySlotDemo.done(flow.meta), "内存里的标记撤回（和磁盘一致）")
	t.check(not EmptySlotDemo.handled(_disk(flow)), "磁盘上没记")
	t.eq(notes.size(), 1, "来源提示照出（不挡游玩）")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.check(EmptySlotOffer.settle(flow, s, true, note), "重试：存上了")
	t.check(EmptySlotDemo.done(_disk(flow)), "恢复后落盘：处理过 + 真摆过")
	# 只读档（更新版本的存档）：不写
	_reset(flow)
	var bytes := FileAccess.get_file_as_bytes(flow.meta_path)
	flow.newer_slot = 1
	t.check(not EmptySlotOffer.settle(flow, s, false, note), "只读档：不写、报没存上")
	t.check(not EmptySlotDemo.handled(flow.meta), "内存标记撤回")
	t.eq(FileAccess.get_file_as_bytes(flow.meta_path), bytes, "只读档一个字节没动")
	flow.newer_slot = 0
	t.eq(JSON.stringify(s.board.to_dict()), board0, "实盘背包一格没动")
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("p04demo")


static func frame_two_entries(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 A9 · 地图卡没处理时从背包做完演示：回地图卡已收起、不能再处理一次；再搜、重载不再发卡；背包里仍可重看")
	var game := _game(root, 7)
	var flow: GameFlow = game.flow
	var s := flow.run
	var map = game.base()
	_reset(flow)
	var first := Flow._search_node(s)
	_search_once(s, first)
	var card: EmptySlotOffer = map.demo_offer()
	t.not_null(card, "地图上出了入口卡")
	var resolved: Array = []
	if card != null:
		card.resolved.connect(func(tried: bool): resolved.append(tried))
	var w = _open_from_bag(map)
	t.not_null(w, "背包里开演示窗")
	if w != null:
		var ids := EmptySlotDemo.uids(w._run)
		w.trial.move(ids["filler"], Vector2i(2, 0), 0)
		w._finish()
	if map._bag != null:
		map.toggle_bag()
	t.is_null(map.demo_offer(), "回地图：旧卡已收起")
	t.eq(resolved, [false], "卡只收起一次，没有再走「跳过」去记一遍")
	t.check(card == null or not is_instance_valid(card) or card.is_queued_for_deletion(), "卡已经销毁中")
	t.check(EmptySlotDemo.done(flow.meta), "背包那次的真摆过保留（没被卡改成只处理过）")
	var second: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and n != first and not n.is_visited() and not ResourceNodes.is_resource(n):
			second = n
			break
	if second != null:
		_search_once(s, second)
		t.is_null(map.demo_offer(), "再搜不再发卡")
	var back := _disk(flow)
	t.check(back != null and EmptySlotDemo.handled(back) and EmptySlotDemo.done(back), "重载账号：处理过 + 真摆过")
	t.check(not EmptySlotDemo.should_offer(back, s, true, &"left"), "重载后的账号不会再发卡")
	var again = _open_from_bag(map)
	t.not_null(again, "背包里仍可重看")
	if again != null:
		again._close()
	if map._bag != null:
		map.toggle_bag()
	flow.to_main_menu()
	game.queue_free()
	Support.cleanup("p04demo")
