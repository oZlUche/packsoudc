## P07-1U 在背包里移动盾时看清谁获得防护（docs/collaboration/推进/发布/P07-1U.md）· 地图背包里的真实拖动：
## 正式背包（1E 路线：安德烈乌斯 7×6 奉大地、大地试验开；铆接护板横放 (1,1) 支柱、钢圆盾 (3,1)，两件都是这一局搜到的）
## → 地图上开背包 → 拿起护板：拖动提示旁一行 → 合法空位写变化、压人 / 出界不写数 → 旋转 → 取消：背包、编号、1B 状态、随机流、存档都没动
## → 拿起钢圆盾（接收者）拖走 → 再拿护板横放 (1,2) 碰穹顶 → 实战与松手前那一行一致 → 接受试用后再拖：按分担算 → 放回支柱 → 实战与那一行一致
## → 关包清掉 → 大地试验没开的局、别的屏的背包都不写。
## 7×6 的圈：最外一圈是大地，x 2–4、y 2–3 是穹顶，其余是支柱。左上皮革包里短剑竖占 x=0，护板到不了大地（大地一例见核心测试）。
## 打完一场掉落可能自动进包里的空格：之后用 P03 试摆辅助布置（[method tidy]，注明是辅助）。预期照规则手抄。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const PREFIX := "p07_1u_drag"


## 走 1E 的正式路线把两件摆好（[param switches]：开哪几项大地试验，默认六项都开）。返回 {g, flow, run, a, b}；没走通 run 为 null
static func route(root: Window, prefix: String = PREFIX, lang := "", switches: Array = GameSettings.EARTH_SWITCHES) -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang
	var flow: GameFlow = g.flow
	for k in GameSettings.EARTH_SWITCHES:
		flow.settings.set(k, switches.has(k))
	Formal.open_temple(flow, TempLayers.EARTH)
	var out := {"g": g, "flow": flow, "run": null, "a": null, "b": null}
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	if run == null or not flow.pick_spawn(int(R.ROUTE["entry"])) or not flow.step_to(int(R.ROUTE["source_node"])):
		return out
	var a: ItemInstance = R._search_for(flow, run, String(R.ROUTE["source"]))["item"]
	if a == null or not R._place(run, a.uid, R.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)]):
		return out
	if not Support.walk_to(flow, int(R.ROUTE["receiver_node"]), GameFlow.Screen.EVENT):
		return out
	var b: ItemInstance = R._search_for(flow, run, String(R.ROUTE["receiver"]))["item"]
	var at: Vector2i = R.ROUTE["receiver_at"]
	if b == null or not R._place(run, b.uid, at, [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)]):
		return out
	Support.settle(flow)
	out["run"] = run
	out["a"] = a
	out["b"] = b
	return out


## 辅助布置（打完一场，掉落可能自动进了包里的空格）：护板横放回 (1,1)，(1,2)-(2,2) 上挡着的挪到地上。
## 走 P03 试摆（同 1E 的 [method R._place]），不经拖拽层。返回是否摆好
static func tidy(run: RunState, a: int) -> bool:
	if not R._place(run, a, Vector2i(1, 1), [Vector2i(1, 1), Vector2i(2, 1)]):
		return false
	var tri := Trial.new(run)
	var moved := false
	for c in [Vector2i(1, 2), Vector2i(2, 2)]:
		var u := run.board.cell_uid(c)
		if u != GridInventory.EMPTY_UID and not run.board.acts_as_bag(run.board.get_item(u).def):
			var p := run.board.get_item(u)
			if not tri.move(u, p.origin, p.rotation, [] as Array[int], true):
				return false
			moved = true
	return tri.confirm() if moved else true


## 地图上开背包（地图入口），返回面板
static func open_bag(g: Node) -> Control:
	var map = g.base()
	if map.bag_panel() == null:
		map.toggle_bag()
	return map.bag_panel()


static func close_bag(g: Node) -> void:
	var map = g.base()
	if map != null and map.has_method("bag_panel") and map.bag_panel() != null:
		map.toggle_bag()


