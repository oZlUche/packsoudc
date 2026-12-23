## P07-L1-21 A1 正式出征（Godot 4.7.1，正式游戏场景，自由模式）：LIVE-MARCUS-01 起默认生效（开关已删），马库斯在地图背包里拖军功牌，
## 拖动残影下那张纸签写落点的阶位、包内空格前后与受益增减（L2-20 的纯比较，在拿起前的棋盘副本上算）；
## 原位、非法落点、取消不写；预览不动背包、编号、随机流、存档；松手照原移动走一次。对照：布鲁图斯照旧；落点红绿与松手结果一致（QA-Honor-Placement）
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const PREFIX := "p07_marcus_honor_run"


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


static func _go(root: Window, who: StringName) -> Array:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	for i in setup._characters.size():
		if setup._characters[i].id == who:
			setup.choose_character(i)
	var went := Formal.FlowSupport.depart(setup)
	return [g, flow, flow.run if went else null]


static func _pin(run: RunState) -> ItemInstance:
	for inst: ItemInstance in run.board.items():
		if inst.def.id == P07MarcusHonorPreview.PIN_ID:
			return inst
	return null


## 构造输入（注明）：开局棋盘（皮革包 (0,0) 3×3、小包 (3,0) 2×2、军功牌在自带格 (3,2)）上手放两把匕首，
## 竖放 (2,0) 与 (4,0)；军功点数写成 3（银阶，四邻）。包内空格 13 − 4 = 9
static func _lay(flow: GameFlow, run: RunState, pts: int) -> Dictionary:
	var a := ItemInstance.create(flow.items.get_def(&"knife"))
	var b := ItemInstance.create(flow.items.get_def(&"knife"))
	var ok := run.board.place(a, Vector2i(2, 0), 0) and run.board.place(b, Vector2i(4, 0), 0)
	var pin := _pin(run)
	if pts > 0:
		GrowthProfile.add_honor(pin, pts)     # 构造：按游戏自己的记点（同胜场入账）把点数与阶位写好
	return {"ok": ok and pin != null and pin.origin == Vector2i(3, 2), "a": a.uid, "b": b.uid, "pin": pin.uid if pin != null else -1}


