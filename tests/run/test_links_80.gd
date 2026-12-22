extends RefCounted

const Camp := preload("res://ui/game/rest_camp_screen.gd")
const Ledger := preload("res://tests/run/test_p02_ledger.gd")
const Haul := preload("res://core/run/remote_haul.gd")


static func run_links(t: TestCase) -> void:
	t.begin("拼装预留与引星回收依赖 · 注入角色和已取得状态")
	var r := Ledger.Preview._run(Ledger.Base._content(), 5)
	var start: int = r.map.entry_ids[0]
	t.check(r.pick_spawn(start), "出生")
	r.character_id = &"scavenger"
	var node := r.map.get_node(start)
	node.type = &"rest"
	var lv := LevelModule.of(r)
	t.check(Camp.assembly_preview(r, node, []).is_empty(), "无牌不开放")
	if lv == null:
		t.check(false, "升级模块")
		r.dispose()
		return
	lv.taken["card_scavenger_assemble"] = 1
	lv.taken["card_scavenger_book"] = 2
	var board := r.board
	r.board = GridInventory.new(Vector2i(8, 8), 97)
	for i in 3:
		t.check(r.board.try_add(ItemInstance.create(r.items.get_def(&"iron_ore"))), "材料")
	var before := r.board.to_dict()
	var data := Camp.assembly_preview(r, node, [])
	t.eq(data.get("known", []).size(), 7, "七种图样")
	var rows: Array = data.get("units", [])
	t.eq(rows.size(), 3, "三件材料")
	t.check(Camp.assembly_preview(r, node, rows).get("valid", false), "可预留")
	t.eq(r.board.to_dict(), before, "不扣料")
	node.type = &"search"
	t.check(Camp.assembly_preview(r, node, rows).is_empty(), "非休息点拒绝")
	r.board = board
	r.character_id = &"astrologer"
	var a := ItemInstance.create(r.items.get_def(&"iron_ore"))
	var b := ItemInstance.create(a.def)
	t.check(r.storage.admit(a) and r.storage.admit(b), "起点留物")
	var dest: int = r.travel.available_moves()[0]
	r.travel.on_node_event = func(_n): pass
	t.check(r.step_to(dest), "进入相邻节点")
	r.map.get_node(dest).type = &"extract"
	r.map.layout_meta["star_guide"] = {"path": [start, dest], "kind": "extract", "target": dest, "arrived": true}
	var loaded := Ledger._reload(r)
	var original := loaded.board
	loaded.board = GridInventory.new(Vector2i(8, 8), 96)
	var duplicate := ItemInstance.create(a.def)
	duplicate.uid = a.uid
	t.check(loaded.board.try_add(duplicate), "构造棋盘同号")
	var src := NodeStorageModule.of(loaded).stored_at(start)
	var conflict: ItemInstance = src.filter(func(it): return it.uid == a.uid)[0]
	t.check(not Haul.commit(loaded, "star", [{"node": start, "item": conflict}]), "棋盘同号整批拒绝")
	t.eq(NodeStorageModule.of(loaded).stored_at(start).size(), 2, "冲突源保留")
	loaded.board = original
	var options := Haul.options(loaded, "star")
	t.eq(options.size(), 2, "读档后起点可选")
	t.check(not Haul.commit(loaded, "star", options), "不得拿两件")
	if options.size() == 2:
		t.check(Haul.commit(loaded, "star", [options[0]]), "实际取回一件")
		t.check(not Haul.commit(loaded, "star", [options[1]]), "不可再取")
		t.check(loaded.storage.get_item(options[0].item.uid) == options[0].item, "只迁移原件")
		var again := Ledger._reload(loaded)
		t.check(Haul.options(again, "star").is_empty(), "末站额度持久化")
		again.dispose()
	loaded.dispose()
	r.dispose()
