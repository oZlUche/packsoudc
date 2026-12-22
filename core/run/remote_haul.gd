extends RefCounted

const MODE_NEAR := 'near'
const MODE_ALL := 'all'
const MODE_STAR := 'star'
const STAR_KIND := 'extract'


static func options(run: RunState, mode: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.map == null or run.travel == null or run.storage == null:
		return out
	if mode != MODE_NEAR and mode != MODE_ALL and mode != MODE_STAR:
		return out
	var ns: NodeStorageModule = NodeStorageModule.of(run)
	if ns == null or ns.paused or run.travel.is_holding():
		return out
	if mode == MODE_NEAR and int(run.map.layout_meta.get('haul_left', 0)) <= 0:
		return out
	if mode == MODE_STAR:
		var guide: Dictionary = run.map.layout_meta.get('star_guide', {}) as Dictionary
		if not _star_ready(run, guide):
			return out
	var counts := _uid_counts(run, ns)
	var allowed := _mode_nodes(run, mode)
	for nid in allowed.keys():
		var node_id := int(nid)
		var list: Array = ns.nodes.get(node_id, []) as Array
		for inst in list:
			var item: ItemInstance = inst as ItemInstance
			if item != null and _is_legal(run, item, node_id) and counts.get(item.uid) == 1:
				out.append({'node': node_id, 'item': item})
	return out


static func commit(run: RunState, mode: String, rows: Array) -> bool:
	if run == null or run.map == null or run.travel == null or run.storage == null:
		return false
	if mode != MODE_NEAR and mode != MODE_ALL and mode != MODE_STAR:
		return false
	var ns: NodeStorageModule = NodeStorageModule.of(run)
	if ns == null or ns.paused or run.travel.is_holding():
		return false
	if rows.is_empty():
		return false
	var need_quota := mode == MODE_NEAR
	var quota := 0
	if need_quota:
		quota = int(run.map.layout_meta.get('haul_left', 0))
		if quota <= 0:
			return false
	var guide: Dictionary = {}
	if mode == MODE_STAR:
		guide = run.map.layout_meta.get('star_guide', {}) as Dictionary
		if not _star_ready(run, guide):
			return false
	var counts := _uid_counts(run, ns)
	var allowed := _mode_nodes(run, mode)
	var entries: Array = []
	var seen := {}
	for row in rows:
		if not (row is Dictionary):
			return false
		var d: Dictionary = row as Dictionary
		var node_id := int(d.get('node', -1))
		var item: ItemInstance = d.get('item', null) as ItemInstance
		if node_id < 0 or item == null:
			return false
		if node_id == run.travel.current_id:
			return false
		if seen.has(item.uid):
			return false
		if not allowed.has(node_id):
			return false
		if counts.get(item.uid) != 1:
			return false
		if not _has_source(ns, node_id, item):
			return false
		if not _is_legal(run, item, node_id):
			return false
		seen[item.uid] = true
		entries.append({'node': node_id, 'item': item})
	if mode == MODE_STAR and entries.size() != 1:
		return false
	if need_quota and entries.size() > quota:
		return false
	if not run.storage.room_for(entries.size()):
		return false

	run.storage.begin_batch()
	# 先更新额度/star 状态，再触发 end_batch 发出的 changed，保证状态完整。
	if need_quota:
		run.map.layout_meta['haul_left'] = quota - entries.size()
	if mode == MODE_STAR:
		guide['taken'] = true
		run.map.layout_meta['star_guide'] = guide
	for entry in entries:
		var node_id := int(entry['node'])
		var item: ItemInstance = entry['item'] as ItemInstance
		var list: Array = ns.nodes.get(node_id, []) as Array
		list.erase(item)
		if list.is_empty():
			ns.nodes.erase(node_id)
		else:
			ns.nodes[node_id] = list
		_erase_spot_tilt(ns, node_id, item.uid)
		# 目标地上重新自然散落：不带旧 spot/tilt。
		run.storage.insert(item, -1)
	run.storage.end_batch()
	return true


static func _mode_nodes(run: RunState, mode: String) -> Dictionary:
	var out := {}
	var current := run.travel.current_id
	if mode == MODE_NEAR:
		for nid in MapNavigator.available_moves(run.map, current):
			var e: MapEdge = MapNavigator.edge_for_step(run.map, current, nid)
			if e != null and not e.is_portal() and run.travel.arrivals.has(nid):
				out[int(nid)] = true
	elif mode == MODE_ALL:
		for nid in run.map.node_ids():
			if run.travel.arrivals.has(nid):
				out[int(nid)] = true
	elif mode == MODE_STAR:
		var guide: Dictionary = run.map.layout_meta.get('star_guide', {}) as Dictionary
		var path: Array = guide.get('path', []) as Array
		for value in path:
			var nid := int(value)
			if run.travel.arrivals.has(nid):
				out[nid] = true
	out.erase(current)
	return out


static func _star_ready(run: RunState, guide: Dictionary) -> bool:
	return not guide.is_empty() and guide.get('kind', '') == STAR_KIND and bool(guide.get('arrived', false)) and not bool(guide.get('taken', false)) and int(guide.get('target', -1)) == run.travel.current_id and (guide.get('path', []) is Array)


static func _has_source(ns: NodeStorageModule, node_id: int, item: ItemInstance) -> bool:
	var list: Array = ns.nodes.get(node_id, []) as Array
	return list.has(item)


static func _is_legal(run: RunState, item: ItemInstance, source_node: int) -> bool:
	if item == null or item.def == null:
		return false
	if not run.map.has_node(source_node):
		return false
	if run._merchant_owns(item.uid):
		return false
	if item.is_pinned() or item.is_benched() or item.def.is_commission():
		return false
	if item.is_stone():
		return false
	if item.is_locked_by_player():
		return false
	return true

# 同一 UID 必须只在一处，批量勾选时只扫描一次。

static func _uid_counts(run: RunState, ns: NodeStorageModule) -> Dictionary:
	var counts := {}
	var groups := ns.nodes.values()
	groups.append(run.storage.items())
	if run.board != null:
		groups.append(run.board.items())
	for items in groups:
		for inst: ItemInstance in items:
			if inst != null:
				counts[inst.uid] = int(counts.get(inst.uid, 0)) + 1
				for uid in inst.state.get("bundle_members", []):
					counts[int(uid)] = int(counts.get(int(uid), 0)) + 1
	return counts


static func _erase_spot_tilt(ns: NodeStorageModule, node_id: int, uid: int) -> void:
	var node_spots: Dictionary = ns.spots.get(node_id, {}) as Dictionary
	if node_spots.has(uid):
		node_spots.erase(uid)
		if node_spots.is_empty():
			ns.spots.erase(node_id)
		else:
			ns.spots[node_id] = node_spots
	var node_tilts: Dictionary = ns.tilts.get(node_id, {}) as Dictionary
	if node_tilts.has(uid):
		node_tilts.erase(uid)
		if node_tilts.is_empty():
			ns.tilts.erase(node_id)
		else:
			ns.tilts[node_id] = node_tilts