## 按着这件左上那一格拿起（拿起点 = 左上格，落点格 = 光标格）
static func grab(panel: Control, uid: int) -> void:
	var view: InventoryView = panel.board_view
	var inst := view.inventory.get_item(uid)
	view.grab_requested.emit(view, uid, view.cell_origin_px(inst.origin) + Vector2.ONE * view.cell_px * 0.5)


static func at_cell(panel: Control, cell: Vector2i) -> Vector2:
	var view: InventoryView = panel.board_view
	return view.global_position + view.cell_origin_px(cell) + Vector2.ONE * view.cell_px * 0.5


static func hover(panel: Control, cell: Vector2i) -> String:
	var drag: DragLayer = panel.drag_layer()
	drag.update_preview(at_cell(panel, cell))
	return drag.drop_hint


## 本局这一刻：背包与地上（编号、格位、方向）、编号计数、局内随机、1B 状态
static func snapshot(run: RunState) -> String:
	var items: Array = []
	for inst: ItemInstance in run.board.items() + run.storage.items():
		items.append([inst.uid, String(inst.def.id), inst.origin, inst.rotation])
	items.sort()
	return JSON.stringify([items, ItemInstance._next_uid, run.rng.to_dict(), run.earth_trial])


## 实际编译：[a 得多少, b 得多少]（与 1E 同口径）
static func grants(run: RunState, a: int, b: int) -> Array:
	return R._grants(run, a, b)


static func _line(src: String, rows: Array, why := "", tops: Array = []) -> String:
	var parts: Array[String] = []
	for r in rows:
		parts.append("%s %s→%s" % r)
	var s := "大地守护·%s：%s" % [src, "，".join(parts)]
	s += ("（%s）" % why if why != "" else "")
	return s + ("；有效格挡 %d→%d（只算大地守护）" % tops if not tops.is_empty() else "")     # P07-L1-02：最高层变了才写


## P07-L1-02：本局现在的有效格挡（编译交战斗侧取最高层）
static func _top(run: RunState) -> int:
	return int(P07EarthBlock.side_of(run.compile_player(true), run.board)["top"])


