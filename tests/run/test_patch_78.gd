extends RefCounted

const ScavengerPatch = preload('res://core/run/scavenger_patch.gd')
const ScavengerBundle = preload('res://core/run/scavenger_bundle.gd')


static func run_card(t: TestCase) -> void:
	t.begin('scavenger_patch')
	_test_edges_and_commit(t)
	_test_rotation_and_repeat(t)
	_test_invalid_occupied_and_no_material(t)
	_test_restore_clear(t)
	_test_covered(t)
	_test_rotate_repeat_covered(t)
	_test_trim_capacity_and_zero(t)
	_test_commit_no_intermediate_signal(t)


static func _bag_def(id: StringName, bits: String) -> ItemDef:
	var def: ItemDef = ItemDef.new()
	def.id = id
	def.is_bag = true
	def.shape = ItemShape.from_bits(bits)
	return def


static func _item_def(id: StringName, bits: String) -> ItemDef:
	var def: ItemDef = ItemDef.new()
	def.id = id
	def.shape = ItemShape.from_bits(bits)
	return def


static func _material_def(id: StringName) -> ItemDef:
	return _item_def(id, '1')


static func _test_edges_and_commit(t: TestCase) -> void:
	var board: GridInventory = GridInventory.new(Vector2i(12, 8), 7001, true)
	var bag: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag'), '11\n11'))
	t.check(board.place(bag, Vector2i(4, 3), 0), '放置包')
	var mat: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	t.check(board.place(mat, Vector2i(4, 3), 0), '放置材料')
	var locked: ItemInstance = ItemInstance.create(_material_def(StringName('wool_cloth')))
	locked.set_locked(true)
	t.check(board.place(locked, Vector2i(5, 3), 0), '放置锁定材料')
	var edge_list: Array[Vector2i] = ScavengerPatch.edges(board, bag)
	t.check(edge_list.size() > 0, '有空边')
	var candidate: Vector2i = Vector2i(3, 3)
	t.check(edge_list.has(candidate), '左缘可用')
	t.eq(ScavengerPatch.materials(board).size(), 1, '仅未锁材料列表')
	t.check(ScavengerPatch.commit(board, bag, candidate, mat), '补丁提交')
	t.check(not board.has_item(mat.uid), '材料已消耗')
	t.eq(bag.def.shape.cell_count(), 5, '形状格数5')
	t.eq(board.bag_at(candidate), bag.uid, '新格归属包')
	t.eq(bag.origin, Vector2i(3, 3), '原点左移')
	t.check(ScavengerPatch.edges(board, bag).has(Vector2i(2, 3)), '可连续左扩')


static func _test_rotation_and_repeat(t: TestCase) -> void:
	var board: GridInventory = GridInventory.new(Vector2i(14, 10), 7002, true)
	var bag: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_rot'), '11'))
	t.check(board.place(bag, Vector2i(5, 4), 1), '旋转放置')
	var mat: ItemInstance = ItemInstance.create(_material_def(StringName('wool_cloth')))
	t.check(board.place(mat, bag.origin, 0), '放入首材料')
	var edge_list: Array[Vector2i] = ScavengerPatch.edges(board, bag)
	t.check(edge_list.size() > 0, '旋转包有空边')
	var first: Vector2i = edge_list[0] as Vector2i
	t.check(ScavengerPatch.commit(board, bag, first, mat), '旋转包首扩')
	t.eq(bag.def.shape.cell_count(), 3, '旋转包首扩3格')
	var mat2: ItemInstance = ItemInstance.create(_material_def(StringName('tanned_leather')))
	t.check(board.place(mat2, bag.origin, 0), '放入第二材料')
	var edge_list2: Array[Vector2i] = ScavengerPatch.edges(board, bag)
	t.check(edge_list2.size() > 0, '连续扩有空边')
	var second: Vector2i = edge_list2[0] as Vector2i
	t.check(ScavengerPatch.commit(board, bag, second, mat2), '连续扩提交')
	t.eq(bag.def.shape.cell_count(), 4, '连续扩4格')
	t.check(not board.has_item(mat.uid) and not board.has_item(mat2.uid), '两材料均消耗')


