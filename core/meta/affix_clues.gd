## LINE-01 词条线索：回炉时从装备身上看出来的一条词条怎么打。一局里先记着，结算时并进营地。
## 铁匠铺刷新词条时用掉一条：抽出来的之外，还能直接挑线索上的那一条（沿用【对照试验】的二选一，[constant AffixRefresh.ALT]）
class_name AffixClues
extends RefCounted


static func learn(meta: MetaState, ids: Array) -> void:
	for id in ids:
		meta.affix_clues[String(id)] = int(meta.affix_clues.get(String(id), 0)) + 1


static func left(meta: MetaState, id: String) -> int:
	return int(meta.affix_clues.get(id, 0)) if meta != null else 0


## 这几个候选里，手上有线索的
static func usable(meta: MetaState, cands: Array) -> Array[String]:
	var out: Array[String] = []
	for id in cands:
		if left(meta, String(id)) > 0:
			out.append(String(id))
	return out


static func spend(meta: MetaState, id: String) -> void:
	if left(meta, id) <= 1:
		meta.affix_clues.erase(id)
	else:
		meta.affix_clues[id] = left(meta, id) - 1


static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in raw:
			if int(raw[id]) > 0:
				out[String(id)] = int(raw[id])
	return out
