## AREA-03：一口旧井的数（[member ChapterDef.well_rule]）。规则在 [WellModule]
class_name WellRule
extends Resource

## 布袋、吊桶各几列几行
@export var sack: Vector2i = Vector2i(4, 4)
@export var pail: Vector2i = Vector2i(3, 3)
## 每层几件，一件最长几格（桶里都塞得下）
@export var per_level: int = 3
@export var item_side: int = 3
## 从第 1 层数起，每层是哪一档；最底下那层其中一件换成 [member bottom_rarity]
@export var level_rarity: Array[int] = [1, 1, 1, 2, 2, 2, 2, 3, 3, 3]
@export var bottom_rarity: int = 4
## 从第几层起渗水、没有光
@export var wet_from: int = 4
@export var dark_from: int = 7
## 能拉几次铃，桶几点钟以后下来
@export var bell_pulls: int = 3
@export var ring_time: int = 2
## 钟走完时手里留得住几格
@export var keep_cells: int = 4
