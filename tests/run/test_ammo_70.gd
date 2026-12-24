extends RefCounted

const Scrap = preload("res://core/run/scrap_ammo.gd")
const Bundle = preload("res://core/run/scavenger_bundle.gd")
const TestBundle = preload("res://tests/run/test_bundle_63.gd")


class FakeBagBoard:
	extends GridInventory

	var owners: Dictionary = {}

	func _init() -> void:
		super(Vector2i(10, 10), 1, false)

	func bag_of(uid: int) -> int:
		return int(owners.get(uid, -2147483648))


static func _material(items: ItemDatabase) -> ItemDef:
	var rules := TestBundle._rules()
	for id in ShopSession.candidates(rules, items):
		var def := items.get_def(id)
		if def == null or def.rarity > 1:
			continue
		if Scrap.accepts(def):
			return def
	return null


static func _material_by_cells(items: ItemDatabase, count: int, max_rarity: int) -> ItemDef:
	var rules := TestBundle._rules()
	for id in ShopSession.candidates(rules, items):
		var def := items.get_def(id)
		if def == null or def.rarity > max_rarity:
			continue
		if not Scrap.accepts(def):
			continue
		var inst := ItemInstance.create(def)
		if inst != null and inst.cells().size() == count:
			return def
	return null


static func _grant_roles(run: RunState) -> void:
	var lv := LevelModule.new()
	run.modules[LevelModule.ID] = lv
	lv.taken = {"card_scavenger_launcher": 1, "card_scavenger_pressure": 1}


static func _has_uid(board: GridInventory, uid: int) -> bool:
	for value in board.items():
		if value is ItemInstance and (value as ItemInstance).uid == uid:
			return true
	return false


