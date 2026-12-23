## MAP03-A：塔形图的一档规模 —— 底层几列（每上一层两边各收一格，底宽就决定了层数）、倒计时。
## 开局屏按 [method MapSource.scale_options] 列出来挑；[method TowerMapConfig.apply_scale] 把它套到配置上（照 [HourglassScale]）
class_name TowerScale
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## 别的语言的名字，`{"en": "Small"}`
@export var display_names: Dictionary = {}
## 底层几列
@export var base_width: int = 9
## 这一档的覆盖要求（类型 → 最远几步内得有一个），盖在规则的 coverage 上；空 = 照规则
@export var coverage: Dictionary = {}
## 这一档的全局倒计时；0 = 用章节的 step_limit
@export var step_limit: int = 0
## 这一档的带入预算；0 = 用章节的 carry_budget
@export var carry_budget: int = 0
