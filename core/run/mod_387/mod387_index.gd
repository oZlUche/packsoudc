## MOD-387：成就说明与实际解锁对象的双向核对（只读）。
## 从物品、章节、难度三张表反查 requires_unlock，与成就的 grants 对上：每个解锁键列出授予它的成就（原 granting 取第一枚）、
## 消费它的对象、中英文名称（与原 unlock_names 对照）、局外是否已获、现在算不算解锁、其中哪些物品还锁着。
## 授予来源分两列：成就 grants 与通关章节 / 赢下难度的 grants_unlock。
## 冲突只报不改：多成就同键、无消费者、无成就授予、两种来源都没有、空键、缺局外、同名异 ID。不调 check，不发奖。
class_name Mod387Index
extends RefCounted


static func _sorted(a: Array) -> Array:
	var out: Array = a.map(func(x) -> String: return String(x))
	out.sort()
	return out


## 一种语言下某个对象的名字（暂时切语言，读完复原）
static func name_in(def: Resource, lang: String) -> String:
	var keep := UiText.lang
	UiText.lang = lang
	var n := Names.of(def)
	UiText.lang = keep
	return n


## 一种语言下原 unlock_names 的结果
static func names_in(ach: Achievements, key: StringName, lang: String) -> Array:
	var keep := UiText.lang
	UiText.lang = lang
	var out: Array = Array(ach.unlock_names(key))
	UiText.lang = keep
	return out


## 所有出现过的解锁键 → 消费者（物品 / 章节 / 难度的 id）
static func consumers(ach: Achievements) -> Dictionary:
	var out := {}
	var put := func(key: StringName, kind: String, id: StringName) -> void:
		var k := String(key)
		if not out.has(k):
			out[k] = {"items": [], "chapters": [], "difficulties": []}
		(out[k][kind] as Array).append(String(id))
	if ach.items != null:
		for id in ach.items.all_ids():
			var d := ach.items.get_def(id)
			if d != null and d.requires_unlock != &"":
				put.call(d.requires_unlock, "items", d.id)
	for c in ach.chapters:
		if c != null and c.requires_unlock != &"":
			put.call(c.requires_unlock, "chapters", c.id)
	for d in ach.difficulties:
		if d != null and d.requires_unlock != &"":
			put.call(d.requires_unlock, "difficulties", d.id)
	return out


## 解锁键 → 授予它的成就 id（成就表顺序）
static func granters(ach: Achievements) -> Dictionary:
	var out := {}
	for def in ach.defs:
		if def == null:
			continue
		for g in def.grants:
			var k := String(g)
			if not out.has(k):
				out[k] = []
			if not (out[k] as Array).has(String(def.id)):
				(out[k] as Array).append(String(def.id))
	return out


## 解锁键 → 别的授予来源：通关章节 / 赢下难度时给的 grants_unlock（「chapter:id」「difficulty:id」）
static func other_sources(ach: Achievements) -> Dictionary:
	var out := {}
	for c in ach.chapters:
		if c != null and c.grants_unlock != &"":
			if not out.has(String(c.grants_unlock)):
				out[String(c.grants_unlock)] = []
			(out[String(c.grants_unlock)] as Array).append("chapter:" + String(c.id))
	for d in ach.difficulties:
		if d != null and d.grants_unlock != &"":
			if not out.has(String(d.grants_unlock)):
				out[String(d.grants_unlock)] = []
			(out[String(d.grants_unlock)] as Array).append("difficulty:" + String(d.id))
	return out


## 整张索引
static func build(ach: Achievements) -> Dictionary:
	var cons := consumers(ach)
	var gr := granters(ach)
	var other := other_sources(ach)
	var all_keys := {}
	for k in cons.keys() + gr.keys() + other.keys():
		all_keys[k] = true
	var keys: Array = _sorted(all_keys.keys())
	var locked := {}
	for id in ach.locked_item_ids():
		locked[String(id)] = true
	var rows: Array = []
	var issues := {"multi_granter": [], "no_consumer": [], "no_granter": [], "no_source": [], "empty_key": [], "same_name": []}
	for k in keys:
		var key := StringName(k)
		var c: Dictionary = cons.get(k, {"items": [], "chapters": [], "difficulties": []})
		var g: Array = gr.get(k, [])
		var first := ach.granting(key)
		var row := {
			"key": k, "granters": g, "other": other.get(k, []), "first": String(first.id) if first != null else "",
			"items": c["items"], "chapters": c["chapters"], "difficulties": c["difficulties"],
			"zh": names_in(ach, key, "zh"), "en": names_in(ach, key, "en"),
			"granted": ach.meta != null and ach.meta.has_unlock(key),
			"unlocked": ach.unlocked(key),
			"locked_items": (c["items"] as Array).filter(func(i: String) -> bool: return locked.has(i)),
		}
		rows.append(row)
		if k == "":
			(issues["empty_key"] as Array).append(g.duplicate())
		if g.size() > 1:
			(issues["multi_granter"] as Array).append(k)
		var n_cons: int = (c["items"] as Array).size() + (c["chapters"] as Array).size() + (c["difficulties"] as Array).size()
		if n_cons == 0:
			(issues["no_consumer"] as Array).append(k)
		if g.is_empty():
			(issues["no_granter"] as Array).append(k)
			if (other.get(k, []) as Array).is_empty():
				(issues["no_source"] as Array).append(k)
		for lang in ["zh", "en"]:
			var seen := {}
			for line in row[lang]:
				if seen.has(line):
					(issues["same_name"] as Array).append([k, lang, line])
				seen[line] = true
	return {"rows": rows, "issues": issues, "no_meta": ach.meta == null, "unlock_all": ach.unlock_all,
		"locked": _sorted(ach.locked_item_ids())}


static func row_of(idx: Dictionary, key: String) -> Dictionary:
	for r in idx["rows"]:
		if (r as Dictionary)["key"] == key:
			return r
	return {}


## 局外里解锁相关的永久记录（核前后不变用）
static func snapshot(meta: MetaState) -> Dictionary:
	if meta == null:
		return {}
	return {"unlocks": _sorted(meta.unlocks), "achievements": meta.achievements.duplicate(true)}


## 对照「全部解锁」开关前后：两次索引，开关与语言都复原，局外前后不变
static func compare_unlock_all(ach: Achievements) -> Dictionary:
	var keep_flag := ach.unlock_all
	var keep_lang := UiText.lang
	var before := snapshot(ach.meta)
	ach.unlock_all = false
	var off := build(ach)
	ach.unlock_all = true
	var on := build(ach)
	ach.unlock_all = keep_flag
	var after := snapshot(ach.meta)
	var opened: Array = []
	for r in off["rows"]:
		if not bool((r as Dictionary)["unlocked"]) and bool(row_of(on, (r as Dictionary)["key"]).get("unlocked", false)):
			opened.append((r as Dictionary)["key"])
	return {"off": off, "on": on, "opened": opened, "meta_same": before == after, "flag_restored": ach.unlock_all == keep_flag,
		"lang_restored": UiText.lang == keep_lang}


## 开关入口：关了（或值不对）只给开关结果
static func detail(ach: Achievements, raw: Variant = {}) -> Dictionary:
	var k := Mod387Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := build(ach)
	out["on"] = true
	return out
