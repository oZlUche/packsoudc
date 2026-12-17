## MOD-12：遭遇与借包的键表（只读登记，不接宿主）。
##
## 本版（L1-22 636ad7e95）真实存在的三项：逃跑与再入（L1-16）、偷取结算（L1-17）、四秒预览（L1-22）。
## 身家预览（L1-14）、战后实收（L1-15）、借包（L1-19）不在本版祖先里：登记为不在，查询一律关、原因 absent，
## 不推断另一分支已经接线。三项共用宿主候选开关 [member GameSettings.earth_trial]（本趟记录开着才有），本表只在其下逐项关。
class_name Mod12Keys
extends RefCounted

const ESCAPE := &"encounter.escape"
const THEFT := &"encounter.theft"
const FOUR_SECOND := &"encounter.four_second"
const WEALTH := &"encounter.wealth_preview"
const RECEIPT := &"encounter.battle_receipt"
const BAGS := &"encounter.borrow_bags"

const VERSION := 1
const BASE := "636ad7e95"

const ORDER: Array[StringName] = [ESCAPE, THEFT, FOUR_SECOND, WEALTH, RECEIPT, BAGS]

## present：本版有没有；card / sha / file：出处；pool：要不要共享次数（随机应变）；off：关了之后的行为
const TABLE := {
	ESCAPE: {"present": true, "card": "L1-16", "sha": "", "file": "res://core/run/p07/p07_encounter_actions.gd",
		"deps": [], "owner": "P07EncounterActions.escape_view / escape / stay_node / rechallenge",
		"save": "run.encounter_actions (ledger, stay, last)", "pool": "slip only (cost 1); free / flee cost 0",
		"off": "fixed points keep the old retreat; no stay, no re-entry; stealing still open when eligible"},
	THEFT: {"present": true, "card": "L1-17", "sha": "", "file": "res://core/run/p07/p07_theft_settlement.gd",
		"deps": [], "owner": "P07TheftSettlement.view / steal / pick / won_corpse",
		"save": "run.theft_settlement (foes, pool, corpse)", "pool": "every real try (cost 1)",
		"off": "no lock, no roll, no spend; the win gives the full original loot; a paid pending steal settles once"},
	FOUR_SECOND: {"present": true, "card": "L1-22", "sha": "", "file": "res://core/run/p07/p07_four_second.gd",
		"deps": [], "owner": "P07FourSecond.shown / of_run (read only)",
		"save": "", "pool": "none",
		"off": "no estimate built; the real actions and the battle are unchanged; nothing about the enemy is returned"},
	WEALTH: {"present": false, "card": "L1-14", "sha": "77c255f0d", "file": "res://core/run/p07/p07_enemy_wealth.gd",
		"deps": [], "owner": "P07EnemyWealth (not in this base)", "save": "", "pool": "none",
		"off": "absent here: nothing to switch; adapt on the L1-14 line"},
	RECEIPT: {"present": false, "card": "L1-15", "sha": "c70b2a1c2", "file": "res://core/run/p07/p07_battle_receipt.gd",
		"deps": [], "owner": "P07BattleReceipt (not in this base)", "save": "", "pool": "none",
		"off": "absent here: nothing to switch; adapt on the L1-15 line"},
	BAGS: {"present": false, "card": "L1-19", "sha": "4bd2d9b4b", "file": "res://core/run/p07/p07_expedition_bags.gd",
		"deps": [], "owner": "P07ExpeditionBags (not in this base)", "save": "meta.expedition_bags", "pool": "none",
		"legacy": "expedition_bags",
		"off": "absent here; measured on L1-19 separately: return of loans does not read the switch"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func deps_of(key: StringName) -> Array:
	return entry(key).get("deps", [])


## 旧键 → 新键（只有借包有宿主开关名 expedition_bags）
static func from_legacy(name: String) -> StringName:
	for key in ORDER:
		if String(entry(key).get("legacy", "")) == name:
			return key
	return &""


## 本版里这一项的代码在不在（按文件实查，不按卡号推断）
static func present(key: StringName) -> bool:
	var e := entry(key)
	if e.is_empty():
		return false
	return ResourceLoader.exists(String(e["file"]))


## 交 MOD-14 的版本清单：每项 {key, card, sha, file, listed, found}。listed 与 found 不一致 = 清单错了
static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "card": String(e["card"]), "sha": String(e["sha"]), "file": String(e["file"]),
			"listed": bool(e["present"]), "found": present(key), "owner": String(e["owner"])})
	return out
