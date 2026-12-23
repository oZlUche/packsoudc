## 466 契约难度：一条选项的一级。点数、玩家看到的一句话效果，和这一级往难度里**加**的东西（[member fields]，写法同一份难度定义）。
## 合成规矩见 [method Pact.compose]：整数相加（休息点留几成、敌情距离取更严的那个），布尔取或，字典合并，机制按种类并到同一份里。
class_name PactRank
extends Resource

## 这一级几点
@export var points: int = 1
## 这一级的效果，一句话、玩家的说法
@export var text: String = ""
## 别的语言，`{"en": ...}`
@export var texts: Dictionary = {}
## 这一级加的规则（只写要改的字段）
@export var fields: DifficultyDef = null
