## 集市按数量买（作者 2026-12-05）：固定摊右键 / 双击弹小窗，数量上限 = 仓库还放得下几件与金币够买几件取小；一次买一摞
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func run_room_and_batch(t: TestCase) -> void:
	t.begin("按数量买：仓库试算不动格子；上限取小；一次买一摞，钱按件数扣，放不下的不买")
	ItemInstance.reset_uid_counter()
	var db := T110._db()
	var rules := Market.load_rules()
	var m := T110._meta()
	m.facility_levels[Market.ID] = 1
	var st := Market.stall(&"remedy")
	var id := Market.catalogue(rules, db, st, 1)[0]
	var def := db.get_def(id)
	var price := Market.price_of(rules, def)
	var free := 0
	for p in m.warehouse.pages:
		free += p.free_cell_count()
	var room := m.warehouse.room_for(def, 100000)
	t.check(room > 0 and room * def.cells_rotated(0).size() <= free, "试算放得下 %d 件，不超空格" % room)
	t.eq(m.warehouse.item_count(), 0, "试算不往仓库里放东西")
	t.eq(m.warehouse.room_for(def, 3), mini(3, room), "数到上限就停")
	m.funds = price * 5
	var lim := Market.qty_limits(m, rules, def)
	t.eq([lim.room, lim.afford, lim.most], [room, 5, mini(room, 5)], "钱够 5 件：上限取小")
	m.funds = price * (room + 10)
	lim = Market.qty_limits(m, rules, def)
	t.eq([lim.afford, lim.most], [room + 10, room], "钱多：上限是仓库")
	var got := Market.buy_listed_n(m, rules, db, st, id, 3)
	t.eq(got, 3, "买 3 件")
	t.eq(m.warehouse.item_count(), 3, "仓库多 3 件")
	t.eq(m.funds, price * (room + 7), "钱扣 3 件的")
	t.eq(Market.qty_limits(m, rules, def).room, room - 3, "仓库少了 3 件的地方")
	got = Market.buy_listed_n(m, rules, db, st, id, room + 50)
	t.eq(got, room - 3, "要的多于放得下：放满为止")
	t.eq(m.funds, price * 10, "只扣放进去的")
	t.eq(Market.qty_limits(m, rules, def).most, 0, "满了：一件也买不了")
	t.eq(Market.buy_listed_n(m, rules, db, st, id, 1), 0, "满了不买")


