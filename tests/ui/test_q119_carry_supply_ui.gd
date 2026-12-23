extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const Q := preload("res://tests/meta/test_q119_wish.gd")
const ROPE := &"rope_coil"
const ROUNDS_RUN := "user://test_q119_rounds_run.json"
const SHIELD := &"steel_round_shield"


static func _load(s: Variant, t: TestCase) -> bool:
	s.set_run_seed(5)
	s.pick_spawn(s.preview().entry_ids()[0])
	if not Support.depart(s):
		t.check(false, "正式出发")
		return false
	return true


static func _exit(game: Variant, f: GameFlow, t: TestCase) -> bool:
	Support.skip_opening_pick(game.base(), f.run)
	for id: int in f.run.map.node_ids():
		var node: MapNode = f.run.map.get_node(id)
		if NodeEvents.effective_type(node) == &"extract" and PaidExtracts.fee_of(node) == 0:
			f.run.travel.start_at(f.run.map.neighbors(id)[0])
			if f.step_to(id) and f.extract():
				return true
			break
	t.check(false, "走到免费出口并撤离")
	return false


static func _row(plan: Dictionary, id: StringName) -> Dictionary:
	var rows: Array = plan.get("rows", []) as Array
	for raw: Variant in rows:
		var row: Dictionary = raw as Dictionary
		if StringName(String(row.get("id", ""))) == id:
			return row
	return {}


static func _count_warehouse(m: MetaState, id: StringName) -> int:
	var n: int = 0
	for raw: Variant in m.warehouse.items():
		var inst: ItemInstance = raw as ItemInstance
		if inst != null and inst.def != null and inst.def.id == id:
			n += 1
	return n


static func _first_uid(m: MetaState, id: StringName) -> int:
	for raw: Variant in m.warehouse.items():
		var inst: ItemInstance = raw as ItemInstance
		if inst != null and inst.def != null and inst.def.id == id:
			return inst.uid
	return -1


static func _all_uids(m: MetaState, id: StringName) -> Array[int]:
	var out: Array[int] = []
	for raw: Variant in m.warehouse.items():
		var inst: ItemInstance = raw as ItemInstance
		if inst != null and inst.def != null and inst.def.id == id and inst.uid > 0:
			out.append(inst.uid)
	return out


static func _current_board(game: Variant) -> ExpeditionBoard:
	var ms: Variant = game.base()
	if ms == null:
		return null
	return ms.expedition_board() as ExpeditionBoard


static func _clickable(btn: Button) -> bool:
	return btn != null and btn.is_inside_tree() and btn.is_visible_in_tree() and not btn.disabled and btn.mouse_filter != Control.MOUSE_FILTER_IGNORE


