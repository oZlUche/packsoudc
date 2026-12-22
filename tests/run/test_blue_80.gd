extends RefCounted

const ScavengerBlue := preload("res://core/run/scavenger_blue.gd")
const ScavengerBundle := preload("res://core/run/scavenger_bundle.gd")
const PatchTest := preload("res://tests/run/test_patch_78.gd")


static func run_card(t: TestCase) -> void:
	t.begin("scavenger_blue 蓝图与三槽只读校验")
	_test_known_and_reload(t)
	_test_units_and_same_bundle(t)
	_test_snapshot_failures(t)
	_test_bad_rows_and_filters(t)
	_test_read_only(t)


static func _run(seed_value: int) -> RunState:
	var run: RunState = RunState.new()
	run.run_seed = seed_value
	run.character_id = &"scavenger"
	run.board = GridInventory.new(Vector2i(10, 10), seed_value + 100, false)
	run.storage = ItemStash.new(seed_value + 101, 20)
	return run


static func _material_def(id: StringName) -> ItemDef:
	var def: ItemDef = PatchTest._item_def(id, "1")
	def.tags.append(&"material")
	return def


static func _component_def(id: StringName) -> ItemDef:
	var def: ItemDef = PatchTest._item_def(id, "1")
	def.tags.append(&"component")
	return def


static func _bundle_rows(rows: Array[Dictionary], owner: ItemInstance) -> Array:
	var picked: Array = []
	for row_var: Variant in rows:
		var row: Dictionary = row_var as Dictionary
		var row_owner_var: Variant = row.get("owner")
		if row_owner_var is ItemInstance and (row_owner_var as ItemInstance) == owner:
			picked.append(row)
	return picked


static func _test_known_and_reload(t: TestCase) -> void:
	var zero: Array[String] = ScavengerBlue.known(48017, 0)
	var one: Array[String] = ScavengerBlue.known(48017, 1)
	var two: Array[String] = ScavengerBlue.known(48017, 2)
	t.eq(zero.size(), 3, "新趟零阶三张")
	t.eq(one.size(), 5, "一阶五张")
	t.eq(two.size(), 7, "二阶七张")
	if zero.size() == 3:
		t.eq(zero[0], "单手武器", "零阶第一张精确中文名")
		t.eq(zero[1], "小盾牌", "零阶第二张精确中文名")
		t.eq(zero[2], "配件", "零阶第三张精确中文名")
	else:
		t.check(false, "零阶不是精确三张")
	if one.size() >= zero.size():
		for i: int in range(zero.size()):
			t.eq(one[i], zero[i], "升阶保留零阶蓝图 %d" % i)
	else:
		t.check(false, "一阶未保留全部零阶蓝图")
	if two.size() >= one.size():
		for i: int in range(one.size()):
			t.eq(two[i], one[i], "升阶保留一阶蓝图 %d" % i)
	else:
		t.check(false, "二阶未保留全部一阶蓝图")
	var seen_one: Dictionary = {}
	for one_name: String in one:
		t.check(not seen_one.has(one_name), "一阶蓝图不重复 %s" % one_name)
		seen_one[one_name] = true
	var allowed_advanced: Dictionary = {
		"双手武器": true,
		"远程武器": true,
		"护甲": true,
		"特殊装备": true,
	}
	for i: int in range(one.size()):
		if i >= zero.size():
			t.check(allowed_advanced.has(one[i]), "一阶只补四种进阶蓝图：%s" % one[i])
	var expected_all: Dictionary = {
		"单手武器": true,
		"小盾牌": true,
		"配件": true,
		"双手武器": true,
		"远程武器": true,
		"护甲": true,
		"特殊装备": true,
	}
	var actual_all: Dictionary = {}
	for blueprint_name: String in two:
		t.check(expected_all.has(blueprint_name), "只允许精确七种中文名：%s" % blueprint_name)
		t.check(blueprint_name.find("蓝图") < 0, "名称不带蓝图后缀：%s" % blueprint_name)
		t.check(not actual_all.has(blueprint_name), "蓝图不重复 %s" % blueprint_name)
		actual_all[blueprint_name] = true
	t.eq(actual_all.size(), expected_all.size(), "二阶补齐精确七种")
	for expected_var: Variant in expected_all.keys():
		var expected_name: String = String(expected_var)
		t.check(actual_all.has(expected_name), "精确集合必须包含 %s" % expected_name)
	var reloaded: Array[String] = ScavengerBlue.known(48017, 2)
	t.eq(reloaded, two, "读档后趟种子与图样册阶数复原同一蓝图")
	var clamped: Array[String] = ScavengerBlue.known(48017, 9)
	t.eq(clamped.size(), 7, "图样册最多二阶")
	t.eq(clamped, two, "超过二阶按二阶补齐结果复原")