static func frame_drag(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-21 A1 · 马库斯地图背包拖军功牌：合法落点写阶位 / 包内空格 / 受益增减，原位、压人不写；取消全不变；松手照原移动走一次")
	UiText.lang = "zh"
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "马库斯出发")
		_free(g)
		return
	var lay := _lay(flow, run, 3)
	t.check(lay["ok"], "两把匕首竖放 (2,0)、(4,0)，军功牌在 (3,2)，点数 3")
	t.eq([P07MarcusHonorRun.begin(run, lay["a"], true), P07MarcusHonorRun.begin(run, lay["pin"], false)], [null, null], "拿匕首、开关关着：不建现场")
	var panel := U.open_bag(g)
	t.check(panel != null and panel.get("_honor_on") == true, "地图入口开的背包：接上换位预览")
	if panel == null:
		_free(g)
		return
	var drag: DragLayer = panel.drag_layer()
	var pin: int = lay["pin"]
	t.check(flow.save(), "存一次")
	var disk := FileAccess.get_file_as_string(flow.save_path)
	var before := U.snapshot(run)
	U.grab(panel, pin)
	t.check(panel.honor_drag != null and panel.honor_drag.points == 3 and panel.honor_drag.origin == Vector2i(3, 2), "拿起：记下点数 3、原位 (3,2)")
	t.eq(U.hover(panel, Vector2i(3, 1)), "军功牌 银 · 包内空格 9 → 8 · 受益 +2 留 0 失 0", "(3,1) 小包里：两把匕首都在四邻")
	t.eq(U.hover(panel, Vector2i(2, 0)), "", "压在匕首上（原判断是顶替）：不写，上一个预测撤掉")
	t.eq(panel.honor_drag.last, {}, "预测清空")
	t.eq(U.hover(panel, Vector2i(3, 2)), "", "原位：不报收益")
	t.eq(U.hover(panel, Vector2i(2, 2)), "军功牌 银 · 包内空格 9 → 8 · 受益 +1 留 0 失 0", "(2,2) 皮革包角：只挨着 (2,1) 那把")
	t.check(U.hover(panel, Vector2i(6, 4)).contains("包内空格 9 → 9"), "(6,4) 包外空地：军功牌自带底板，合法（QA-Honor-Placement），写预测")
	drag.cancel()
	t.eq([drag.drop_hint, panel.honor_drag], ["", null], "取消：纸签与现场清掉")
	t.eq(U.snapshot(run), before, "取消后背包、编号计数、随机流都没动")
	t.eq(FileAccess.get_file_as_string(flow.save_path), disk, "存档没写")
	t.eq(GrowthProfile.honor_of(run.board.get_item(pin)), 3, "点数没动、没升阶")
	U.grab(panel, pin)
	t.check(U.hover(panel, Vector2i(3, 1)) != "", "再拿起：(3,1) 有预测")
	t.check(drag.drop_at(U.at_cell(panel, Vector2i(3, 1))), "松手放到 (3,1)")
	t.eq([drag.drop_hint, panel.honor_drag], ["", null], "放下：清掉")
	t.eq([run.board.get_item(pin).origin, run.board.get_item(lay["a"]).origin, run.board.get_item(lay["b"]).origin], [Vector2i(3, 1), Vector2i(2, 0), Vector2i(4, 0)], "牌在 (3,1)，两把匕首原处")
	t.eq(P07MarcusHonorPreview.free_cells(run.board).size(), 8, "包内空格 8（与松手前那一行一致）")
	U.close_bag(g)
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_stale(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-21 A1 · 拖着时棋盘或点数变了：旧预测作废，不写")
	UiText.lang = "zh"
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "马库斯出发")
		_free(g)
		return
	var lay := _lay(flow, run, 3)
	var panel := U.open_bag(g)
	var drag: DragLayer = panel.drag_layer()
	U.grab(panel, lay["pin"])
	t.check(U.hover(panel, Vector2i(3, 1)) != "", "拿起后 (3,1) 有预测")
	run.board.remove(lay["a"])
	t.eq(U.hover(panel, Vector2i(3, 1)), "", "棋盘少了一把匕首：作废")
	drag.cancel()
	U.grab(panel, lay["pin"])
	t.check(U.hover(panel, Vector2i(3, 1)) != "", "重新拿起：按现在的棋盘重拍")
	(panel.honor_drag.pin as ItemInstance).state[GrowthProfile.HONOR_KEY] = 10     # 构造：拖着时点数变了（手上那枚）
	t.eq(U.hover(panel, Vector2i(3, 1)), "", "点数变了：作废")
	drag.cancel()
	U.close_bag(g)
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("LIVE-MARCUS-01 · 预览默认生效：落点红绿与松手后的真实结果一致（原自带格、另一处空底板、包外空地、压着匕首）；布鲁图斯没有军功牌，背包照旧")
	UiText.lang = "zh"
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run != null:
		var lay := _lay(flow, run, 3)
		var panel := U.open_bag(g)
		t.check(panel.get("_honor_on") == true, "没有开关：马库斯一开包就接上预览")
		var drag: DragLayer = panel.drag_layer()
		for cell: Vector2i in [Vector2i(3, 1), Vector2i(6, 4), Vector2i(2, 0), Vector2i(4, 1), Vector2i(3, 2)]:
			var before := run.board.get_item(lay["pin"]).origin
			U.grab(panel, lay["pin"])
			U.hover(panel, cell)
			var pos := U.at_cell(panel, cell)
			var shown := drag.drop_ok_at(pos)
			var real := drag.drop_at(pos)
			if drag.is_dragging():
				drag.cancel()
			var now := run.board.get_item(lay["pin"])
			t.eq([shown, real], [real, now != null and now.origin == cell], "(%d,%d)：预览%s，松手%s" % [cell.x, cell.y, "绿" if shown else "红", "放下" if real else "退回"])
			if not real:
				t.eq(now.origin if now != null else Vector2i(-1, -1), before, "(%d,%d)：退回原位" % [cell.x, cell.y])
		t.eq(_pin(run) != null, true, "牌还在，只有一枚")
		U.close_bag(g)
	else:
		t.check(false, "马库斯出发")
	_free(g)
	var got2 := _go(root, &"brutus")
	var g2: Node = got2[0]
	var run2: RunState = got2[2]
	if run2 != null:
		t.eq(_pin(run2), null, "布鲁图斯没有军功牌")
		t.eq(P07MarcusHonorRun.begin(run2, 1, true), null, "布鲁图斯：不建现场")
		var p2 := U.open_bag(g2)
		t.check(p2 != null and p2.get("_honor_on") == false and p2.honor_note == null, "布鲁图斯开包：不接预览，不建那几行")
		U.close_bag(g2)
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)


## 编译出来军功牌连着谁（下一战的实际值）
static func _linked(run: RunState, pin: int) -> Array:
	var spec := run.compile_player()
	var it := spec.item_of(pin)
	var out: Array = Array(it.linked_uids) if it != null else []
	out.sort()
	return out


