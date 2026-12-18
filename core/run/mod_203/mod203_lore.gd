## MOD-203：物品认知与配方知识跨局保留。把一局的知识拆成三份：本局新识（局外按家族还不认识）、历史已知（局外早就认识）、
## 待合并差额（局外知识表里还没有的原始 id，合并时逐个加进去）。物品按原件家族认（同 [method RunState.has_met]），配方按自身 id。
## 查询只读：不改棋盘、材料、图鉴、成就；合并只做并集，撤离与战败一样，同一份差额合两次第二次加 0。
class_name Mod203Lore
extends RefCounted


static func _family(run: RunState, id: StringName) -> Array[StringName]:
	return FusionResolve.family(run.items, id, run.faith_defs.keys())


static func _meta_met(run: RunState, meta: MetaState, id: StringName) -> bool:
	if meta == null:
		return false
	for f in _family(run, id):
		if meta.lore.has_met(f):
			return true
	return false


static func _sorted(d: Dictionary) -> Array:
	var out: Array = d.keys()
	out.sort()
	return out


## 一件道具 / 一张配方：这一局认识吗、局外认识吗、合起来（= 原版 has_met / knows_recipe）
static func query(run: RunState, id: StringName, kind: String) -> Dictionary:
	var meta := run.meta
	if kind == "recipe":
		var r := run.lore.knows_recipe(id)
		var m := meta != null and meta.lore.knows_recipe(id)
		return {"run": r, "meta": m, "any": r or m}
	var here := false
	for f in _family(run, id):
		if run.lore.has_met(f):
			here = true
	var old := _meta_met(run, meta, id)
	return {"run": here, "meta": old, "any": here or old}


## 凭据：这一局的知识表 + 局外的知识表。换档、局外又学了什么、这一局又学了什么，都会变
static func stamp(run_lore: Lore, meta: MetaState) -> String:
	var m: Dictionary = meta.lore.to_dict() if meta != null else {}
	return JSON.stringify([run_lore.to_dict(), m]).md5_text()


## 拆账（只读）
static func split(run: RunState, cfg: Variant = {}) -> Dictionary:
	var key := Mod203Keys.resolve(cfg)
	var meta := run.meta
	var out := {"new_items": [], "known_items": [], "new_recipes": [], "known_recipes": [],
		"pending": {"items": [], "recipes": []}, "notice": [], "assist": bool(key["on"]), "assist_why": String(key["why"])}
	for k in _sorted(run.lore.items):
		var id := StringName(String(k))
		(out["known_items"] if _meta_met(run, meta, id) else out["new_items"]).append(String(k))
		if meta == null or not meta.lore.has_met(id):
			out["pending"]["items"].append(String(k))
	for k in _sorted(run.lore.recipes):
		var known := meta != null and meta.lore.knows_recipe(StringName(String(k)))
		(out["known_recipes"] if known else out["new_recipes"]).append(String(k))
		if not known:
			out["pending"]["recipes"].append(String(k))
	if bool(key["on"]):
		for k in out["new_recipes"]:
			out["notice"].append({"kind": "recipe", "id": k})
		for k in out["new_items"]:
			out["notice"].append({"kind": "item", "id": k})
	out["stamp"] = stamp(run.lore, meta)
	return out


## 并进局外：凭据对不上 changed（换了档或两边又变了），什么都不加；对上了逐个加差额，返回实际加了几个。
## 撤离、战败一样；不碰图鉴、成就、合成资格
static func merge(meta: MetaState, run_lore: Lore, ticket: Dictionary) -> Dictionary:
	var out := {"ok": false, "why": "", "items": 0, "recipes": 0}
	if meta == null or run_lore == null:
		out["why"] = "missing"
		return out
	if String(ticket.get("stamp", "")) != stamp(run_lore, meta):
		out["why"] = "changed"
		return out
	for k in ticket.get("pending", {}).get("items", []):
		if not meta.lore.has_met(StringName(String(k))) and run_lore.has_met(StringName(String(k))):
			meta.lore.meet(StringName(String(k)))
			out["items"] = int(out["items"]) + 1
	for k in ticket.get("pending", {}).get("recipes", []):
		if not meta.lore.knows_recipe(StringName(String(k))) and run_lore.knows_recipe(StringName(String(k))):
			meta.lore.learn_recipe(StringName(String(k)))
			out["recipes"] = int(out["recipes"]) + 1
	out["ok"] = true
	return out