static func frame_carry_supply(t: TestCase, root: Window) -> void:
	t.begin("Q119 正式补给 · 无心愿手买带出、真实缺口、返回与不买换轮")
	var game: Variant = Fixture._game(root, "q119carry", false)
	var f: GameFlow = game.flow
	Q._open(f)
	f.meta.commissions.grants["market"] = true
	var m: MetaState = f.meta
	var s: Variant = game.base()
	var chapters: Array = s._chapters as Array
	for i: int in chapters.size():
		var chapter: ChapterDef = chapters[i] as ChapterDef
		if chapter.id == &"free_mode":
			s.choose_chapter(i)
	for raw: Variant in m.warehouse.items().duplicate():
		var old: ItemInstance = raw as ItemInstance
		if old.def != null and (old.def.id == ROPE or old.def.id == SHIELD):
			m.warehouse.remove(old.uid)
	var rope_def: ItemDef = f.items.get_def(ROPE)
	var shield_def: ItemDef = f.items.get_def(SHIELD)
	m.grant([rope_def, rope_def, shield_def])
	var initial_ropes: Array[int] = _all_uids(m, ROPE)
	var initial_shields: Array[int] = _all_uids(m, SHIELD)
	t.eq(initial_ropes.size(), 2, "两卷同款可携带")
	t.eq(initial_shields.size(), 1, "钢圆盾可携带")
	s.show_page(1)
	for uid: int in initial_ropes:
		t.check(s.carry_in(uid), "手动带入麻绳卷")
	t.check(s.carry_in(int(initial_shields[0])), "手动带入钢圆盾")
	s.show_page(2)
	if not _load(s, t) or not _exit(game, f, t):
		game.free()
		Support.cleanup("q119carry")
		return
	t.eq(m.last_carry.size(), 3, "正式出发记录实际携带三件")
	f.finish_result()
	f.store_all()
	t.eq(_count_warehouse(m, ROPE), 2, "两卷回营入仓")
	t.eq(_count_warehouse(m, SHIELD), 1, "盾牌回营入仓")
	m.funds = maxi(m.funds, 10000)
	var stored_ropes: Array[int] = _all_uids(m, ROPE)
	t.eq(stored_ropes.size(), 2, "回营后两卷有真实编号")
	var first_sell_uid: int = stored_ropes[0]
	t.check(f.sell_item(first_sell_uid) > 0, "回营手动处置形成真实缺口")
	m.changed.emit()
	t.eq(_count_warehouse(m, ROPE), 1, "只剩一卷触发本次净缺口")
	t.check(m.market_wishes.is_empty(), "本次补给不依赖长期心愿")
	game.base().show_tab("expedition")
	var stock_before := m.market_stock.duplicate(true)
	var seed_before := m.market_seed
	var serial_before := m._next_uid
	var preview_before := ItemInstance._next_uid
	var board: ExpeditionBoard = _current_board(game)
	t.check(board != null, "回营初建出征页")
	if board == null:
		game.free()
		Support.cleanup("q119carry")
		return
	t.check(board.supply_btn != null and _clickable(board.supply_btn), "初建与资产变化后重建查看补给入口")
	var valid_row: Dictionary = m.history[0].duplicate(true)
	var chapter_before := f.chapter_of(&"free_mode")
	var allowed_before := chapter_before.allow_carry_in
	chapter_before.allow_carry_in = false
	t.check(not board.can_offer_carry_supply(), "当前章节已禁带时不推荐补货")
	chapter_before.allow_carry_in = allowed_before
	var bad: Dictionary = valid_row.duplicate(true)
	bad.erase("scale")
	m.history[0] = bad
	board.refresh_supply_entry()
	t.check(not board.can_offer_carry_supply() and board.supply_btn == null, "缺规模字段不提供补给")
	bad = valid_row.duplicate(true)
	bad["character"] = "missing_character_q119"
	m.history[0] = bad
	board.refresh_supply_entry()
	t.check(not board.can_offer_carry_supply() and board.supply_btn == null, "角色不再可用不提供补给")
	bad = valid_row.duplicate(true)
	bad["chapter"] = "missing_chapter_q119"
	m.history[0] = bad
	board.refresh_supply_entry()
	t.check(not board.can_offer_carry_supply() and board.supply_btn == null, "章节不再可用不提供补给")
	bad = valid_row.duplicate(true)
	bad["outcome"] = "running"
	m.history[0] = bad
	board.refresh_supply_entry()
	t.check(not board.can_offer_carry_supply() and board.supply_btn == null, "非已完成回营不提供补给")
	m.history[0] = valid_row
	var had_market_level: bool = m.facility_levels.has(Market.ID)
	var old_market_level: Variant = m.facility_levels.get(Market.ID, null)
	m.facility_levels[Market.ID] = 0
	board.refresh_supply_entry()
	t.check(not board.can_offer_carry_supply() and board.supply_btn == null, "集市不可访问不提供补给")
	if had_market_level:
		m.facility_levels[Market.ID] = old_market_level
	else:
		m.facility_levels.erase(Market.ID)
	board.refresh_supply_entry()
	t.check(board.supply_btn != null and _clickable(board.supply_btn), "恢复可用性后入口重建可点")
	if board.supply_btn == null:
		game.free()
		Support.cleanup("q119carry")
		return
	board.supply_btn.pressed.emit()
	var ms: Variant = game.base()
	t.eq(String(ms.page()), "market", "直接到集市对应清单")
	t.eq(m.market_stock, stock_before, "查看不动货架")
	t.eq(m.market_seed, seed_before, "查看不换轮")
	t.eq(m._next_uid, serial_before, "查看不动仓库编号")
	t.eq(ItemInstance._next_uid, preview_before, "查看不动全局编号")
	var panel: Variant = ms.market_panel()
	t.check(bool(panel.supply_active()), "补给清单已打开")
	var carry: CarrySupplyList = panel.carry_list
	t.check(carry.is_visible_in_tree() and carry.get_parent() == panel and not carry.top_level, "清单按正常布局实际可见且不覆盖交易区")
	t.check(panel.stage().is_visible_in_tree() or panel.stall_view().is_visible_in_tree(), "打开清单后原交易区仍可见")
	var plan: Dictionary = carry.shown_plan()
	var rope: Dictionary = _row(plan, ROPE)
	var shield: Dictionary = _row(plan, SHIELD)
	t.eq(int(rope.get("target", -1)), 2, "同款合并目标两卷")
	t.eq(int(rope.get("need", -1)), 1, "本次只缺一卷")
	t.eq(int(rope.get("long_term", -1)), 0, "无心愿时长期目标为零")
	t.eq(int(shield.get("need", -1)), 0, "盾牌无需补买")
	var entry: Dictionary = rope.get("batch", {}) as Dictionary
	var locations: Array = entry.get("locations", []) as Array
	var buttons: Array[Button] = carry.locate_buttons()
	t.check(not locations.is_empty() and not buttons.is_empty(), "提供货源定位按钮")
	if locations.is_empty() or buttons.is_empty() or not _clickable(buttons[0]):
		t.check(false, "定位按钮实际可见可点")
		game.free()
		Support.cleanup("q119carry")
		return
	var loc: Dictionary = locations[0] as Dictionary
	var loc_stall: StringName = StringName(String(loc.get("stall", "")))
	var kind: String = String(loc.get("kind", ""))
	var slot: int = int(loc.get("slot", -1))
	var funds_before: int = m.funds
	var meta_uid_before: int = m._next_uid
	var inst_uid_before: int = ItemInstance._next_uid
	buttons[0].pressed.emit()
	t.eq(panel.stall_id(), loc_stall, "定位切到对应摊位")
	t.eq(m.funds, funds_before, "定位不扣款")
	t.eq(m._next_uid, meta_uid_before, "定位不分配局外真实编号")
	t.eq(ItemInstance._next_uid, inst_uid_before, "定位不分配全局真实编号")
	var bought_uid: int = m._next_uid
	var rope_price: int = Market.price_of(f.market(), f.items.get_def(ROPE))
	if kind == "loose":
		t.eq(String(panel.buy(slot)), "", "原散货入口手动购买")
	else:
		t.eq(String(panel.buy_listed(ROPE)), "", "原固定摊入口手动购买")
	t.check(m.warehouse.has_item(bought_uid), "按实际新编号核对入仓")
	t.eq(funds_before - m.funds, rope_price, "实扣当前报价")
	t.eq(_count_warehouse(m, ROPE), 2, "买入后本次缺口消失")
	t.check(m.market_wishes.is_empty(), "无长期心愿成交仍不改心愿")
	print("Q119 rope funds=", funds_before, "->", m.funds, " uid=", bought_uid, " warehouse=", _all_uids(m, ROPE), " wishes=", m.market_wishes)
	var after: Dictionary = carry.shown_plan()
	var rope_after: Dictionary = _row(after, ROPE)
	t.eq(int(rope_after.get("need", -1)), 0, "成交后按现状重算归零")
	var saved: MetaState = MetaSave.read(f.items, f.meta_path)
	t.check(saved != null and saved.funds == m.funds and saved.market_wishes.is_empty() and MarketWishes.holdings(saved, ROPE).stored == 2, "资金、空心愿与入仓实物均已存盘")
	var board_after_buy: ExpeditionBoard = _current_board(game)
	t.check(board_after_buy != null and board_after_buy.supply_btn == null, "补给完成入口收起")
	ms.show_tab("expedition")
	t.check(not panel.supply_active(), "切回出征不留补给开关")
	var remaining_ropes: Array[int] = _all_uids(m, ROPE)
	var second_sell_uid: int = -1
	for uid: int in remaining_ropes:
		if uid != bought_uid:
			second_sell_uid = uid
			break
	t.check(second_sell_uid > 0 and f.sell_item(second_sell_uid) > 0, "再次处置形成下一次真实缺口")
	t.eq(_count_warehouse(m, ROPE), 1, "只保留刚买的一卷")
	m.market_wishes = {String(ROPE): 5}
	f.save_meta()
	m.changed.emit()
	var board_gap: ExpeditionBoard = _current_board(game)
	t.check(board_gap != null and board_gap.supply_btn != null and _clickable(board_gap.supply_btn), "重建入口保留长期心愿但不混单")
	board_gap.supply_btn.pressed.emit()
	ms = game.base()
	panel = ms.market_panel()
	carry = panel.carry_list
	plan = carry.shown_plan()
	rope = _row(plan, ROPE)
	t.eq(int(rope.get("target", -1)), 2, "长期心愿不改本次上回目标")
	t.eq(int(rope.get("need", -1)), 1, "长期目标不与本次数量相加")
	t.eq(int(rope.get("long_term", -1)), 5, "长期目标独立另列")
	carry.return_button().pressed.emit()
	t.eq(String(ms.page()), "expedition", "不买直接返回出征页")
	t.check(not bool(panel.supply_active()), "返回后不保留清单开关")
	var board_return: ExpeditionBoard = _current_board(game)
	t.check(board_return != null and board_return.supply_btn != null and _clickable(board_return.supply_btn), "返回后刷新出征入口")
	board_return.start_btn.pressed.emit()
	var s2: Variant = game.base()
	s2.show_page(1)
	var shield_now: int = _first_uid(m, SHIELD)
	t.check(bought_uid > 0 and m.warehouse.has_item(bought_uid) and s2.carry_in(bought_uid), "再次带出刚买的同款实物")
	t.check(shield_now > 0 and s2.carry_in(shield_now), "同时带出现有盾牌")
	s2.show_page(2)
	if not _load(s2, t) or not _exit(game, f, t):
		game.free()
		Support.cleanup("q119carry")
		return
	t.check(not bool(panel.supply_active()), "新局不保留补给开关")
	var carried_ids: Array[StringName] = []
	for raw: Variant in m.last_carry:
		var rec: Dictionary = raw as Dictionary
		carried_ids.append(StringName(String(rec.get("id", ""))))
	t.eq(carried_ids.size(), 2, "第二轮只带两件")
	print("Q119 skip ",carried_ids," wishes=",m.market_wishes)
	t.check(carried_ids.has(ROPE) and carried_ids.has(SHIELD), "新局只记录最新实际携带物")
	f.finish_result()
	f.store_all()
	var board2: ExpeditionBoard = _current_board(game)
	t.check(board2 != null and board2.supply_btn == null, "下一次回营只认最新携带清单")
	t.eq(m.market_wishes, {String(ROPE): 5}, "两次出征后长期心愿仍未改动")
	game.free()
	Support.cleanup("q119carry")


