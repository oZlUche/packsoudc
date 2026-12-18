## MOD-182：局外选用增益（active_buffs）与科技增益（tech_buffs）分列来源、分开生效。
## 只读：沿原 GameFlow.meta_buffs 的次序（选用在前、科技在后、按首次出现去重）列每一项的来源、定义与生效；
## 关一种来源只去掉只靠它的项，另一来源的同名项照常生效（同名只生效一次，重算不叠加）。
## 不改真实科技、偏好或定义，不重做科技派生（tech_buffs 原样读）。
class_name Mod182Sources
extends RefCounted

const SRC_SELECTED := "selected"
const SRC_TECH := "tech"

const WHY_OFF := "mod182:source_off"
const WHY_MISSING := "mod182:missing_def"
const WHY_NOT_META := "mod182:not_meta"
const WHY_STALE := "mod182:stale"
const WHY_NO_FLOW := "mod182:no_flow"

## 对照用的编译属性（RunContext 字段）
const FIELDS: Array[String] = ["vitality_max_bonus", "vitality_max_mult", "carry_capacity_bonus", "carry_capacity_mult", "extra_searches",
	"shop_refreshes", "shop_price_mult", "level_removals", "level_rerolls", "scout_range", "flee_bonus", "death_refund_percent",
	"free_step_every", "erosion_resist", "battle_reward_mult", "belt_slots_bonus"]


## 原列表（= 原 GameFlow.meta_buffs 的算法；接线后的宿主可能改写了 meta_buffs，这里自己算一份作对照）
static func original_ids(meta: MetaState) -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null:
		return out
	for id in meta.active_buffs + meta.tech_buffs:
		if not out.has(id):
			out.append(id)
	return out


## 每一项：来源（各来源里出现几次）、定义、生效与原因
static func rows(meta: MetaState, buff_defs: Dictionary, cfg: Mod182Config) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if meta == null:
		return out
	var srcs := {SRC_SELECTED: meta.active_buffs, SRC_TECH: meta.tech_buffs}
	var keys := {SRC_SELECTED: Mod182Config.SELECTED, SRC_TECH: Mod182Config.TECH}
	for id in original_ids(meta):
		var from := {}
		var on_from: Array[String] = []
		for s in [SRC_SELECTED, SRC_TECH]:
			var n := (srcs[s] as Array).count(id)
			if n > 0:
				from[s] = n
				if cfg.on(String(keys[s])):
					on_from.append(s)
		var def: RunBuffDef = buff_defs.get(id, null)
		var why := ""
		if def == null:
			why = WHY_MISSING
		elif not def.is_meta():
			why = WHY_NOT_META
		elif on_from.is_empty():
			why = WHY_OFF
		out.append({"id": String(id), "from": from, "on_from": on_from, "def": def != null, "effective": why == "", "why": why})
	return out


static func ids_of(r: Array[Dictionary]) -> Array[StringName]:
	var out: Array[StringName] = []
	for row in r:
		if bool(row["effective"]):
			out.append(StringName(String(row["id"])))
	return out


## 开局要传给 RunState.start 的列表（接线点：GameFlow.begin 里替换 meta_buffs()）
static func ids(meta: MetaState, buff_defs: Dictionary, cfg: Mod182Config) -> Array[StringName]:
	return ids_of(rows(meta, buff_defs, cfg))


## 编译属性：与 RunState.active_buff_defs 局外部分同法（按列表取定义，RunBuffs.context）
static func compiled(list: Array, buff_defs: Dictionary) -> Dictionary:
	var defs: Array = []
	for id in list:
		var def: RunBuffDef = buff_defs.get(StringName(String(id)), null)
		if def != null and def.is_meta():
			defs.append(def)
	return fields_of(RunBuffs.context(defs))


static func fields_of(ctx: RunContext) -> Dictionary:
	var out := {}
	for f in FIELDS:
		out[f] = ctx.get(f)
	return out


## 提示：同名双来源只生效一次、来源里重复、缺定义、关了来源。提示开关只管这一列，生效值不随它变
static func notices(r: Array[Dictionary], cfg: Mod182Config) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not cfg.on(Mod182Config.NOTICE):
		return out
	for row in r:
		var from: Dictionary = row["from"]
		if from.size() > 1 and bool(row["effective"]):
			out.append({"id": row["id"], "kind": "both_sources_once"})
		for s in from:
			if int(from[s]) > 1:
				out.append({"id": row["id"], "kind": "repeat_in_source", "source": s, "count": int(from[s])})
		if String(row["why"]) == WHY_MISSING:
			out.append({"id": row["id"], "kind": "missing_def"})
		elif String(row["why"]) == WHY_OFF:
			out.append({"id": row["id"], "kind": "source_off"})
	return out


static func stamp(flow: GameFlow, cfg: Mod182Config) -> String:
	var m := flow.meta
	return "%s@%d@%d@%s@%s@%s" % [flow.meta_path, m.get_instance_id(), flow.slot, JSON.stringify(m.active_buffs), JSON.stringify(m.tech_buffs),
		JSON.stringify(cfg.to_dict())]


## 只读一览
static func look(flow: GameFlow, cfg: Mod182Config) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"ok": false, "why": WHY_NO_FLOW}
	var r := rows(flow.meta, flow.buff_defs, cfg)
	var list := ids_of(r)
	var orig := original_ids(flow.meta)
	return {"ok": true, "why": "", "rows": r, "ids": list, "original": orig, "config": cfg.to_dict(),
		"compiled": compiled(list, flow.buff_defs), "compiled_original": compiled(orig, flow.buff_defs),
		"notices": notices(r, cfg), "ticket": {"stamp": stamp(flow, cfg), "ids": list.map(func(x: StringName) -> String: return String(x))}}