static func _test_units_and_same_bundle(t: TestCase) -> void:
	var run: RunState = _run(48101)
	var def: ItemDef = _material_def(&"linen_bolt")
	var owner: ItemInstance = ItemInstance.create(def)
	ScavengerBundle.set_members(owner, [91001, 91002])
	t.check(run.board.place(owner, Vector2i(1, 1), 0), "放置同摞三件")
	var rows: Array[Dictionary] = ScavengerBlue.units(run)
	t.eq(rows.size(), 3, "同摞三件各一行")
	var bundle_rows: Array = _bundle_rows(rows, owner)
	t.eq(bundle_rows.size(), 3, "三行均引用原摞对象")
	if bundle_rows.size() >= 3:
		var uids: Dictionary = {}
		for row_var: Variant in bundle_rows:
			var row: Dictionary = row_var as Dictionary
			var row_uid: int = int(row.get("uid", 0))
			uids[row_uid] = true
			var reference_var: Variant = row.get("owner")
			t.check(reference_var is ItemInstance and (reference_var as ItemInstance) == owner, "owner 为原 ItemInstance 引用")
			var snapshot_var: Variant = row.get("snapshot")
			t.check(snapshot_var is Dictionary, "每行带快照")
		t.check(uids.has(owner.uid) and uids.has(91001) and uids.has(91002), "三行 UID 对应整摞成员")
		t.check(ScavengerBlue.valid(run, bundle_rows), "同摞三件可占三槽")
		var dup_slots: Array = [bundle_rows[0], bundle_rows[0], bundle_rows[1]]
		t.check(not ScavengerBlue.valid(run, dup_slots), "重复 UID 拒绝")
		var two_slots: Array = [bundle_rows[0], bundle_rows[1]]
		t.check(not ScavengerBlue.valid(run, two_slots), "不足三件拒绝")
		var four_slots: Array = [bundle_rows[0], bundle_rows[1], bundle_rows[2], bundle_rows[2]]
		t.check(not ScavengerBlue.valid(run, four_slots), "超过三槽拒绝")
	else:
		t.check(false, "三行缺失，后续三槽验收无法执行")


