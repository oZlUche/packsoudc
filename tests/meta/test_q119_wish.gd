extends RefCounted

const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const N := preload("res://tests/ui/test_node_screens.gd")
const S := preload("res://tests/run/flow_support.gd")
const ROPE := &"rope_coil"
const SHIELD := &"steel_round_shield"


static func _open(f: GameFlow) -> void:
	f.tech_defs = GameFlow.load_techs()
	f.meta.tech_levels = {"bargain":1, "warehouse":1, "safe_box":1, "pack":1, "market":3, "smithy":0}
	f.derive_techs()
	f.meta.funds = 100000
	f.ensure_market()


static func _row(f: GameFlow) -> Dictionary:
	return MarketWishes.plan(f.meta, f.market(), f.items)[0]


static func frame_wish(t: TestCase, root: Window) -> void:
	t.begin("Q119 集市心愿 · 实际菜单、入库、成交、存档回滚")
	var f := W._flow()
	_open(f)
	var m := f.meta
	var def := f.items.get_def(ROPE)
	m.grant([def])
	m.board = GridInventory.new(Vector2i(8, 8), MetaState.BOARD_ID, false)
	var inst := ItemInstance.create(def)
	inst.uid = m.allocate_uid()
	m.board.try_add(inst, true)
	var s := W._screen(f, root)
	s.show_tab("market")
	var p = s.market_panel()
	p.show_stall(&"goods")
	m.tracked_tech = &"scouting"
	var tracked: Dictionary = p.tracked_ids()
	var acts: Array = p.stall_view().actions_for.call(ROPE)
	t.eq(acts[1].id, &"wish", "货物菜单保留购买并追加心愿")
	acts[1].run.call()
	for i in 2:
		p.wish_list.rows.get_child(0).get_child(3).pressed.emit()
	t.check(m.tracked_tech == &"scouting" and p.tracked_ids() == tracked, "不改科技追踪")
	var r := _row(f)
	t.check(r.target == 3 and r.held.stored == 1 and r.held.returning == 1 and r.need == 1, "仓一盘一")
	var before := m.to_dict().duplicate(true)
	var next := ItemInstance._next_uid
	for i in 5:
		p._refresh_wishes()
	t.eq(ItemInstance._next_uid, next, "不分配编号")
	t.eq(m.to_dict(), before, "全部持久状态不动")
	f.store_all()
	r = _row(f)
	t.check(r.held.stored == 2 and r.need == 1 and r.offer.qty == 1, "收好缺口不变")
	var funds := m.funds
	t.eq(p.buy_listed_n(ROPE, 1), 1, "原入口买一件")
	t.eq(funds - m.funds, r.offer.cost, "实付等于报价")
	t.check(_row(f).held.stored == 3 and _row(f).need == 0, "已备齐")
	print("Q119 rope 1+1 -> 2+0 -> 3+0, debit=", funds - m.funds, " quote=", r.offer.cost)
	t.eq(MetaSave.read(f.items, W.META).market_wishes, {"rope_coil":3}, "读档")
	f.newer_slot = 1
	t.check(not p.set_wish(ROPE, 2), "只读档")
	f.newer_slot = 0
	f.meta_path = "user://q119_missing_dir/slot.json"
	t.check(not p.set_wish(ROPE, 0) and m.market_wishes.get("rope_coil") == 3, "写入失败恢复")
	f.meta_path = W.META
	p.show_stall(&"armor")
	t.check(p.set_wish(SHIELD, 2), "盾牌入口")
	p.show_stall(&"loose")
	before = m.to_dict().duplicate(true)
	p.wish_list.rows.get_child(1).get_child(4).pressed.emit()
	t.check(not m.market_wishes.has(String(SHIELD)), "切摊后移除")
	before.market_wishes.erase(String(SHIELD))
	t.eq(m.to_dict(), before, "撤销不动资产")
	s.free()
	W._cleanup()


static func run_quotes(t: TestCase) -> void:
	t.begin("Q119 盾牌 · 归属和独立报价")
	var f := W._flow()
	_open(f)
	var m := f.meta
	var d := f.items.get_def(SHIELD)
	t.check(MetaState.from_dict(m.to_dict(), f.items).market_wishes.is_empty(), "旧档")
	m.market_wishes = {"steel_round_shield":5}
	t.check(W._flow().meta.market_wishes.is_empty(), "另一档独立")
	m.grant([d, d, f.items.get_def(&"round_shield")])
	m.warehouse.items()[0].set_locked(true)
	m.toggle_favorite(SHIELD)
	t.eq(_row(f).need, 3, "锁定收藏照计，异款不计")
	m.funds = 0
	t.check(_row(f).offer.funds and _row(f).offer.qty == 0, "缺钱")
	var pending := ItemInstance.create(d)
	pending.uid = m.allocate_uid()
	m.reward_pending.append(pending)
	t.check(_row(f).held.pending == 1 and _row(f).offer.is_empty(), "先领取")
	pending.uid = m.warehouse.items()[2].uid
	t.check(_row(f).held.uncertain and _row(f).offer.is_empty(), "跨种重复编号")
	m.reward_pending.clear()
	m.funds = 10000
	m.warehouse = Warehouse.new(Vector2i.ONE)
	t.check(_row(f).offer.space and _row(f).offer.qty == 0, "无连续空间")
	m.warehouse = Warehouse.new()
	m.market_stock = [{"id":String(SHIELD)}, {"id":String(SHIELD), "sold":true}]
	var q := MarketWishes.quote(m, f.market(), f.items, SHIELD, 3, {})
	t.check(q.qty == 1 and q.short and q.stalls == [Market.LOOSE], "散货只计未售格")
	m.market_stock[0].sold = true
	t.check(MarketWishes.quote(m, f.market(), f.items, SHIELD, 3, {}).stalls.is_empty(), "售罄")
	m.market_stock[0] = {"id":"round_shield"}
	t.check(MarketWishes.quote(m, f.market(), f.items, SHIELD, 3, {}).qty == 0, "换货不沿用旧报价")
	m.facility_levels[Market.ID] = 0
	t.check(MarketWishes.plan(m, f.market(), f.items).is_empty(), "未开放")


static func frame_return(t: TestCase, root: Window) -> void:
	t.begin("Q119 两次出征回营")
	var c := N._content()
	var f := S.flow(c, "q119wish")
	_open(f)
	for i in 2:
		var run := f.begin(c.chapter, N._kit(c), 5)
		f.pick_spawn(run.map.entry_ids[0])
		var near := MapNavigator.nearest_of_type(run.map, run.travel.current_id, &"extract")
		t.check(S.walk_to(f, int(near.id), GameFlow.Screen.EVENT) and f.extract(), "抵达撤离点回营")
		f.store_all()
		f.finish_result()
		print("Q119 return ", i + 1, " wishes=", f.meta.market_wishes, " stored=", MarketWishes.holdings(f.meta, ROPE).stored, " coins=", f.meta.funds)
		if i == 0:
			t.check(f.meta.market_wishes.is_empty(), "未标记直接出征")
		var s := W._screen(f, root)
		s.show_tab("market")
		var p = s.market_panel()
		if i == 0:
			p.show_stall(&"goods")
			t.check(p.set_wish(ROPE, 3), "首次回营标记")
			t.eq(p.buy_listed_n(ROPE, 1), 1, "手动购入后再出征")
		else:
			t.check(p.wish_list.visible and _row(f).target == 3 and _row(f).need == 2, "次回营显示实际缺口")
			t.eq(MetaSave.read(f.items, f.meta_path).market_wishes, {"rope_coil":3}, "回营落盘")
		s.free()
	S.cleanup("q119wish")
