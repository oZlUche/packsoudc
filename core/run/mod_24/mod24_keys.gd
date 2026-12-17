## MOD-24：改星九项各自一个稳定键（L2-07 原演练与原规则：[P07StarRerollPractice]、[P07StarReroll]）。
## 发起新改星是基础技能（不要牌）；其余每项还要持有对应的牌（原资格；开着也不补牌）。每章两次、地图投放、原池权重不归开关管。
class_name Mod24Keys
extends RefCounted

const START := &"reroll.start"     # 发起新改星（preview / confirm）
const TWO := &"reroll.two"         # 04S1 双选
const FAR := &"reroll.far"         # 04S2 扩距（恰好三条边）
const REGRET := &"reroll.regret"   # 04S3 单结果反悔
const AVOID := &"reroll.avoid"     # 04S4 排除一类
const HIT := &"arrive.hit"         # 04P1 抵达改过的点：每场首次自主命中加伤
const MARKER := &"arrive.marker"   # 04P2 路标：接近目标的一步减时
const SHIELD := &"arrive.shield"   # 04P3 余次盾
const EXP := &"arrive.exp"         # 04P4 首访经验

const VERSION := 1

const ORDER: Array[StringName] = [START, TWO, FAR, REGRET, AVOID, HIT, MARKER, SHIELD, EXP]
const A1: Array[StringName] = [START, TWO, FAR, REGRET, AVOID]
const A2: Array[StringName] = [HIT, MARKER, SHIELD, EXP]

const FILE := "res://core/run/faith/p07_star_reroll_practice.gd"
const RULES := "res://core/run/faith/p07_star_reroll.gd"

## need：强依赖（这一项要用到的另一项）
const TABLE := {
	START: {"default": true, "card": "", "part": "A1", "need": [], "save": "practice record uses / pending / changed kept as is"},
	TWO: {"default": true, "card": "04S1", "part": "A1", "need": [START], "save": "a revealed two-result pending settles once on its own receipt"},
	FAR: {"default": true, "card": "04S2", "part": "A1", "need": [START], "save": "none"},
	REGRET: {"default": true, "card": "04S3", "part": "A1", "need": [START], "save": "a single result already waiting keeps adopt / keep until it is settled"},
	AVOID: {"default": true, "card": "04S4", "part": "A1", "need": [START], "save": "none"},
	HIT: {"default": true, "card": "04P1", "part": "A2", "need": [], "save": "record arrived (history) kept; fights read while off write bonus 0"},
	MARKER: {"default": true, "card": "04P2", "part": "A2", "need": [], "save": "record markers kept (frozen, not used, not given while off)"},
	SHIELD: {"default": true, "card": "04P3", "part": "A2", "need": [], "save": "none (read at a fight's arrival)"},
	EXP: {"default": true, "card": "04P4", "part": "A2", "need": [], "save": "record exp / exp_seen kept; arrivals while off give nothing, never made up"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(RULES)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "part": e["part"],
			"need": (e["need"] as Array).map(func(k: Variant) -> String: return String(k)), "save": e["save"], "file": FILE, "present": present()})
	return out
