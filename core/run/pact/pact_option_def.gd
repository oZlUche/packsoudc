## 466 契约难度：一条选项（体魄、侵蚀、首领……），分若干级，必须从第一级往上点。
## 走内容管线：`data/authoring/pact_options/*.json` → `data/pact_options/*.tres`。
class_name PactOptionDef
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## 别的语言的名字，`{"en": ...}`；界面用 [method Names.of] 取
@export var display_names: Dictionary = {}
## 开局屏铜板上从上到下的顺序
@export var order: int = 0
## 各级，第 0 项是第一级
@export var ranks: Array[PactRank] = []
## 累计效果的一句话（[method Pact.describe]）：`{total}` 换成到这一级为止 [member total_field] 的累计值；空 = 直接用那一级的 [member PactRank.text]
@export var total_text: String = ""
@export var total_texts: Dictionary = {}
@export var total_field: StringName = &""


func max_rank() -> int:
	return ranks.size()


## 点到第 [param rank] 级一共几点
func points_at(rank: int) -> int:
	var n := 0
	for i in clampi(rank, 0, ranks.size()):
		n += ranks[i].points
	return n
