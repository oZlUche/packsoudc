## MOD-215：仓库单页和跨页整理的预览与提交（真 GameFlow + 局外仓库；隔离局外档）。
extends RefCounted

const Q := preload("res://core/run/mod_215/mod215_warehouse_tidy.gd")
const META := "user://test_mod215_meta.json"
const SETTINGS := "user://test_mod215_settings.json"
## 第二页上的几件：武器、异形件、旋转摆的长件、小件（覆盖三种排法的主键）
const MIX: Array[StringName] = [&"knife", &"beast_ribs", &"coarse_wheat_bundle", &"styptic_dressing", &"undying_ember", &"cleaver", &"antler"]
## 4×3 一页、原样摆着，整理排不回去（异形件装箱）
const JAM := [[&"undying_ember", Vector2i(3, 2), 3], [&"coarse_wheat_bundle", Vector2i(1, 0), 2], [&"beast_ribs", Vector2i(0, 2), 1],
	[&"styptic_dressing", Vector2i(0, 0), 2]]

static var _db_cache: ItemDatabase = null


static func db() -> ItemDatabase:
	if _db_cache == null:
		_db_cache = ItemDatabase.new()
		_db_cache.load_dir()
	return _db_cache


## 局外仓库两页：第一页空着，东西都乱放在第二页（含旋转）。写过一次局外
static func flow() -> GameFlow:
	var f := GameFlow.new(db(), EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	f.meta_path = META
	f.settings_path = SETTINGS
	f.meta.warehouse.set_page_count(2)
	var p := f.meta.warehouse.page(1)
	var spots := [Vector2i(9, 7), Vector2i(0, 5), Vector2i(6, 0), Vector2i(3, 3), Vector2i(8, 2), Vector2i(4, 6), Vector2i(1, 1)]
	for i in MIX.size():
		var inst := ItemInstance.create(db().get_def(MIX[i]))
		inst.uid = f.meta.allocate_uid()
		var ok := false
		for rot in [1, 0, 2, 3]:
			if p.place(inst, spots[i], rot):
				ok = true
				break
		if not ok:
			p.try_add(inst)
	MetaSave.write(f.meta, f.meta_path)
	return f


static func layout(w: Warehouse) -> Dictionary:
	var out := {}
	for i in w.page_count():
		for v in w.page(i).items():
			var inst := v as ItemInstance
			out[inst.uid] = [i, inst.origin.x, inst.origin.y, inst.rotation]
	return out


## 锁、置入序号、state 原文（不该变的）
static func marks(w: Warehouse) -> Dictionary:
	var out := {}
	for i in w.page_count():
		for v in w.page(i).items():
			var inst := v as ItemInstance
			out[inst.uid] = [inst.is_locked_by_player(), inst.placed_seq, JSON.stringify(inst.state, "", true)]
	out["seq"] = w.pages.map(func(p): return (p as GridInventory).place_seq)
	return out


static func disk(f: GameFlow) -> Dictionary:
	var m := MetaSave.read(f.items, f.meta_path, f.meta_rules)
	return layout(m.warehouse) if m != null else {}


## 原排序对照：在仓库副本上直接跑原 GridTidy
static func original(f: GameFlow, scope: String, page: int, mode: int) -> Dictionary:
	var keep := ItemInstance._next_uid
	var w := Warehouse.new(f.meta.warehouse.page_size, MetaState.WAREHOUSE_ID, f.meta.warehouse.page_count())
	for i in f.meta.warehouse.page_count():
		w.pages[i] = GridInventory.from_dict(f.meta.warehouse.page(i).to_dict(), f.items, f.meta.warehouse.page(i).size)
	ItemInstance._next_uid = keep
	if scope == Q.SCOPE_PAGE:
		GridTidy.tidy(w.page(page), mode)
	else:
		GridTidy.tidy_all(w.pages, mode)
	return layout(w)


static func block(path: String) -> String:
	var held := ProjectSettings.globalize_path(AtomicFile.tmp_path(path))
	DirAccess.make_dir_recursive_absolute(held)
	return held


static func cleanup() -> void:
	MetaSave.remove(META)
	GameSettings.remove(SETTINGS)


static func run_modes(t: TestCase) -> void:
	t.begin("MOD-215 · 三种排法：预览 = 原 GridTidy 排出来的；确认后真页 = 预览；写了局外；两轮读回一致；锁、置入序号、state 不变")
	for mode in [GridTidy.SORT_KIND, GridTidy.SORT_SIZE, GridTidy.SORT_RARITY]:
		var f := flow()
		f.meta.warehouse.page(1).items()[1].state[ItemInstance.LOCKED_KEY] = true
		var g: Mod215WarehouseTidy = Q.new(f)
		var want := original(f, Q.SCOPE_ALL, 0, mode)
		var before := layout(f.meta.warehouse)
		var m0 := marks(f.meta.warehouse)
		var uid0 := ItemInstance._next_uid
		var pv := g.preview(Q.SCOPE_ALL, 0, mode)
		t.check(bool(pv["ok"]), "排法 %d：预览过了" % mode)
		t.eq(pv["plan"], want, "排法 %d：预览 = 原排序" % mode)
		t.eq(layout(f.meta.warehouse), before, "排法 %d：预览不动真页" % mode)
		t.eq(ItemInstance._next_uid, uid0, "排法 %d：预览不耗物品编号" % mode)
		t.check(int(pv["moved"]) > 0, "排法 %d：有东西要挪" % mode)
		var r := g.confirm(pv["ticket"], "c")
		t.eq([r["ok"], r["saved"], r["moved"]], [true, true, pv["moved"]], "排法 %d：确认成了" % mode)
		t.eq(layout(f.meta.warehouse), want, "排法 %d：真页 = 预览" % mode)
		t.eq(marks(f.meta.warehouse), m0, "排法 %d：锁、置入序号、state 都没变" % mode)
		t.eq(disk(f), want, "排法 %d：盘上一致（第一轮读回）" % mode)
		t.eq(disk(f), want, "排法 %d：第二轮读回一致" % mode)
		t.eq(f.meta.tidy_sort, 0, "排法 %d：不改记住的排法" % mode)
		var r2 := g.confirm(pv["ticket"], "c")
		t.eq([r2["ok"], r2["replayed"]], [true, true], "排法 %d：重复确认 = 重放" % mode)
		t.eq(g.confirm(pv["ticket"], "d")["why"], Q.STALE, "排法 %d：换请求号拿旧报价 = 过期" % mode)
	cleanup()


static func run_page_and_switches(t: TestCase) -> void:
	t.begin("MOD-215 · 单页整理、空页、开关：关跨页仍能整当前页；关整理拒、手动搬照旧；不是自由页拒；只读拒")
	var f := flow()
	var g: Mod215WarehouseTidy = Q.new(f)
	t.eq(g.preview(Q.SCOPE_PAGE, 0)["why"], Q.EMPTY, "空页：没东西")
	var pv := g.preview(Q.SCOPE_PAGE, 1)
	t.eq(pv["plan"], original(f, Q.SCOPE_PAGE, 1, 0), "单页预览 = 原 tidy")
	t.check((pv["plan"] as Dictionary).values().all(func(v): return int(v[0]) == 1), "单页：都留在第二页")
	f.module_switches = {String(Q.KEY_CROSS): false}
	t.eq(g.preview(Q.SCOPE_ALL, 1)["why"], Q.CROSS_OFF, "关跨页：整仓库拒")
	var r := g.confirm(pv["ticket"], "p")
	t.eq([r["ok"], r["scope"]], [true, Q.SCOPE_PAGE], "关跨页：当前页照样整")
	t.eq(layout(f.meta.warehouse), pv["plan"], "单页真页 = 预览")
	f.module_switches = {String(Q.KEY_TIDY): false}
	t.eq(g.preview(Q.SCOPE_PAGE, 1)["why"], Q.OFF, "关整理：拒")
	var inst := f.meta.warehouse.page(1).items()[0] as ItemInstance
	t.check(InventoryService.transfer_auto(f.meta.warehouse.page(1), inst.uid, f.meta.warehouse.page(0)), "关整理：手动搬照旧")
	f.module_switches = {}
	t.eq(g.preview(Q.SCOPE_PAGE, 5)["why"], Q.BAD_PAGE, "没有这一页")
	t.eq(g.preview("x", 0)["why"], Q.BAD_SCOPE, "范围不认识")
	t.eq(g.preview(Q.SCOPE_ALL, 0, 7)["why"], Q.BAD_MODE, "排法不认识")
	f.meta.warehouse.page(0).requires_bag = true
	t.eq(g.preview(Q.SCOPE_ALL, 0)["why"], Q.NOT_FREE, "要求包的格子不整")
	f.meta.warehouse.page(0).requires_bag = false
	f.newer_slot = 1
	t.eq(g.preview(Q.SCOPE_ALL, 0)["why"], Q.READ_ONLY, "只读档")
	f.newer_slot = 0
	t.eq(f.meta.warehouse.page_count(), 2, "页数没动")
	cleanup()


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-215 · 预览后调页、移物、换朝向 → 过期，真页不动")
	var f := flow()
	var g: Mod215WarehouseTidy = Q.new(f)
	var pv := g.preview(Q.SCOPE_ALL, 0)
	f.meta.warehouse.set_page_count(3)
	var keep := layout(f.meta.warehouse)
	t.eq(g.confirm(pv["ticket"], "a")["why"], Q.STALE, "加了一页")
	t.eq(layout(f.meta.warehouse), keep, "真页不动")
	f.meta.warehouse.set_page_count(2)
	pv = g.preview(Q.SCOPE_ALL, 0)
	var p := f.meta.warehouse.page(1)
	var inst := p.items()[0] as ItemInstance
	p.remove(inst.uid)
	f.meta.warehouse.page(0).try_add(inst)
	keep = layout(f.meta.warehouse)
	t.eq(g.confirm(pv["ticket"], "a")["why"], Q.STALE, "移了一件")
	t.eq(layout(f.meta.warehouse), keep, "真页不动")
	pv = g.preview(Q.SCOPE_ALL, 0)
	t.check(bool(g.confirm(pv["ticket"], "a")["ok"]), "拒过的请求号重新预览后可以再试")
	cleanup()


static func run_cant_fit(t: TestCase) -> void:
	t.begin("MOD-215 · 排序后无法排回：预览就拒，真页原样；原 tidy 也原样回滚")
	var f := flow()
	f.meta.warehouse = Warehouse.new(Vector2i(4, 3), MetaState.WAREHOUSE_ID, 1)
	for j in JAM:
		var inst := ItemInstance.create(f.items.get_def(j[0]))
		inst.uid = f.meta.allocate_uid()
		f.meta.warehouse.page(0).place(inst, j[1], int(j[2]))
	t.eq(f.meta.warehouse.item_count(), JAM.size(), "四件摆进 4×3")
	var keep := layout(f.meta.warehouse)
	var g: Mod215WarehouseTidy = Q.new(f)
	t.eq(g.preview(Q.SCOPE_PAGE, 0)["why"], Q.CANT_FIT, "预览：排不回")
	t.eq(g.preview(Q.SCOPE_ALL, 0)["why"], Q.CANT_FIT, "跨页同样")
	t.eq(layout(f.meta.warehouse), keep, "真页原样")
	t.check(not GridTidy.tidy(f.meta.warehouse.page(0)), "原 tidy：返回 false")
	t.eq(layout(f.meta.warehouse), keep, "原 tidy：原样")
	cleanup()


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-215 · 保存失败：整批退回原页原坐标原朝向，盘上原样；拿掉阻碍同一请求号重试成了。原整理不写局外")
	var f := flow()
	var g: Mod215WarehouseTidy = Q.new(f)
	var keep := layout(f.meta.warehouse)
	var m0 := marks(f.meta.warehouse)
	var pv := g.preview(Q.SCOPE_ALL, 0)
	var held := block(f.meta_path)
	var r := g.confirm(pv["ticket"], "w")
	t.eq(r["why"], Q.WRITE_FAILED, "写不成")
	t.eq(layout(f.meta.warehouse), keep, "真页整批退回")
	t.eq(marks(f.meta.warehouse), m0, "退回不算置入：置入序号不变")
	t.eq(disk(f), keep, "盘上原样")
	DirAccess.remove_absolute(held)
	var r2 := g.confirm(pv["ticket"], "w")
	t.eq([r2["ok"], r2["replayed"]], [true, false], "拿掉阻碍：同一请求号重试成了")
	t.eq(disk(f), pv["plan"], "盘上是整理后的")
	# 原入口对照：整理不写局外
	var h := flow()
	var h_keep := layout(h.meta.warehouse)
	t.check(GridTidy.tidy_all(h.meta.warehouse.pages, 0), "原 tidy_all 排了")
	t.eq(disk(h), h_keep, "原：盘上还是整理前（要等别的动作顺带写）")
	cleanup()
