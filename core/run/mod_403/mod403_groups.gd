## MOD-403：信仰浮窗的赐福之物分组与来源。从物品库按信仰标签逐件建对照表（来源 id、指定语言名字、是否赐福版、每条加成原文），
## 再与 FaithTooltip.item_groups 和 describe_full 的「赐福之物」段逐组对照：同名合并、赐福版合并、去重、空加成、错归神、丢行、灰显。
## 只读：语言临时切换后恢复；不改分组、不改浮窗。
class_name Mod403Groups
extends RefCounted

const K := preload("res://core/run/mod_403/mod403_keys.gd")


static func _in(lang: String, fn: Callable) -> Variant:
	var keep := UiText.lang
	if lang != "":
		UiText.lang = lang
	var out: Variant = fn.call()
	UiText.lang = keep
	return out


## 对照表：这位神的每件物品一行（入库顺序），没加成的也列出来
static func rows(def: FaithDef, items: ItemDatabase, lang: String = "") -> Array:
	var out: Array = []
	if def == null or items == null:
		return out
	for id in items.all_ids():
		var d := items.get_def(id)
		if d == null or d.faith_tag() != def.tag():
			continue
		var texts: Array = _in(lang, func() -> Array:
			var a: Array = []
			for fb in d.faith_bonuses:
				if fb is FaithBonus:
					a.append((fb as FaithBonus).effect_text().strip_edges())
				else:
					a.append(null)
			return a)
		out.append({"id": String(id), "name": _in(lang, func() -> String: return FaithTooltip.blessed_name() if d.is_blessed() else Names.of(d, lang)),
			"blessed": d.is_blessed(), "texts": texts, "no_bonus": d.faith_bonuses.is_empty()})
	return out


## 宿主分组（指定语言下）
static func host(def: FaithDef, items: ItemDatabase, lang: String = "") -> Array:
	return _in(lang, func() -> Array: return Array(FaithTooltip.item_groups(def, items)))


## 逐组对照：每组由哪些 id 来、合并方式、该有的行与实际的行
static func compare(def: FaithDef, items: ItemDatabase, lang: String = "") -> Dictionary:
	var table := rows(def, items, lang)
	var groups := host(def, items, lang)
	var none_text: String = _in(lang, func() -> String: return UiText.t("tip.none_paren"))
	var out_rows: Array = []
	var dropped: Array = []
	var foreign: Array = []
	var dup := 0
	var none_lines := 0
	var nulls := 0
	for g in groups:
		var ids: Array = []
		var want: Array = []
		var blessed := 0
		for r in table:
			if r["name"] != g["name"] or r["no_bonus"]:
				continue
			ids.append(r["id"])
			blessed += 1 if r["blessed"] else 0
			for x in r["texts"]:
				if x == null:
					continue
				if want.has(x):
					dup += 1
				else:
					want.append(x)
		if ids.is_empty():
			foreign.append(g["name"])
		var lines: Array = g["lines"]
		for w in want:
			if not lines.has(w):
				dropped.append([g["name"], w])
		none_lines += lines.count(none_text)
		var kind := "single"
		if ids.size() > 1:
			kind = "blessed_merge" if blessed == ids.size() else ("same_name_merge" if blessed == 0 else "mixed_merge")
		out_rows.append({"name": g["name"], "ids": ids, "kind": kind, "lines": lines.size(), "want": want.size()})
	for r in table:
		for x in r["texts"]:
			nulls += 1 if x == null else 0
	var expected_groups := {}
	for r in table:
		if not r["no_bonus"] and (r["texts"] as Array).any(func(x: Variant) -> bool: return x != null):
			expected_groups[r["name"]] = true
	return {"faith": String(def.id) if def != null else "", "lang": lang, "items": table.size(), "no_bonus": table.filter(func(r: Dictionary) -> bool: return r["no_bonus"]).size(),
		"groups": out_rows, "group_count": groups.size(), "expected_names": expected_groups.size(), "dropped": dropped, "foreign": foreign,
		"dup_removed": dup, "none_lines": none_lines, "null_bonuses": nulls,
		"merged": out_rows.filter(func(r: Dictionary) -> bool: return r["kind"] != "single").map(func(r: Dictionary) -> Array: return [r["name"], r["ids"], r["kind"]])}


## 最终段落：「赐福之物」段的纯文字里每组名字、每行都在；联系中断整段灰
static func final(def: FaithDef, items: ItemDatabase, lang: String = "", connection: StringName = FaithState.OK) -> Dictionary:
	var full: Dictionary = _in(lang, func() -> Dictionary: return FaithTooltip.describe_full(def, null, null, items, connection))
	var title: String = _in(lang, func() -> String: return UiText.t("faith.items"))
	var sec := ""
	for s in full.get("sections", []):
		var plain := Glossary.strip_bbcode(String(s))
		if plain.begins_with(title):
			sec = String(s)
			break
	var plain_sec := Glossary.strip_bbcode(sec)
	var missing: Array = []
	for g in host(def, items, lang):
		if not plain_sec.contains(String(g["name"])):
			missing.append(g["name"])
		for l in g["lines"]:
			if not plain_sec.contains(Glossary.strip_bbcode(String(l))):
				missing.append(l)
	return {"has_section": sec != "", "missing": missing, "dim": sec.contains("dim]"), "fg": sec.contains("tip_fg]"), "plain": plain_sec}


static func detail(def: FaithDef, items: ItemDatabase, lang: String = "", cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var out := compare(def, items, lang)
	out["final"] = final(def, items, lang)
	out["on"] = true
	out["why"] = sw["why"]
	return out