static func frame_carry_supply_rounds(t: TestCase, root: Window) -> void:
	t.begin("Q119 本次补给 · 售罄换轮后旧定位不串到同格新货")
	var f: GameFlow = W._flow()
	f.save_path = ROUNDS_RUN     # 自己的存档路径：默认 run.json 可能是别的测试留下的，会让补给清单以为还有进行中的局
	RunSave.remove(ROUNDS_RUN)
	Q._open(f)
	var m: MetaState = f.meta
	m.warehouse = Warehouse.new(Vector2i(4, 4))
	f.chapters = GameFlow.load_chapters()
	f.characters = GameFlow.load_characters()
	for c in f.chapters:
		if c.grants_unlock != &"":
			m.grant_unlock(c.grants_unlock)
	m.last_character = &"andreus"
	m.history.clear()
	m.history.append({"outcome": "extracted", "character": "andreus", "chapter": "free_mode", "scale": 0, "difficulty": 0})
	m.last_carry = [{"id": String(ROPE), "origin": [0, 0], "rot": 0}]
	m.market_wishes = {}
	m.funds = 100000
	m.market_seed = 41
	m.market_stock = [{"id": String(ROPE), "sold": false, "locked": false}]
	var screen: Variant = W._screen(f, root)
	screen.show_tab("market")
	var panel: Variant = screen.market_panel()
	panel.open_carry_supply()
	var carry: CarrySupplyList = panel.carry_list
	var plan: Dictionary = carry.shown_plan()
	var rope: Dictionary = _row(plan, ROPE)
	var locations: Array = (rope.get("batch", {}) as Dictionary).get("locations", []) as Array
	t.check(not locations.is_empty(), "换轮前有可定位散货")
	if locations.is_empty() or carry.locate_buttons().is_empty():
		screen.free()
		W._cleanup()
		RunSave.remove(ROUNDS_RUN)
		return
	var loc: Dictionary = locations[0] as Dictionary
	t.eq(String(loc.get("kind", "")), "loose", "优先定位未锁散货格")
	var old_button: Button = carry.locate_buttons()[0]
	var slot: int = int(loc.get("slot", 0))
	m.market_seed += 1
	m.market_stock[slot] = {"id": String(ROPE), "sold": false, "locked": false}
	panel.rebuild()
	panel.show_stall(&"goods")
	var goods: StringName = panel.stall_id()
	var funds_before: int = m.funds
	var meta_uid_before: int = m._next_uid
	var inst_uid_before: int = ItemInstance._next_uid
	old_button.pressed.emit()
	t.eq(panel.stall_id(), goods, "旧轮次定位不切摊位")
	t.check(panel.located_view() == null, "旧轮次定位不标记同格新货")
	t.eq(m.funds, funds_before, "拒绝旧定位不扣款")
	t.eq(m._next_uid, meta_uid_before, "拒绝旧定位不改局外编号")
	t.eq(ItemInstance._next_uid, inst_uid_before, "拒绝旧定位不改全局编号")
	m.market_stock[slot]["sold"] = true
	panel.rebuild()
	var after: Dictionary = panel.carry_supply_plan()
	var rope_after: Dictionary = _row(after, ROPE)
	var loc_after: Array = (rope_after.get("batch", {}) as Dictionary).get("locations", []) as Array
	var loose_again: bool = false
	for raw: Variant in loc_after:
		var item_loc: Dictionary = raw as Dictionary
		if String(item_loc.get("kind", "")) == "loose" and int(item_loc.get("slot", -1)) == slot:
			loose_again = true
	t.check(not loose_again, "售罄换轮后重算不沿用旧散货格")
	m.last_carry.append({"id": String(SHIELD), "origin": [2, 0], "rot": 0})
	m.warehouse = Warehouse.new(Vector2i(2, 2), 0, 1)
	panel.rebuild()
	var shield := _row(panel.carry_supply_plan(), SHIELD)
	t.eq(String(shield.batch.stop_reason), "space", "两乘两先算绳后放不下盾")
	t.eq(carry.locate_buttons().size(), 2, "两项均能手动定位")
	if carry.locate_buttons().size() == 2:
		carry.locate_buttons()[1].pressed.emit()
		t.eq(panel.stall_id(), &"armor", "可以先找后项盾")
		t.eq(panel.buy_listed(SHIELD), "", "原摊先买盾")
		t.eq(m.warehouse.item_count(), 1, "只入仓盾")
		t.eq(_row(panel.carry_supply_plan(), SHIELD).need, 0, "购买后自动刷新")
		t.eq(_row(panel.carry_supply_plan(), ROPE).need, 1, "麻绳仍缺一件")
		print("Q119 shield first funds=", funds_before, "->", m.funds, " uid=", _all_uids(m, SHIELD))
	carry.close_button().pressed.emit()
	t.check(not panel.supply_active() and not carry.visible, "取消收起清单")
	screen.free()
	W._cleanup()
	RunSave.remove(ROUNDS_RUN)
