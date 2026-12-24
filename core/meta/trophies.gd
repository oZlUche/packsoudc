## TROPHY-01：带回来的大件（[TrophyModule]）。每件头一次给 [constant FIRST] 金、在陈列室占一块地方，以后每次 [constant AGAIN] 金。
## 不进仓库，没有任何战斗数值
class_name Trophies
extends RefCounted

const FIRST := 200
const AGAIN := 90
const Gallery := preload("res://core/meta/gallery.gd")
## 冰里那个人的一句话（设计稿原文）
const SLAB_LINE := {"zh": "冰化了以后，他站起来，拍了拍身上的水，问今天是几号。", "en": "When the ice melted, he stood up, brushed off the water, and asked what day it was."}


## 撤离结算时：背包里的大件记上。返回 {id, gold, first}；没带着是空的
static func settle(meta: MetaState, run: RunState, result: RunResult) -> Dictionary:
	var m := TrophyModule.of(run)
	if meta == null or m == null or m.stage != TrophyModule.HAUL or not result.is_extracted() or m.held() == null:
		return {}
	return bring(meta, m.trophy, run, run.items)


static func bring(meta: MetaState, id: StringName, run: RunState, items: ItemDatabase) -> Dictionary:
	var def := items.get_def(id) if items != null else null
	if def == null or not TrophyModule.OF_MAP.values().has(id):
		return {}
	var key := String(id)
	var first := count(meta, id) == 0
	meta.trophies[key] = count(meta, id) + 1
	var gold := FIRST if first else AGAIN
	meta.funds += gold
	if first:
		var names := {"zh": def.display_name}
		names.merge(def.display_names)
		meta.gallery.make({"kind": Gallery.TROPHY, "ref": key, "names": names, "rarity": int(def.rarity),
			"cells": def.shape.cells.map(func(c: Vector2i) -> Array: return [c.x, c.y]),
			"run": "", "map": String(TrophyModule.OF_MAP.find_key(id)), "diff": Pact.record_id(run.difficulty_id, run.difficulty.points if run.difficulty != null else 0) if run != null else "",
			"char": String(run.character_id) if run != null else ""})
	return {"id": key, "gold": gold, "first": first}


static func count(meta: MetaState, id: StringName) -> int:
	return int(meta.trophies.get(String(id), 0)) if meta != null else 0


## 七件都带回过
static func all_home(meta: MetaState) -> bool:
	return TrophyModule.OF_MAP.values().all(func(id: StringName) -> bool: return count(meta, id) > 0)


static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id: StringName in TrophyModule.OF_MAP.values():
			if int((raw as Dictionary).get(String(id), 0)) > 0:
				out[String(id)] = int(raw[String(id)])
	return out
