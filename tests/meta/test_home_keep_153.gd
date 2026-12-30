## CHK-1225-153 到 155：战败送回、食堂和酒桶读档、包架的锁，都不丢
extends RefCounted

const M := preload("res://tests/meta/test_meta_grid.gd")
const Q := preload("res://tests/meta/test_qa_entrust_overflow.gd")


static func run_defeat(t: TestCase) -> void:
	t.begin("CHK-1225-153 · 仓库、带回棋盘都满，战败送回的不丢")
	var c := M._content()
	var m := MetaState.new(M._tiny_rules(Vector2i(3, 3)))
	Q._flint_full(m, c)
	m.board = GridInventory.new(Vector2i(1, 1), MetaState.BOARD_ID, false)
	var stone := ItemInstance.create(c.items.get_def(&"flint"))
	stone.uid = m.allocate_uid()
	m.board.try_add(stone)
	var r := Q._result(false, [])
	r.sacrifice_items.append(ItemInstance.create(c.items.get_def(&"shortsword")))
	var got := m.absorb(r)
	t.eq([Q._count(m, &"shortsword"), int(got["kept"])], [1, 1], "短剑还在，记了一件")


static func run_canteen(t: TestCase) -> void:
	t.begin("CHK-1225-154 · 食材仓库、锅、酒桶原位放不下的找别的地方放")
	var c := M._content()
	var m := MetaState.new(M._tiny_rules(Vector2i(3, 3)))
	var food: ItemDef = null
	for id in c.items.ids():
		var one := c.items.get_def(id)
		if food == null and Canteen.is_ingredient(one) and one.cell_count() == 2:
			food = one
	var drink: ItemDef = null
	for id in c.items.ids():
		if drink == null and BrewBarrel.accepts(c.items.get_def(id)):
			drink = c.items.get_def(id)
	for pair in [[m.canteen.store, food], [m.canteen.pot, food], [m.canteen.barrel.grid, drink]]:
		var it := ItemInstance.create(pair[1])
		it.uid = m.allocate_uid()
		t.check((pair[0] as GridInventory).try_add(it, true), "先放一件")
	var d := m.to_dict()
	var uid := 500
	for g: Dictionary in [d["canteen"]["store"], d["canteen"]["pot"], d["canteen"]["barrel"]["grid"]]:
		var twin: Dictionary = (g["items"][0] as Dictionary).duplicate(true)     # 同一格再来一件 = 占格改大了
		twin["uid"] = uid
		uid += 1
		(g["items"] as Array).append(twin)
	var rep := SaveReport.new()
	var b := MetaState.from_dict(d, c.items, M._tiny_rules(Vector2i(3, 3)), [], rep)
	var uids := {}
	for it: ItemInstance in b.canteen.store.items() + b.canteen.pot.items() + b.canteen.barrel.grid.items() + b.warehouse.items() + b.reward_pending:
		uids[it.uid] = true
	t.eq(uids.size(), 6, "六件都在，编号不重")
	t.eq(rep.rehomed.size(), 3, "挪了地方的都写进报告")
	t.check(b.allocate_uid() > 502, "新编号不撞")


static func run_lock(t: TestCase) -> void:
	t.begin("CHK-1225-155 · 包架上锁着的包，读档还锁着")
	var c := M._content()
	var m := MetaState.new(M._tiny_rules(Vector2i(3, 3)))
	for i in 2:
		var bag := ItemInstance.create(c.items.get_def(&"bag_leather"))
		bag.uid = m.allocate_uid()
		bag.set_locked(i == 0)
		t.check(m.rack.insert(bag), "收进包架")
	var b := MetaState.from_dict(m.to_dict(), c.items, M._tiny_rules(Vector2i(3, 3)))
	t.eq(b.rack.items().map(func(i: ItemInstance) -> bool: return i.is_locked_by_player()), [true, false], "一只锁着、一只没锁")
	t.eq(b.sell_bag(b.rack.items()[0].uid), -1, "锁着的卖不掉")
	b.rack.items()[0].set_locked(false)
	t.check(not b.to_dict().has("bag_locks"), "没锁：不写键")