static func _test_snapshot_failures(t: TestCase) -> void:
	var run: RunState = _run(48102)
	var owner: ItemInstance = ItemInstance.create(_material_def(&"wool_cloth"))
	ScavengerBundle.set_members(owner, [92001, 92002])
	t.check(run.board.place(owner, Vector2i(2, 2), 0), "放置待验三件摞")
	var rows: Array[Dictionary] = ScavengerBlue.units(run)
	var slots: Array = _bundle_rows(rows, owner)
	t.eq(slots.size(), 3, "快照校验取得三行")
	t.check(ScavengerBlue.valid(run, slots), "旧快照初始有效")
	owner.set_quality(1)
	t.check(not ScavengerBlue.valid(run, slots), "材料词条或品质变化后旧快照失效")
	owner.set_quality(0)
	t.check(ScavengerBlue.valid(run, slots), "完全恢复后复核重新通过")
	owner.set_locked(true)
	t.check(not ScavengerBlue.valid(run, slots), "玩家锁拒绝")
	owner.set_locked(false)
	owner.set_stone(true)
	t.check(not ScavengerBlue.valid(run, slots), "石头拒绝")
	owner.set_stone(false)
	owner.set_pinned(true)
	t.check(not ScavengerBlue.valid(run, slots), "绑定随身之物拒绝")
	owner.set_pinned(false)
	owner.state["bound"] = true
	t.check(not ScavengerBlue.valid(run, slots), "绑定标记拒绝")
	owner.state.erase("bound")
	t.check(ScavengerBlue.valid(run, slots), "解除绑定后可复核")
	ScavengerBundle.set_members(owner, [92001, 92003])
	t.check(not ScavengerBlue.valid(run, slots), "摞成员变化后旧快照失效")

	var run2: RunState = _run(48103)
	var owner2: ItemInstance = ItemInstance.create(_material_def(&"tanned_leather"))
	ScavengerBundle.set_members(owner2, [93001, 93002])
	t.check(run2.board.place(owner2, Vector2i(3, 3), 0), "放置移除测试摞")
	var rows2: Array[Dictionary] = ScavengerBlue.units(run2)
	var slots2: Array = _bundle_rows(rows2, owner2)
	t.eq(slots2.size(), 3, "移除测试取得三行")
	t.check(ScavengerBlue.valid(run2, slots2), "移除前有效")
	t.check(run2.board.remove(owner2.uid) != null, "原对象移出棋盘")
	t.check(not ScavengerBlue.valid(run2, slots2), "原对象失效拒绝")


static func _test_bad_rows_and_filters(t: TestCase) -> void:
	var run: RunState = _run(48104)
	var owner: ItemInstance = ItemInstance.create(_material_def(&"linen_bolt"))
	ScavengerBundle.set_members(owner, [94001, 94002])
	t.check(run.board.place(owner, Vector2i(1, 1), 0), "放置合法三件摞")
	var component: ItemInstance = ItemInstance.create(_component_def(&"small_gear"))
	t.check(run.board.place(component, Vector2i(4, 1), 0), "放置纯零件")
	var junk: ItemInstance = ItemInstance.create(PatchTest._item_def(&"junk", "1"))
	t.check(run.board.place(junk, Vector2i(5, 1), 0), "放置非材料非零件")
	var locked: ItemInstance = ItemInstance.create(_material_def(&"wool_cloth"))
	t.check(run.board.place(locked, Vector2i(6, 1), 0), "放置将锁定材料")
	locked.set_locked(true)
	var stored: ItemInstance = ItemInstance.create(_material_def(&"tanned_leather"))
	t.check(run.storage.admit(stored), "材料放入仓库")
	var rows: Array[Dictionary] = ScavengerBlue.units(run)
	t.eq(rows.size(), 4, "只列棋盘三件摞与纯零件")
	var bundle_rows: Array = _bundle_rows(rows, owner)
	t.eq(bundle_rows.size(), 3, "过滤夹具取得三行")
	var comp_found: bool = false
	for row_var: Variant in rows:
		var row: Dictionary = row_var as Dictionary
		var row_owner: ItemInstance = row.get("owner") as ItemInstance
		if row_owner == component:
			comp_found = true
	t.check(comp_found, "纯零件出现在可用行")
	if bundle_rows.size() >= 3:
		var bad_null: Array = [bundle_rows[0], bundle_rows[1], null]
		t.check(not ScavengerBlue.valid(run, bad_null), "畸形槽拒绝")
		var altered: Dictionary = (bundle_rows[0] as Dictionary).duplicate(true)
		altered["uid"] = 99999999
		var altered_slots: Array = [altered, bundle_rows[1], bundle_rows[2]]
		t.check(not ScavengerBlue.valid(run, altered_slots), "非本摞 UID 拒绝")
		var junk_row: Dictionary = {
			"owner": junk,
			"uid": junk.uid,
			"snapshot": {"owner_uid": junk.uid, "uid": junk.uid},
		}
		var junk_slots: Array = [junk_row, bundle_rows[0], bundle_rows[1]]
		t.check(not ScavengerBlue.valid(run, junk_slots), "非材料非零件槽拒绝")
		var fractional: Dictionary = (bundle_rows[0] as Dictionary).duplicate(true)
		var fractional_uid: int = int(fractional.get("uid", 0))
		fractional["uid"] = float(fractional_uid) + 0.5
		var fractional_slots: Array = [fractional, bundle_rows[1], bundle_rows[2]]
		t.check(not ScavengerBlue.valid(run, fractional_slots), "行 UID 非整数不得截断通过")
		var fractional_snapshot_row: Dictionary = (bundle_rows[0] as Dictionary).duplicate(true)
		var snapshot_var: Variant = fractional_snapshot_row.get("snapshot")
		if snapshot_var is Dictionary:
			var snapshot: Dictionary = snapshot_var as Dictionary
			var snapshot_uid: int = int(snapshot.get("uid", 0))
			snapshot["uid"] = float(snapshot_uid) + 0.5
			var fractional_snapshot_slots: Array = [fractional_snapshot_row, bundle_rows[1], bundle_rows[2]]
			t.check(not ScavengerBlue.valid(run, fractional_snapshot_slots), "快照 UID 非整数不得截断通过")
		else:
			t.check(false, "畸形槽缺少快照字典")
		var fractional_owner_row: Dictionary = (bundle_rows[0] as Dictionary).duplicate(true)
		var owner_snapshot_var: Variant = fractional_owner_row.get("snapshot")
		if owner_snapshot_var is Dictionary:
			var owner_snapshot: Dictionary = owner_snapshot_var as Dictionary
			var owner_snapshot_uid: int = int(owner_snapshot.get("owner_uid", 0))
			owner_snapshot["owner_uid"] = float(owner_snapshot_uid) + 0.5
			var fractional_owner_slots: Array = [fractional_owner_row, bundle_rows[1], bundle_rows[2]]
			t.check(not ScavengerBlue.valid(run, fractional_owner_slots), "快照 owner UID 非整数不得截断通过")
		else:
			t.check(false, "畸形槽缺少 owner 快照字典")
	else:
		t.check(false, "过滤夹具三行不足，后续畸形槽验收无法执行")

	var member_run: RunState = _run(48106)
	var bad_member_owner: ItemInstance = ItemInstance.create(_material_def(&"uid_member_material"))
	bad_member_owner.state["bundle_members"] = [94101, 94102.5]
	bad_member_owner.set_stack(3)
	t.check(member_run.board.place(bad_member_owner, Vector2i(1, 1), 0), "放置成员 UID 非法夹具")
	var bad_member_rows: Array[Dictionary] = ScavengerBlue.units(member_run)
	t.eq(bad_member_rows.size(), 0, "摞成员 UID 非整数拒绝且不截断")


