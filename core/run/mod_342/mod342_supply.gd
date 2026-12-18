## MOD-342：地图可搜材料与配方格覆盖率（只读明细）。沿 MaterialSupplySurvey.haul_of 的同一套会话（节点随机数、保底、产物、
## 材料点过滤、份额），逐图逐点列出普通搜索点与材料点各搜到什么；逐格数每图件数、零值图、成功图分母，单列能顶多格的同一件、
## 重复命中、被份额挤掉的东西。宝箱、商店不进（只走生成时就是搜索点的点，其余类型只计数说明排除）。
## 物品库锁定集合先记下、用完照原样还回去（原 survey 用完一律清空）。只统计搜索机会的上限，不推算实际带回量，不写正式配置。
class_name Mod342Supply
extends RefCounted

const K := preload("res://core/run/mod_342/mod342_keys.gd")
const S := preload("res://core/run/calibration/material_supply_survey.gd")


## 一张图逐点：{nodes: [{id, material_point, tags, other_share, searches, found}], found: 全部道具 id, skipped: {类型: 个数}}
static func haul(s: RunState, kind_share: float = 1.0) -> Dictionary:
	var nodes: Array = []
	var found: Array = []
	var skipped := {}
	var ev := s.events
	var sr := ev.rules.search if ev != null and ev.rules != null else null
	var out := {"nodes": nodes, "found": found, "skipped": skipped, "ok": sr != null}
	if sr == null:
		return out
	for id in s.map.node_ids():
		var node := s.map.get_node(id)
		if node.type != &"search":
			skipped[String(node.type)] = int(skipped.get(String(node.type), 0)) + 1
			continue
		var session := SearchSession.new(node, sr, s.items, ev._rng_for(node, "search"), ev._depth_of(node))
		session.search_floor = SearchSession.floor_for(node, sr, ev.difficulty_def)
		session.produce = node.produce
		var kind := ev.search_kind_of(node)
		session.only_tags = kind.get("tags", [])
		var share := float(kind.get("other_share", 0.0))
		if kind_share != 1.0 and not session.only_tags.is_empty():
			share = maxf(0.0, 1.0 - (1.0 - share) * kind_share)
		session.other_share = share
		var n := 0
		while session.can_search() and n < 32:
			session.search()
			n += 1
		var got: Array = Array(session.found).map(func(x: StringName) -> String: return String(x))
		nodes.append({"id": id, "material_point": not session.only_tags.is_empty(), "tags": Array(session.only_tags).duplicate(),
			"other_share": share, "searches": n, "found": got})
		found.append_array(got)
	return out


## 一件道具顶得上哪几格
static func fits_of(d: ItemDef, fits: Dictionary) -> Array:
	var out: Array = []
	if d == null:
		return out
	for key in fits:
		if (fits[key] as SmithRecipeDef).material_fits(String(key).get_slice("≥", 0), d):
			out.append(key)
	return out


## 一章 × 一个变体：{maps, failed, failed_seeds, slots: {格: {maps_with, maps_without, counts}}, items, found, materials, multi_fit,
##  per_map: [{seed, counts, found, materials, multi_fit, repeats, material_points, plain_points, skipped}], locked_before, locked_after}
static func survey(chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, seeds: Array, slot_list: Array, opts: Dictionary = {}, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	var before: Array = items._locked.keys().map(func(x: StringName) -> String: return String(x))
	before.sort()
	items.set_locked(opts.get("hide", []))
	var fits := {}
	var out := {"on": true, "why": "ok" if not seeds.is_empty() else "empty", "maps": 0, "failed": 0, "failed_seeds": [], "slots": {}, "items": {},
		"found": 0, "materials": 0, "multi_fit": 0, "per_map": []}
	for slot in slot_list:
		var key := S.slot_key(slot)
		fits[key] = S.slot_recipe(slot)
		out["slots"][key] = {"maps_with": 0, "maps_without": 0, "counts": []}
	for sd in seeds:
		var s := RunState.start(chapter, int(sd), items, enemies)
		if s == null:
			out["failed"] = int(out["failed"]) + 1
			(out["failed_seeds"] as Array).append(int(sd))
			continue
		out["maps"] = int(out["maps"]) + 1
		var h := haul(s, float(opts.get("kind_share", 1.0)))
		s.dispose()
		var per := {}
		var mats := 0
		var multi := 0
		var seen := {}
		var repeats := 0
		for id in h["found"]:
			var d := items.get_def(StringName(id))
			out["found"] = int(out["found"]) + 1
			out["items"][id] = int(out["items"].get(id, 0)) + 1
			if seen.has(id):
				repeats += 1
			seen[id] = true
			if d != null and SearchSession.is_material(d):
				mats += 1
			var f := fits_of(d, fits)
			if f.size() > 1:
				multi += 1
			for key in f:
				per[key] = int(per.get(key, 0)) + 1
		out["materials"] = int(out["materials"]) + mats
		out["multi_fit"] = int(out["multi_fit"]) + multi
		var mp := 0
		for n in h["nodes"]:
			mp += 1 if n["material_point"] else 0
		var counts := {}
		for key in fits:
			var k := int(per.get(key, 0))
			counts[key] = k
			(out["slots"][key]["counts"] as Array).append(k)
			if k > 0:
				out["slots"][key]["maps_with"] = int(out["slots"][key]["maps_with"]) + 1
			else:
				out["slots"][key]["maps_without"] = int(out["slots"][key]["maps_without"]) + 1
		(out["per_map"] as Array).append({"seed": int(sd), "counts": counts, "found": (h["found"] as Array).size(), "materials": mats, "multi_fit": multi,
			"repeats": repeats, "material_points": mp, "plain_points": (h["nodes"] as Array).size() - mp, "skipped": h["skipped"], "nodes": h["nodes"]})
	items.set_locked(before)
	var after: Array = items._locked.keys().map(func(x: StringName) -> String: return String(x))
	after.sort()
	out["locked_before"] = before
	out["locked_after"] = after
	return out


## 与原 survey 同口径的那几项
static func survey_view(r: Dictionary) -> Dictionary:
	var slots := {}
	for key in r.get("slots", {}):
		slots[key] = {"maps_with": r["slots"][key]["maps_with"], "counts": r["slots"][key]["counts"]}
	return {"maps": r.get("maps", 0), "failed": r.get("failed", 0), "slots": slots, "items": r.get("items", {}), "found": r.get("found", 0), "materials": r.get("materials", 0)}


## 两个变体（同一套种子）逐道具：基线多、变体少的就是被挤掉的
static func crowded(base: Dictionary, other: Dictionary) -> Dictionary:
	var down := {}
	var up := {}
	var ids := {}
	for id in base["items"]:
		ids[id] = true
	for id in other["items"]:
		ids[id] = true
	for id in ids:
		var dlt := int(other["items"].get(id, 0)) - int(base["items"].get(id, 0))
		if dlt < 0:
			down[id] = dlt
		elif dlt > 0:
			up[id] = dlt
	return {"down": down, "up": up, "non_material": [int(base["found"]) - int(base["materials"]), int(other["found"]) - int(other["materials"])]}
