## MOD-271：跨包物品的材质与标签准入（只读）。
##
## 原版（[GridInventory]）：[method GridInventory.terrain_allows] = 容器收不收（[method GridInventory.accepts]）→ 每格在盘内、
## 不是禁格、（需要包时）都有包盖着 → **每一个**被碰到的包都收它（[member ItemDef.bag_accept_tags] 任一命中，材质也算；空 = 都收）；
## [method GridInventory.can_place_def] 再要求格子没被别的物品占着（忽略自身）。跨两个包允许，归属另由 [method GridInventory.bag_of] 判。
## 这里把一个落点逐级拆开：先给结论（地形不许 / 容器拒收 / 某包拒收 / 只是占用 / 可放），再列每个接触包与命中的那条标签。
class_name Mod271Admit
extends RefCounted

const K := preload("res://core/run/mod_271/mod271_keys.gd")


static func check(g: GridInventory, def: ItemDef, origin: Vector2i, rot: int, ignore_uid: int = GridInventory.EMPTY_UID, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var cells := def.cells_rotated(rot)
	var verdict := "ok"
	var touched: Array = []
	var rejecting: Array = []
	var occupants: Array = []
	if g.acts_as_bag(def):
		verdict = "is_bag"
	elif not g.accepts(def):
		verdict = "container_reject"
	else:
		for c in cells:
			var p := origin + c
			if not g.in_bounds(p):
				verdict = "out_of_board"
				break
			if g.is_blocked(p):
				verdict = "blocked"
				break
		if verdict == "ok" and g.requires_bag and not g.loose_cells:
			for c in cells:
				if g.bag_at(origin + c) == GridInventory.EMPTY_UID:
					verdict = "uncovered"
					break
		if verdict == "ok" and g.requires_bag:
			var seen := {}
			for c in cells:
				var owner := g.bag_at(origin + c)
				if owner == GridInventory.EMPTY_UID:
					continue
				if not seen.has(owner):
					var bag := g.get_item(owner)
					var hit := _hit(bag.def, def)
					seen[owner] = {"uid": owner, "id": String(bag.def.id), "cells": 0, "accepts": hit != "", "by": hit}
					touched.append(seen[owner])
					if hit == "":
						rejecting.append(owner)
				seen[owner]["cells"] += 1
			if not rejecting.is_empty():
				verdict = "bag_reject"
		if verdict == "ok":
			for u in g.displaced_by(def, origin, rot, ignore_uid):
				occupants.append(u)
			if not occupants.is_empty():
				verdict = "occupied"
	var owner_bag := -1
	if touched.size() == 1 and verdict in ["ok", "occupied"]:
		owner_bag = int(touched[0]["uid"])
	out["verdict"] = verdict
	out["touched"] = touched
	out["rejecting"] = rejecting
	out["occupants"] = occupants
	out["owner_bag"] = owner_bag
	out["cross"] = touched.size() > 1
	var terrain := verdict in ["ok", "occupied"]
	var placeable := verdict == "ok"
	out["matches"] = terrain == g.terrain_allows(def, origin, rot) and placeable == g.can_place_def(def, origin, rot, ignore_uid)
	return out


## 这个包凭哪条收它："*"（无限制）/ 命中的标签或材质 / ""（不收）
static func _hit(bag_def: ItemDef, def: ItemDef) -> String:
	if bag_def == null or bag_def.bag_accept_tags.is_empty():
		return "*"
	for tag in bag_def.bag_accept_tags:
		if def.has_tag(tag):
			return String(tag)
	return ""
