## AREA-02：帮人搬家的数（[member ChapterDef.moving_rule]）。家当在 [HouseThings]，纸条在 [HouseNotes]，局内的事在 [MovingModule]
class_name MovingRule
extends Resource

## 板车几列几行
@export var cart: Vector2i = Vector2i(6, 5)
## 一间屋的地面几列几行，摆几件家当
@export var floor_size: Vector2i = Vector2i(8, 5)
@export var per_room: int = 3
## 纸条上写几条
@export var notes: int = 4
## 车上至少装几格，纸条才算数（空车什么都不碍事，不能白拿）
@export var load_min: int = 15
## 做到第 1、2、3…… 条，各从哪一档里挑一件；每次给几件挑
@export var pick_rarity: Array[int] = [1, 2, 3, 3]
@export var pick_choices: int = 3
## 每装满一排多几金，最多多少
@export var row_coins: int = 20
@export var coins_max: int = 100
