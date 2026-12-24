class_name CoreEncounter
extends RefCounted


## 仅在本局真实战斗回调中调用。诊断编号可空，记录不依赖回放文件。
static func observe(chapter: StringName, node: MapNode, last: Dictionary, result: BattleResult) -> Dictionary:
	if not _is_chapter(String(chapter)) or node == null or node.type != &"core":
		return {}
	if last.get("smite", false) or last.get("type") != "core" or last.get("node") != node.id:
		return {}
	var content: Variant = last.get("content")
	var spec := last.get("enemy") as CombatantSpec
	if not content is Dictionary or spec == null or result == null or result.log.is_empty():
		return {}
	var id: Variant = content.get("enemy")
	if not (id is String or id is StringName) or id != node.content.get("enemy") or not _is_id(String(id)):
		return {}
	var output := {"chapter": String(chapter), "enemy": String(id)}
	for status in [&"poison", &"bleed"]:
		if spec.immune_buffs.has(status):
			output[String(status)] = true
	var max_block := 0
	for ev: BattleEvent in result.log:
		if ev != null and ev.name == BattleEvent.DAMAGE and ev.side == 1:
			max_block = maxi(max_block, ev.get_int(&"block"))
	if max_block > 0:
		output["block"] = max_block
	return output


static func _is_id(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var s: String = v
	if s.is_empty():
		return false
	var prev_us: bool = true
	for i: int in s.length():
		var c: int = s.unicode_at(i)
		if c == 95:
			if prev_us:
				return false
			prev_us = true
		elif (c >= 97 and c <= 122) or (c >= 48 and c <= 57 and i > 0):
			prev_us = false
		else:
			return false
	return not prev_us


static func _is_chapter(v: Variant) -> bool:
	if not _is_id(v):
		return false
	var s: String = v
	return s == "free_mode" or s == "clockwork_hourglass" or s == "sunken_mine" or s == "frozen_ford" or s == "tangled_wood" or s == "stranded_hulk"


static func _block(v: Variant) -> int:
	if typeof(v) == TYPE_INT:
		var i: int = v
		return i if i > 0 else 0
	if typeof(v) == TYPE_FLOAT:
		var f: float = v
		if is_finite(f) and f == floorf(f) and f >= 1.0 and f <= 9007199254740992.0:
			return int(f)
	return 0


static func clean(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = raw
	var chapter: Variant = d.get("chapter")
	var enemy: Variant = d.get("enemy")
	if not _is_chapter(chapter) or not _is_id(enemy):
		return {}
	var out: Dictionary = {"chapter": String(chapter), "enemy": String(enemy)}
	var poison: Variant = d.get("poison")
	if typeof(poison) == TYPE_BOOL and bool(poison):
		out["poison"] = true
	var bleed: Variant = d.get("bleed")
	if typeof(bleed) == TYPE_BOOL and bool(bleed):
		out["bleed"] = true
	var block: int = _block(d.get("block"))
	if block > 0:
		out["block"] = block
	return out


static func journal(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var src: Dictionary = raw
	for ck: Variant in src.keys():
		if not _is_chapter(ck):
			continue
		var cv: Variant = src[ck]
		if typeof(cv) != TYPE_DICTIONARY:
			continue
		var enemies: Dictionary = cv
		var chapter: String = ck
		var bucket: Dictionary = {}
		for ek: Variant in enemies.keys():
			if not _is_id(ek):
				continue
			var rec: Dictionary = clean(enemies[ek])
			var enemy: String = ek
			if rec.is_empty() or rec["chapter"] != chapter or rec["enemy"] != enemy:
				continue
			bucket[enemy] = rec
		if not bucket.is_empty():
			out[chapter] = bucket
	return out


static func merge(previous: Dictionary, encounter: Dictionary) -> Dictionary:
	var out: Dictionary = journal(previous)
	var rec: Dictionary = clean(encounter)
	if rec.is_empty():
		return out
	var chapter: String = rec["chapter"]
	var enemy: String = rec["enemy"]
	var bucket: Dictionary = out.get(chapter, {})
	bucket[enemy] = rec
	out[chapter] = bucket
	return out