static func _test_invalid_occupied_and_no_material(t: TestCase) -> void:
	var board: GridInventory = GridInventory.new(Vector2i(12, 8), 7003, true)
	board.loose_cells = true
	var bag: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_inv'), '11\n11'))
	t.check(board.place(bag, Vector2i(4, 3), 0), '放置包')
	var candidate: Vector2i = Vector2i(3, 3)
	var blocker: ItemInstance = ItemInstance.create(_item_def(StringName('blocker'), '1'))
	t.check(board.place(blocker, candidate, 0), '占用格放置')
	var mat: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	t.check(board.place(mat, Vector2i(4, 3), 0), '材料放置')
	var before: Dictionary = board.to_dict()
	t.check(not ScavengerPatch.commit(board, bag, candidate, mat), '占用拒绝')
	t.eq(board.to_dict(), before, '占用失败零修改')
	var board2: GridInventory = GridInventory.new(Vector2i(12, 8), 7004, true)
	var bag2: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_inv2'), '11\n11'))
	t.check(board2.place(bag2, Vector2i(4, 3), 0), '第二盘放置包')
	var before2: Dictionary = board2.to_dict()
	t.check(not ScavengerPatch.commit(board2, bag2, Vector2i(3, 3), null), '无材料拒绝')
	t.eq(board2.to_dict(), before2, '无材料失败零修改')


static func _test_restore_clear(t: TestCase) -> void:
	var base: ItemDef = _bag_def(StringName('scav_bag_restore'), '11\n11')
	var board: GridInventory = GridInventory.new(Vector2i(12, 8), 7005, true)
	var bag: ItemInstance = ItemInstance.create(base)
	t.check(board.place(bag, Vector2i(4, 3), 0), '放置包')
	var mat: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	t.check(board.place(mat, Vector2i(4, 3), 0), '放入材料')
	t.check(ScavengerPatch.commit(board, bag, Vector2i(3, 3), mat), '补丁提交')
	t.check(bag.state.has('scav_patch_cells'), '状态含补丁')
	t.eq(base.shape.cell_count(), 4, '共享定义未改')
	var saved_state: Dictionary = bag.state.duplicate(true)
	var restored: ItemInstance = ItemInstance.create(base)
	restored.state = saved_state
	ScavengerPatch.restore(restored)
	t.eq(restored.def.shape.cell_count(), 5, '读档恢复5格')
	t.eq(base.shape.cell_count(), 4, '基础定义仍为4格')
	ScavengerPatch.clear_bag(restored)
	t.eq(restored.def.shape.cell_count(), 4, '离场恢复原形')
	t.check(not restored.state.has('scav_patch_cells'), '离场清除状态')
	t.eq(base.shape.cell_count(), 4, '基础定义仍未被改')


static func _test_covered(t: TestCase) -> void:
	var board: GridInventory = GridInventory.new(Vector2i(12, 8), 7006, true)
	var bag: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_cov'), '11\n11'))
	t.check(board.place(bag, Vector2i(4, 3), 0), '放置包')
	var mat: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	t.check(board.place(mat, Vector2i(4, 3), 0), '放入材料')
	var patch_cell: Vector2i = Vector2i(3, 3)
	t.check(ScavengerPatch.commit(board, bag, patch_cell, mat), '补丁提交')
	var on_patch: ItemInstance = ItemInstance.create(_item_def(StringName('on_patch'), '1'))
	t.check(board.place(on_patch, patch_cell, 0), '放上补丁格')
	var off_patch: ItemInstance = ItemInstance.create(_item_def(StringName('off_patch'), '1'))
	var non_patch: Vector2i = Vector2i(4, 3)
	t.check(board.place(off_patch, non_patch, 0), '放上旧格')
	t.check(ScavengerPatch.covered(board, on_patch), '覆盖补丁格')
	t.check(not ScavengerPatch.covered(board, off_patch), '不覆盖补丁格')


