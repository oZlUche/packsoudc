extends RefCounted

const RemoteHaul := preload('res://core/run/remote_haul.gd')

static func run_card(t: TestCase) -> void:
	t.begin('RemoteHaul · near/all/star 选项与事务、失败零变化、去重、整批、读档、状态完整、清理旧落点')
	var c: TestSupport.Content = TestSupport.load_content('free_mode', ['loadouts'])
	var kit := _kit(c)
	var found := _find_neighbor_seed(c, kit)
	if found.is_empty():
		t.check(false, '找不到带步行邻居的出生点种子')
		return
	var run: RunState = RunState.start(c.chapter, int(found['seed']), c.items, c.enemies, c.sets, kit.items)
	var entry := int(found['entry'])
	var near_id := int(found['near'])
	run.pick_spawn(entry)
	var ns: NodeStorageModule = NodeStorageModule.of(run)
	t.check(ns != null, '默认按点暂存模块存在')
	if ns == null:
		return
	run.travel.arrivals[near_id] = true

	var def: ItemDef = c.items.get_def(StringName('ration'))
	t.check(def != null, '有 ration 定义')
	if def == null:
		return
	var item_a: ItemInstance = ItemInstance.create(def)
	var item_b: ItemInstance = ItemInstance.create(def)
	var item_c: ItemInstance = ItemInstance.create(def)
	var item_d: ItemInstance = ItemInstance.create(def)
	var item_stone: ItemInstance = ItemInstance.create(def)
	item_stone.set_stone(true)
	var item_locked: ItemInstance = ItemInstance.create(def)
	item_locked.set_locked(true)
	var item_pinned: ItemInstance = ItemInstance.create(def)
	item_pinned.set_pinned(true, false)

	ns.nodes[near_id] = [item_a, item_b, item_stone, item_locked, item_pinned]
	ns.spots[near_id] = {
		item_a.uid: Vector2(0.1, 0.2),
		item_b.uid: Vector2(0.3, 0.4),
		item_stone.uid: Vector2(0.5, 0.6),
		item_locked.uid: Vector2(0.7, 0.8),
		item_pinned.uid: Vector2(0.9, 0.1)
	}
	ns.tilts[near_id] = {item_a.uid: 0.5, item_b.uid: -0.25}

	t.eq(RemoteHaul.options(run, 'near').size(), 0, '默认 haul_left=0 时 near 无选项')
	run.map.layout_meta['haul_left'] = 1
	var near_rows: Array[Dictionary] = RemoteHaul.options(run, 'near')
	t.eq(near_rows.size(), 2, 'near 只列出合法物品（排除石头/玩家锁/绑定）')
	t.check(_rows_has_uid(near_rows, item_a.uid), '选项含 item_a')
	t.check(_rows_has_uid(near_rows, item_b.uid), '选项含 item_b')

	var near_changed_snapshots: Array = []
	var near_retry: Dictionary = {}
	var near_changed_cb: Callable = func() -> void:
		near_changed_snapshots.append({
			'count': run.storage.item_count(),
			'haul_left': int(run.map.layout_meta.get('haul_left', -1)),
			'has_a': run.storage.has_item(item_a.uid),
		})
		if not near_retry.has('called'):
			near_retry['called'] = true
			near_retry['ok'] = RemoteHaul.commit(run, 'near', [{'node': near_id, 'item': item_b}])
	run.storage.changed.connect(near_changed_cb)

	var old_spot_a: Vector2 = (ns.spots.get(near_id, {}) as Dictionary).get(item_a.uid, ItemStash.NO_SPOT)
	var ok_a: bool = RemoteHaul.commit(run, 'near', [{'node': near_id, 'item': item_a}])
	run.storage.changed.disconnect(near_changed_cb)
	t.check(ok_a, 'near 提交 item_a 成功')
	t.eq(run.storage.item_count(), 1, 'item_a 已移到地上')
	t.check(run.storage.has_item(item_a.uid), 'storage 拥有 item_a')
	t.check(not (ns.nodes.get(near_id, []) as Array).has(item_a), '源列表已移除 item_a')
	t.eq(int(run.map.layout_meta.get('haul_left', 0)), 0, 'haul_left 扣减到 0')

	t.eq(near_changed_snapshots.size(), 1, 'storage.changed 只发一次')
	if near_changed_snapshots.size() == 1:
		var snap = near_changed_snapshots[0]
		t.eq(int(snap.get('haul_left', -1)), 0, '变更通知时 haul_left 已完整扣减')
		t.check(bool(snap.get('has_a', false)), '变更通知时 item_a 已归属 storage')
		t.eq(int(snap.get('count', -1)), 1, '变更通知时 storage 数量完整')
	t.check(near_retry.get('ok', true) == false, 'changed 回调内并发再取被拒绝')
	t.check(not run.storage.has_item(item_b.uid), '并发再取未取走 item_b')
	t.check((ns.nodes.get(near_id, []) as Array).has(item_b), 'item_b 仍留在源')

	var near_spots_after: Dictionary = ns.spots.get(near_id, {}) as Dictionary
	var near_tilts_after: Dictionary = ns.tilts.get(near_id, {}) as Dictionary
	t.check(not near_spots_after.has(item_a.uid), '源 nodes spots 清理 item_a')
	t.check(not near_tilts_after.has(item_a.uid), '源 nodes tilts 清理 item_a')
	var new_spot_a: Vector2 = run.storage.spot_of(item_a.uid)
	t.check(ItemStash.has_spot_value(new_spot_a), '目标自动生成新落点')
	t.check(new_spot_a != old_spot_a, '目标不继承旧落点')
	t.eq(run.storage.tilt_of(item_a.uid), 0.0, '目标不继承旧倾角')

	var before_fail_count: int = run.storage.item_count()
	var before_fail_source: Array = (ns.nodes.get(near_id, []) as Array).duplicate()
	var fail_zero: bool = RemoteHaul.commit(run, 'near', [{'node': near_id, 'item': item_b}])
	t.check(not fail_zero, '额度为 0 时拒绝')
	t.eq(run.storage.item_count(), before_fail_count, '额度失败零变化：storage')
	t.eq((ns.nodes.get(near_id, []) as Array).size(), before_fail_source.size(), '额度失败零变化：source')
	t.check((ns.nodes.get(near_id, []) as Array).has(item_b), 'item_b 仍留在源')
	t.eq(RemoteHaul.options(run, 'near').size(), 0, '额度用完后选项为空')

	var list_now: Array = ns.nodes.get(near_id, []) as Array
	list_now.append(item_c)
	list_now.append(item_d)
	ns.nodes[near_id] = list_now
	ns.spots[near_id] = {
		item_b.uid: Vector2(0.3, 0.4),
		item_c.uid: Vector2(0.11, 0.21),
		item_d.uid: Vector2(0.31, 0.41)
	}
	ns.tilts[near_id] = {item_b.uid: -0.25, item_c.uid: 0.2}
	run.map.layout_meta['haul_left'] = 2
	var batch_ok: bool = RemoteHaul.commit(run, 'near', [
		{'node': near_id, 'item': item_b},
		{'node': near_id, 'item': item_c}
	])
	t.check(batch_ok, '整批提交两件成功')
	t.eq(run.storage.item_count(), 3, '整批后地上 3 件')
	t.check(run.storage.has_item(item_b.uid), 'b 已入地')
	t.check(run.storage.has_item(item_c.uid), 'c 已入地')
	t.eq(int(run.map.layout_meta.get('haul_left', 0)), 0, '整批后额度扣减为 0')

	var near_spots_batch: Dictionary = ns.spots.get(near_id, {}) as Dictionary
	var near_tilts_batch: Dictionary = ns.tilts.get(near_id, {}) as Dictionary
	t.check(not near_spots_batch.has(item_b.uid), '批后 source spots 清理 item_b')
	t.check(not near_spots_batch.has(item_c.uid), '批后 source spots 清理 item_c')
	t.check(not near_tilts_batch.has(item_b.uid), '批后 source tilts 清理 item_b')
	t.check(not near_tilts_batch.has(item_c.uid), '批后 source tilts 清理 item_c')
	t.check(ItemStash.has_spot_value(run.storage.spot_of(item_b.uid)), '批后 item_b 新落点')
	t.check(ItemStash.has_spot_value(run.storage.spot_of(item_c.uid)), '批后 item_c 新落点')
	t.eq(run.storage.tilt_of(item_b.uid), 0.0, '批后 item_b 不继承倾角')
	t.eq(run.storage.tilt_of(item_c.uid), 0.0, '批后 item_c 不继承倾角')

	run.map.layout_meta['haul_left'] = 2
	var before_dup_storage: int = run.storage.item_count()
	var before_dup_source: Array = (ns.nodes.get(near_id, []) as Array).duplicate()
	var dup_ok: bool = RemoteHaul.commit(run, 'near', [
		{'node': near_id, 'item': item_d},
		{'node': near_id, 'item': item_d}
	])
	t.check(not dup_ok, '重复 UID 整批被拒绝')
	t.eq(run.storage.item_count(), before_dup_storage, '重复 UID 失败零变化：storage')
	t.eq((ns.nodes.get(near_id, []) as Array).size(), before_dup_source.size(), '重复 UID 失败零变化：source')

	var current_item: ItemInstance = ItemInstance.create(def)
	ns.nodes[entry] = [current_item]
	run.map.layout_meta['haul_left'] = 1
	t.check(not _rows_has_node(RemoteHaul.options(run, 'near'), entry), 'near 选项排除当前点')
	var current_fail: bool = RemoteHaul.commit(run, 'near', [{'node': entry, 'item': current_item}])
	t.check(not current_fail, '当前点提交被拒绝')

	var other_id := -1
	for nid in run.map.node_ids():
		if int(nid) != entry and int(nid) != near_id:
			other_id = int(nid)
			break
	t.check(other_id >= 0, '图上有第三个节点')
	if other_id >= 0:
		run.travel.arrivals[other_id] = true
		var item_all: ItemInstance = ItemInstance.create(def)
		ns.nodes[other_id] = [item_all, item_d]
		var all_rows: Array[Dictionary] = RemoteHaul.options(run, 'all')
		t.check(_rows_has_node(all_rows, other_id), 'all 选项包含非相邻已到访节点')
		var all_ok: bool = RemoteHaul.commit(run, 'all', [{'node': other_id, 'item': item_all}])
		t.check(all_ok, 'all 提交成功')
		t.check(run.storage.has_item(item_all.uid), 'all 物品转移成功')
		t.check((ns.nodes.get(near_id, []) as Array).has(item_d), 'all 后 item_d 仍在 near_id')
		t.check((ns.nodes.get(other_id, []) as Array).has(item_d), 'all 后 item_d 仍在 other_id')
		t.eq(int(run.map.layout_meta.get('haul_left', 0)), 1, 'all 不改 haul_left')

		var before_multi_storage: int = run.storage.item_count()
		var before_multi_near_source: Array = (ns.nodes.get(near_id, []) as Array).duplicate()
		run.map.layout_meta['haul_left'] = 1
		var multi_ok: bool = RemoteHaul.commit(run, 'near', [{'node': near_id, 'item': item_d}])
		t.check(not multi_ok, 'uid 已存在于其他源时拒绝')
		t.eq(run.storage.item_count(), before_multi_storage, '跨源重复失败零变化：storage')
		t.eq((ns.nodes.get(near_id, []) as Array).size(), before_multi_near_source.size(), '跨源重复失败零变化：near source')
		t.check((ns.nodes.get(near_id, []) as Array).has(item_d), '跨源重复失败后 item_d 仍在 near_id')
		t.check((ns.nodes.get(other_id, []) as Array).has(item_d), '跨源重复失败后 item_d 仍在 other_id')

	var item_star: ItemInstance = ItemInstance.create(def)
	var star_list: Array = ns.nodes.get(near_id, []) as Array
	star_list.append(item_star)
	ns.nodes[near_id] = star_list
	var star_spots: Dictionary = ns.spots.get(near_id, {}) as Dictionary
	star_spots[item_star.uid] = Vector2(0.4, 0.5)
	ns.spots[near_id] = star_spots
	run.map.layout_meta['star_guide'] = {
		'kind': 'extract',
		'arrived': true,
		'path': [entry, near_id, entry],
		'target': entry,
		'taken': false
	}

	var star_changed_snapshots: Array = []
	var star_retry: Dictionary = {}
	var star_changed_cb: Callable = func() -> void:
		star_changed_snapshots.append({
			'taken': bool((run.map.layout_meta.get('star_guide', {}) as Dictionary).get('taken', false)),
			'count': run.storage.item_count(),
			'has_star': run.storage.has_item(item_star.uid),
		})
		if not star_retry.has('called'):
			star_retry['called'] = true
			star_retry['ok'] = RemoteHaul.commit(run, 'star', [{'node': near_id, 'item': item_d}])
	run.storage.changed.connect(star_changed_cb)

	var star_rows: Array[Dictionary] = RemoteHaul.options(run, 'star')
	t.check(_rows_has_uid(star_rows, item_star.uid), 'star 选项含路径上合法物品')
	var star_ok: bool = RemoteHaul.commit(run, 'star', [{'node': near_id, 'item': item_star}])
	run.storage.changed.disconnect(star_changed_cb)
	t.check(star_ok, 'star 限额一件提交成功')
	t.check(run.storage.has_item(item_star.uid), 'star 物品已入地')
	t.eq(bool((run.map.layout_meta['star_guide'] as Dictionary).get('taken', false)), true, 'star_guide.taken 置真')

	t.eq(star_changed_snapshots.size(), 1, 'star changed 只发一次')
	if star_changed_snapshots.size() == 1:
		var snap = star_changed_snapshots[0]
		t.check(bool(snap.get('taken', false)), 'star 变更通知时 taken 已置位')
		t.check(bool(snap.get('has_star', false)), 'star 变更通知时 item_star 已归属 storage')
		t.eq(int(snap.get('count', -1)), run.storage.item_count(), 'star 变更通知时 storage 数量完整')
	t.check(star_retry.get('ok', true) == false, 'star changed 回调内并发再取被拒绝')
	t.check(not run.storage.has_item(item_d.uid), 'star 并发再取未取走 item_d')
	t.check((ns.nodes.get(near_id, []) as Array).has(item_d), 'star 并发再取后 item_d 仍在源')

	var star_fail: bool = RemoteHaul.commit(run, 'star', [{'node': near_id, 'item': item_d}])
	t.check(not star_fail, 'star 用过后不能再取')
	t.check((ns.nodes.get(near_id, []) as Array).has(item_d), 'star 失败零变化')

	var back: RunState = RunState.from_dict(run.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.check(back != null, '读档成功')
	if back != null:
		t.check(back.storage.has_item(item_star.uid), '读档后 star 物品仍在地上')
		var back_guide: Dictionary = back.map.layout_meta.get('star_guide', {}) as Dictionary
		t.eq(bool(back_guide.get('taken', false)), true, '读档后 star_guide.taken 保留')
		t.eq(RemoteHaul.options(back, 'star').size(), 0, '读档后 star 不提供选项')

static func _kit(c: TestSupport.Content) -> LoadoutDef:
	for loadout: LoadoutDef in c.loadouts:
		if loadout.id == StringName('standard'):
			return loadout
	return c.loadouts[0] as LoadoutDef

static func _find_neighbor_seed(c: TestSupport.Content, kit: LoadoutDef) -> Dictionary:
	for seed_value in range(1, 80):
		var s: RunState = RunState.start(c.chapter, seed_value, c.items, c.enemies, c.sets, kit.items)
		if s == null:
			continue
		for entry_value in s.map.entry_ids:
			var entry := int(entry_value)
			for nid_value in MapNavigator.available_moves(s.map, entry):
				var nid := int(nid_value)
				var e: MapEdge = MapNavigator.edge_for_step(s.map, entry, nid)
				if e != null and not e.is_portal():
					return {'seed': seed_value, 'entry': entry, 'near': nid}
	return {}

static func _rows_has_uid(rows: Array, uid: int) -> bool:
	for row in rows:
		var d: Dictionary = row as Dictionary
		if (d['item'] as ItemInstance).uid == uid:
			return true
	return false

static func _rows_has_node(rows: Array, node_id: int) -> bool:
	for row in rows:
		var d: Dictionary = row as Dictionary
		if int(d['node']) == node_id:
			return true
	return false
