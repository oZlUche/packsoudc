## 作者 11-28「制式券之类的道具不该占据仓库格子数」：券（`ticket` 标签）回了基地记张数，不进仓库 / 带回来的棋盘；
## 撤离带出来、保险箱里的都收；老档仓库里摆着的读档时收进张数；出发扣张数
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")


static func _ticket(db: ItemDatabase, id: StringName = &"ticket_standard") -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), 0)
	inst.uid = 1
	return inst


static func run_absorb(t: TestCase) -> void:
	t.begin("11-28 · 券不占仓库格子：撤离带出来的、保险箱里的券记张数，不进带回来的棋盘和仓库")
	var db := T110._db()
	var m := MetaState.new(GameFlow.load_meta_rules())
	var r := RunResult.new()
	r.outcome = &"extracted"
	r.run_id = "tk-1"
	var knife := ItemInstance.create(db.get_def(&"quenched_dagger"), 0)
	knife.uid = 2
	r.carried = [_ticket(db), knife] as Array[ItemInstance]
	var safe := _ticket(db, &"ticket_elite")
	safe.uid = 3
	r.safe_items = [safe] as Array[ItemInstance]
	var before := m.warehouse.item_count()
	var got := m.absorb(r)
	t.eq(m.ticket_count(&"ticket_standard"), 1, "带出来一张制式券")
	t.eq(m.ticket_count(&"ticket_elite"), 1, "保险箱里一张精锐券")
	t.eq(m.warehouse.item_count(), before, "仓库没多东西")
	var on_board := 0
	for inst in (m.board.items() if m.board != null else []):
		if (inst as ItemInstance).def.is_ticket():
			on_board += 1
	t.eq(on_board, 0, "带回来的棋盘上没有券")
	t.check(m.board != null and m.board.item_count() == 1, "别的照旧进带回来的棋盘")
	t.eq(int(got["items"]), 3, "结算照样算三件")
	t.check(m.codex_lit(&"ticket_standard"), "图鉴照样点亮")
	t.eq(m.ticket_ids(), [&"ticket_elite", &"ticket_standard"] as Array[StringName], "券夹列两种")


static func run_spend_and_save(t: TestCase) -> void:
	t.begin("11-28 · 券记张数：用一张少一张、没有用不了；存档读档张数不变；老档仓库里摆着的券读档时收进张数、腾出格子")
	var db := T110._db()
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.add_ticket(&"ticket_standard", 2)
	t.check(m.spend_ticket(&"ticket_standard"), "用一张")
	t.eq(m.ticket_count(&"ticket_standard"), 1, "剩一张")
	t.check(not m.spend_ticket(&"ticket_elite"), "没有精锐券用不了")
	var back := MetaState.from_dict(m.to_dict(), db, GameFlow.load_meta_rules())
	t.eq(back.ticket_count(&"ticket_standard"), 1, "存档读档还是一张")
	# 老档：券摆在仓库格子里
	var old := MetaState.new(GameFlow.load_meta_rules())
	var tk := _ticket(db)
	tk.uid = old.allocate_uid()
	t.check(old.warehouse.try_add(tk, true), "老档：仓库里摆着一张")
	var d := old.to_dict()
	d.erase("tickets")
	var mig := MetaState.from_dict(d, db, GameFlow.load_meta_rules())
	t.eq(mig.ticket_count(&"ticket_standard"), 1, "读档收进张数")
	t.check(not mig.warehouse.items().any(func(i) -> bool: return (i as ItemInstance).def.is_ticket()), "仓库里不再摆券")
	t.check(mig.grant([db.get_def(&"ticket_elite")]) == 1 and mig.ticket_count(&"ticket_elite") == 1, "发券（grant）也记张数")


static func frame_wallet(t: TestCase, root: Window) -> void:
	t.begin("11-28 · 基地仓库页的券夹：有券才露，每种一组「小图 ×张数」、低档在前；仓库格子里没有券")
	var W178 = load("res://tests/ui/test_base_warehouse_178.gd")
	var f: GameFlow = W178._flow()
	var s = W178._screen(f, root)
	s.show_tab("warehouse")
	var tools: WarehouseTools = s.warehouse_tools()
	t.check(not tools.ticket_plate.visible, "没券：券夹不露")
	f.meta.add_ticket(&"ticket_elite", 1)
	f.meta.add_ticket(&"ticket_standard", 2)
	tools.refresh()
	t.check(tools.ticket_plate.visible, "有券：券夹露出来")
	t.eq(tools.ticket_counts(), {&"ticket_standard": 2, &"ticket_elite": 1}, "两种券的张数")
	t.eq(String(tools.ticket_row.get_child(0).name), "Ticket_ticket_standard", "制式在前")
	t.eq(f.meta.warehouse.item_count(), 0, "仓库格子里没有券")
	W178._cleanup()


static func run_run_tickets(t: TestCase) -> void:
	t.begin("11-28 确认台 152 选 B · 局内得的券记在结算里，撤离、战败都进券夹")
	for extracted in [true, false]:
		var m := MetaState.new(GameFlow.load_meta_rules())
		var r := RunResult.new()
		r.outcome = &"extracted" if extracted else &"defeated"
		r.tickets = {"ticket_standard": 1}
		m.absorb(r)
		t.eq(m.ticket_count(&"ticket_standard"), 1, "%s：券夹多一张" % ("撤离" if extracted else "战败"))
