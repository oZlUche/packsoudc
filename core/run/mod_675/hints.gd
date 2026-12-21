## Only ordinary two-input recipes. No host matching, tooltip or service calls.
extends RefCounted

static func predict(loot: Array, board: Array, recipes: Array, lang: String) -> Dictionary:
	var pairs := {}
	for recipe in recipes:
		if recipe.inputs.size() == 2:
			var ids: Array = recipe.inputs.duplicate()
			ids.sort()
			pairs[ids] = true
	var result := {}
	for item in loot:
		if not item.visible or item.locked:
			continue
		for partner in board:
			if partner.fixed or partner.bag:
				continue
			var key := [item.id, partner.id]
			key.sort()
			if pairs.has(key):
				var fmt := "拾取后可与【%s】合成" if lang == "zh" else "Pick it up to craft with %s"
				result[item.uid] = fmt % partner.title
				break
	return result
