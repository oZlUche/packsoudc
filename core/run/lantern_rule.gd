## AREA-01：没有人的集市的数（[member ChapterDef.lantern_rule]）。摊子怎么摆在 [LanternRow]，局内的事在 [LanternModule]
class_name LanternRule
extends Resource

## 外围每个摊子卖哪一类（[method GridTidy.kind_of] 的编号），开局打乱了发下去；摊子比它多就从头再发
@export var kinds: Array[int] = []
## 每摊几件货
@export var goods: int = 3
## 台面几列几行
@export var table: Vector2i = Vector2i(4, 3)
## 一摊的货最多占几格，剩下的留给玩家放东西
@export var goods_cells: int = 10
## 外围的货从哪一档到哪一档
@export var rarity_from: int = 1
@export var rarity_to: int = 3
## 中间那一摊一定有一件这一档的
@export var centre_rarity: int = 4
## 每直接拿走一件，下一步遇敌的概率加几个百分点，最多加到几
@export var chance_each: int = 30
@export var chance_max: int = 90
## 遇到的精英生命多几成（%）
@export var foe_hp_percent: int = 30
