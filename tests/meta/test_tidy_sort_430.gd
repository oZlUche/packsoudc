## 430（作者 2026-12-04）：仓库「整理」三种排法 —— 按类型（默认）/ 按大小 / 按稀有度；三种都跨页、放不下整批回滚；
## 选择记进存档；基地仓库页与开局屏整理键旁三枚排法键，点哪枚按哪种排、马上整理一遍
extends RefCounted

const META := "user://test_430_meta.json"
const SETTINGS := "user://test_430_settings.json"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 三件：一把刀（武器，类型排第一）、最大的非武器（大小排第一）、比它们都稀有的小件非武器（稀有度排第一）
static func _pool(db: ItemDatabase) -> Array:
	var knife := db.get_def(&"knife")
	var biggest: ItemDef = null
	for id in db.ids():
		var d := db.get_def(id)
		if d == null or d.is_bag or GridTidy.kind_of(d) == 0 or d.cell_count() > 12:
			continue
		if biggest == null or d.cell_count() > biggest.cell_count():
			biggest = d
	var rarest: ItemDef = null
	for id in db.ids():
		var d := db.get_def(id)
		if d == null or d.is_bag or GridTidy.kind_of(d) == 0 or d.cell_count() >= biggest.cell_count():
			continue
		if d.rarity <= maxi(knife.rarity, biggest.rarity):
			continue
		if rarest == null or d.rarity > rarest.rarity:
			rarest = d
	return [knife, biggest, rarest]


static func _top_left(pages: Array[GridInventory]) -> ItemDef:
	for inst in pages[0].items():
		var item := inst as ItemInstance
		if item.origin == Vector2i.ZERO:
			return item.def
	return null


static func run_modes(t: TestCase) -> void:
	t.begin("430 · GridTidy 三种排法：左上第一件分别是类型最前 / 最大 / 最稀有；跨页件数不变")
	ItemInstance.reset_uid_counter()
	var db := _db()
	var pool := _pool(db)
	t.check(pool[0] != null and pool[1] != null and pool[2] != null, "挑出了刀、大件、稀有小件")
	if pool.has(null):
		return
	var w := Warehouse.new(Vector2i(10, 8), MetaState.WAREHOUSE_ID, 2)
	# 倒着放进第二页，确认整理会搬回第一页
	for i in range(pool.size() - 1, -1, -1):
		t.check(w.page(1).try_add(ItemInstance.create(pool[i])), "放进第二页 %s" % pool[i].id)
	var expect := {GridTidy.SORT_KIND: pool[0], GridTidy.SORT_SIZE: pool[1], GridTidy.SORT_RARITY: pool[2]}
	for mode in [GridTidy.SORT_SIZE, GridTidy.SORT_RARITY, GridTidy.SORT_KIND]:
		t.check(GridTidy.tidy_all(w.pages, mode), "排法 %d 整理成功" % mode)
		t.eq(w.item_count(), 3, "件数不变")
		t.eq(w.page(0).item_count(), 3, "都回到第一页")
		var tl := _top_left(w.pages)
		t.eq(tl.id if tl != null else &"", (expect[mode] as ItemDef).id, "排法 %d 左上第一件" % mode)
	t.eq(GridTidy.sorter(99), GridTidy.sorter(GridTidy.SORT_KIND), "不认识的排法当按类型")


static func run_save(t: TestCase) -> void:
	t.begin("430 · 排法记进存档：默认按类型；往返不丢；坏值夹回范围")
	var db := _db()
	var m := MetaState.new(GameFlow.load_meta_rules())
	t.eq(m.tidy_sort, GridTidy.SORT_KIND, "默认按类型")
	m.tidy_sort = GridTidy.SORT_RARITY
	var d := m.to_dict()
	var back := MetaState.from_dict(d, db, GameFlow.load_meta_rules())
	t.eq(back.tidy_sort, GridTidy.SORT_RARITY, "往返不丢")
	d["tidy_sort"] = 7
	t.eq(MetaState.from_dict(d, db, GameFlow.load_meta_rules()).tidy_sort, 2, "坏值夹回")
	d.erase("tidy_sort")
	t.eq(MetaState.from_dict(d, db, GameFlow.load_meta_rules()).tidy_sort, GridTidy.SORT_KIND, "老档没有这项：按类型")


static func frame_panel(t: TestCase, root: Window) -> void:
	t.begin("430 · 仓库面板：整理键旁三枚排法键，按下态 = 记住的排法；点另一枚换排法并马上整理")
	ItemInstance.reset_uid_counter()
	var db := _db()
	var pool := _pool(db)
	if pool.has(null):
		t.check(false, "挑不出三件")
		return
	var f := GameFlow.new(db, EnemyDatabase.new(), SetDatabase.new(), MetaState.new(GameFlow.load_meta_rules()))
	f.meta_path = META
	f.settings_path = SETTINGS
	f.meta.tidy_sort = GridTidy.SORT_SIZE
	for def in pool:
		f.meta.warehouse.try_add(ItemInstance.create(def))
	var panel = load("res://ui/game/warehouse_panel.gd").new()
	root.add_child(panel)
	panel.setup(f, UiPalette.cjk_font())
	var bar: TidySortBar = panel.find_child("TidySortBar", true, false)
	t.not_null(bar, "有排法键")
	if bar != null:
		t.eq(bar.mode(), GridTidy.SORT_SIZE, "按下的是记住的那枚")
		bar.pick(GridTidy.SORT_RARITY)
		t.eq(f.meta.tidy_sort, GridTidy.SORT_RARITY, "记下新排法")
		var tl := _top_left(f.meta.warehouse.pages)
		t.eq(tl.id if tl != null else &"", (pool[2] as ItemDef).id, "马上按稀有度整理了")
		panel.tidy()
		t.eq(f.meta.warehouse.item_count(), 3, "整理键照记住的排法再排一遍，件数不变")
	panel.queue_free()
	MetaSave.remove(META)
	GameSettings.remove(SETTINGS)
