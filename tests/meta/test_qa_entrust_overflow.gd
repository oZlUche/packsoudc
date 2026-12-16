## QA-Entrust-Overflow：结算时仓库和带回棋盘都满，已托付（保险箱）的实物不能丢 ——
## 先仓库临时加页，加页也放不下才进待入库；存读一次、腾位后只领一次；撤离与战败都一样；带回棋盘那条路同样兜底
extends RefCounted

const M := preload("res://tests/meta/test_meta_grid.gd")


static func _flint_full(m: MetaState, c: TestSupport.Content) -> int:
	var n := 0
	while true:
		var f := ItemInstance.create(c.items.get_def(&"flint"), 0)
		f.uid = m.allocate_uid()
		if not m.warehouse.try_add(f, false):
			break
		n += 1
	return n


static func _result(extracted: bool, safe: Array, carried: Array = []) -> RunResult:
	var r := RunResult.new()
	r.outcome = &"extracted" if extracted else &"defeated"
	r.board_size = Vector2i(1, 1)
	for i in safe:
		r.safe_items.append(i)
	for i in carried:
		r.carried.append(i)
	return r


## 这个定义在局外各处一共几件（仓库各页、带回棋盘、包架、待入库）
static func _count(m: MetaState, id: StringName) -> int:
	var n := 0
	var lists: Array = [m.warehouse.items(), m.reward_pending]
	if m.board != null:
		lists.append(m.board.items())
	for arr in lists:
		for raw in arr:
			if (raw as ItemInstance).def.id == id:
				n += 1
	return n


static func run_safe_overflow(t: TestCase) -> void:
	t.begin("QA-Entrust-Overflow：仓库、带回棋盘都满时托付物不丢（撤离 / 战败），存读后仍一份")
	var c := M._content()
	for extracted in [true, false]:
		var tag := "撤离" if extracted else "战败"
		var m := MetaState.new(M._tiny_rules(Vector2i(3, 3)))
		var filled := _flint_full(m, c)
		t.check(filled > 0 and not m.warehouse.try_add(ItemInstance.create(c.items.get_def(&"flint"), 0), false), "%s：仓库满了（%d 块燧石）" % [tag, filled])
		m.board = GridInventory.new(Vector2i(1, 1), MetaState.BOARD_ID, false)
		var stone := ItemInstance.create(c.items.get_def(&"flint"), 0)
		stone.uid = m.allocate_uid()
		t.check(m.board.try_add(stone), "%s：带回棋盘也满" % tag)
		var sword := ItemInstance.create(c.items.get_def(&"shortsword"), 0)
		sword.state["probe"] = 7     # 原样跟着走的状态
		var got := m.absorb(_result(extracted, [sword]))
		t.eq(_count(m, &"shortsword"), 1, "%s：托付的短剑恰好一份" % tag)
		t.eq([int(got["safe"]), m.codex_count(&"shortsword")], [1, 1], "%s：入账、图鉴各一次" % tag)
		var back := MetaState.from_dict(m.to_dict(), c.items, M._tiny_rules(Vector2i(3, 3)))
		t.eq(_count(back, &"shortsword"), 1, "%s：存读后还是一份" % tag)
		var found: Array = (back.warehouse.items() + back.reward_pending).filter(func(i): return (i as ItemInstance).def.id == &"shortsword")
		t.eq(int((found[0] as ItemInstance).state.get("probe", 0)) if not found.is_empty() else 0, 7, "%s：原状态跟着" % tag)


static func run_pending_when_no_room(t: TestCase) -> void:
	t.begin("QA-Entrust-Overflow：加页也放不下 → 进待入库；腾位前领不出、腾位后只领一次；存读不复制")
	var c := M._content()
	var m := MetaState.new(M._tiny_rules(Vector2i(1, 1)))     # 1×1 的页放不下短剑，临时加页也没用
	m.board = GridInventory.new(Vector2i(1, 1), MetaState.BOARD_ID, false)
	var stone := ItemInstance.create(c.items.get_def(&"flint"), 0)
	stone.uid = m.allocate_uid()
	t.check(m.board.try_add(stone), "带回棋盘满")
	var sword := ItemInstance.create(c.items.get_def(&"shortsword"), 0)
	var got := m.absorb(_result(true, [sword]))
	t.eq([m.reward_pending.size(), int(got.get("pending", 0)), _count(m, &"shortsword")], [1, 1, 1], "进待入库一份")
	t.eq(m.store_pending(), 0, "还放不下：领不出，也不丢")
	t.eq(_count(m, &"shortsword"), 1, "仍一份")
	var back := MetaState.from_dict(m.to_dict(), c.items, M._tiny_rules(Vector2i(1, 1)))
	t.eq(back.reward_pending.size(), 1, "存读后待入库还在一份")
	back.warehouse = Warehouse.new(Vector2i(6, 6))     # 腾出地方（换成大仓库）
	t.eq([back.store_pending(), back.store_pending(), _count(back, &"shortsword"), back.reward_pending.size()], [1, 0, 1, 0], "腾位后领一次，再领没有，仍一份")


static func run_carried_overflow(t: TestCase) -> void:
	t.begin("QA-Entrust-Overflow：带回棋盘那条路放不下（加页也不行）也进待入库，不丢")
	var c := M._content()
	var m := MetaState.new(M._tiny_rules(Vector2i(1, 1)))
	var sword := ItemInstance.create(c.items.get_def(&"shortsword"), 0)
	sword.origin = Vector2i(0, 0)
	var got := m.absorb(_result(true, [], [sword]))
	t.eq([_count(m, &"shortsword"), int(got["items"])], [1, 1], "带回的短剑一份（棋盘 1×1 放不下 → 待入库）")