static func frame_drag(t: TestCase, root: Window) -> void:
	t.begin("P07-1U · 地图背包拖盾：一行变化 → 非法不写 → 旋转 → 取消全不变 → 拖走接收者 → 放到穹顶实战一致 → 接受后按分担 → 放回实战一致 → 关包清掉")
	UiText.lang = "zh"
	var o := route(root)
	var g: Node = o["g"]
	var flow: GameFlow = o["flow"]
	var run: RunState = o["run"]
	t.check(run != null, "正式路线：护板 (1,1)、钢圆盾 (3,1) 摆好")
	if run == null:
		R._free(g)
		return
	var a: int = (o["a"] as ItemInstance).uid
	var b: int = (o["b"] as ItemInstance).uid
	var na := Names.of((o["a"] as ItemInstance).def)
	var nb := Names.of((o["b"] as ItemInstance).def)
	t.eq(grants(run, a, b), [1, 1], "原位实际：护板自得 1、钢圆盾 1")
	print("1U 现场 ", run.board.items().map(func(i: ItemInstance): return [String(i.def.id), i.uid, i.origin, i.rotation, i.def.shape.size_rotated(i.rotation)]))
	var panel := open_bag(g)
	t.check(panel != null and panel.get("_earth_on") == true, "地图入口开的背包：接上拖盾预览")
	if panel == null:
		R._free(g)
		return
	var drag: DragLayer = panel.drag_layer()
	t.check(flow.save(), "存一次")
	var disk := FileAccess.get_file_as_string(flow.save_path)
	var before := snapshot(run)
	var top0 := _top(run)     # P07-L1-02：护板、钢圆盾各 +1 时的最高层（钢圆盾那层）；下面的数按 ±1、±2 手算
	# 拿起护板
	grab(panel, a)
	t.check(drag.is_dragging() and panel.earth_drag != null, "拿起护板：按拿起时的现场建一份")
	t.eq(hover(panel, Vector2i(1, 1)), "", "悬在原位：不写")
	var to_dome := hover(panel, Vector2i(1, 2))
	t.eq(to_dome, _line(na, [["自身", "+1", "0"], [nb, "+1", "0"]], "", [top0, top0 - 1]), "横放 (1,2) 碰穹顶：自身 +1→0，钢圆盾 +1→0")
	t.check(panel.board_view._preview_valid, "这一格是绿的合法空位")
	t.eq(hover(panel, Vector2i(3, 1)), "", "压在钢圆盾上：不写数（交换不预测）")
	t.eq(hover(panel, Vector2i(6, 5)), "", "出背包：不写数")
	t.eq(hover(panel, Vector2i(0, 1)), "", "压在短剑上（顶替）：不写数")
	# 转成竖的放 (1,1)：仍是支柱、旁边 (2,1) 空了，没有相邻的出战盾
	drag.rotate_dragged()
	var upright := hover(panel, Vector2i(1, 1))
	t.eq(upright, _line(na, [[nb, "+1", "0"]], "没有相邻的出战盾", [top0, top0 - 1]), "竖放 (1,1)：钢圆盾 +1→0，说原因")
	var n: int = panel.earth_drag.computed
	hover(panel, Vector2i(1, 1))
	t.eq(panel.earth_drag.computed, n, "同一格同一方向：不重算")
	drag.cancel()
	t.eq([drag.drop_hint, panel.earth_drag], ["", null], "取消：提示与现场清掉")
	t.eq(snapshot(run), before, "取消后：背包、编号、局内随机、1B 状态（发现、偏好、试用）不变")
	t.eq(FileAccess.get_file_as_string(flow.save_path), disk, "存档没动")
	t.eq(grants(run, a, b), [1, 1], "实际仍是 1、1")
	# 拖接收者
	var spot := _free_spot(run, b, Vector2i(3, 1))
	grab(panel, b)
	t.check(spot.x >= 0, "钢圆盾有一处不贴护板的空位")
	if spot.x >= 0:
		t.eq(hover(panel, spot), _line(na, [[nb, "+1", "0"]], "", [top0, top0 - 1]), "拖走钢圆盾：来源写护板，钢圆盾 +1→0")
	drag.cancel()
	# 再拿护板，放到穹顶：实战与松手前那一行一致
	grab(panel, a)
	t.eq(hover(panel, Vector2i(1, 2)), to_dome, "重新拖动：按新现场照样算")
	t.check(drag.drop_at(at_cell(panel, Vector2i(1, 2))), "松手放到 (1,2)")
	t.eq([drag.drop_hint, panel.earth_drag], ["", null], "放下：清掉")
	t.eq(grants(run, a, b), [0, 0], "实际编译：护板 0、钢圆盾 0（同松手前那一行）")
	t.eq(_top(run), top0 - 1, "L1-02 实际编译交战斗侧取层：有效格挡同松手前那一行")
	close_bag(g)
	var p1 := R._battle(g, flow, run)
	t.eq((p1.get("earth", []) as Array).size(), 0, "实战：护板碰穹顶，没有传递")
	Support.settle(flow)
	# 接受试用（1E：先有一次普通传递 → 普通选牌附试用 → 接受）
	t.check(tidy(run, a), "辅助布置：护板回 (1,1)，(1,2)-(2,2) 清空（掉落挪到地上）")
	t.eq(grants(run, a, b), [1, 1], "放回原位：实际 1、1")
	var p2 := R._battle(g, flow, run)
	Support.settle(flow)
	P07EarthTrial.on_battle(run, p2.get("earth", []))
	var lv := LevelModule.of(run)
	R._to_normal_pick(lv)
	var w := P07EarthTrial.offer(run)
	t.check(w != "" and P07EarthTrial.answer(run, w, true) == P07EarthDiscovery.REASON_ACCEPTED, "接受试用")
	t.eq(grants(run, a, b), [0, 2], "接受后实际：护板 0、钢圆盾 2")
	t.check(tidy(run, a), "辅助布置：同上")
	panel = open_bag(g)
	drag = panel.drag_layer()
	grab(panel, a)
	t.check(panel.earth_drag != null and panel.earth_drag.shared(), "接受后再拿：按分担算")
	t.eq(hover(panel, Vector2i(1, 2)), _line(na, [[nb, "+2", "0"]], "", [top0 + 1, top0 - 1]), "到穹顶：只有钢圆盾 +2→0（自身 0→0 不列，不写合计）")
	t.check(drag.drop_at(at_cell(panel, Vector2i(1, 2))), "放到 (1,2)")
	t.eq(grants(run, a, b), [0, 0], "实际：护板 0、钢圆盾 0")
	grab(panel, a)
	var back := hover(panel, Vector2i(1, 1))
	t.eq(back, _line(na, [[nb, "0", "+2"]], "", [top0 - 1, top0 + 1]), "放回支柱：钢圆盾 0→+2")
	t.check(drag.drop_at(at_cell(panel, Vector2i(1, 1))), "放回 (1,1)")
	t.eq(grants(run, a, b), [0, 2], "实际：护板 0、钢圆盾 2（同那一行）")
	t.eq(_top(run), top0 + 1, "L1-02 实际：有效格挡同那一行")
	close_bag(g)
	var p3 := R._battle(g, flow, run)
	var ev3: Array = p3.get("earth", [])
	t.eq(ev3.size(), 1, "实战：一条传递")
	if ev3.size() == 1:
		t.eq([ev3[0]["mode"], ev3[0]["from_gain"], ev3[0]["to_gain"], ev3[0]["from_cell"], ev3[0]["to_cell"]], ["trial", 0, 2, [1, 1], [3, 1]], "实战：试用，护板 (1,1) 0、钢圆盾 (3,1) 2")
	Support.settle(flow)
	t.check(tidy(run, a), "辅助布置：同上")
	# 关包：清掉
	panel = open_bag(g)
	drag = panel.drag_layer()
	grab(panel, a)
	t.check(hover(panel, Vector2i(1, 2)) != "", "关包前正拖着、有一行")
	var map = g.base()
	map.toggle_bag()     # 拖着就关包
	t.is_null(map.bag_panel(), "关包：面板与现场一起走")
	t.eq([run.board.get_item(a).origin, grants(run, a, b)], [Vector2i(1, 1), [0, 2]], "关包时手上那件回原位，实际不变")
	# 别的屏的背包（同一套面板，不走地图入口）：不接
	map._open_bag(run, null, Callable())
	var plain: Control = map.bag_panel()
	t.check(plain != null and plain.get("_earth_on") == false and not plain.drag_layer().drop_note.is_valid(), "不走地图入口开的背包：不接，拖拽照旧")
	map.toggle_bag()
	R._free(g)


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-1U · 大地试验没开的局：地图背包照样能拖，不写数")
	UiText.lang = "zh"
	var o := route(root, PREFIX + "_off")
	var run: RunState = o["run"]
	t.check(run != null, "正式路线摆好")
	if run == null:
		R._free(o["g"])
		return
	run.earth_trial = {}     # 出发时候选开关没开 = 没有 1B 状态
	run.earth_tools = {}
	var panel := open_bag(o["g"])
	var drag: DragLayer = panel.drag_layer()
	var a: int = (o["a"] as ItemInstance).uid
	grab(panel, a)
	t.check(drag.is_dragging() and panel.earth_drag == null, "拿得起，不建预览")
	t.eq(hover(panel, Vector2i(1, 2)), "", "合法空位：不写")
	t.check(drag.drop_at(at_cell(panel, Vector2i(1, 2))), "照样放得下")
	R._free(o["g"])


## 钢圆盾在背包里一处放得下、不贴护板的空位（左上角从右下往前找）
static func _free_spot(run: RunState, uid: int, home: Vector2i) -> Vector2i:
	var inst := run.board.get_item(uid)
	var def := inst.def if inst != null else null
	if def == null:
		return Vector2i(-1, -1)
	for y in range(run.board.size.y - 1, -1, -1):
		for x in range(run.board.size.x - 1, -1, -1):
			var c := Vector2i(x, y)
			if c != home and c.x >= 4 and run.board.can_place_def(def, c, 0, uid):
				return c
	return Vector2i(-1, -1)
