extends RefCounted

const G := preload("res://tests/meta/test_growers_342b3.gd")
const C := preload("res://tests/meta/test_canteen_355.gd")
const W := preload("res://tests/ui/test_base_warehouse_178.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "nursery_q15"


static func _rows(f: GameFlow) -> Array:
	var n := f.meta.nursery
	var rows := []
	for u in n.plants(0):
		rows.append([u.uid, n.crop_of(u.uid), u.origin, u.rotation, n.left_of(u.uid)])
	return rows


static func frame_replant(t: TestCase, root: Window) -> void:
	t.begin("Q15 正式后勤 同片成熟、未熟与过期回调")
	var f := W._flow()
	S.pass_tutorials(f)
	G._open(f)
	f.meta.commissions.rep["growers"] = 50
	f.sync_commissions()
	C.give(f, &"dried_herbs", 1)
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "绳麻")
	f.claim_commission(&"growers_trial_sow")
	t.eq(f.sow_crop(0, &"bitter_leaf"), "", "苦叶草")
	for k in 3:
		Nursery.advance(f.meta, "a%d" % k)
	t.eq(f.sow_crop(0, &"rope_hemp"), "", "未熟")
	f.sow_crop(1, &"rope_hemp")
	var other := f.meta.nursery.field(1).to_dict()
	var before := _rows(f)
	var screen: Control = W._screen(f, root)
	screen.show_tab("nursery")
	var p = screen.nursery_panel()
	var b := p.find_child("Replant_0", true, false) as Button
	t.check(b != null and b.is_visible_in_tree(), "后勤入口可见")
	var quote := Nursery.replant_quote(f.meta, 0, f.items)
	t.eq([quote.net, quote.seeds], [2, 1], "先看净得与留种")
	p.show_plot(1)
	b.pressed.emit()
	t.eq(_rows(f), before, "旧按钮不改原片")
	p.show_plot(0)
	b = p.find_child("Replant_0", true, false)
	b.pressed.emit()
	b.pressed.emit()
	var after := _rows(f)
	print("Q15 UI ", before, " -> ", after, " warehouse ", f.meta.warehouse.items().map(func(i): return [i.uid, i.def.id]))
	t.eq([G._count(f.meta, &"rope_coil"), G._count(f.meta, &"dried_herbs")], [1, 1], "连击只结算一次")
	t.eq(after.size(), 3, "三株")
	for row in before:
		var found := after.filter(func(r): return r[2] == row[2])
		t.eq(found.size(), 1, "原位")
		if not found.is_empty():
			var actual: Array = found[0]
			t.eq(actual.slice(1, 4), row.slice(1, 4), "品种及朝向")
			t.eq(actual[0] == row[0], row[4] > 0, "仅成熟株换 UID")
			t.eq(actual[4], Nursery.CROPS[row[1]].runs, "完整周期")
	t.eq(f.meta.nursery.field(1).to_dict(), other, "其他片不动")
	t.check(Commissions.is_ready(f.meta.commissions, &"growers_first_harvest"), "记收获委托")
	f.claim_commission(&"growers_first_harvest")
	Nursery.advance(f.meta, "b1")
	Nursery.advance(f.meta, "b2")
	var again := Nursery.replant_quote(f.meta, 0, f.items)
	t.eq(f.harvest_replant(0, again).why, "", "再次复种")
	t.check(Commissions.is_ready(f.meta.commissions, &"growers_permit"), "记播种委托")
	t.eq(f.harvest_replant(0, again).why, "stale", "拒绝旧播种回调")
	t.eq(f.meta.commissions.entries["growers_permit"]["keys"].size(), 1, "播种只记一次")
	screen.queue_free()
	W._cleanup()


