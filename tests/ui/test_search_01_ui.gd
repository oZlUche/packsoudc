## SEARCH-01 三种窗：地图上写着是哪种；架子点影子拿、名字不外露；井里两边搬、装不下说一声；窝里写着会不会醒；完了记号撤掉。中英文
extends RefCounted

const LS := preload("res://tests/ui/test_live_star_09.gd")


static func _open(root: Window, kind: String) -> Node:
	var game = LS._game(root)
	var flow: GameFlow = game.flow
	var chapter := flow.chapter_of(&"free_mode").duplicate() as ChapterDef
	chapter.spot_share = 0.0
	var run := flow.begin(chapter, null, 7)
	flow.pick_spawn(run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	var to: int = run.travel.available_moves()[0]
	var node := run.map.get_node(to)
	node.type = &"search"
	node.content = {"event": "search_default"}
	PuzzleSpot.put(node, kind)
	node.content_seed = 0
	while node.content_seed < 2000 and [1, 2].any(func(k: int) -> bool: return _wrong(run, node, k)):
		node.content_seed += 1     # 第二、三手没事的种子
	PuzzleSpot.put(node, kind)
	game._base.refresh()
	return game


static func _wrong(run: RunState, node: MapNode, k: int) -> bool:
	PuzzleSpot.state(node)["layer"] = k
	PuzzleSpot.state(node)["taken"] = range(k)
	return run.events.spot_goes_wrong(node)


static func _at(game: Node) -> int:
	return game.flow.run.map.node_ids().filter(func(id: int) -> bool: return PuzzleSpot.on(game.flow.run.map.get_node(id)))[0]


static func _texts(screen: Node) -> String:
	var out := ""
	for l in screen.find_children("*", "Label", true, false):
		out += l.text + "\n"
	for b in screen.find_children("*", "Button", true, false):
		out += b.text + "\n"
	return out


static func frame_shelf(t: TestCase, root: Window) -> void:
	t.begin("SEARCH-01 架子窗：地图上写着，悬浮窗说一句；六个影子不露名字；点三下拿三件，记号撤掉")
	var game = _open(root, PuzzleSpot.SHELF)
	var flow: GameFlow = game.flow
	var at := _at(game)
	t.eq(game._base._view.store_labels.get(at, ""), "倒了的架子", "地图上的记号")
	t.check(game._base.node_tip_text(at).contains("看影子挑东西"), "悬浮窗说一句")
	flow.step_to(at)
	var s: SpotScreen = game._overlay
	var ids: Array = PuzzleSpot.state(flow.run.current_node())["items"]
	for i in 6:
		var cell: Control = s.find_child("Item%d" % i, true, false)
		t.check(cell.tooltip_text == "" and not _texts(s).contains(Names.of(flow.items.get_def(StringName(ids[i])))), "第 %d 个不露名字" % i)
	for i in 3:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		s.find_child("Item%d" % i, true, false)._gui_input(press)
		s = game._overlay
		t.eq(s.find_child("Item%d" % i, true, false).known, true, "露出真样子")
	t.check(s.find_child("Leave", true, false) != null and s.find_child("Later", true, false) == null, "拿满了只剩离开")
	s.escape()
	t.eq(flow.screen, GameFlow.Screen.MAP, "回地图")
	game._base.refresh()
	t.check(not game._base._view.store_labels.has(at), "记号撤掉")
	LS._close(game)


static func frame_well(t: TestCase, root: Window) -> void:
	t.begin("SEARCH-01 枯井窗：双击在这一层和桶之间搬，记回这个点；装不下说一声；按钮写断绳概率；提上来落在脚下")
	var game = _open(root, PuzzleSpot.WELL)
	var flow: GameFlow = game.flow
	flow.step_to(_at(game))
	var s: SpotScreen = game._overlay
	t.check(s.find_child("Raise", true, false) == null and s.find_child("Lower", true, false).text == "放桶下去", "先放下去")
	s.lower()
	s = game._overlay
	t.eq(s.find_child("Lower", true, false).text, "再放一层 · 绳断 10%", "写明概率")
	var node := flow.run.current_node()
	s.found.clear()
	s.bucket.clear()
	var big := ItemInstance.create(flow.items.get_def(&"shortsword"), 0)
	var three: Array[ItemInstance] = [big, ItemInstance.create(big.def, 0), ItemInstance.create(big.def, 0)]
	for inst in three:
		s.found.try_add(inst)
	for inst in three:
		s._found_view.item_double_clicked.emit(s._found_view, inst.uid)
	t.eq([s.bucket.item_count(), s.found.item_count()], [2, 1], "一格宽三格长的刀，桶里只放得下两把")
	t.eq(PuzzleSpot.box(node, "bucket", flow.items).item_count(), 2, "记回这个点")
	s._bucket_view.item_double_clicked.emit(s._bucket_view, big.uid)
	t.eq(PuzzleSpot.box(node, "bucket", flow.items).item_count(), 1, "拿出来也记")
	t.check(not s._drag.drop_filter.call(big, flow.run.storage), "不能直接丢到地上")
	t.check(flow.hide_overlay() and flow.reopen_node(), "先收起再打开")
	s = game._overlay
	t.eq([s.bucket.item_count(), s.found.item_count()], [1, 2], "收起再打开还是那样")
	var before := flow.run.storage.items().size()
	s.raise_bucket()
	t.eq([flow.screen, flow.run.storage.items().size()], [GameFlow.Screen.MAP, before + 1], "桶里那一件落在脚下")
	LS._close(game)


static func frame_den(t: TestCase, root: Window) -> void:
	t.begin("SEARCH-01 兽窝窗：看得见是哪只野兽、哪四件；写着这一件会不会惊醒它；英文没有漏的")
	var game = _open(root, PuzzleSpot.DEN)
	var flow: GameFlow = game.flow
	flow.step_to(_at(game))
	var s: SpotScreen = game._overlay
	t.check(s.find_child("Beast", true, false) != null, "野兽的名牌")
	t.eq(s.found.item_count(), 4, "四件")
	t.check(_texts(s).contains("不会惊醒"), "第一件没事")
	s._found_view.item_double_clicked.emit(s._found_view, s.found.items()[0].uid)
	s = game._overlay
	t.eq([s.found.item_count(), _texts(s).contains("20%")], [3, true], "少一件，下一件 20%")
	UiText.lang = "en"
	for kind in PuzzleSpot.KINDS:
		PuzzleSpot.put(flow.run.current_node(), kind)
		flow.run.events.offer_spot(flow.run.current_node())
		flow._flush()
		var text := _texts(game._overlay._overlay_frame)
		var han := RegEx.create_from_string("[\\x{4E00}-\\x{9FFF}]")
		t.check(han.search(text) == null, "%s 英文没有漏的：%s" % [kind, text])
	UiText.lang = "zh"
	LS._close(game)
