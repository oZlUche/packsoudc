## MOD-06：地图生成与行动的键表（只读登记，不接宿主）。
##
## 每一项登记：稳定键、默认、硬依赖、生效阶段（建图前 build / 落点 place / 交互 interact / 耗时 time）、
## 负责的既有服务、存档所有者、旧键、关闭后的行为。规则层只看这张表和冻结后的 [Mod06Config]，不读开发设置。
## 共用底座（基础敌人、原图可达、普通撤离、归属与结算）不在表里，不能被关。
class_name Mod06Keys
extends RefCounted

const RARE := &"map.rare"
const RESOURCE_MERGE := &"map.resource_merge"
const EVENTS := &"map.events"
const TRIALS := &"map.trials"
const CHEST := &"map.chest"
const ELITE_CHEST := &"map.elite_chest"
const SEARCH := &"map.search"
const SEARCH_RISK := &"map.search_risk"
const SHOP := &"map.shop"
const PAID_EXTRACT := &"map.paid_extract"
const HUNTERS := &"map.hunters"
const EROSION := &"map.erosion"
const ENCUMBRANCE := &"map.encumbrance"
const COUNTDOWN := &"map.countdown"
const BUDGET := &"map.budget"

## 表的版本：快照里带着它，读回时版本不同按旧含义迁移
const VERSION := 1

## 顺序即依赖顺序（被依赖的在前）
const ORDER: Array[StringName] = [
	SEARCH, RARE, RESOURCE_MERGE, SEARCH_RISK, EVENTS, TRIALS, CHEST, ELITE_CHEST, SHOP,
	PAID_EXTRACT, HUNTERS, EROSION, ENCUMBRANCE, COUNTDOWN, BUDGET,
]

const TABLE := {
	SEARCH: {"phase": "place", "deps": [], "legacy": "", "owner": "NodeEvents._open_search",
		"save": "node.content.search_kind / resource_kinds", "types": ["search"],
		"off": "search points become pass-through; random points no longer roll search"},
	RARE: {"phase": "build", "deps": [SEARCH], "legacy": "", "owner": "RareNodes.roll",
		"save": "node.content.search_kind", "types": [],
		"off": "rare search kinds stripped without rolling slots"},
	RESOURCE_MERGE: {"phase": "build", "deps": [SEARCH], "legacy": "", "owner": "ResourceNodes.unify",
		"save": "node.content.resource_kinds", "types": [],
		"off": "each resource point keeps only its own kind"},
	SEARCH_RISK: {"phase": "interact", "deps": [SEARCH], "legacy": "", "owner": "SearchRules.encounter_curve",
		"save": "", "types": [],
		"off": "encounter chance 0; the per-search roll keeps its place so loot streams match"},
	EVENTS: {"phase": "place", "deps": [], "legacy": "", "owner": "EventPlacer.fill / NodeEvents.reveal",
		"save": "node.content.event / event_group", "types": ["event"],
		"off": "event points become pass-through; no event is attached to any point; random points no longer roll event"},
	TRIALS: {"phase": "place", "deps": [EVENTS], "legacy": "", "owner": "JimiePath.plant",
		"save": "node.content.element_only / jimie_reward", "types": [],
		"off": "no special trial is planted"},
	CHEST: {"phase": "build", "deps": [], "legacy": "", "owner": "ChestPlacer.roll",
		"save": "node.content.chest", "types": ["chest"],
		"off": "chest points become pass-through before the chest pool is drawn; random points no longer roll chest"},
	ELITE_CHEST: {"phase": "interact", "deps": [], "legacy": "", "owner": "NodeEvents._leave_elite_chest",
		"save": "node.content.chest (elite)", "types": [],
		"off": "winning an elite fight leaves no chest"},
	SHOP: {"phase": "place", "deps": [], "legacy": "", "owner": "NodeEvents._open_shop",
		"save": "node.content.shop", "types": ["shop"],
		"off": "shop points become pass-through; random points no longer roll shop"},
	PAID_EXTRACT: {"phase": "place", "deps": [], "legacy": "", "owner": "PaidExtracts.mark",
		"save": "node.content.fee", "types": [],
		"off": "every extract is free; normal extraction kept"},
	HUNTERS: {"phase": "time", "deps": [], "legacy": "hunters", "owner": "HunterMechanic",
		"save": "RunState.hunters_saved", "types": [],
		"off": "hunter mechanic not installed; erosion unaffected"},
	EROSION: {"phase": "time", "deps": [], "legacy": "erosion", "owner": "ErosionMechanic",
		"save": "RunState.erosion_saved", "types": [],
		"off": "erosion mechanic not installed; hunters unaffected"},
	ENCUMBRANCE: {"phase": "time", "deps": [], "legacy": "", "owner": "EncumbranceRules",
		"save": "", "types": [],
		"off": "move cost multiplier 1 and no combat modifier"},
	COUNTDOWN: {"phase": "time", "deps": [], "legacy": "countdown", "owner": "CountdownModule",
		"save": "modules.countdown", "types": [],
		"off": "no step limit, no time-out failure, no closing extract, no budget penalty; the action clock keeps counting"},
	BUDGET: {"phase": "time", "deps": [COUNTDOWN], "legacy": "", "owner": "CountdownModule.penalty_steps",
		"save": "modules.countdown.carry_value", "types": [],
		"off": "carrying over budget costs no steps; countdown kept"},
}

## 共用底座：不登记开关、不允许关
const BASE := ["enemies (battle / elite / core)", "map reachability", "free extraction", "item ownership", "settlement"]


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func deps_of(key: StringName) -> Array:
	return entry(key).get("deps", [])


static func phase_of(key: StringName) -> String:
	return String(entry(key).get("phase", ""))


## 节点类型 → 管它的键（chest → map.chest）；不归任何键的类型返回空
static func key_of_type(type: StringName) -> StringName:
	for key in ORDER:
		if (entry(key).get("types", []) as Array).has(String(type)):
			return key
	return &""


## 旧键 → 新键（hunters → map.hunters）
static func from_legacy(old: String) -> StringName:
	for key in ORDER:
		if String(entry(key).get("legacy", "")) == old:
			return key
	return &""