static func run_atomic(t: TestCase) -> void:
	t.begin("Q15 仓满、拒写、重载与真实回营")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, PREFIX)
	G._open(f)
	C.give(f, &"dried_herbs", 2)
	f.sow_crop(0, &"bitter_leaf")
	var spare := Nursery.seed_picks(f.meta, &"bitter_leaf")[0]
	spare.set_locked(true)
	Nursery.advance(f.meta, "a")
	Nursery.advance(f.meta, "b")
	var q := Nursery.replant_quote(f.meta, 0, f.items)
	var before := ""
	var path := f.meta_path
	f.newer_slot = 1
	t.eq(f.harvest_replant(0, q).why, "readonly", "只读")
	f.newer_slot = 0
	f.meta.commissions.grants.erase("nursery")
	t.eq(f.harvest_replant(0, q).why, Nursery.WHY_UNKNOWN, "设施关闭")
	f.meta.commissions.grants["nursery"] = true
	t.check(f.save_meta(), "保存成熟原档")
	var disk := FileAccess.get_file_as_string(path)
	before = MetaSave.to_text(f.meta)
	f.meta_path = "res://not-a-directory/project.godot/test"
	t.eq(f.harvest_replant(0, q).why, "save", "写失败")
	t.check(MetaSave.to_text(f.meta) == before, "整档不变")
	f.meta_path = path
	t.eq(FileAccess.get_file_as_string(path), disk, "失败保留原档")
	var fill := []
	for k in 2000:
		var item := ItemInstance.create(c.items.get_def(&"flint"))
		item.uid = f.meta.allocate_uid()
		if not f.meta.warehouse.try_add(item):
			break
		fill.append(item.uid)
	f.meta.warehouse.remove(fill.pop_back())
	before = MetaSave.to_text(f.meta)
	t.eq(f.harvest_replant(0, q).why, Nursery.WHY_FULL, "净得放得下，整批放不下")
	t.check(MetaSave.to_text(f.meta) == before, "满仓不改")
	for uid in fill:
		f.meta.warehouse.remove(uid)
	t.eq(f.harvest_replant(0, q).why, "", "重试成功")
	t.eq(f.harvest_replant(0, q).why, "stale", "去重")
	t.check(f.meta.warehouse.get_item(spare.uid) == spare and spare.is_locked_by_player(), "锁定原件")
	var saved := MetaSave.read(f.items, path, f.meta_rules, f.tech_defs)
	t.eq(saved.nursery.to_dict(), f.meta.nursery.to_dict(), "重载原位")
	f.meta = saved
	var uid: int = f.meta.nursery.plants(0)[0].uid
	var empty := f.begin_direct(c.chapter, 31)
	empty.fail(&"time_out")
	f._settle_run()
	t.eq(f.meta.nursery.left_of(uid), 2, "空跑不推")
	f.result = null
	f._settled = false
	var run := f.begin_direct(c.chapter, 32)
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	t.check(run.travel.step_to(run.travel.available_moves()[0]), "正式探索")
	run.fail(&"time_out")
	f._settle_run()
	t.eq(f.meta.nursery.left_of(uid), 1, "回营推进")
	f._settled = false
	f._settle_run()
	t.eq(f.meta.nursery.left_of(uid), 1, "同局不重复")
	S.cleanup(PREFIX)


static func run_food(t: TestCase) -> void:
	t.begin("Q15 食材分流、旋转多格、按原流水号额外收获")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, PREFIX)
	S.pass_tutorials(f)
	G._open(f)
	C._open(f)
	C.give(f, &"honey_pomelo", 1)
	t.eq(f.sow_crop(0, &"honey_pomelo", Vector2i.ZERO, 1), "", "旋转蜜柚")
	t.eq(f.sow_crop(0, &"sour_wheat"), "", "酸麦")
	var n := f.meta.nursery
	for g in n.growth.values():
		g["left"] = 0
	var rng := RandomNumberGenerator.new()
	for k in 100:
		rng.seed = hash([k, 0, "bonus"])
		if rng.randf() < 0.15:
			n.seq = k
			break
	var before := _rows(f)
	var q := Nursery.replant_quote(f.meta, 0, f.items)
	t.eq(q, Nursery.replant_quote(f.meta, 0, f.items), "预览不改流水")
	var path := f.meta_path
	f.meta_path = "user://missing-q15/file"
	t.eq(f.harvest_replant(0, q).why, "save", "额外产物整批退回")
	f.meta_path = path
	t.eq(q, Nursery.replant_quote(f.meta, 0, f.items), "失败不重抽")
	var got := f.harvest_replant(0, q)
	t.eq(got.why, "", "复种")
	var after := _rows(f)
	var stock := f.meta.canteen.store.items().map(func(it): return it.def.id)
	print("Q15 FOOD ", before, " -> ", after, " ", stock, " ", got)
	t.eq([got["items"], got.seeds, got.bonus], [3, 1, 1], "净二另加一")
	for id in [&"honey_pomelo", &"sour_wheat", &"golden_wheat"]:
		t.eq(stock.count(id), 1, "食材仓 %s" % id)
	t.eq(after[0].slice(1, 4), before[0].slice(1, 4), "多格朝向与位置")
	S.cleanup(PREFIX)
