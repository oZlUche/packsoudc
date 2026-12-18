## MOD-177：百科只读视图。把「图鉴事实」（局外档里点亮过哪些道具、引发过哪些反应）和「展示许可」（设置里名字全显）分开：
## - [method facts]：只读事实快照，不看展示许可；
## - [method build]：按手写页（照原版信仰页资格）、道具库、配方、语言、档位、事实快照、展示许可造一本 [Encyclopedia]，
##   遮名回调绑在快照上，不碰活的存档；
## - [method stamp]：上面这些任何一项变了，戳就变，调用方据此重建（[Mod177Cache]）。
## 展示许可只影响画出来的名字，不写图鉴、不学配方、不解锁任何东西。
class_name Mod177View
extends RefCounted


## 事实快照：{"has_meta", "lit": {道具 id: 次数}, "reactions": [反应 id]}（排过序，便于比）
static func facts(meta: MetaState) -> Dictionary:
	if meta == null:
		return {"has_meta": false, "lit": {}, "reactions": []}
	var lit := {}
	var keys: Array = meta.codex.keys()
	keys.sort()
	for k in keys:
		if int(meta.codex[k]) > 0:
			lit[String(k)] = int(meta.codex[k])
	var rs: Array = []
	for r in meta.reactions_seen:
		rs.append(String(r))
	rs.sort()
	return {"has_meta": true, "lit": lit, "reactions": rs}


## 这一件在快照里点亮没有（事实，不看展示许可）
static func is_lit(f: Dictionary, id: StringName) -> bool:
	return (f.get("lit", {}) as Dictionary).has(String(id))


static func reaction_seen(f: Dictionary, id: StringName) -> bool:
	return (f.get("reactions", []) as Array).has(String(id))


## 原版遮名规则：名字全显开着，或没有局外档 → 当点亮；否则看事实
static func shows(f: Dictionary, reveal: bool, id: StringName, reaction: bool = false) -> bool:
	if reveal or not bool(f.get("has_meta", false)):
		return true
	return reaction_seen(f, id) if reaction else is_lit(f, id)


## 内容源指纹：手写页 id、道具 id、配方 id
static func content_key(help: Array, items: ItemDatabase, recipes: Array) -> String:
	var parts: Array[String] = []
	for h in help:
		if h is HelpPageDef:
			parts.append("h:" + String((h as HelpPageDef).id))
	if items != null:
		var ids: Array = Array(items.all_ids())
		ids.sort()
		parts.append("i:%d:%d" % [ids.size(), hash(ids)])
	for r in recipes:
		if r is RecipeDef:
			parts.append("r:" + String((r as RecipeDef).id))
	return str(hash(";".join(parts)))


## {"help", "items", "recipes", "lang", "slot", "meta", "reveal"} → 视图戳
static func stamp(inp: Dictionary) -> String:
	var f := facts(inp.get("meta", null))
	return "%s|%s|%s|%s|%s" % [String(inp.get("lang", "")), str(inp.get("slot", "")), content_key(inp.get("help", []), inp.get("items", null), inp.get("recipes", [])),
		str(hash(JSON.stringify(f))), "reveal" if bool(inp.get("reveal", false)) else "mask"]


## 从一个 GameFlow 取输入（只读；手写页照原版 visible_help_pages 的信仰页资格）
static func inputs_of(flow: GameFlow) -> Dictionary:
	if flow == null:
		return {}
	return {"help": flow.visible_help_pages(), "items": flow.items, "recipes": flow.recipes, "lang": UiText.lang,
		"slot": "%s#%d" % [flow.meta_path, flow.slot], "meta": flow.meta, "reveal": flow.names_revealed()}


static func build(inp: Dictionary) -> Dictionary:
	var f := facts(inp.get("meta", null))
	var reveal := bool(inp.get("reveal", false))
	var e := Encyclopedia.build(inp.get("help", []), inp.get("items", null), inp.get("recipes", []))
	e.lit = func(id: StringName) -> bool: return shows(f, reveal, id)
	e.reaction_lit = func(id: StringName) -> bool: return shows(f, reveal, id, true)
	return {"book": e, "stamp": stamp(inp), "facts": f, "reveal": reveal}
