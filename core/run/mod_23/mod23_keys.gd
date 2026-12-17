## MOD-23：马库斯阵型牌八个 ID 各自一个稳定键（L2-09 原演练与原规则：[P07MarcusFormationPractice]、[P07MarcusFormation]、
## [P07MarcusFormationEffect]）。每项还要持有对应的牌（原资格；开着也不补牌）。持牌、槽位、军功牌自身成长（铜 / 银）、
## 马库斯固有的武器减耗不归开关管。
class_name Mod23Keys
extends RefCounted

const DISCIPLINE := &"layout.discipline"   # 02P2 盾阵：开场盾与 5 秒内格挡
const COVER := &"layout.cover"             # 02P4 交叉掩护：两轴异件 6 秒内加伤
const STEP := &"layout.step"               # 02S1 齐步：两件武器首击 +5
const HOLD := &"layout.hold"               # 02S2 守线：首次将扣血的直伤减免
const PAIR := &"order.pair"                # 02P1 配对：两件不同武器接连命中返耐力
const SWAP := &"order.swap"                # 02P3 换手：换武器付费返耐力
const STAGGER := &"order.stagger"          # 02S3 延后：指定武器首次出手延后、首付返还
const RELAY := &"order.relay"              # 02S4 接力：A → B 第二击 +8

const VERSION := 1

const ORDER: Array[StringName] = [DISCIPLINE, COVER, STEP, HOLD, PAIR, SWAP, STAGGER, RELAY]
const A1: Array[StringName] = [DISCIPLINE, COVER, STEP, HOLD]
const A2: Array[StringName] = [PAIR, SWAP, STAGGER, RELAY]

const FILE := "res://core/run/faith/p07_marcus_formation_practice.gd"
const RULES := "res://core/run/faith/p07_marcus_formation.gd"
const EFFECT := "res://core/run/faith/p07_marcus_formation_effect.gd"

const TABLE := {
	DISCIPLINE: {"default": true, "card": "02P2", "part": "A1"},
	COVER: {"default": true, "card": "02P4", "part": "A1"},
	STEP: {"default": true, "card": "02S1", "part": "A1"},
	HOLD: {"default": true, "card": "02S2", "part": "A1"},
	PAIR: {"default": true, "card": "02P1", "part": "A2"},
	SWAP: {"default": true, "card": "02P3", "part": "A2"},
	STAGGER: {"default": true, "card": "02S3", "part": "A2"},
	RELAY: {"default": true, "card": "02S4", "part": "A2"},
}
## 存档：原演练不存档（窗口状态只在打开时留着）；本层只多存 "mod23" 一键
const SAVE := "none in the practice (window state only); this layer keeps its own key mod23"


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func key_of(card: String) -> StringName:
	for key in ORDER:
		if card_of(key) == card:
			return key
	return &""


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(RULES) and ResourceLoader.exists(EFFECT)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "part": e["part"], "save": SAVE,
			"file": FILE, "present": present()})
	return out
