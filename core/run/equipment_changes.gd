extends RefCounted

static func changes(before: Dictionary, after: Dictionary) -> Dictionary:
	var before_names: Dictionary = before["names"]
	var after_names: Dictionary = after["names"]
	var before_links: Array = before["links"]
	var after_links: Array = after["links"]

	var added: Array[int] = []
	for uid: int in after_names.keys():
		if not before_names.has(uid):
			added.append(uid)
	added.sort()

	var removed: Array[int] = []
	for uid: int in before_names.keys():
		if not after_names.has(uid):
			removed.append(uid)
	removed.sort()

	var gained: Array[Vector2i] = []
	for link: Vector2i in after_links:
		if not before_links.has(link) and not gained.has(link):
			gained.append(link)
	gained.sort()

	var lost: Array[Vector2i] = []
	for link: Vector2i in before_links:
		if not after_links.has(link) and not lost.has(link):
			lost.append(link)
	lost.sort()

	return {
		"added": added,
		"removed": removed,
		"gained": gained,
		"lost": lost
	}
