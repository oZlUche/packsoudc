class_name P07EnemyWealthBoard
extends VBoxContainer
## P07-L1-14 A2：钉住的地图浮窗里，身家那一行下面的只读敌盘（[method P07EnemyWealth.board_of]，同战前屏那一份）。
## 棋盘区 324×216（浮窗 360 宽，左右各留 18），两轴取小等比、居中，每格最多 36；格子不到 24 时不画在这里（转侧栏，[P07EnemyWealthPin]）。
## 只看：不能拖、不能点、不出道具浮窗。底下留一格 `Insight` 给 L1-18 的侦察（空着时藏起来、不占高）。

## 外框：石刻深色素框（同铸炉的槽），格子画在框里
const FRAME := "plain"

var view: InventoryView = null
var insight: VBoxContainer = null


## 外框每边占多宽（框的格子缩进）：[method P07EnemyWealth.board_fit] 的 `pad`
static func pad() -> float:
	return BoardFrame.box(FRAME, true).content_margin_left


## [param fit] = [method P07EnemyWealth.board_fit] 的结果（带 [method pad]）
static func make(board: GridInventory, fit: Dictionary, font: Font) -> P07EnemyWealthBoard:
	var w := P07EnemyWealthBoard.new()
	w.name = "EnemyBoard"
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var area := CenterContainer.new()
	area.name = "Area"
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.custom_minimum_size = Vector2(P07EnemyWealth.BOX.x, (fit["size"] as Vector2).y)
	w.add_child(area)
	w.view = InventoryView.make(board, font)
	w.view.name = "View"
	w.view.cell_px = float(fit["cell"])
	w.view.auto_tooltip = false
	w.view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(w.view)
	BoardFrame.wrap(w.view, FRAME, true)     # 227：每块棋盘都有外框和格线
	w.insight = VBoxContainer.new()
	w.insight.name = "Insight"     # L1-18 侦察的只读位置（在身家与路费之后）
	w.insight.visible = false
	w.insight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(w.insight)
	return w
