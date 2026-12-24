extends RefCounted

const AssemblyQuality := preload('res://core/run/assembly_quality.gd')
const ScavengerBlue := preload('res://core/run/scavenger_blue.gd')
const ScavengerBundle := preload('res://core/run/scavenger_bundle.gd')
const BlueTest := preload('res://tests/run/test_blue_80.gd')
const Ledger := preload('res://tests/run/test_p02_ledger.gd')


static func run_card(t: TestCase) -> void:
	t.begin('assembly_quality 临时拼装与精修只读试算')
	_test_invalid(t)
	_test_seven(t)
	_test_same_stack(t)
	_test_polish_tiers(t)
	_test_polish_cap(t)


static func _make_run(t: TestCase, seed_value: int, book_rank: int, polish_rank: int) -> RunState:
	var run: RunState = Ledger.Preview._run(Ledger.Base._content(), seed_value)
	var start: int = run.map.entry_ids[0]
	t.check(run.pick_spawn(start), '测试运行出生')
	run.character_id = &"scavenger"
	var lv: LevelModule = LevelModule.of(run)
	t.check(lv != null, '测试运行取得升级模块')
	if lv != null:
		lv.taken['card_scavenger_book'] = book_rank
		lv.taken['card_scavenger_polish'] = polish_rank
	run.board = GridInventory.new(Vector2i(10, 10), seed_value + 300)
	return run


static func _make_item(run: RunState, id: StringName, rarity_value: int, weight_value: int, position: Vector2i) -> ItemInstance:
	var def: ItemDef = BlueTest._material_def(id)
	def.rarity = rarity_value
	def.weight = weight_value
	var item: ItemInstance = ItemInstance.create(def)
	run.board.place(item, position, 0)
	return item


static func _ordered_slots(run: RunState, owners: Array[ItemInstance]) -> Array:
	var rows: Array[Dictionary] = ScavengerBlue.units(run)
	var result: Array = []
	for i: int in range(owners.size()):
		var owner: ItemInstance = owners[i]
		var picked: Array = BlueTest._bundle_rows(rows, owner)
		if picked.size() != 1:
			return []
		result.append(picked[0])
	return result


static func _check_q(t: TestCase, result: Dictionary, expected: Array, message: String) -> void:
	var q_var: Variant = result.get('q')
	t.check(q_var is Array, '%s：q 为数组' % message)
	if not (q_var is Array):
		return
	var actual: Array = q_var as Array
	t.eq(actual.size(), expected.size(), '%s：q 长度' % message)
	if actual.size() != expected.size():
		return
	for i: int in range(expected.size()):
		var actual_var: Variant = actual[i]
		t.check(actual_var is int or actual_var is float, '%s：q[%d] 为数值' % [message, i])
		if actual_var is int or actual_var is float:
			t.eq(int(actual_var), int(expected[i]), '%s：q[%d]' % [message, i])


static func _check_values(t: TestCase, result: Dictionary, expected_size: Vector2i, expected: Array, message: String) -> void:
	t.eq(result.get('size'), expected_size, '%s：尺寸' % message)
	var values_var: Variant = result.get('values')
	t.check(values_var is Array, '%s：values 为数组' % message)
	if not (values_var is Array):
		return
	var actual: Array = values_var as Array
	t.eq(actual.size(), expected.size(), '%s：values 长度' % message)
	if actual.size() != expected.size():
		return
	for i: int in range(expected.size()):
		var num_var: Variant = actual[i]
		t.check(num_var is int or num_var is float, '%s：values[%d] 为数值' % [message, i])
		if num_var is int or num_var is float:
			t.check(absf(float(num_var) - float(expected[i])) <= 0.000001, '%s：values[%d]' % [message, i])


