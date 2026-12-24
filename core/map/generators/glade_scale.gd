## MAP06-A：空地图（缠根林海）的一档规模 —— 几块空地、一共几个点、倒计时。照 [TowerScale]
class_name GladeScale
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## 别的语言的名字，`{"en": "Small"}`
@export var display_names: Dictionary = {}
## 几块空地（含入口那块和首领那块）
@export var glades: int = 0
## 一共几个点 [至少, 至多]
@export var points: Vector2i = Vector2i.ZERO
## 这一档的覆盖要求（类型 → 最远几步内得有一个），盖在规则的 coverage 上；空 = 照规则
@export var coverage: Dictionary = {}
## 这一档的全局倒计时；0 = 用章节的 step_limit
@export var step_limit: int = 0
## 这一档的带入预算；0 = 用章节的 carry_budget
@export var carry_budget: int = 0
