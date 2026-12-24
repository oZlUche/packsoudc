## 作者 2026-12-05：散货摊的货铺稀有度底色；摆位高的放后排，两件货外框重叠不超过小的那件的 30%
extends RefCounted

const MP := preload("res://ui/game/market_panel.gd")


static func run_spot_order(t: TestCase) -> void:
	t.begin("散货摊摆位：高的先占后排（foot.y 小的），一样高按上货顺序；每个货位只用一次")
	var spots := [{"foot": [100, 600]}, {"foot": [200, 400]}, {"foot": [300, 600]}, {"foot": [400, 400]}]
	var sizes := [Vector2i(1, 1), Vector2i(3, 4), Vector2i(2, 1), Vector2i(3, 3)]
	var got: Array[int] = MP.spot_order(sizes, spots)
	t.eq(got, [0, 1, 2, 3] as Array[int], "塔盾 / 板甲去后排，矮的去前排")
	t.eq(MP.spot_order([Vector2i(1, 4), Vector2i(1, 1)], [{"foot": [0, 600]}, {"foot": [0, 400]}]), [1, 0] as Array[int], "高的换到后排")
	var uniq := {}
	for s in got:
		uniq[s] = true
	t.eq(uniq.size(), 4, "货位不重")


static func run_fit_scale(t: TestCase) -> void:
	t.begin("散货摊等比缩小：所有货乘同一个系数，缩到两两不重叠；本来不挡就不缩")
	var feet := [Vector2(500, 500), Vector2(520, 650)]
	var sizes := [Vector2i(1, 1), Vector2i(3, 3)]
	var k := MP.fit_scale(feet, sizes, [80.0, 80.0])
	t.check(k < 1.0 and k > 0.0, "挡着：缩（%.2f）" % k)
	t.check(MP.overlap_share(MP.rect_at(feet[0], sizes[0], 80.0 * k), MP.rect_at(feet[1], sizes[1], 80.0 * k)) <= 0.001, "缩完不重叠")
	t.eq(MP.fit_scale([Vector2(100, 500), Vector2(600, 500)], sizes, [80.0, 80.0]), 1.0, "不挡：不缩")


static func frame_real_stall(t: TestCase, root: Window) -> void:
	t.begin("散货摊真摆：骑士板甲、战锤、塔盾、长剑、长弓、锁子甲、板甲、祖母绿 —— 两两不重叠、单格货保留原尺寸；货铺稀有度底色")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	S251._levels(f, 2, 0)
	f.ensure_market()
	f.meta.market_stock = []
	for id in ["knight_plate", "warehouse_none", "warhammer", "tower_shield", "longsword", "longbow", "chain_mail", "plate_cuirass", "emerald"]:
		if f.items.get_def(StringName(id)) != null:
			f.meta.market_stock.append({"id": id, "sold": false, "locked": false})
	var s: Control = W178._screen(f, root)
	s.show_tab("market")
	var p = s.market_panel()
	p.show_stall(Market.LOOSE)
	p.stage().size = p.stage().design_size()
	t.eq(p.views().size(), 8, "八件")
	var worst := 0.0
	var views: Array = p.views()
	for i in views.size():
		for j in range(i + 1, views.size()):
			var a := Rect2((views[i] as Control).position, (views[i] as Control).size)
			var b := Rect2((views[j] as Control).position, (views[j] as Control).size)
			worst = maxf(worst, MP.overlap_share(a, b))
	t.check(worst <= 0.02, "最大重叠 %.3f（取整误差内）" % worst)
	var clear := true
	for price in p.prices():
		for view in views:
			if price.get_global_rect().intersects(view.get_global_rect()):
				clear = false
	t.check(clear, "满级八个价签均避开全部商品")
	var spots: Array = p.stage().spots()
	var small := false
	var shrunk := false
	for i in views.size():
		var view := views[i] as InventoryView
		var cell := floorf(p.stage().cell_of(spots[p.spot_of(i)]))
		if not Market.def_at(f.meta, f.items, i).tags.has(&"weapon"):
			small = true
			t.eq(view.cell_px, InventoryView.CELL, "非武器始终使用背包格径")
		elif view.cell_px < cell:
			shrunk = true
	t.check(small and shrunk, "同摊同时有原尺寸小件和缩小的大件")
	t.check(views.all(func(v: InventoryView) -> bool: return v.idle_tint), "货铺稀有度底色")
	s.queue_free()
	W178._cleanup()


const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const S251 := preload("res://tests/ui/test_base_shops_ui_251.gd")
