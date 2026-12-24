extends RefCounted

## UNIQUE-02：顶哪个字母都行的一格（【空白铭牌】，一块星轨板上至多一格）
const ANY := "?"


static func _valid(recipe: Variant) -> bool:
	if not recipe is Dictionary:
		return false
	for flag in ["learned", "enabled", "available"]:
		if not recipe.get(flag) is bool or not recipe[flag]:
			return false
	if not recipe.get("id") is String or recipe.id.is_empty():
		return false
	if not recipe.get("pattern") is String or not recipe.get("boost") is String:
		return false
	if recipe.pattern.length() < 2 or recipe.pattern.length() > 6:
		return false
	for ch in recipe.pattern + recipe.boost:
		if ch not in "ABCD":
			return false
	return true


static func resolve(lines: Array, recipes: Array) -> Array:
	var valid := recipes.filter(_valid)
	var results := []
	for line in lines:
		var entry := {}
		if line is Dictionary and line.get("text") is String and line.get("uids") is Array:
			if line.text.length() == line.uids.size():
				entry = _best(line.text, line.uids, valid)
		results.append(entry)
	return results


static func _best(text: String, uids: Array, recipes: Array) -> Dictionary:
	var best := {}
	var start := -1
	var length := 0
	for recipe in recipes:
		var pattern: String = recipe.pattern
		var pos := _find(text, pattern)
		if pos < 0 or pattern.length() < length:
			continue
		if pattern.length() == length and pos >= start:
			continue
		best = recipe
		start = pos
		length = pattern.length()
	if start < 0:
		return {}
	# 无关元素不影响命中段外其他元素参与强化。
	var extra := {}
	for i in text.length():
		if i >= start and i < start + length:
			continue
		var sym := text[i]
		if sym == ANY and best.boost != "":
			sym = best.boost[0]
		if sym in best.boost:
			extra[sym] = extra.get(sym, 0) + 1
	return {"id": best.id, "start": start, "uids": uids.slice(start, start + length), "extra": extra}


## [param text] 里头一处对得上 [param pattern] 的位置；没有 = -1
static func _find(text: String, pattern: String) -> int:
	if not text.contains(ANY):
		return text.find(pattern)
	for at in text.length() - pattern.length() + 1:
		var ok := true
		for i in pattern.length():
			ok = ok and (text[at + i] == pattern[i] or text[at + i] == ANY)
		if ok:
			return at
	return -1
