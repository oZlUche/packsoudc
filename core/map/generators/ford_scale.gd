## MAP05-A：两岸图（冰封渡口）的一档规模 —— 几层、几座冰桥（不含首尾两层）、倒计时。照 [TowerScale]
class_name FordScale
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## 别的语言的名字，`{"en": "Small"}`
@export var display_names: Dictionary = {}
## 几层（含出生那层和首领那层）
@export var rows: int = 0
## 中间层里几座冰桥
@export var bridges: int = 0
## 这一档的覆盖要求（类型 → 最远几步内得有一个），盖在规则的 coverage 上；空 = 照规则
@export var coverage: Dictionary = {}
## 这一档的全局倒计时；0 = 用章节的 step_limit
@export var step_limit: int = 0
## 这一档的带入预算；0 = 用章节的 carry_budget
@export var carry_budget: int = 0
