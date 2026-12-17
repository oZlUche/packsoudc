## MOD-21：花匠四项各自一个稳定键（L2-11 原演练与原规则：[P07GardenerSeedPractice]、[P07GardenerSeed]）。
## 每项还要持有对应的牌（原资格；开着也不补牌）。基础自然收种、生吃、种类盾、06P1 / 06P2 / 06S1 / 06S2 不归开关管。
class_name Mod21Keys
extends RefCounted

const TRANSPLANT := &"gather.transplant"   # 06P3 移种：普通点前两种入囊、亲采身份
const TASTE := &"gather.taste"             # 06P4 尝鲜：生吃给经验
const SOIL := &"deal.soil"                 # 06S3 借地：本笔购买一件入囊
const GRAFT := &"harvest.graft"            # 06S4 接枝：本次收获舍一件换旧件入囊

const VERSION := 1

const ORDER: Array[StringName] = [TRANSPLANT, TASTE, SOIL, GRAFT]

const FILE := "res://core/run/faith/p07_gardener_seed_practice.gd"
const RULES := "res://core/run/faith/p07_gardener_seed.gd"

## kind：passive = 关时调原规则前从持牌里拿掉（原规则按没持算）；event = 关时拒绝新用（已成交的当章目标照原规则留到失效点）
const TABLE := {
	TRANSPLANT: {"default": true, "card": "06P3", "part": "A1", "kind": "passive", "save": "practice record p3 (first two plain kinds per chapter) is a fact, kept as is"},
	TASTE: {"default": true, "card": "06P4", "part": "A1", "kind": "passive", "save": "practice record p4 / xp kept as is; no new xp while off, none made up later"},
	SOIL: {"default": true, "card": "06S3", "part": "A1", "kind": "event", "save": "practice record s3 kept; counts until its own lapse (chapter end / replaced)"},
	GRAFT: {"default": true, "card": "06S4", "part": "A1", "kind": "event", "save": "practice record s4 kept; counts until its own lapse (chapter end / replaced)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func card_of(key: StringName) -> String:
	return String(entry(key).get("card", ""))


static func passive(key: StringName) -> bool:
	return String(entry(key).get("kind", "")) == "passive"


static func present() -> bool:
	return ResourceLoader.exists(FILE) and ResourceLoader.exists(RULES)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "default": e["default"], "card": e["card"], "part": e["part"], "kind": e["kind"],
			"save": e["save"], "file": FILE, "present": present()})
	return out
