## MAP06-B：章节的根须规则（[member ChapterDef.root_rule]）。没写 = 这一章背包里不长根须。
## 只有数与名单，局内的状态在 [RootModule]，根须本身记在棋盘上（[method GridInventory.root_cells]）
class_name RootRule
extends Resource

## 每走几步长一格（一段路算一步，途经点也算；战斗、搜索、拔根、传送不算）
@export var steps_per_root: int = 3
## 长出来再走几步就老了
@export var old_after: int = 6
## 拔的时候，一片里每几格老根换一块；零头不给
@export var cells_per_knot: int = 3
@export var knot_item: StringName = &"root_knot"
## 拔一片花几点行动钟，不管多大
@export var pull_cost: int = 1
## 每格多重
@export var root_weight: int = 1
## 战斗里，每格根须让挨着它的武器急速变多少（百分数）
@export var root_haste: float = -5.0
## 这些材质的武器不受影响
@export var root_spares: Array[String] = ["wood", "bone", "herb", "leather"]