static func frame_a2(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-21 A2 · 同屏阶位、包内空格前后、按实例新增 / 保留 / 失去，棋盘符号；银阶不含对角、金阶含对角；落点与下一战编译一致；读回不留悬停")
	UiText.lang = "zh"
	var got := _go(root, &"marcus")
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "马库斯出发")
		_free(g)
		return
	var lay := _lay(flow, run, 3)
	var pin: int = lay["pin"]
	var ab := [int(lay["a"]), int(lay["b"])]
	ab.sort()
	t.eq([lay["ok"], GrowthProfile.honor_of(run.board.get_item(pin))], [true, 3], "银阶 3 点")
	var panel := U.open_bag(g)
	var drag: DragLayer = panel.drag_layer()
	var note: P07MarcusHonorRunNote = panel.honor_note
	var marks: P07MarcusHonorRunMarks = panel.honor_marks
	t.check(note != null and marks != null and not note.visible, "同屏那几行先藏着")
	t.check(note.get_parent() != null and note.get_parent().get_parent() is BagWindow, "背包窗：挂在右栏（拖着时盖在人物卡上）")
	U.grab(panel, pin)
	U.hover(panel, Vector2i(3, 1))
	var rows := note.texts()
	t.eq([rows[0], rows[1]], ["军功牌 银阶（3 点，到 金 还差 5）", "挪过去：包内空格 9 → 8"], "阶位与空格")
	t.check(rows[2].begins_with("圈内武器：") and rows[2].contains("伤害"), "圈内加成：%s" % rows[2])
	t.eq([rows[3], rows[rows.size() - 1]], ["新受益：匕首、匕首", "操练、协防不跟着军功牌走"], "同名两件按实例各写一次；最后一句")
	var m := marks.symbols()
	var gained: Array = m["gained"]
	gained.sort()
	t.eq([gained, (m["cells"] as Array).size(), m["lost"]], [ab, 4, []], "棋盘符号：两把都是 +，圈 4 格")
	U.hover(panel, Vector2i(2, 0))
	t.eq([note.visible, marks.symbols()], [false, {}], "压人：收起，不留上一个落点")
	U.hover(panel, Vector2i(3, 1))
	t.check(drag.drop_at(U.at_cell(panel, Vector2i(3, 1))), "松手放到 (3,1)")
	t.eq([note.visible, marks.symbols()], [false, {}], "放下：收起")
	t.eq(_linked(run, pin), ab, "下一战实际编译：军功牌连着两把匕首（= 预览的新受益）")
	U.grab(panel, pin)
	U.hover(panel, Vector2i(1, 2))
	var lose := note.texts()
	t.eq(lose[3] if lose.size() > 3 else "", "不再受益：匕首、匕首", "银阶挪到皮革包 (1,2)：匕首 A 只在对角、B 远了，两把都失去")
	drag.cancel()
	t.eq([note.visible, run.board.get_item(pin).origin], [false, Vector2i(3, 1)], "取消：收起，牌在原处")
	GrowthProfile.add_honor(run.board.get_item(pin), 7)     # 构造：再记 7 点到 10（金阶）
	t.eq(GrowthProfile.honor_of(run.board.get_item(pin)), 10, "10 点")
	U.grab(panel, pin)
	U.hover(panel, Vector2i(1, 2))
	rows = note.texts()
	t.eq([rows[0], rows[1], rows[3], rows[4]] if rows.size() >= 5 else rows, ["军功牌 金阶（10 点，到 鎏金 还差 5）", "挪过去：包内空格 8 → 8", "仍受益：匕首", "不再受益：匕首"], "金阶带对角：A 在对角仍受益，B 失去；空格 8 → 8")
	t.check(rows.size() > 2 and rows[2].contains("10%"), "金阶加成 10%%：%s" % (rows[2] if rows.size() > 2 else ""))
	var gm := marks.symbols()
	t.eq([(gm["cells"] as Array).size(), gm["kept"], gm["lost"]], [8, [int(lay["a"])], [int(lay["b"])]], "金阶的圈 8 格；A 标 =、B 标 −")
	t.check(drag.drop_at(U.at_cell(panel, Vector2i(1, 2))), "放到 (1,2)")
	t.eq(_linked(run, pin), [int(lay["a"])], "下一战实际编译：只连着 A（= 预览）")
	U.close_bag(g)
	t.check(flow.save(), "存档")
	_free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	t.check(f2.continue_run(), "读档继续")
	if f2.run != null:
		t.eq([f2.run.board.get_item(pin).origin, GrowthProfile.honor_of(f2.run.board.get_item(pin))], [Vector2i(1, 2), 10], "读回：真实落点 (1,2)、10 点，不回算不重复入账")
		var p2 := U.open_bag(g2)
		t.check(p2 != null and p2.honor_note != null and not p2.honor_note.visible and p2.honor_drag == null, "读回开包：没有悬停留下的预测")
		t.eq(_linked(f2.run, pin), [int(lay["a"])], "读回后编译仍只连着 A")
		U.close_bag(g2)
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_bronze_en(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-21 A2 · 铜阶写只有位置（圈内武器照样标出）；英文")
	var got := _go(root, &"marcus")
	UiText.lang = "en"     # 开游戏会按设置重设语言：之后再切
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "马库斯出发")
		_free(g)
		UiText.lang = "zh"
		return
	var lay := _lay(flow, run, 0)
	var panel := U.open_bag(g)
	U.grab(panel, lay["pin"])
	U.hover(panel, Vector2i(3, 1))
	var rows: Array[String] = panel.honor_note.texts()
	t.eq([rows[0], rows[1], rows[2]], ["Phalera Bronze (0 Honor, Silver in 3)", "If moved: free bag cells 9 → 8", P07MarcusHonorPreview.text("position_only", "en")], "铜阶：只有位置")
	t.check(rows.size() > 3 and rows[3].begins_with("Into the circle: "), "圈内武器照样标出（不写受益）：%s" % (rows[3] if rows.size() > 3 else ""))
	panel.drag_layer().cancel()
	U.close_bag(g)
	_free(g)
	UiText.lang = "zh"
	Formal.FlowSupport.cleanup(PREFIX)
