## MOD-361：流派配装生成时的落位和舍弃。照 ArchetypeBuilder.one 的同一条顺序在一块新棋盘上重放，
## 逐件记走了哪条路（圈里 / 直接放 / 先补备用包 / 长条包拼底 / 漏下）、实际落点与朝向，漏下的记原因；
## 再用同一参数调原 one，对照取件、包、漏件与棋盘逐件落位。原库、原池只读，调用前后核对没改。
class_name Mod361Layout
extends RefCounted

const K := preload("res://core/run/mod_361/mod361_keys.gd")
const B := preload("res://core/run/calibration/archetype_builder.gd")


## 原 one 的取件与排序（同种子同参数），不摆
static func picks_of(archetype: StringName, bracket: int, p_seed: int, pool: EnemyPool, items: ItemDatabase) -> Dictionary:
	var strength := pool.clamp_strength(bracket)
	var tier := pool.tier_of(strength)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(archetype), bracket, p_seed, "archetype"])
	var count := rng.randi_range(tier.item_count.x, tier.item_count.y) if tier != null else 3
	var rule := pool.loadout if pool.loadout != null else EnemyLoadout.new()
	var who := EnemyDef.new()
	who.id = StringName("archetype_%s" % archetype)
	who.schools = [archetype] as Array[StringName]
	var cap := EnemyPlacer.rarity_cap_of(rule, tier)
	var chosen := EnemyPlacer.choose_items(who, rule, items, count, rng, cap, strength)
	var before: Array[StringName] = chosen.duplicate()
	B._arm(chosen, archetype, rule.weapon_tag, items, cap, rng)
	var armed: Array = []
	for i in chosen.size():
		if i >= before.size() or chosen[i] != before[i]:
			armed.append({"at": i, "was": String(before[i]) if i < before.size() else "", "now": String(chosen[i])})
	chosen.sort_custom(func(a: StringName, b: StringName) -> bool:
		var wa := items.get_def(a).tags.has(rule.weapon_tag)
		if wa != items.get_def(b).tags.has(rule.weapon_tag):
			return wa
		var ca := items.get_def(a).cell_count()
		var cb := items.get_def(b).cell_count()
		return ca > cb if ca != cb else String(a) < String(b))
	var school := 0
	for id in chosen:
		if items.get_def(id).tags.has(archetype):
			school += 1
	return {"strength": strength, "count": count, "cap": cap, "weapon_tag": rule.weapon_tag, "picks": chosen, "armed": armed, "school": school}


static func _new_on(board: GridInventory, before: Dictionary) -> Array:
	var out: Array = []
	for inst in board.items():
		var it := inst as ItemInstance
		if not before.has(it.uid):
			out.append({"id": String(it.def.id), "at": [it.origin.x, it.origin.y], "rot": it.rotation, "bag": it.def.is_bag})
	return out


static func _uids(board: GridInventory) -> Dictionary:
	var d := {}
	for inst in board.items():
		d[(inst as ItemInstance).uid] = true
	return d


## 重放：返回 {picks, bags, left, rows: [{id, weapon, route, placed: [{id, at, rot, bag}], why}], bag_rows, board}
static func replay(archetype: StringName, bracket: int, p_seed: int, pool: EnemyPool, items: ItemDatabase, character: CharacterDef,
		extra_bag: bool, pin: ItemInstance = null) -> Dictionary:
	var pk := picks_of(archetype, bracket, p_seed, pool, items)
	var picks: Array[StringName] = pk["picks"]
	var cap: int = pk["cap"]
	var weapon_tag: StringName = pk["weapon_tag"]
	var bags: Array[StringName] = character.starting_bags.duplicate() if character != null else [B.EXTRA_BAG] as Array[StringName]
	if extra_bag:
		bags.append(B.EXTRA_BAG)
	var size := character.board_size if character != null else RunState.BOARD_SIZE
	var board := GridInventory.new(size, RunState.BOARD_ID, true)
	var spare := BagPool.standard().candidates(items, cap)
	spare.sort_custom(func(a: BagPoolEntry, b: BagPoolEntry) -> bool:
		var ca := items.get_def(a.bag).cell_count()
		var cb := items.get_def(b.bag).cell_count()
		return ca < cb if ca != cb else String(a.bag) < String(b.bag))
	var ring: Array[Vector2i] = []
	var under: Array[Vector2i] = []
	if pin != null:
		for c in GrowthProfile.adjacency_of(pin).grant_cells:
			ring.append(B.PHALERA_AT + c)
		under = ring.duplicate()
		under.append(B.PHALERA_AT)
	var bag_rows: Array = []
	var rows: Array = []
	var left: Array[String] = []
	board.begin_batch()
	for id in bags.duplicate():
		var seen := _uids(board)
		var bag := ItemInstance.create(items.get_def(id), 0)
		var route := "try_add"
		var ok := false
		if not ring.is_empty() and B._place_best(board, bag, under, true):
			route = "cover_ring"
			ok = true
		else:
			ok = board.try_add(bag, true)
		bag_rows.append({"id": String(id), "route": route if ok else "dropped", "placed": _new_on(board, seen)})
	var pinned := false
	if pin != null:
		pinned = board.place(pin, B.PHALERA_AT, 0)
	for id in picks:
		var def := items.get_def(id)
		var seen := _uids(board)
		var row := {"id": String(id), "weapon": def.tags.has(weapon_tag), "school": def.tags.has(archetype), "cells": def.cell_count(), "route": "", "why": "", "tried": []}
		var inst := ItemInstance.create(def, 0)
		if not ring.is_empty() and def.tags.has(weapon_tag) and B._place_best(board, inst, ring, false):
			row["route"] = "ring"
		elif board.try_add(inst, true):
			row["route"] = "try_add"
		else:
			var fitted := false
			var spare_used := ""
			var fits_any := false
			for e in spare:
				var bag := items.get_def(e.bag)
				if not EnemyPlacer.bag_fits(bag, def):
					continue
				fits_any = true
				(row["tried"] as Array).append(String(e.bag))
				if board.try_add(ItemInstance.create(bag, 0), true):
					bags.append(e.bag)
					spare_used = String(e.bag)
					fitted = board.try_add(ItemInstance.create(def, 0), true)
					break
			if fitted:
				row["route"] = "spare_bag:" + spare_used
			else:
				var strip := _strip_ok(def, items)
				if B._strip_cover(board, def, items, bags):
					row["route"] = "strip"
					fitted = true
				else:
					row["route"] = "left"
					left.append(String(id))
					var why: Array[String] = ["board_full"]
					if not fits_any:
						why.append("no_spare_bag_fits")
					elif spare_used == "":
						why.append("spare_bag_no_room")
					else:
						why.append("spare_bag_kept_item_missed:" + spare_used)
					why.append("strip_shape" if not strip else "strip_no_room")
					row["why"] = ",".join(why)
		row["placed"] = _new_on(board, seen)
		rows.append(row)
	board.end_batch()
	return {"pk": pk, "picks": picks.map(func(x: StringName) -> String: return String(x)), "bags": bags.map(func(x: StringName) -> String: return String(x)),
		"left": left, "rows": rows, "bag_rows": bag_rows, "pinned": pinned, "board": board}


