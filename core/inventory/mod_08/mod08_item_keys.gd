## MOD-08：物品构筑与编译的开关键表与本趟冻结快照（纯数据，不读开发设置、不写存档）。
##
## 停止累计与停止已有加成分两条键：生长 / 军功只管「再长」，已长到的阶段加成归 [constant GROWTH_EFFECTS]；
## 新词条只管「再打」，已有词条的战斗效果归 [constant AFFIX_EFFECTS]。
class_name Mod08ItemKeys
extends RefCounted

const VERSION := 1

const EXTRA_BAGS := "items.extra_bags"          # 普通搜索放行额外背包（孤王行囊、铆钉挎包）
const AFFIX_NEW := "items.affix_new"            # 新实物生成词条
const AFFIX_EFFECTS := "items.affix_effects"    # 已持词条的战斗效果（含孤王行囊的独行层）
const AFFIX_LOCK := "items.affix_lock"          # 合法付费锁定（新锁）
const SETS := "items.sets"                      # 套装修饰与规则
const GROWTH := "items.growth"                  # 走步生长（steps）
const HONOR := "items.honor"                    # 打赢记军功（honor）
const GROWTH_EFFECTS := "items.growth_effects"  # 已长到的阶段加成与扎根锁
const WEAR := "items.wear"                      # 供能扣耐久与破碎

const SRC_CFG := "cfg"
const SRC_LEGACY := "legacy"
const SRC_DEFAULT := "default"

const WHY_ON := ""
const WHY_OFF := "off"
const WHY_LEGACY_OFF := "legacy_off"
const WHY_BAD := "bad_value"

## owner = 实例或存档上归它管的字段；write = 唯一写点（交 MOD-10）
const KEYS: Array[Dictionary] = [
	{"key": EXTRA_BAGS, "default": true, "owner": ["SearchSession.extra_ids"], "write": "RunState search_opened (extra_ids)"},
	{"key": AFFIX_NEW, "default": true, "owner": ["inst.state.affixes (new only)"], "write": "RunState._stamp_new -> ItemAffixes.stamp"},
	{"key": AFFIX_EFFECTS, "default": true, "owner": ["(compile only)"], "write": "BattleCompiler 3b: BuildLayers.apply_affixes / apply_solo_bags"},
	{"key": AFFIX_LOCK, "default": true, "owner": ["inst.state.locked (player lock)"], "write": "ItemActions.lock"},
	{"key": SETS, "default": true, "owner": ["(compile only)"], "write": "RunState.compile_player: tracker.combat_mods / combat_rules"},
	{"key": GROWTH, "default": true, "owner": ["inst.state.growth_ticks/growth_stage/growth_bonus (steps)"], "write": "GrowthModule._on_advanced / _sync"},
	{"key": HONOR, "default": true, "owner": ["inst.state.honor/growth_stage (honor)"], "write": "HonorModule._on_battle_finished"},
	{"key": GROWTH_EFFECTS, "default": true, "owner": ["(compile only) + board growth_locks"], "write": "BattleCompiler 4b' + GridInventory.growth_locks"},
	{"key": WEAR, "default": true, "owner": ["inst.state.charges", "shatter"], "write": "WearModule._on_battle_finished"},
]

## 旧键：RunModules id → 新键；章节 build_sample=false → 新投放两键关（效果键不受影响）
const LEGACY_MODULES: Dictionary = {"growth": GROWTH, "honor": HONOR, "wear": WEAR}
const LEGACY_BUILD_SAMPLE: Array[String] = [EXTRA_BAGS, AFFIX_NEW]


static func keys() -> Array[String]:
	var out: Array[String] = []
	for row in KEYS:
		out.append(String(row["key"]))
	return out


## [param cfg]：键 → bool；[param legacy]：{"modules": module_switches, "build_sample": bool}（都不改动）
static func snapshot(cfg: Variant = {}, legacy: Variant = {}) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	var l: Dictionary = legacy if legacy is Dictionary else {}
	var mods: Dictionary = l.get("modules", {}) if l.get("modules", {}) is Dictionary else {}
	var rows := {}
	for row in KEYS:
		var key: String = row["key"]
		var r := {"configured": null, "value": bool(row["default"]), "why": WHY_ON, "source": SRC_DEFAULT, "note": ""}
		if c.has(key):
			if c[key] is bool:
				r["configured"] = c[key]
				r["value"] = c[key]
				r["source"] = SRC_CFG
				r["why"] = WHY_ON if c[key] else WHY_OFF
			else:
				r["note"] = WHY_BAD
		if r["source"] == SRC_DEFAULT:
			var old_off := false
			for m in LEGACY_MODULES:
				if LEGACY_MODULES[m] == key and mods.get(m, true) is bool and not mods.get(m, true):
					old_off = true
			if LEGACY_BUILD_SAMPLE.has(key) and l.get("build_sample", true) is bool and not l.get("build_sample", true):
				old_off = true
			if old_off:
				r["value"] = false
				r["source"] = SRC_LEGACY
				r["why"] = WHY_LEGACY_OFF
		rows[key] = r
	var unknown := {}
	for k in c:
		if not rows.has(String(k)):
			unknown[String(k)] = c[k]
	return {"version": VERSION, "keys": rows, "unknown": unknown}


static func on(snap: Dictionary, key: String) -> bool:
	var rows: Dictionary = snap.get("keys", {})
	return bool(rows[key]["value"]) if rows.has(key) else true


static func why(snap: Dictionary, key: String) -> String:
	var rows: Dictionary = snap.get("keys", {})
	return String(rows[key]["why"]) if rows.has(key) else WHY_ON