static func _test_read_only(t: TestCase) -> void:
	var run: RunState = _run(48105)
	var owner: ItemInstance = ItemInstance.create(_material_def(&"linen_bolt"))
	ScavengerBundle.set_members(owner, [95001, 95002])
	t.check(run.board.place(owner, Vector2i(2, 2), 0), "放置只读校验摞")
	var uid_before: int = ItemInstance._next_uid
	var board_before: Dictionary = run.board.to_dict()
	var state_before: Dictionary = owner.state.duplicate(true)
	var rows: Array[Dictionary] = ScavengerBlue.units(run)
	var slots: Array = _bundle_rows(rows, owner)
	t.eq(slots.size(), 3, "只读校验取得三行")
	t.check(ScavengerBlue.valid(run, slots), "只读校验通过")
	t.eq(ItemInstance._next_uid, uid_before, "units 与 valid 不分配新 UID")
	t.eq(run.board.to_dict(), board_before, "valid 不修改棋盘")
	t.eq(owner.state, state_before, "valid 不修改物品状态")
	var rows_again: Array[Dictionary] = ScavengerBlue.units(run)
	t.eq(rows_again.size(), 3, "重复枚举仍为三行")
	t.eq(ItemInstance._next_uid, uid_before, "重复枚举仍不分配 UID")
	t.eq(run.board.to_dict(), board_before, "重复枚举不修改棋盘")
