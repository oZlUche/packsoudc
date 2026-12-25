extends RefCounted

const F := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const C := preload("res://tests/meta/test_canteen_355.gd")
const G := preload("res://tests/meta/test_growers_342b3.gd")
const Plan := preload("res://core/meta/menu_harvest_plan.gd")


static func _setup(f: GameFlow, t: TestCase) -> void:
	S.pass_tutorials(f)
	G._open(f)
	C._open(f)
	var c := f.meta.canteen
	for it in c.store.items():
		c.store.remove(it.uid)
	for id in [&"black_bean", &"wild_scallion"]:
		c.pot.try_add(C._inst(f.items, id, f.meta.allocate_uid()))
	c.save_menu("豆葱")
	c.empty_pot()
	for it in c.store.items():
		c.store.remove(it.uid)
	f.meta.funds += 200     # 种苗钱
	t.eq(f.sow_crop(0, &"black_bean"), "", "播豆")
	t.eq(f.sow_crop(0, &"wild_scallion"), "", "播葱")
	for k in 3:
		Nursery.advance(f.meta, "start%d" % k)
	t.check(f.save_meta(), "保存夹具")


static func _plants(f: GameFlow) -> Array:
	var n := f.meta.nursery
	return n.plants(0).map(func(u): return [u.uid, n.crop_of(u.uid), n.left_of(u.uid)])


static func frame_trip(t: TestCase, root: Window) -> void:
	for take in [true, false]:
		t.begin("Q15 食堂对照 %s" % str(take))
		var game: Variant = F._game(root, "menu53", false)
		var f: GameFlow = game.flow
		_setup(f, t)
		var c := f.meta.canteen
		for y in c.store.size.y:
			for x in c.store.size.x:
				if y > 0 or x >= 3:
					c.store.set_blocked(Vector2i(x,y), true)
		t.check(f.save_meta(), "仅三个可用格")
		f.show_meta()
		var screen: Variant = game.base()
		screen.show_tab("canteen")
		var p: Variant = screen.canteen_panel()
		var b := p.find_child("Harvest0", true, false) as Button
		print("Q15 before ", _plants(f), " gaps ", c.coverage(c.menus[0].cells).gaps, " button ", b)
		t.check(b != null and b.is_visible_in_tree(), "缺料行收种入口可见")
		if b == null:
			game.free()
			return
		if take:
			var old := c.menus[0]
			c.menus[0] = old.duplicate(true)
			b.pressed.emit()
			t.eq(c.store.item_count(), 0, "同名换方拒绝")
			b = p.find_child("Harvest0", true, false)
			var hits := [0]
			p.changed.connect(func(): hits[0] += 1)
			c.store.changed.connect(func(): b.pressed.emit(), CONNECT_ONE_SHOT)
			b.pressed.emit()
			b.pressed.emit()
			t.eq(hits[0], 1, "重入和连击只发布一次")
			t.eq([c.store.item_count(), c.pot.item_count(), c.coverage(c.menus[0].cells).gaps.size()], [3,0,0], "入仓未下锅")
			print("Q15 harvest ", _plants(f), " store ", c.store.items().map(func(i): return [i.uid,i.def.id]), " seq ", f.meta.nursery.seq)
			for k in 2:
				var disk := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
				t.eq(disk.nursery.to_dict(), f.meta.nursery.to_dict(), "地块双读")
				t.eq(disk.canteen.store.to_dict(), c.store.to_dict(), "仓双读")
				t.eq(disk.commissions.to_dict(), f.meta.commissions.to_dict(), "委托双读")
			(p.find_child("Load", true, false) as Button).pressed.emit()
			t.eq(c.pot.item_count(), 2, "应用")
			(p.find_child("Eat", true, false) as Button).pressed.emit()
			t.check(c.eaten, "开饭")
		f.new_run()
		var s: Variant = game.base()
		s.show_page(2)
		for i in s._chapters.size():
			if s._chapters[i].id == &"free_mode":
				s.choose_chapter(i)
		s.set_run_seed(5)
		s._sync_preview()
		s.pick_spawn(s.preview().entry_ids()[0])
		if not S.depart(s):
			t.check(false, "正式出发")
			game.free()
			return
		var mod := MealModule.of(f.run)
		print("Q15 depart ", take, " meal ", mod.meal if mod else {}, " plants ", _plants(f))
		t.eq(mod != null and mod.satiety > 0, take, "餐效")
		if take:
			t.eq(mod.satiety, 5, "豆葱饱腹")
			t.eq(mod.meal.ids, {"black_bean":1, "wild_scallion":1}, "各吃一次")
		t.eq([c.store.item_count(), c.pot.item_count()], [1 if take else 0, 0], "只剩多收的那一豆")
		S.skip_opening_pick(game.base(), f.run)
		var r := f.run
		var dist := MapNavigator.distance_map(r.map, r.travel.current_id)
		var target := -1
		for id in r.map.node_ids():
			var node := r.map.get_node(id)
			if node.type == &"extract" and PaidExtracts.fee_of(node) == 0 and dist.has(id) and (target < 0 or dist[id] < dist[target]):
				target = id
		print("Q15 route ", r.travel.current_id, " -> ", target)
		t.check(target >= 0 and S.walk_to(f, target, GameFlow.Screen.EVENT) and f.extract(), "实走撤离")
		print("Q15 home ", _plants(f), " result ", f.result)
		for row in _plants(f):
			t.eq(row[2], int(Nursery.CROPS[row[1]]["runs"]) - 1 if take else 0, "回营生长")
		game.free()
		S.cleanup("menu53")


