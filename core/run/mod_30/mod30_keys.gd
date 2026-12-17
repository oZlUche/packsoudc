## MOD-30：固定战点四个行动的开关键（L2-13 原选单 [P07ActionChoice]）。原候选总开关（快照里的 on）不归本表：关着照走旧版。
## 逃跑一键管三种走法（其他角色的概率逃跑、安德烈乌斯未偷的免费逃、已偷的付费溜走），开着时各按原资格；
## 趁乱脱身（01S5）、普通迎战、旧版后退不归本表，照原规则（概率归 MOD-26，选件归 MOD-28）。
class_name Mod30Keys
extends RefCounted

const ESCAPE := &"action.escape"   # flee / free / slip
const STEAL := &"action.steal"     # 偷取（安德烈乌斯）
const AMBUSH := &"action.ambush"   # 偷袭（技能）
const FEINT := &"action.feint"     # 假退 01S4

const VERSION := 1

const ORDER: Array[StringName] = [ESCAPE, STEAL, AMBUSH, FEINT]
const A1: Array[StringName] = [ESCAPE, STEAL, AMBUSH, FEINT]

const FILE := "res://core/run/faith/p07_action_choice.gd"
const PRACTICE := "res://core/run/faith/p07_action_choice_practice.gd"

const TABLE := {
	ESCAPE: {"default": true, "acts": ["flee", "free", "slip"], "card": "", "save": "none; shared chances (left) never touched"},
	STEAL: {"default": true, "acts": ["steal"], "card": "", "save": "none; stolen hits / cells / hands of the encounter kept"},
	AMBUSH: {"default": true, "acts": ["ambush"], "card": "", "save": "none"},
	FEINT: {"default": true, "acts": ["feint"], "card": "01S4", "save": "none"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


## 动作 ID 归哪个键（不归本表 = &""）
static func key_of(act: String) -> StringName:
	for key in ORDER:
		if act in (TABLE[key]["acts"] as Array):
			return key
	return &""


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "acts": e["acts"], "card": e["card"], "save": e["save"],
			"file": FILE, "present": present()})
	return out
