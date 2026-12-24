## MAP07-A：章节的船身规则（[member ChapterDef.hull_rule]）。没写 = 这一章的地不会歪。
## 只有数，局内的读法在 [HullModule]
class_name HullRule
extends Resource

## 每几点行动钟换一次
@export var period: int = 4
## 歪着时，往高的一边走一步多花几点行动钟
@export var climb_cost: int = 1
## 歪着时，低舷的搜索点多搜几次、高舷的少几次（最少 1 次）
@export var search_shift: int = 1
## 歪着时，背包里的东西开战最多滑几格
@export var slide_limit: int = 2
## MAP07-E：低舷的点头一次搜，有 [member low_find_chance] 的机会多翻出这一件。空 = 没有
@export var low_find: StringName = &""
@export var low_find_chance: float = 0.0
