## U01 独立判定。只预测合成入口，普通摆放是否合法交回原拖放层。
extends RefCounted


static func decide(cells: Array, owners: Dictionary, cursor: Vector2i, partners: Dictionary,
		can_query := true, can_drop := true, grouped := false) -> Dictionary:
	var normal := {"target": 0, "hint": ""}
	if grouped or not can_query or not can_drop:
		return normal
	var touched := {}
	var matches := {}
	for cell in cells:
		var uid := int(owners.get(cell, 0))
		if uid <= 0:
			continue
		touched[uid] = true
		if partners.get(uid, false):
			matches[uid] = true
	if matches.is_empty():
		return normal
	if touched.size() == 1:
		return {"target": matches.keys()[0], "hint": ""}
	if not matches.has(owners.get(cursor, 0)):
		return normal
	return {"target": 0, "hint": "fuse.two_partners" if matches.size() > 1 else "fuse.overlap"}
