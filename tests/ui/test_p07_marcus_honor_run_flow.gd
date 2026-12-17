## P07-L1-21 A1 正式出征（Godot 4.7.1，正式游戏场景，自由模式）：候选开关「军功换位预览」开着，马库斯在地图背包里拖军功牌，
## 拖动残影下那张纸签写落点的阶位、包内空格前后与受益增减（L2-20 的纯比较，在拿起前的棋盘副本上算）；
## 原位、非法落点、取消不写；预览不动背包、编号、随机流、存档；松手照原移动走一次。对照：开关关着、布鲁图斯照旧
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")
const PREFIX := "p07_marcus_honor_run"


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


static func _go(root: Window, who: StringName, on: bool) -> Array:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.honor_preview = on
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
	pin.state[GrowthProfile.HONOR_KEY] = pts
	return {"ok": ok and pin != null and pin.origin == Vector2i(3, 2), "a": a.uid, "b": b.uid, "pin": pin.uid if pin != null else -1}


static func frame_drag(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-21 A1 · 马库斯地图背包拖军功牌：合法落点写阶位 / 包内空格 / 受益增减，原位、压人不写；取消全不变；松手照原移动走一次")
	UiText.lang = "zh"
	var got := _go(root, &"marcus", true)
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
	t.eq(U.hover(panel, Vector2i(6, 4)), "", "(6,4) 包外空地：原判断放不下（红），不写")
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
	var got := _go(root, &"marcus", true)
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
	t.begin("P07-L1-21 A1 · 对照：开关关着的马库斯不接预览、纸签不写，移动照旧；开关开着的布鲁图斯没有军功牌，背包照旧")
	UiText.lang = "zh"
	var got := _go(root, &"marcus", false)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run != null:
		var lay := _lay(flow, run, 3)
		var panel := U.open_bag(g)
		t.check(panel.get("_honor_on") == false and panel.honor_drag == null, "关着：没接预览")
		var drag: DragLayer = panel.drag_layer()
		U.grab(panel, lay["pin"])
		t.eq([U.hover(panel, Vector2i(3, 1)), panel.honor_drag], ["", null], "关着：(3,1) 不写")
		t.check(drag.drop_at(U.at_cell(panel, Vector2i(3, 1))), "关着：照样放得下")
		t.eq(run.board.get_item(lay["pin"]).origin, Vector2i(3, 1), "牌在 (3,1)")
		U.close_bag(g)
	else:
		t.check(false, "马库斯出发")
	_free(g)
	var got2 := _go(root, &"brutus", true)
	var g2: Node = got2[0]
	var run2: RunState = got2[2]
	if run2 != null:
		t.eq(_pin(run2), null, "布鲁图斯没有军功牌")
		t.eq(P07MarcusHonorRun.begin(run2, 1, true), null, "布鲁图斯：不建现场")
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)
