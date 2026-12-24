## TECH-TREE-02：一项科技的另一种选法。研究到 [member from_level] 级后，在科技页随时能和标准效果互换（存档记在 [member MetaState.tech_modes]），
## 出征那一刻定下来。哪一种在用问 [method TechService.alt_on] / [method TechService.alt_of]
class_name TechAlt
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## 别的语言的名字，`{"en": "..."}`
@export var display_names: Dictionary = {}
## 科技到第几级起能选
@export_range(1, 9) var from_level: int = 1
## 换上以后按级数做什么，顶替 [member TechDef.effect]；空 = 效果照标准的，规则由用它的地方问 [method TechService.alt_on]
@export var effect: TechEffect = null
## 科技页上那一句；空 = 用 [member effect] 自己的说明
@export_multiline var description: String = ""
@export var descriptions: Dictionary = {}


## 到 [param level] 级时给的效果，写在科技页上
func describe_level(level: int, buff_defs: Dictionary = {}) -> String:
	if description != "":
		return TextTemplate.plain(Names.description_of(self), {})
	return effect.describe_level(level, buff_defs) if effect != null else ""
