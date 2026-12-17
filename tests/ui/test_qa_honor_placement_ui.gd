## QA-Honor-Placement（L1-21 #1724，修复线）：军功牌自带底板，盘内包外的合法空格拖动预览要与实际放置一致。
## 开局棋盘同 [code]test_p07_marcus_honor_run_flow._lay[/code]（皮革包 3×3、小包 2×2、两匕首竖放 (2,0)/(4,0)、军功牌 3 点在 (3,2)）。
## 先放进小包 (3,1)，再拖回 (3,2)、拖到 (6,4)：开关开、关两档预览都绿，开着时写落点预测；松手照放下。
## 越界 (-1,1) 不放；普通物（匕首）拖到包外空格仍红、放不下（没有给别的东西放宽）
extends RefCounted

const F := preload("res://tests/ui/test_p07_marcus_honor_run_flow.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const U := preload("res://tests/ui/test_p07_1u_earth_drag_ui.gd")


## 悬停一格：[预览开着, 预览绿, 纸签]
static func _hover(panel: Control, view: InventoryView, cell: Vector2i) -> Array:
	var hint := U.hover(panel, cell)
	return [bool(view.get("_preview_on")), bool(view.get("_preview_valid")), hint]


static func _route(t: TestCase, root: Window, on: bool) -> void:
	var tag := "开" if on else "关"
	UiText.lang = "zh"
	var got := F._go(root, &"marcus", on)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var run: RunState = got[2]
	if run == null:
		t.check(false, "%s：马库斯出发" % tag)
		F._free(g)
		return
	var lay := F._lay(flow, run, 3)
	t.check(lay["ok"], "%s：开局摆好" % tag)
	var panel := U.open_bag(g)
	var view: InventoryView = panel.board_view if panel != null else null
	if view == null:
		t.check(false, "%s：开出背包、找到棋盘视图" % tag)
		F._free(g)
		return
	var drag: DragLayer = panel.drag_layer()
	var pin: int = lay["pin"]
	U.grab(panel, pin)
	t.eq(_hover(panel, view, Vector2i(3, 1)).slice(0, 2), [true, true], "%s：(3,2) → 小包 (3,1)：绿" % tag)
	t.check(drag.drop_at(U.at_cell(panel, Vector2i(3, 1))), "%s：放进小包" % tag)
	t.eq(P07MarcusHonorPreview.free_cells(run.board).size(), 8, "%s：包内空格 8" % tag)
	for cell: Vector2i in [Vector2i(3, 2), Vector2i(6, 4)]:
		U.grab(panel, pin)
		var h := _hover(panel, view, cell)
		t.eq(h.slice(0, 2), [true, true], "%s：小包 → %s 包外空格：绿" % [tag, cell])
		if on:
			t.check(String(h[2]).contains("包内空格 8 → 9"), "%s：%s 写落点预测（%s）" % [tag, cell, h[2]])
		else:
			t.eq(h[2], "", "%s：%s 关着不写" % [tag, cell])
		t.check(drag.drop_at(U.at_cell(panel, cell)), "%s：松手放到 %s" % [tag, cell])
		t.eq([run.board.get_item(pin).origin, P07MarcusHonorPreview.free_cells(run.board).size()], [cell, 9], "%s：牌在 %s，包内空格 9" % [tag, cell])
		U.grab(panel, pin)
		t.check(drag.drop_at(U.at_cell(panel, Vector2i(3, 1))), "%s：再放回小包" % tag)
	U.grab(panel, pin)
	var ob := _hover(panel, view, Vector2i(-1, 1))
	t.check(not (bool(ob[0]) and bool(ob[1])), "%s：越界 (-1,1) 没有绿色预览" % tag)
	drag.drop_at(U.at_cell(panel, Vector2i(-1, 1)))
	if drag.is_dragging():
		drag.cancel()
	var still := run.board.get_item(pin)
	t.eq(still.origin if still != null else Vector2i(-9, -9), Vector2i(3, 1), "%s：越界后牌仍在 (3,1)" % tag)
	var knife0 := run.board.get_item(lay["a"])
	t.check(not run.board.can_place_item(knife0, Vector2i(6, 4), 0), "%s：匕首（普通物）在包外 (6,4) 仍放不进棋盘" % tag)
	U.grab(panel, lay["a"])
	var kh := _hover(panel, view, Vector2i(6, 4))
	t.check(not (bool(kh[0]) and bool(kh[1])), "%s：匕首拖到包外 (6,4)：没有绿色预览（普通物没放宽）" % tag)
	drag.drop_at(U.at_cell(panel, Vector2i(6, 4)))
	if drag.is_dragging():
		drag.cancel()
	var knife := run.board.get_item(lay["a"])
	t.check(knife == null or knife.origin != Vector2i(6, 4), "%s：匕首没落进包外 (6,4)" % tag)
	U.close_bag(g)
	F._free(g)
	Formal.FlowSupport.cleanup(F.PREFIX)


static func frame_honor_placement(t: TestCase, root: Window) -> void:
	t.begin("QA-Honor-Placement · 军功牌包内 → (3,2)/(6,4) 包外空格：开关两档预览绿、开着写预测、松手放下；越界与普通物不变")
	_route(t, root, true)
	_route(t, root, false)
