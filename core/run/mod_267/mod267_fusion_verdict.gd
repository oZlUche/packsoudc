## MOD-267：赐福材料合成的择神与成品回退 —— 给预览和确认同一份产物判定。对照 [method FusionResolve.resolve]：
## 原解析按两件原件 id 找配方、按神表找来源神；没配方和没传道具都回空字典（分不出来），
## 择神只给结果（选了哪位、丢了哪位），不说是按当前信仰、定价还是神 id 定的；预览和确认各自再算一次，
## 中间信仰变了只能靠成品 id 不同才看得出。
## 这里：判定仍交给原解析（只调一次），再补上分得清的结论码、每件的来源神与定价、择神依据、回退说明，
## 和一份不分左右的输入指纹（两件、配方、神表、当前信仰）。确认时按同样的输入重算，指纹或结论变了就报「变了」。
## 只判定：不扣料、不放手、不落位、不现造模板、不记知识（不碰 MOD-135 那段）。
class_name Mod267FusionVerdict
extends RefCounted

## 结论码（各不相同）
const READY := "ready"
const NO_ITEM := "no_item"
const NO_RECIPE := "no_recipe"
const OUTPUT_MISSING := "output_missing"
const FAITH_UNKNOWN := "faith_unknown"
const FORBIDDEN := "forbidden_pending"
const MODULE_PAUSED := "module_paused"

## 择神依据
const BY_NONE := "none"
const BY_SINGLE := "single"
const BY_ACTIVE := "active_faith"
const BY_PRICE := "price"
const BY_ID := "faith_id"


## 判定。[param faith_ids] = 这一局的神表（顺序无关）
static func explain(recipes: Array, a: ItemDef, b: ItemDef, db: ItemDatabase, faith_ids: Array, active_faith: StringName = &"") -> Dictionary:
	var faiths: Array = faith_ids.duplicate()
	Ids.sort(faiths)
	var out := {"code": NO_ITEM, "ok": false, "recipe_id": &"", "base_output_id": &"", "output_id": &"", "kind": "",
		"a": _side(a, faiths), "b": _side(b, faiths), "sources": [], "kept_faith": &"", "dropped_faith": &"",
		"pick_by": BY_NONE, "warnings": [], "fallback_normal": false, "active_faith": active_faith,
		"sig": _sig(a, b, recipes, faiths, active_faith)}
	if a == null or b == null:
		return out
	var r := FusionResolve.resolve(recipes, a, b, db, faiths, active_faith)
	if r.is_empty():
		out["code"] = NO_RECIPE
		return out
	out["recipe_id"] = r["recipe_id"]
	out["base_output_id"] = r["base_output_id"]
	out["kind"] = String(r.get("kind", ""))
	out["sources"] = (r.get("source_faiths", []) as Array).duplicate()
	out["warnings"] = (r.get("warnings", []) as Array).duplicate()
	match String(r["status"]):
		FusionResolve.INVALID:
			out["code"] = OUTPUT_MISSING if String(r.get("reason", "")) == "output_missing" else FAITH_UNKNOWN
			return out
		FusionResolve.UNAVAILABLE:
			out["code"] = FORBIDDEN
			return out
	out["code"] = READY
	out["ok"] = true
	out["output_id"] = r["output_id"]
	out["kept_faith"] = r["selected_faith"]
	out["dropped_faith"] = r["dropped_faith"]
	out["fallback_normal"] = (out["warnings"] as Array).has(FusionResolve.BLESSING_LOST)
	out["pick_by"] = _why(out, active_faith)
	return out


## 这一局的输入（配方、道具库、神表、当前信仰）。合成模块停着 = MODULE_PAUSED
static func for_run(run: RunState, a: ItemDef, b: ItemDef) -> Dictionary:
	var m := CraftingModule.of(run) if run != null and not run.module_paused(CraftingModule.ID) else null
	if m == null:
		var off := explain([], null, null, null, [])
		off["code"] = MODULE_PAUSED
		return off
	return explain(m.recipes, a, b, run.items, run.faith_defs.keys(), run.active_faith_id())


## 确认：按现在的输入重算，和预览时那份比。返回 `{same, now, changed: [字段]}`；结论码、成品、留哪位、丢哪位、警告、指纹任一不同 = 变了
static func check(shown: Dictionary, now: Dictionary) -> Dictionary:
	var changed: Array[String] = []
	for k in ["sig", "code", "output_id", "kept_faith", "dropped_faith", "warnings", "recipe_id"]:
		if JSON.stringify(shown.get(k)) != JSON.stringify(now.get(k)):
			changed.append(k)
	return {"same": changed.is_empty(), "now": now, "changed": changed}


static func _side(d: ItemDef, faiths: Array) -> Dictionary:
	if d == null:
		return {}
	return {"id": d.id, "base": FusionResolve.base_of(d), "faith": FusionResolve.faith_of(d, faiths),
		"value": ItemValue.of(d), "weapon": d.tags.has(&"weapon")}


## 择神依据：照 [code]FusionResolve._pick[/code] 的次序说明（结果仍以原解析为准）
static func _why(v: Dictionary, active_faith: StringName) -> String:
	var src: Array = v["sources"]
	if src.is_empty():
		return BY_NONE
	if src.size() == 1:
		return BY_SINGLE
	if active_faith != &"" and src.has(active_faith):
		return BY_ACTIVE
	if int(v["a"]["value"]) != int(v["b"]["value"]):
		return BY_PRICE
	return BY_ID


## 不分左右的输入指纹：两件 id（排序）、配方表、神表、当前信仰
static func _sig(a: ItemDef, b: ItemDef, recipes: Array, faiths: Array, active_faith: StringName) -> String:
	var ids := [String(a.id) if a != null else "", String(b.id) if b != null else ""]
	ids.sort()
	var rs: Array = []
	for r in recipes:
		var rd := r as RecipeDef
		if rd != null:
			rs.append([String(rd.id), String(rd.output)])
	rs.sort()
	return JSON.stringify([ids, rs, faiths.map(func(f): return String(f)), String(active_faith)]).md5_text()