static func _test_invalid(t: TestCase) -> void:
	var run: RunState = _make_run(t, 59001, 0, 0)
	var first: ItemInstance = _make_item(run, &"invalid_a", 0, 1, Vector2i(0, 0))
	var second: ItemInstance = _make_item(run, &"invalid_b", 1, 1, Vector2i(2, 0))
	var third: ItemInstance = _make_item(run, &"invalid_c", 2, 1, Vector2i(4, 0))
	var owners: Array[ItemInstance] = [first, second, third]
	var slots: Array = _ordered_slots(run, owners)
	t.eq(slots.size(), 3, '未学夹具槽数')
	if slots.size() == 3:
		t.check(ScavengerBlue.valid(run, slots), '未学夹具槽有效')
		t.check(AssemblyQuality.preview(run, slots, '不存在').is_empty(), '未知蓝图返回空')
		t.check(AssemblyQuality.preview(run, slots, '双手武器').is_empty(), '未学双手武器返回空')
		var base_result: Dictionary = AssemblyQuality.preview(run, slots, '单手武器')
		t.check(not base_result.is_empty(), '已学单手武器可预览')
		var two_slots: Array = [slots[0], slots[1]]
		t.check(AssemblyQuality.preview(run, two_slots, '单手武器').is_empty(), '不足三槽返回空')
		var repeated_slots: Array = [slots[0], slots[0], slots[1]]
		t.check(AssemblyQuality.preview(run, repeated_slots, '单手武器').is_empty(), '重复槽返回空')
	else:
		t.check(false, '未学夹具槽数不足')
	run.dispose()


static func _test_seven(t: TestCase) -> void:
	var run: RunState = _make_run(t, 59002, 2, 0)
	var first: ItemInstance = _make_item(run, &"seven_a", 1, 2, Vector2i(0, 0))
	var second: ItemInstance = _make_item(run, &"seven_b", 2, 3, Vector2i(2, 0))
	var third: ItemInstance = _make_item(run, &"seven_c", 3, 5, Vector2i(4, 0))
	var owners: Array[ItemInstance] = [first, second, third]
	var slots: Array = _ordered_slots(run, owners)
	t.eq(slots.size(), 3, '七类夹具槽数')
	if slots.size() != 3:
		t.check(false, '七类夹具槽数不足')
		run.dispose()
		return
	t.check(ScavengerBlue.valid(run, slots), '七类夹具槽有效')
	var cases: Array[Dictionary] = []
	cases.append({'name': '单手武器', 'size': Vector2i(1, 3), 'values': [10.0, 1.0, 4.0]})
	cases.append({'name': '小盾牌', 'size': Vector2i(2, 2), 'values': [3.0, 4.0, 14.0]})
	cases.append({'name': '双手武器', 'size': Vector2i(2, 3), 'values': [22.0, 2.3, 10.0]})
	cases.append({'name': '远程武器', 'size': Vector2i(1, 4), 'values': [11.0, 1.4, 3.0]})
	cases.append({'name': '护甲', 'size': Vector2i(2, 3), 'values': [8.0, 3.0, 30.0]})
	cases.append({'name': '配件', 'size': Vector2i(1, 1), 'values': [15.0, 3.0, 14.0]})
	cases.append({'name': '特殊装备', 'size': Vector2i(1, 2), 'values': [11.0, 3.0, 5.0]})
	for case_data: Dictionary in cases:
		var blueprint_name: String = String(case_data['name'])
		var expected_size: Vector2i = case_data['size']
		var expected_values: Array = case_data['values']
		var result: Dictionary = AssemblyQuality.preview(run, slots, blueprint_name)
		t.check(not result.is_empty(), '七类 %s 可预览' % blueprint_name)
		if result.is_empty():
			continue
		_check_q(t, result, [1, 2, 3], '七类 ' + blueprint_name)
		t.eq(result.get('weight'), 10.0, '七类 %s 总重' % blueprint_name)
		_check_values(t, result, expected_size, expected_values, '七类 ' + blueprint_name)
	run.dispose()


static func _test_same_stack(t: TestCase) -> void:
	var run: RunState = _make_run(t, 59003, 2, 0)
	var def: ItemDef = BlueTest._material_def(&"stack_preview_material")
	def.rarity = 2
	def.weight = 3
	var owner: ItemInstance = ItemInstance.create(def)
	ScavengerBundle.set_members(owner, [992001, 992002])
	run.board.place(owner, Vector2i(1, 1), 0)
	var rows: Array[Dictionary] = ScavengerBlue.units(run)
	var picked: Array = BlueTest._bundle_rows(rows, owner)
	t.eq(picked.size(), 3, '同摞枚举三件')
	var slots: Array = []
	for i: int in range(picked.size()):
		slots.append(picked[i])
	t.eq(slots.size(), 3, '同摞槽数')
	if slots.size() != 3:
		t.check(false, '同摞槽数不足')
		run.dispose()
		return
	t.check(ScavengerBlue.valid(run, slots), '同摞三槽有效')
	var board_before: Dictionary = run.board.to_dict()
	var state_before: Dictionary = owner.state.duplicate(true)
	var uid_before: int = ItemInstance._next_uid
	var result: Dictionary = AssemblyQuality.preview(run, slots, '配件')
	t.check(not result.is_empty(), '同摞配件可预览')
	if not result.is_empty():
		_check_q(t, result, [2, 2, 2], '同摞配件')
		t.eq(result.get('weight'), 9.0, '同摞重量按三件')
		_check_values(t, result, Vector2i(1, 1), [20.0, 3.0, 11.0], '同摞配件')
	t.eq(run.board.to_dict(), board_before, '预览不改棋盘')
	t.eq(owner.state, state_before, '预览不改物品状态')
	t.eq(ItemInstance._next_uid, uid_before, '预览不分配 UID')
	var dup_slots: Array = [slots[0], slots[0], slots[1]]
	t.check(AssemblyQuality.preview(run, dup_slots, '配件').is_empty(), '同摞重复行返回空')
	run.dispose()


