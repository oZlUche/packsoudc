extends RefCounted

const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const Q := preload("res://tests/meta/test_q119_wish.gd")
const G := preload("res://tests/meta/test_growers_342b3.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("Q119 三次有效探索、成熟回营与成交")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, "harvest42")
	Q._open(f)
	G._open(f)
	f.meta.grant([f.items.get_def(Q.ROPE)])
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "播种")
	var screen = W._screen(f, root)
	screen.show_tab("market")
	var panel = screen.market_panel()
	panel.show_stall(&"goods")
	t.check(panel.set_wish(Q.ROPE, 3), "设置目标")
	print("before ", Q._row(f))
	screen.free()
	for seed_value in [32,33,34]:
		var r := f.begin_direct(c.chapter, seed_value)
		if r.phase == RunState.Phase.PICK_SPAWN:
			f.pick_spawn(r.map.entry_ids[0])
		t.check(r.travel.step_to(r.travel.available_moves()[0]), "有效探索")
		r.fail(&"time_out")
		f._settle_run()
		f.result = null
		f._settled = false
	screen = W._screen(f, root)
	screen.show_tab("market")
	panel = screen.market_panel()
	panel.show_stall(&"goods")
	print("ready ", Q._row(f))
	var before := f.meta.to_dict().duplicate(true)
	var uid := ItemInstance._next_uid
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([f.meta.nursery.seq, 0, "bonus"])
	var next_bonus := rng.randf()
	for i in 4:
		panel._refresh_wishes()
	t.eq(f.meta.to_dict(), before, "浏览不改资产")
	t.eq(ItemInstance._next_uid, uid, "不分配编号")
	rng.seed = hash([f.meta.nursery.seq, 0, "bonus"])
	t.eq(rng.randf(), next_bonus, "下一次收成随机序列不变")
	var row := Q._row(f)
	t.check(row.need == 2 and row.post_need == 1 and row.offer.qty == 1, "成熟预估仍不计持有")
	var link := panel.wish_list.rows.find_child("PlotLink_0", true, false) as Button
	t.check(link != null, "从心愿进入")
	if link == null:
		screen.free()
		return
	link.pressed.emit()
	t.eq(screen.page(), "nursery", "后勤页")
	var button := screen.nursery_panel().find_child("Harvest_0", true, false) as Button
	button.pressed.emit()
	screen.show_tab("market")
	panel = screen.market_panel()
	panel.show_stall(&"goods")
	row = Q._row(f)
	t.check(row.need == 1 and row.held.stored == 2 and row.plots.is_empty(), "收后重算")
	var funds := f.meta.funds
	t.eq(panel.buy_listed_n(Q.ROPE, 1), 1, "手动成交")
	t.eq(funds - f.meta.funds, row.offer.cost, "实扣现价")
	print("Q119 1→2→3 debit=", funds - f.meta.funds)
	screen.show_tab("nursery")
	screen.show_tab("market")
	t.eq(Q._row(f).held.stored, 3, "重开无重复")
	screen.free()
	S.cleanup("harvest42")


static func run_mixed(t: TestCase) -> void:
	t.begin("Q119 混种整片拒收和复种净额")
	var f := W._flow()
	S.pass_tutorials(f)
	G._open(f)
	Q._open(f)
	var m := f.meta
	m.grant([f.items.get_def(&"dried_herbs")])
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "绳麻")
	t.eq(f.sow_crop(0, &"bitter_leaf"), "", "苦叶草")
	for i in 3:
		Nursery.advance(m, str(i))
	m.market_wishes = {"dried_herbs": 3}
	t.eq(Q._row(f).harvest_gain, 2, "苦叶草两束")
	var quote := Nursery.replant_quote(m, 0, f.items)
	t.eq(f.harvest_replant(0, quote).why, "", "复种")
	t.eq(Q._row(f).need, 0, "带来一束、收两束，够了")
	for i in 3:
		Nursery.advance(m, "next%d" % i)
	m.market_wishes = {"rope_coil": 3}
	var flint := f.items.get_def(&"flint")
	for i in 500:
		var inst := ItemInstance.create(flint)
		inst.uid = m.allocate_uid()
		if not m.warehouse.try_add(inst, true):
			break
	var before := m.to_dict().duplicate(true)
	var row := Q._row(f)
	t.check(row.harvest_blocked and row.offer.is_empty(), "混种整片放不下")
	t.eq(m.to_dict(), before, "保留整片")
	W._cleanup()