static func frame_qty_modal(t: TestCase, root: Window) -> void:
	t.begin("按数量买：固定摊右键 /双击 / 【买下】都弹小窗；两道上限写明、卡住的加粗；拖条、减加、最多；买下一次买一摞；买不了不弹")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 2, "smithy": 0}
	f.derive_techs()
	f.ensure_market()
	var s: Control = W178._screen(f, root)
	s.show_tab("market")
	var p = s.market_panel()
	p.show_stall(&"remedy")
	var cat := Market.catalogue(f.market(), f.items, Market.stall(&"remedy"), Market.level(f.meta))
	var id: StringName = cat[0]
	var def := f.items.get_def(id)
	var price := Market.price_of(f.market(), def)
	f.meta.funds = price * 4
	var m: QtyBuyModal = p.ask_qty(id)
	t.not_null(m, "弹出小窗")
	if m == null:
		W178._cleanup()
		s.queue_free()
		return
	t.eq(m.most, mini(4, f.meta.warehouse.room_for(def, 4)), "上限 = 仓库与金币取小")
	t.check(m.afford_line.text.contains("[b]"), "钱是卡住的那道：加粗")
	t.check(m.room_line.text.contains(str(f.meta.warehouse.room_for(def, 1000))), "仓库还放得下几件写明")
	t.eq(Bare.audit(m, "qty_buy_modal"), [] as Array[String], "小窗没有裸字")
	m.set_qty(99)
	t.eq(m.qty, m.most, "夹到上限")
	t.eq((m.buy_key as ScrollKey).price, price * m.most, "币座写总价")
	m.set_qty(0)
	t.eq(m.qty, 1, "最少 1 件")
	m.set_qty(3)
	t.eq(roundi(m.slider.value), 3, "拖条跟着走")
	var n := f.meta.warehouse.item_count()
	m.confirm()
	t.eq(f.meta.warehouse.item_count(), n + 3, "买下 3 件")
	t.eq(f.meta.funds, price, "扣 3 件的钱")
	var available := 0
	var usable := 0
	for page in f.meta.warehouse.pages:
		available += page.free_cell_count()
		usable += page.usable_cell_count()
	t.eq(p._capacity_text.text, UiText.t("market.capacity") % [available, usable], "买完更新所有仓库页的剩余格数")
	t.check(not is_instance_valid(m) or m.is_queued_for_deletion() or m.get_parent() == null, "买完关窗")
	var act: ItemActions.Action = p._listed_action(id)
	t.eq(act.label, UiText.t("act.buy_coin"), "右键菜单头一颗仍是「买下」（右键 = 它，300）")
	f.meta.funds = price * 4     # 74、75、76：按键归停着的那颗键；Esc 只关小窗；拖条带着框里的数走
	m = p.ask_qty(id)
	n = f.meta.warehouse.item_count()
	m.field.grab_focus()
	m.field.text = "2"
	m.slider.value = 3.0
	t.eq([m.field.text, m.qty], ["3", 3], "打过字再拖条，框里的数跟着变")
	for stop: Button in [m.cancel_key, m.buy_key]:
		stop.focus_mode = Control.FOCUS_ALL
		stop.grab_focus()
		m._unhandled_key_input(_key(KEY_ENTER))
		t.check(m.is_inside_tree() and f.meta.warehouse.item_count() == n, "停在键上，回车不越过它直接买")
	m.buy_key.release_focus()
	m._unhandled_key_input(_key(KEY_ESCAPE))
	t.check(root.is_input_handled() and f.meta.warehouse.item_count() == n, "Esc 关窗，这一下不再往下传")
	f.meta.funds = 0
	t.eq(p.ask_qty(id), null, "钱不够一件：不弹，照旧说原因")
	W178._cleanup()
	s.queue_free()


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e


static func frame_names_and_marks(t: TestCase, root: Window) -> void:
	t.begin("作者 12-05：集市价签上写货名；追踪的科技还缺的材料打追踪标记（选 A），收藏照旧右上角星")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 2, "smithy": 0}
	f.derive_techs()
	f.ensure_market()
	var s: Control = W178._screen(f, root)
	s.show_tab("market")
	var p = s.market_panel()
	p.show_stall(&"goods")
	var sv: StallView = p.stall_view()
	var named := true
	for j in sv.ids().size():
		named = named and sv.prices()[j].title == Names.of(f.items.get_def(sv.ids()[j]))
	t.check(named, "固定摊：每张价签写货名")
	var plain := PriceTag.coins(1)
	t.check(sv.prices().all(func(pt: PriceTag) -> bool: return pt.size.y > plain.size.y), "写名字的价签高一行")
	plain.free()
	p.show_stall(Market.LOOSE)
	var loose_named := true
	for i in p.prices().size():
		loose_named = loose_named and p.prices()[i].title == Names.of(Market.def_at(f.meta, f.items, i))
	t.check(loose_named, "散货摊：价签也写货名")
	t.eq(p.tracked_ids(), {}, "没追踪科技：没有追踪标记")
	var picked: StringName = &""
	var need: StringName = &""
	for d in f.tech_defs:
		var short := TechTarget.shortfall(f.meta, d)
		if not (short.get("items", {}) as Dictionary).is_empty():
			picked = d.id
			need = StringName(String((short["items"] as Dictionary).keys()[0]))
			break
	t.check(picked != &"", "有缺材料的科技可追踪")
	f.track_tech(picked)
	t.check(p.tracked_ids().has(need), "追踪后：缺的材料在追踪表里")
	p.show_stall(&"goods")
	t.check(sv.views().all(func(v: InventoryView) -> bool: return v.tracked_ids.has(need) == true), "货格都拿到追踪表")
	W178._cleanup()
	s.queue_free()
