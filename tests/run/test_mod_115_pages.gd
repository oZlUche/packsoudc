## MOD-115：仓库扩页效果关闭后的物品保全。只收空尾页，不移物、不改真实科技等级；旧预览不得删已占页；恢复后不重复扩页。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")
const P := preload("res://core/run/mod_115/mod115_pages.gd")
const Run := preload("res://core/run/mod_115/mod115_run.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod115_"

const LEVELS := {"warehouse": 2, "safe_box": 2, "pack": 2}
const OFF := {K.TECH_EFFECTS_OFF: ["warehouse"]}


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	for id in LEVELS:
		f.meta.tech_levels[id] = LEVELS[id]
	TechService.derive(f.meta, f.tech_defs)
	return f


static func _put(f: GameFlow, page: int, at: Vector2i) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(&"steel_ingot"), f.meta.allocate_uid())
	return inst if f.meta.warehouse.place(inst, at, 0, page) else null


static func _states(got: Dictionary) -> Array:
	var out: Array = []
	for row in got["pages"]:
		out.append(String(row["state"]))
	return out


static func _levels(f: GameFlow) -> Dictionary:
	return E._plain(f.meta.tech_levels)


static func run_last_page_has_items(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "last")
	t.eq(f.meta.warehouse.page_count(), 3, "warehouse 2 -> 3 pages")
	var a := _put(f, 0, Vector2i(0, 0))
	var b := _put(f, 2, Vector2i(1, 1))
	t.check(a != null and b != null, "items on page 1 and page 3")
	var levels := _levels(f)
	var desk := Run.open(f, OFF)
	var got := desk.preview()
	t.eq(String(got["why"]), "", "preview ok")
	t.eq(int(got["target"]), 1, "effect off: target 1 page")
	t.eq(int(got["needed"]), 3, "last page has items: keep 3")
	t.eq(_states(got), [P.KEEP, P.KEEP_GAP, P.KEEP_OCCUPIED], "states per page")
	t.eq((got["pages"] as Array)[2]["uids"], [b.uid], "page 3 lists its uid")
	t.eq(int(got["capacity_now"]), int(got["capacity_after"]), "capacity unchanged")
	t.eq(f.meta.warehouse.page_count(), 3, "preview is read only")
	var lay := P.layout(f.meta.warehouse)
	var done := desk.adjust(got)
	t.eq(String(done["why"]), "", "adjust ok")
	t.eq(int(done["after"]), 3, "no page dropped")
	t.eq(P.layout(f.meta.warehouse), lay, "uids, pages, cells unchanged")
	t.eq(_levels(f), levels, "real levels untouched")
	Support.cleanup(PREFIX + "last")


static func run_middle_gap_then_move_last(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "gap")
	var a := _put(f, 0, Vector2i(0, 0))
	var b := _put(f, 2, Vector2i(0, 0))
	var desk := Run.open(f, OFF)
	t.eq(_states(desk.preview()), [P.KEEP, P.KEEP_GAP, P.KEEP_OCCUPIED], "middle empty page kept while page 3 is used")
	# 移走末件 → 两个空尾页都能收
	t.check(f.meta.warehouse.remove(b.uid) != null, "last item moved away")
	var got := desk.preview()
	t.eq(_states(got), [P.KEEP, P.DROP, P.DROP], "now both tail pages are empty")
	t.eq(int(got["capacity_after"]) * 3, int(got["capacity_now"]), "capacity after = one page")
	var done := desk.adjust(got)
	t.eq(String(done["why"]), "", "adjust ok")
	t.eq([int(done["before"]), int(done["after"]), int(done["dropped"])], [3, 1, 2], "3 -> 1, dropped 2")
	t.eq(f.meta.warehouse.page_of(a.uid), 0, "page 1 item still on page 1")
	t.eq(f.meta.warehouse.get_item(a.uid).origin, Vector2i(0, 0), "same cell")
	t.eq(f.meta.warehouse.item_count(), 1, "count")
	Support.cleanup(PREFIX + "gap")