static func _test_rotate_repeat_covered(t: TestCase) -> void:
	var board: GridInventory = GridInventory.new(Vector2i(12, 10), 7007, true)
	var bag: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_rot_rep'), '11'))
	t.check(board.place(bag, Vector2i(5, 4), 1), '旋转放置2×1')
	var mat1: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	t.check(board.place(mat1, bag.origin, 0), '放入材料1')
	var edge1: Vector2i = Vector2i(4, 4)
	t.check(ScavengerPatch.commit(board, bag, edge1, mat1), '旋转负方向首扩')
	var on1: ItemInstance = ItemInstance.create(_item_def(StringName('on_rot1'), '1'))
	t.check(board.place(on1, edge1, 0), '放上首个旋转补丁格')
	t.check(ScavengerPatch.covered(board, on1), '覆盖首个旋转补丁格')
	var mat2: ItemInstance = ItemInstance.create(_material_def(StringName('wool_cloth')))
	t.check(board.place(mat2, Vector2i(5, 4), 0), '放入材料2')
	var edge2: Vector2i = Vector2i(3, 4)
	t.check(ScavengerPatch.commit(board, bag, edge2, mat2), '旋转负方向二扩')
	var on2: ItemInstance = ItemInstance.create(_item_def(StringName('on_rot2'), '1'))
	t.check(board.place(on2, edge2, 0), '放上第二个旋转补丁格')
	t.check(ScavengerPatch.covered(board, on2), '覆盖第二个旋转补丁格')
	t.check(ScavengerPatch.covered(board, on1), '仍覆盖首个旋转补丁格')


static func _test_trim_capacity_and_zero(t: TestCase) -> void:
	var run: RunState = RunState.new()
	var board: GridInventory = GridInventory.new(Vector2i(8, 6), 7010, true)
	board.loose_cells = true
	var storage: ItemStash = ItemStash.new(7011, 2)
	run.board = board
	run.storage = storage
	var it: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	ScavengerBundle.set_members(it, [501, 502, 503])
	t.check(board.place(it, Vector2i(1, 1), 0), '放上四摞材料')
	t.check(not ScavengerPatch.trim(run, it, 1), '容量2不足拆出3件')
	t.eq(it.stack_count(), 4, '失败后仍为4摞')
	t.eq((it.state[ScavengerBundle.KEY] as Array).size(), 3, '失败后成员不变')
	t.eq(storage.item_count(), 0, '失败后地面为空')
	t.check(not ScavengerPatch.trim(run, it, 0), 'cap0拒绝')
	t.eq(it.stack_count(), 4, 'cap0后仍为4摞')
	t.eq((it.state[ScavengerBundle.KEY] as Array).size(), 3, 'cap0成员不变')
	t.eq(storage.item_count(), 0, 'cap0地面为空')
	storage.capacity = 10
	t.check(ScavengerPatch.trim(run, it, 1), '容量足够拆到1')
	t.eq(it.stack_count(), 1, '保留1摞')
	t.eq(storage.item_count(), 3, '地面收3件')


static func _test_commit_no_intermediate_signal(t: TestCase) -> void:
	var board: GridInventory = GridInventory.new(Vector2i(12, 8), 7012, true)
	var bag: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_signal'), '11\n11'))
	t.check(board.place(bag, Vector2i(4, 3), 0), '放置包')
	var mat: ItemInstance = ItemInstance.create(_material_def(StringName('linen_bolt')))
	t.check(board.place(mat, Vector2i(4, 3), 0), '放置材料')
	var events: Array = []
	board.changed.connect(func() -> void: events.append(1))
	t.check(ScavengerPatch.commit(board, bag, Vector2i(3, 3), mat), '提交补丁')
	t.eq(events.size(), 1, '成功只广播一次变更')

	var board2: GridInventory = GridInventory.new(Vector2i(12, 8), 7013, true)
	board2.loose_cells = true
	var bag2: ItemInstance = ItemInstance.create(_bag_def(StringName('scav_bag_signal_f'), '11\n11'))
	t.check(board2.place(bag2, Vector2i(4, 3), 0), '第二盘放置包')
	var blocker: ItemInstance = ItemInstance.create(_item_def(StringName('block_signal'), '1'))
	t.check(board2.place(blocker, Vector2i(3, 3), 0), '占用格放置')
	var mat2: ItemInstance = ItemInstance.create(_material_def(StringName('wool_cloth')))
	t.check(board2.place(mat2, Vector2i(4, 3), 0), '第二盘材料')
	var fail_events: Array = []
	board2.changed.connect(func() -> void: fail_events.append(1))
	t.check(not ScavengerPatch.commit(board2, bag2, Vector2i(3, 3), mat2), '占用失败')
	t.eq(fail_events.size(), 0, '失败无变更信号')