static func _members(it: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	var raw = it.state.get("bundle_members", [])
	if raw is Array:
		for value in raw:
			out.append(int(value))
	return out


static func _members_are(it: ItemInstance, expected: Array) -> bool:
	var got := _members(it)
	if got.size() != expected.size():
		return false
	for i in expected.size():
		if got[i] != int(expected[i]):
			return false
	return true


static func _set_launcher(spec: CombatantSpec, data: Dictionary) -> void:
	ScavengerBattle.of(spec).launcher = data


static func _launcher_of(spec: CombatantSpec) -> Dictionary:
	return ScavengerBattle.loaded(spec)


static func _case(def: ItemDef, t: TestCase) -> Dictionary:
	var board := GridInventory.new(Vector2i(10, 10), 1, false)
	var run := RunState.new()
	run.character_id = &"scavenger"
	run.board = board
	var a := ItemInstance.create(def)
	var b := ItemInstance.create(def)
	var c := ItemInstance.create(def)
	t.check(board.try_add(a, true), "实际打捆 A 上盘")
	t.check(board.try_add(b, true), "实际打捆 B 上盘")
	t.check(board.try_add(c, true), "实际打捆 C 上盘")
	t.check(Bundle.join(run, a, board, b, board), "A 并入 B")
	t.check(Bundle.join(run, b, board, c, board), "AB 并入 C")
	var unrelated := ItemInstance.create(def)
	t.check(board.try_add(unrelated, true), "无关物品上盘")
	var members := _members(c)
	t.eq(members.size(), 2, "主件外还有两件实物")
	var units: Array[int] = []
	for uid in members:
		units.append(uid)
	units.append(c.uid)
	var spec := CombatantSpec.new()
	_set_launcher(spec, {"mode": "normal", "ammo": [{"uid": c.uid, "units": units.duplicate(), "damage": 24}]})
	return {"run": run, "board": board, "main": c, "spec": spec, "units": units, "unrelated": unrelated.uid}


static func _check_compile_loading(items: ItemDatabase, def: ItemDef, t: TestCase) -> void:
	var launcher_def := items.get_def(&"scrap_launcher")
	t.check(launcher_def != null, "存在废料投射包定义")
	if launcher_def == null:
		return
	var run := RunState.new()
	run.character_id = &"scavenger"
	var work_board := GridInventory.new(Vector2i(10, 10), 1, false)
	run.board = work_board
	var member_item := ItemInstance.create(def)
	var main_item := ItemInstance.create(def)
	var single_item := ItemInstance.create(def)
	var outside_item := ItemInstance.create(def)
	t.check(work_board.try_add(member_item, true), "装填回归：成员上盘")
	t.check(work_board.try_add(main_item, true), "装填回归：主件上盘")
	t.check(work_board.try_add(single_item, true), "装填回归：单件上盘")
	t.check(work_board.try_add(outside_item, true), "装填回归：包外件上盘")
	t.check(Bundle.join(run, member_item, work_board, main_item, work_board), "装填回归：第一摞打成两件")
	var board := FakeBagBoard.new()
	run.board = board
	var launcher := ItemInstance.create(launcher_def)
	t.check(board.try_add(launcher, true), "装填回归：投射包上盘")
	t.check(board.try_add(main_item, true), "装填回归：第一摞入盘")
	t.check(board.try_add(single_item, true), "装填回归：第二摞入盘")
	t.check(board.try_add(outside_item, true), "装填回归：包外件入盘")
	board.owners[main_item.uid] = launcher.uid
	board.owners[single_item.uid] = launcher.uid
	_grant_roles(run)
	var spec := CombatantSpec.new()
	Scrap.compile(run, spec)
	var data: Dictionary = ScavengerBattle.loaded(spec)
	t.check(not data.is_empty(), "装填回归：正式编译生成 launcher")
	t.eq(String(data.get("mode", "")), "normal", "装填回归：模式为 normal")
	var raw_ammo = data.get("ammo", [])
	t.check(raw_ammo is Array, "装填回归：ammo 为数组")
	if not (raw_ammo is Array):
		return
	var ammo: Array = raw_ammo
	t.eq(ammo.size(), 2, "装填回归：两摞应编译为 2 个 ammo")
	var main_entry: Dictionary = {}
	var single_entry: Dictionary = {}
	var outside_seen := false
	for value in ammo:
		if not (value is Dictionary):
			continue
		var entry := value as Dictionary
		var entry_uid := int(entry.get("uid", 0))
		if entry_uid == main_item.uid:
			main_entry = entry
		elif entry_uid == single_item.uid:
			single_entry = entry
		elif entry_uid == outside_item.uid:
			outside_seen = true
	t.check(not main_entry.is_empty(), "装填回归：第一摞主件出现在 ammo")
	t.check(not single_entry.is_empty(), "装填回归：第二摞出现在 ammo")
	t.check(not outside_seen, "装填回归：未完整在投射包内的材料不计入")
	if not main_entry.is_empty():
		var main_units_value = main_entry.get("units", [])
		t.check(main_units_value is Array, "第一摞 units 为数组")
		if main_units_value is Array:
			var main_units: Array = main_units_value
			t.eq(main_units.size(), 2, "第一摞含两件")
			if main_units.size() == 2:
				t.eq(int(main_units[0]), member_item.uid, "第一摞先记成员")
				t.eq(int(main_units[1]), main_item.uid, "第一摞主件最后")
		t.eq(int(main_entry.get("damage", 0)), 276000, "第一摞定点伤害")
	if not single_entry.is_empty():
		var single_units_value = single_entry.get("units", [])
		t.check(single_units_value is Array, "第二摞 units 为数组")
		if single_units_value is Array:
			var single_units: Array = single_units_value
			t.eq(single_units.size(), 1, "第二摞含一件")
			if single_units.size() == 1:
				t.eq(int(single_units[0]), single_item.uid, "单件即主件")
		t.eq(int(single_entry.get("damage", 0)), 276000, "单件定点伤害")


static func run_card(t: TestCase) -> void:
	t.begin("07M03 废料投射 · 加压编译、实际打捆核销、原子失败与余件顺序")
	var items := ItemDatabase.new()
	items.load_dir()
	var def := _material(items)
	t.check(def != null, "存在可装入投射包的合格材料")
	if def == null:
		return
	t.check(Scrap.accepts(def), "材料可装入投射包")
	t.check(not Scrap.accepts(null), "空定义不可装入")
	var component: ItemDef = null
	for id in ShopSession.candidates(TestBundle._rules(), items):
		var candidate := items.get_def(id)
		if candidate != null and candidate.has_tag(&"component"):
			component = candidate
			break
	if component != null:
		t.check(not Scrap.accepts(component), "零件即使兼材料也拒收")
	var three_def := _material_by_cells(items, 3, 0)
	t.check(three_def != null, "存在白色三格可投射材料")
	if three_def != null:
		var three_item := ItemInstance.create(three_def)
		t.eq(Scrap._damage(three_item, 1), 276000, "白色三格 pressure=1 单发 27.6 定点为 276000")
		_check_compile_loading(items, three_def, t)

	var no_card := _case(def, t)
	var empty_spec := CombatantSpec.new()
	Scrap.compile(no_card.run, empty_spec)
	t.check(_launcher_of(empty_spec).is_empty(), "无卡编译为空字典")

	var partial := _case(def, t)
	var units: Array = partial.units
	var main: ItemInstance = partial.main
	var board: GridInventory = partial.board
	var empty_fired: Array[int] = []
	t.check(Scrap.settle(partial.run, partial.spec, empty_fired), "无消耗返回 true")
	t.check(_members_are(main, [units[0], units[1]]), "无消耗不改余摞")
	var wrong_batch: Array[int] = [int(units[0]), -123456]
	t.check(not Scrap.settle(partial.run, partial.spec, wrong_batch), "批次含错 UID 返回 false")
	t.check(_members_are(main, [units[0], units[1]]), "错 UID 整批不动")
	var one: Array[int] = [int(units[0])]
	t.check(Scrap.settle(partial.run, partial.spec, one), "核销第一件实物")
	t.check(_has_uid(board, main.uid), "余摞保留主件 UID")
	t.check(_members_are(main, [units[1]]), "余件保持原顺序")
	t.eq(main.stack_count(), 2, "余摞主件加一件成员")
	t.check(_has_uid(board, int(partial.unrelated)), "无关物品不被删除")
	t.check(not Scrap.settle(partial.run, partial.spec, one), "同一批重复结算返回 false")
	t.check(_members_are(main, [units[1]]), "重复结算不重复扣")
	var out_of_order: Array[int] = [int(units[1])]
	t.check(not Scrap.settle(partial.run, partial.spec, out_of_order), "跳过前件返回 false")
	t.check(_members_are(main, [units[1]]), "乱序失败不改余摞")

	var leave_main := _case(def, t)
	var leave_units: Array = leave_main.units
	var leave_main_item: ItemInstance = leave_main.main
	var members_only: Array[int] = [int(leave_units[0]), int(leave_units[1])]
	t.check(Scrap.settle(leave_main.run, leave_main.spec, members_only), "只消耗全部成员")
	t.check(_has_uid(leave_main.board, leave_main_item.uid), "主件 UID 留到最后")
	t.check(_members(leave_main_item).is_empty(), "成员耗尽不留余件")
	t.check(not leave_main_item.state.has("bundle_members"), "残留成员键清除")
	t.eq(leave_main_item.stack_count(), 1, "主件恢复单件")

	var full := _case(def, t)
	var full_units: Array = full.units
	var full_main: ItemInstance = full.main
	var all_fired: Array[int] = [int(full_units[0]), int(full_units[1]), int(full_units[2])]
	t.check(Scrap.settle(full.run, full.spec, all_fired), "主件作为末件核销")
	t.check(not _has_uid(full.board, full_main.uid), "整摞耗尽后删除主件")
	t.check(_has_uid(full.board, int(full.unrelated)), "整摞核销不动无关物品")
	t.check(not Scrap.settle(full.run, full.spec, all_fired), "整摞重复结算返回 false")
	t.check(_has_uid(full.board, int(full.unrelated)), "重复整摞结算不再改盘")