## 一件能不能用长条包拼底：外框有一边等于长条包长度
static func _strip_ok(def: ItemDef, items: ItemDatabase) -> bool:
	var strip := items.get_def(B.STRIP_BAG)
	if strip == null:
		return false
	var length := maxi(strip.shape.size_rotated(0).x, strip.shape.size_rotated(0).y)
	for rot in [0, 1]:
		var box := def.shape.size_rotated(rot)
		if box.x == length or box.y == length:
			return true
	return false


## 棋盘逐件落位（去掉 uid）：{id, at, rot}，按 id、落点排
static func cells_of(layout: Array) -> Array:
	var out: Array = []
	for r in layout:
		var o: Variant = (r as Dictionary).get("origin", (r as Dictionary).get("at"))
		out.append("%s@%d,%d/r%d" % [r["id"], int(o[0]), int(o[1]), int(r.get("rot", 0))])
	out.sort()
	return out


static func _lib_stamp(items: ItemDatabase, pool: EnemyPool) -> String:
	var ids: Array = Array(items.ids()).map(func(x: StringName) -> String: return String(x))
	ids.sort()
	var parts: Array[String] = [str(ids.size()), ",".join(ids)]
	for tier in pool.tiers:
		parts.append(str([tier.item_count, tier.rarity_cap if "rarity_cap" in tier else -1]))
	parts.append(str(pool.entries.size()))
	return ",".join(parts).sha256_text()


## 对照：重放与原 one 同参数逐项比；原库与原池调用前后不变
static func trace(archetype: StringName, bracket: int, p_seed: int, pool: EnemyPool, items: ItemDatabase, character: CharacterDef,
		extra_bag: bool, pin_maker: Callable = Callable(), extras: Dictionary = {}, raw: Variant = null) -> Dictionary:
	var key := K.resolve(raw)
	if not key["on"]:
		return key
	var stamp := _lib_stamp(items, pool)
	var mine := replay(archetype, bracket, p_seed, pool, items, character, extra_bag, pin_maker.call() if pin_maker.is_valid() else null)
	var orig := B.one(archetype, bracket, p_seed, pool, items, character, extra_bag, pin_maker.call() if pin_maker.is_valid() else null, extras)
	var mine_layout := cells_of(CalibrationRecorder.layout_of(mine["board"]))
	var orig_layout := cells_of(orig["layout"])
	var spec := DummyBuilder.compile(orig, items)
	var placed_ids: Array = []
	for r in orig["layout"]:
		if not ItemsPlaced.is_bag(String(r["id"]), items):
			placed_ids.append(String(r["id"]))
	placed_ids.sort()
	var want_ids: Array = (orig["picked"] as Array).duplicate()
	for l in orig["left"]:
		want_ids.erase(l)
	want_ids.sort()
	return {
		"on": true, "mine": mine, "orig": orig,
		"same": {
			"picks": mine["picks"] == orig["picked"], "bags": mine["bags"] == orig["bags"], "left": Array(mine["left"]) == Array(orig["left"]),
			"layout": mine_layout == orig_layout,
		},
		"layout": orig_layout, "placed_ids": placed_ids, "picked_minus_left": want_ids, "all_placed_on_board": placed_ids == want_ids,
		"compiled": spec != null, "library_same": stamp == _lib_stamp(items, pool),
	}


class ItemsPlaced:
	static func is_bag(id: String, items: ItemDatabase) -> bool:
		var d := items.get_def(StringName(id))
		return d != null and d.is_bag
