## MOD-15：敌人身家（战前）与战后实收的键表（只读登记，不接宿主）。
##
## 两项分属两条不相干的分支：身家预览 L1-14（77c255f0d）、战后实收 L1-15（c70b2a1c2），彼此都不是对方的祖先。本卡的文件在两版上
## 原样可用：在不在按文件实查（[method present]），不在的一项一律关、原因 absent；不按类名引用另一版的类（不在的类在本版编译不过）。
## 两项都在宿主候选开关 [member GameSettings.earth_trial] 之下（原资格不变），本表只在其下逐项关。
class_name Mod15Keys
extends RefCounted

const WEALTH := &"encounter.wealth_preview"
const RECEIPT := &"encounter.battle_receipt"

const VERSION := 1

const ORDER: Array[StringName] = [WEALTH, RECEIPT]

const TABLE := {
	WEALTH: {"card": "L1-14", "sha": "77c255f0d", "file": "res://core/run/p07/p07_enemy_wealth.gd",
		"owner": "P07EnemyWealth.of / base_of / lines / signature / board_of (read only)", "save": "",
		"off": "the estimate is never called; no amount, no empty line; the old map summary line keeps the old reward number"},
	RECEIPT: {"card": "L1-15", "sha": "c70b2a1c2", "file": "res://core/run/p07/p07_battle_receipt.gd",
		"owner": "P07BattleReceipt.start / open / pay / light / leave / view / page_id / log_amount", "save": "run.battle_receipt",
		"off": "no new book, no new row; the wallet pays as before; a row settling before the switch went off settles and leaves by its own id, never lights again"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


## 本版里这一项的代码在不在（按文件实查，不按卡号推断）
static func present(key: StringName) -> bool:
	var e := entry(key)
	return not e.is_empty() and ResourceLoader.exists(String(e["file"]))


## 这一项的服务脚本（不在 = null）。只在开着时取，关着不加载
static func service(key: StringName) -> Script:
	return load(String(entry(key)["file"])) as Script if present(key) else null


## 两版清单：每项 {key, card, sha, file, found, owner, save}
static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "card": String(e["card"]), "sha": String(e["sha"]), "file": String(e["file"]),
			"found": present(key), "owner": String(e["owner"]), "save": String(e["save"])})
	return out
