## AREA-04：蜂坡的数（[member ChapterDef.bee_rule]）。规则在 [BeeModule]
class_name BeeRule
extends Resource

## 一箱压着什么，按箱号排：道具编号用「,」隔开，`*3` = 随便一件史诗（数字是稀有度）
@export var hives: Array[String] = []
## 每箱最值钱那件上面压着几块蜂脾（最少、最多），按箱号排。火气 5 以内一定拿得到
@export var over_best: Array[Vector2i] = [Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 3), Vector2i(2, 4), Vector2i(3, 4), Vector2i(3, 4), Vector2i(2, 2)]
## 箱子、箱盖各几列几行；一箱几块蜂脾（最少、最多）
@export var box: Vector2i = Vector2i(5, 5)
@export var lid: Vector2i = Vector2i(4, 4)
@export var combs: Vector2i = Vector2i(5, 7)
## 火气到几就开始蜇、蜇得更勤、全飞出来
@export var stir: int = 4
@export var angry: int = 7
@export var burst: int = 10
## 刚开始蜇时，每拿一块挨蜇的概率
@export var sting: float = 0.2
## 拿一块火气加几；最后那箱加几
@export var lift: int = 1
@export var last_lift: int = 2
## 冒烟的罐子能用几次、上回道过谢的能用几次、一次压下去几点
@export var smoke: int = 2
@export var smoke_thanked: int = 3
@export var smoke_calm: int = 4
## 带着它们时每箱头一块不加火气
@export var gentle: Array[StringName] = [&"hive_bear_claw", &"beast_claw", &"rope_gloves", &"left_glove", &"falconer_glove", &"envenomed_gauntlet", &"mailed_fists"]
## 七箱都开过、火气又是 0 时门口多的那一件
@export var thanks: StringName = &"honey_jar"
