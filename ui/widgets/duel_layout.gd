## 战前屏和战斗屏共用的三栏骨架（作者 2026-12-25）：左右两栏一样宽，各以自己的中轴对称；中间一栏跟着屏宽在一段范围里变。
## 两屏用同一组尺寸，按下铜章开战时名牌、条和棋盘才不会挪位置
class_name DuelLayout
extends RefCounted

## 左右两栏的宽（九格的棋盘连框）
const SIDE_W := 590.0
## 棋盘能占多高
const BOARD_ROOM := 416.0
## 收藏家棋盘下面那两行（估值、组合）占的高
const EXHIBIT_H := 48.0
## 中间一栏最窄、最宽；两边以外（铜框、内缩、离屏边）一共让出多少
const MID_W := Vector2(280, 420)
const AROUND := 150.0


## 两块棋盘用同样大的格子：高的那块放得进 [param room]，最大 60
static func cell_for(rows: Array, room: float = BOARD_ROOM) -> float:
	return minf(InventoryView.CELL, floorf(room / float(rows.max())))


## 中间一栏的宽，按屏宽算
static func middle_width(screen_w: float) -> float:
	return clampf(screen_w - 2.0 * SIDE_W - AROUND, MID_W.x, MID_W.y)