static func frame_limits(t: TestCase, root: Window) -> void:
	t.begin("Q15 复核与保存")
	var game: Variant = F._game(root, "limits53", false)
	var f: GameFlow = game.flow
	_setup(f, t)
	var c := f.meta.canteen
	var before := MetaSave.to_text(f.meta)
	var cells: Array = c.menus[0].cells
	t.check(not Plan.offer(f, 0).is_empty(), "可补齐")
	t.eq(MetaSave.to_text(f.meta), before, "预览不变")
	cells.append(cells[0].duplicate())
	t.check(not Plan.offer(f, 0).is_empty(), "缺两豆：一株正好两件")
	cells.append(cells[0].duplicate())
	t.check(Plan.offer(f, 0).is_empty(), "缺三豆：不够")
	C.give(f, &"black_bean", 1)
	var item: ItemInstance = c.store.items()[0]
	t.check(not Plan.offer(f, 0).is_empty(), "已有一豆")
	item.set_locked(true)
	t.check(Plan.offer(f, 0).is_empty(), "锁定不抵扣")
	c.store.remove(item.uid)
	cells.pop_back()
	cells.pop_back()
	for y in c.store.size.y:
		for x in c.store.size.x:
			if y > 0 or x >= 2:
				c.store.set_blocked(Vector2i(x,y), true)
	t.check(Plan.offer(f, 0).is_empty(), "两格不能先扣种")
	c.store.set_blocked(Vector2i(2,0), false)
	t.check(not Plan.offer(f, 0).is_empty(), "三格")
	f.meta.funds += 200     # 种苗钱
	f.meta.nursery.fit(2)
	t.eq(f.sow_crop(1, &"black_bean"), "", "补种第二片")
	t.eq(f.sow_crop(1, &"wild_scallion"), "", "补种第二片")
	for k in 3:
		Nursery.advance(f.meta, "more%d" % k)
	t.eq(Plan.offer(f, 0).get("quote", {}).get("plot", -1), 0, "只取首片")
	f.show_meta()
	game.base().show_tab("canteen")
	var p: Variant = game.base().canteen_panel()
	var b := p.find_child("Harvest0", true, false) as Button
	var slot := f.slot
	f.slot += 1
	b.pressed.emit()
	f.slot = slot
	t.eq(c.store.item_count(), 0, "换档不收")
	f.newer_slot = 1
	t.check(Plan.offer(f, 0).is_empty(), "只读")
	f.newer_slot = 0
	var path := f.meta_path
	f.meta_path = "res://not-a-directory/project.godot/test"
	p.refresh()
	before = MetaSave.to_text(f.meta)
	(p.find_child("Harvest0", true, false) as Button).pressed.emit()
	t.eq(MetaSave.to_text(f.meta), before, "拒写未改")
	t.check(p.short_notice != null, "提示失败")
	if p.short_notice:
		p.short_notice.free()
	f.meta_path = path
	p.refresh()
	(p.find_child("Harvest0", true, false) as Button).pressed.emit()
	t.eq(c.store.item_count(), 3, "重试")
	if c.store.item_count() == 3:
		var v: InventoryView = p.store_view
		var it: ItemInstance = c.store.items()[0]
		v.grab_requested.emit(v, it.uid, v.cell_origin_px(it.origin) + Vector2(8,8))
		t.check(p.drag.is_dragging() and p._dirty, "拿起未存")
		var dst := v.get_global_transform() * (v.cell_origin_px(Vector2i.ZERO) + Vector2(8,8))
		t.check(p.drag.drop_at(dst), "拖回空格")
		t.eq(it.origin, Vector2i.ZERO, "实物换位")
		t.check(not p._dirty, "归还触发保存")
		var disk := MetaSave.read(f.items, path, f.meta_rules, f.tech_defs)
		t.eq(disk.canteen.store.to_dict(), c.store.to_dict(), "拖放保存")
	t.eq(f.sow_crop(1, &"sour_wheat"), "", "补种第二片")
	Nursery.advance(f.meta, "w1")
	Nursery.advance(f.meta, "w2")
	for it in c.store.items():
		c.store.remove(it.uid)
	t.check(Plan.offer(f, 0).is_empty(), "无关成熟株")
	cells.append({"id":"sour_wheat","x":2,"y":0,"rot":0})
	c.store.set_blocked(Vector2i(3,0), false)
	t.check(Plan.offer(f, 0).is_empty(), "额外收成不报价")
	game.free()
	S.cleanup("limits53")