static func _test_polish_tiers(t: TestCase) -> void:
	var run_one: RunState = _make_run(t, 59004, 2, 1)
	var one_a: ItemInstance = _make_item(run_one, &"tier_a", 2, 1, Vector2i(0, 0))
	var one_b: ItemInstance = _make_item(run_one, &"tier_b", 2, 1, Vector2i(2, 0))
	var one_c: ItemInstance = _make_item(run_one, &"tier_c", 4, 1, Vector2i(4, 0))
	var owners_one: Array[ItemInstance] = [one_a, one_b, one_c]
	var slots_one: Array = _ordered_slots(run_one, owners_one)
	t.eq(slots_one.size(), 3, '一阶精修夹具槽数')
	if slots_one.size() == 3:
		var result_one: Dictionary = AssemblyQuality.preview(run_one, slots_one, '配件')
		t.check(not result_one.is_empty(), '一阶精修配件可预览')
		if not result_one.is_empty():
			_check_q(t, result_one, [3, 2, 4], '一阶精修并列最低')
			_check_values(t, result_one, Vector2i(1, 1), [25.0, 3.0, 17.0], '一阶精修并列最低')
	else:
		t.check(false, '一阶精修夹具槽数不足')
	run_one.dispose()

	var run_two: RunState = _make_run(t, 59005, 2, 2)
	var two_a: ItemInstance = _make_item(run_two, &"tier_two_a", 1, 1, Vector2i(0, 0))
	var two_b: ItemInstance = _make_item(run_two, &"tier_two_b", 3, 1, Vector2i(2, 0))
	var two_c: ItemInstance = _make_item(run_two, &"tier_two_c", 3, 1, Vector2i(4, 0))
	var owners_two: Array[ItemInstance] = [two_a, two_b, two_c]
	var slots_two: Array = _ordered_slots(run_two, owners_two)
	t.eq(slots_two.size(), 3, '二阶精修夹具槽数')
	if slots_two.size() == 3:
		var result_two: Dictionary = AssemblyQuality.preview(run_two, slots_two, '配件')
		t.check(not result_two.is_empty(), '二阶精修配件可预览')
		if not result_two.is_empty():
			_check_q(t, result_two, [3, 3, 3], '二阶精修加二')
			_check_values(t, result_two, Vector2i(1, 1), [25.0, 4.0, 14.0], '二阶精修加二')
	else:
		t.check(false, '二阶精修夹具槽数不足')
	run_two.dispose()


static func _test_polish_cap(t: TestCase) -> void:
	var run: RunState = _make_run(t, 59006, 2, 2)
	var first: ItemInstance = _make_item(run, &"cap_a", 4, 1, Vector2i(0, 0))
	var second: ItemInstance = _make_item(run, &"cap_b", 5, 1, Vector2i(2, 0))
	var third: ItemInstance = _make_item(run, &"cap_c", 5, 1, Vector2i(4, 0))
	var owners: Array[ItemInstance] = [first, second, third]
	var slots: Array = _ordered_slots(run, owners)
	t.eq(slots.size(), 3, '红品上限夹具槽数')
	if slots.size() == 3:
		var result: Dictionary = AssemblyQuality.preview(run, slots, '特殊装备')
		t.check(not result.is_empty(), '红品上限特殊装备可预览')
		if not result.is_empty():
			_check_q(t, result, [5, 5, 5], '精修最高红')
			_check_values(t, result, Vector2i(1, 2), [23.0, 6.0, 7.0], '精修最高红')
	else:
		t.check(false, '红品上限夹具槽数不足')
	run.dispose()