static func run_stale_preview_keeps_new_item(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	_put(f, 0, Vector2i(0, 0))
	var desk := Run.open(f, OFF)
	var old := desk.preview()
	t.eq(_states(old), [P.KEEP, P.DROP, P.DROP], "old preview would drop 2 pages")
	var late := _put(f, 2, Vector2i(3, 2))
	t.check(late != null, "item added to page 3 after the preview")
	var lay := P.layout(f.meta.warehouse)
	var done := desk.adjust(old)
	t.eq(String(done["why"]), P.WHY_STALE, "old preview refused")
	t.eq(f.meta.warehouse.page_count(), 3, "occupied page not removed")
	t.eq(P.layout(f.meta.warehouse), lay, "nothing moved")
	# 伪造凭据（needed 改小）也没用：调整前重算
	var fresh := desk.preview()
	var forged := fresh.duplicate(true)
	forged["needed"] = 1
	t.eq(String(desk.adjust(forged)["why"]), "", "forged needed ignored, live occupancy decides")
	t.eq(f.meta.warehouse.page_of(late.uid), 2, "late item stays on page 3")
	t.eq(String(desk.adjust({})["why"]), P.WHY_BAD_TICKET, "empty ticket")
	# 等级变了也作废
	var before_lv := desk.preview()
	f.meta.tech_levels["safe_box"] = 1
	t.eq(String(desk.adjust(before_lv)["why"]), P.WHY_STALE, "level change after preview: stale")
	Support.cleanup(PREFIX + "stale")


static func run_quick_off_on(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "toggle")
	var a := _put(f, 1, Vector2i(2, 2))
	var levels := _levels(f)
	var on := Run.open(f, {})
	var off := Run.open(f, OFF)
	var lay := P.layout(f.meta.warehouse)
	for i in 3:
		t.eq(String(off.refresh()["why"]), "", "off %d applied" % i)
		t.eq(f.meta.warehouse.page_count(), 2, "off %d: page 2 occupied -> 2 pages" % i)
		t.eq(String(on.refresh()["why"]), "", "on %d applied" % i)
		t.eq(f.meta.warehouse.page_count(), 3, "on %d: back to 3, not 5" % i)
	t.eq(P.layout(f.meta.warehouse), lay, "layout same after toggles")
	t.eq(_levels(f), levels, "levels untouched")
	# 再开一次、预览：没有 add 行，不重复扩页
	var got := on.preview()
	t.eq(_states(got), [P.KEEP, P.KEEP, P.KEEP], "restore: no extra pages")
	# 关全部效果（总键）同样保物
	var all_off := Run.open(f, {K.TECH_EFFECTS: false})
	t.eq(String(all_off.refresh()["why"]), "", "all effects off")
	t.eq(f.meta.warehouse.page_of(a.uid), 1, "item kept on page 2")
	# 对照：原 Mod103Effects.apply 同样不删有物页，但要靠原规则告警；本卡先核占用，交的页数正好
	var raw := E.derive(f.meta, f.tech_defs, K.snapshot(OFF))
	t.eq(int((raw["effects"] as Dictionary)["warehouse_pages"]), 1, "contrast: raw target 1")
	Support.cleanup(PREFIX + "toggle")


static func run_two_save_load_rounds(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	var a := _put(f, 0, Vector2i(0, 0))
	var b := _put(f, 1, Vector2i(4, 3))
	var desk := Run.open(f, OFF)
	t.eq(String(desk.adjust(desk.preview())["why"]), "", "adjust before save")
	t.eq(f.meta.warehouse.page_count(), 2, "2 pages (page 2 used)")
	var lay := P.layout(f.meta.warehouse)
	var levels := _levels(f)
	var m := f.meta
	for rnd in 2:
		var back := MetaState.from_dict(m.to_dict(), f.items, f.meta_rules, f.tech_defs)
		t.check(back != null, "round %d loaded" % rnd)
		t.eq(back.warehouse.page_count(), 3, "round %d: load derives real level -> 3" % rnd)
		t.eq(P.layout(back.warehouse), lay, "round %d: same uid/page/cells" % rnd)
		t.eq(E._plain(back.tech_levels), levels, "round %d: levels" % rnd)
		var got := P.preview(back, f.tech_defs, K.snapshot(OFF))
		t.eq(_states(got), [P.KEEP, P.KEEP_OCCUPIED, P.DROP], "round %d: states" % rnd)
		t.eq(String(P.adjust(back, f.tech_defs, K.snapshot(OFF), got)["why"]), "", "round %d: adjust" % rnd)
		t.eq(back.warehouse.page_count(), 2, "round %d: 2 pages" % rnd)
		t.eq(P.layout(back.warehouse), lay, "round %d: layout after adjust" % rnd)
		m = back
	t.eq(m.warehouse.get_item(b.uid).origin, Vector2i(4, 3), "b origin kept")
	t.eq(m.warehouse.page_of(a.uid), 0, "a page kept")
	Support.cleanup(PREFIX + "save")


static func run_empty_and_growth(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "grow")
	var desk := Run.open(f, OFF)
	var got := desk.preview()
	t.eq(int(got["last_used"]), -1, "empty warehouse")
	t.eq(_states(got), [P.KEEP, P.DROP, P.DROP], "empty: drop tail")
	desk.adjust(got)
	t.eq(f.meta.warehouse.page_count(), 1, "1 page")
	var on := Run.open(f, {})
	var up := on.preview()
	t.eq(_states(up), [P.KEEP, P.ADD, P.ADD], "on: add 2 pages")
	t.eq(String(on.adjust(up)["why"]), "", "adjust grows")
	t.eq(f.meta.warehouse.page_count(), 3, "3 pages")
	t.eq(_states(on.preview()), [P.KEEP, P.KEEP, P.KEEP], "second adjust: nothing to add")
	t.eq(int(on.adjust(on.preview())["added"]), 0, "no double growth")
	t.eq(String(P.preview(null, [], {})["why"]), P.WHY_NO_META, "no meta")
	Support.cleanup(PREFIX + "grow")
