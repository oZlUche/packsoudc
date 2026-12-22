extends RefCounted

const Transfer := preload("res://core/run/salvage_transfer.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")


static func _make(db: ItemDatabase, id: StringName, rolls: Array) -> ItemInstance:
	var def: ItemDef = db.get_def(id)
	var inst: ItemInstance = ItemInstance.create(def)
	if rolls.is_empty():
		return inst
	var copied: Array = []
	for i in range(rolls.size()):
		var raw: Variant = rolls[i]
		if raw is Dictionary:
			copied.append((raw as Dictionary).duplicate(true))
	inst.state[ItemAffixes.KEY] = {
		"v": ItemAffixes.RULES_VERSION,
		"src": "test",
		"slots": copied.size(),
		"rolls": copied
	}
	return inst


static func _find_component(db: ItemDatabase) -> StringName:
	var ids_raw: Variant = db.all_ids()
	if not (ids_raw is Array):
		return &""
	var ids: Array = ids_raw as Array
	for i in range(ids.size()):
		var id: StringName = StringName(String(ids[i]))
		var def: ItemDef = db.get_def(id)
		if Transfer._is_pure_component(def):
			return id
	return &""


static func run_card(t: TestCase) -> void:
	t.begin("07M02/07S03 · 拆分转移与保留零件只读预览")
	var db: ItemDatabase = Bags._db()
	var staff: ItemDef = db.get_def(&"grand_magus_staff")
	var scimitar: ItemDef = db.get_def(&"scimitar")
	var flat_staff_value: int = ItemAffixes.value_of(ItemAffixes.FLAT, staff)
	var pct_staff_value: int = ItemAffixes.value_of(ItemAffixes.PCT, staff)
	var edge_staff_value: int = ItemAffixes.value_of(ItemAffixes.EDGE, staff)
	var flat_roll: Dictionary = {"id": "flat", "value": flat_staff_value}
	var pct_roll: Dictionary = {"id": "pct", "value": pct_staff_value}
	var edge_roll: Dictionary = {"id": "edge", "value": edge_staff_value}
	var source: ItemInstance = _make(db, &"grand_magus_staff", [flat_roll])
	var target: ItemInstance = _make(db, &"grand_magus_staff", [])
	var source_before: String = JSON.stringify(source.to_dict())
	var target_before: String = JSON.stringify(target.to_dict())
	var rows: Array[Dictionary] = Transfer.preview(source, target, db, [], 2)
	t.eq(rows.size(), 1, "空目标列出唯一追加槽")
	if rows.size() == 1:
		t.eq(int(rows[0].get("source_index", -1)), 0, "源词条下标正确")
		t.eq(int(rows[0].get("target_index", -1)), 0, "新增时目标下标等于原词条数")
		t.eq(int(rows[0].get("chance", -1)), 0, "没有零件时概率为零")
		var gain_raw: Variant = rows[0].get("gain", {})
		t.check(gain_raw is Dictionary, "获得信息为显示字典")
		if gain_raw is Dictionary:
			var gain: Dictionary = gain_raw as Dictionary
			t.eq(String(gain.get("id", "")), "flat", "获得词条 id 正确")
			t.eq(int(gain.get("value", 0)), flat_staff_value, "获得词条数值正确")
			t.check(String(gain.get("text", "")).contains("flat"), "获得信息可直接显示")
		var covered_raw: Variant = rows[0].get("covered", {})
		t.check(covered_raw is Dictionary and (covered_raw as Dictionary).is_empty(), "追加时没有被覆盖词条")
	t.check(not target.state.has(ItemAffixes.KEY), "预览不向空目标写词条键")
	t.eq(Transfer.preview(source, source, db, [], 1).size(), 0, "同一装备不能作为转移目标")
	var target_pct: ItemInstance = _make(db, &"grand_magus_staff", [pct_roll])
	var target_pct_before: String = JSON.stringify(target_pct.to_dict())
	var rows_two: Array[Dictionary] = Transfer.preview(source, target_pct, db, [], 1)
	var seen_overwrite: bool = false
	var seen_append: bool = false
	for i in range(rows_two.size()):
		var ti: int = int(rows_two[i].get("target_index", -1))
		if ti == 0:
			seen_overwrite = true
			var covered_raw2: Variant = rows_two[i].get("covered", {})
			t.check(covered_raw2 is Dictionary and not (covered_raw2 as Dictionary).is_empty(), "覆盖槽带被覆盖显示信息")
			if covered_raw2 is Dictionary:
				t.eq(String((covered_raw2 as Dictionary).get("id", "")), "pct", "被覆盖词条 id 正确")
		if ti == 1:
			seen_append = true
			var covered_raw3: Variant = rows_two[i].get("covered", {})
			t.check(covered_raw3 is Dictionary and (covered_raw3 as Dictionary).is_empty(), "追加槽没有被覆盖信息")
	t.check(seen_overwrite, "可暂时覆盖普通数字槽")
	t.check(seen_append, "未满时可追加空槽")
	t.eq(JSON.stringify(target_pct.to_dict()), target_pct_before, "覆盖预览不改目标原件")
	var target_edge: ItemInstance = _make(db, &"grand_magus_staff", [edge_roll])
	var edge_rows: Array[Dictionary] = Transfer.preview(source, target_edge, db, [], 1)
	var edge_overwrite: bool = false
	var edge_append: bool = false
	for i in range(edge_rows.size()):
		var ti2: int = int(edge_rows[i].get("target_index", -1))
		if ti2 == 0:
			edge_overwrite = true
		if ti2 == 1:
			edge_append = true
	t.eq(edge_overwrite, false, "复杂空间槽不能被普通数字词条覆盖")
	t.check(edge_append, "复杂槽保留时仍可追加数字空位")
	var target_flat_pct: ItemInstance = _make(db, &"grand_magus_staff", [flat_roll, pct_roll])
	var dup_rows: Array[Dictionary] = Transfer.preview(source, target_flat_pct, db, [], 1)
	var bad_dup_target: bool = false
	for i in range(dup_rows.size()):
		var ti3: int = int(dup_rows[i].get("target_index", -1))
		if ti3 != 0:
			bad_dup_target = true
	t.eq(bad_dup_target, false, "目标最终不允许重复词条")
	var edge_source: ItemInstance = _make(db, &"grand_magus_staff", [edge_roll])
	t.eq(Transfer.preview(edge_source, target, db, [], 1).size(), 0, "非普通数字词条不进入转移")
	var malformed_source: ItemInstance = ItemInstance.create(staff)
	malformed_source.state[ItemAffixes.KEY] = {"v": 999, "rolls": []}
	t.eq(Transfer.preview(malformed_source, target, db, [], 1).size(), 0, "畸形源词条整份拒绝")
	var malformed_target: ItemInstance = ItemInstance.create(staff)
	malformed_target.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "rolls": "bad"}
	t.eq(Transfer.preview(source, malformed_target, db, [], 1).size(), 0, "畸形目标词条整份拒绝")
	var bag_source: ItemInstance = _make(db, &"studded_satchel", [flat_roll])
	var bag_target: ItemInstance = _make(db, &"studded_satchel", [])
	t.eq(Transfer.preview(bag_source, target, db, [], 1).size(), 0, "包不能作为转移来源")
	t.eq(Transfer.preview(source, bag_target, db, [], 1).size(), 0, "包不能作为转移目标")
	var pct_source: ItemInstance = _make(db, &"grand_magus_staff", [pct_roll])
	var block_target: ItemInstance = _make(db, &"tower_shield", [])
	t.eq(Transfer.preview(pct_source, block_target, db, [], 1).size(), 0, "目标不兼容的比例词条被拒绝")
	var armor_flat_value: int = ItemAffixes.value_of(ItemAffixes.FLAT, db.get_def(&"chain_mail"))
	var armor_source: ItemInstance = _make(db, &"chain_mail", [{"id": "flat", "value": armor_flat_value}])
	var damage_target: ItemInstance = _make(db, &"scimitar", [])
	t.eq(Transfer.preview(armor_source, damage_target, db, [], 1).size(), 0, "跨主属性且数值不符的词条被真实词条限制拒绝")
	var scim_def: ItemDef = db.get_def(&"scimitar")
	var scim_span: Vector2i = ItemAffixes.slot_range(scim_def.rarity)
	if scim_span.y == 2:
		var scim_flat_value: int = ItemAffixes.value_of(ItemAffixes.FLAT, scim_def)
		var scim_pct_value: int = ItemAffixes.value_of(ItemAffixes.PCT, scim_def)
		var scim_edge_value: int = ItemAffixes.value_of(ItemAffixes.EDGE, scim_def)
		var full_target: ItemInstance = _make(db, &"scimitar", [
			{"id": "flat", "value": scim_flat_value},
			{"id": "edge", "value": scim_edge_value}
		])
		var scim_pct_source: ItemInstance = _make(db, &"scimitar", [{"id": "pct", "value": scim_pct_value}])
		var full_rows: Array[Dictionary] = Transfer.preview(scim_pct_source, full_target, db, [], 1)
		var over_limit: bool = false
		for i in range(full_rows.size()):
			if int(full_rows[i].get("target_index", -1)) == 2:
				over_limit = true
		t.eq(over_limit, false, "槽位已满时不能追加新词条")
		t.check(full_rows.size() > 0, "满槽时仍可覆盖普通槽")
	var comp: StringName = _find_component(db)
	t.check(comp != &"", "内容库存在纯 component 非 material 物品")
	if comp != &"":
		var product_list: Array = [comp, &"scimitar", comp]
		for rnk in [0, 1, 2, 3]:
			var part_rows: Array[Dictionary] = Transfer.preview(source, target, db, product_list, rnk)
			t.eq(part_rows.size(), 1, "有零件时仍只列合法选择")
			if part_rows.size() == 1:
				t.eq(int(part_rows[0].get("chance", -1)), rnk * 25, "物尽其用 %d 级概率正确" % rnk)
				var parts_raw: Variant = part_rows[0].get("parts", [])
				t.check(parts_raw is Array, "零件字段为数组")
				if parts_raw is Array:
					var got_parts: Array = parts_raw as Array
					t.eq(got_parts.size(), 2, "按份保留重复零件")
					if got_parts.size() == 2:
						t.eq(String(got_parts[0]), String(comp), "第一份零件保留")
						t.eq(String(got_parts[1]), String(comp), "第二份重复零件保留")
		var no_part_rows: Array[Dictionary] = Transfer.preview(source, target, db, [&"scimitar"], 3)
		if no_part_rows.size() == 1:
			t.eq(int(no_part_rows[0].get("chance", -1)), 0, "没有可保留零件时概率为零")
			var empty_parts_raw: Variant = no_part_rows[0].get("parts", [])
			t.check(empty_parts_raw is Array and (empty_parts_raw as Array).is_empty(), "没有零件时 parts 为空")
	t.eq(JSON.stringify(source.to_dict()), source_before, "全部预览后源装备原件不变")
	t.eq(JSON.stringify(target.to_dict()), target_before, "全部预览后空目标原件不变")
