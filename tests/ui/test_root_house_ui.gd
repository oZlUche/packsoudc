extends RefCounted
## HIDDEN-06 根下人家：背包里拔出洞口 → 先看代价 → 进去 → 框一块、按键才扣行动钟 → 拿到弹提示 → 存退续玩 → 走了合上 → 回营图鉴

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_map06_roots.gd")
const PREFIX := "root_house_ui"


static func key(m, name_: String) -> Button:
	return m.house_box().find_child(name_, true, false) as Button


static func open(game) -> RunState:
	var f: GameFlow = game.flow
	f.meta.set_flag(&"guide_roots", 1)
	f.meta.grant_unlock(&"main:tangled_wood")
	var rs := f.begin(f.chapter_of(&"tangled_wood"), null, 3)
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	rs.hunters = null
	return f.run


static func pull(game, n: int) -> void:
	var bag := R._clear(game.flow.run)
	for c in bag.slice(0, n):
		game.flow.run.board.add_root(c, 6)
	game.base().pull_roots(bag[0])
	game.base()._show_gifts()
	game.base().close_gifts()


static func still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_house()


static func frame_house(t: TestCase, root: Window) -> void:
	t.begin("HIDDEN-06 · 从拔根走到出门")
	var game = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	var r := open(game)
	var m = game.base()
	still(m)
	pull(game, 4)
	t.check(r.root_house.is_empty() and not m._house_button.visible, "4 格：只给提示，没有键")
	pull(game, 5)
	still(m)
	var node: int = r.travel.current_id
	t.check(m._house_button != null and m._house_button.visible and String(m._view.store_labels.get(node, "")).contains("根下人家"), "亮出键，点上有记号")
	var clock: int = r.travel.clock.total
	m._house_button.pressed.emit()
	t.check(key(m, "Enter") != null and not RootHouse.inside(r), "先写代价，还没进去")
	key(m, "Stay").pressed.emit()
	t.check(m.house_box() == null and RootHouse.can_enter(r), "先不去：洞口还在")
	m._house_button.pressed.emit()
	key(m, "Enter").pressed.emit()
	t.check(RootHouse.inside(r) and m.house_box().board() != null and key(m, "Cut").disabled, "进来了，没框之前不能砍")
	r.root_house.items = [{"id": "root_knot", "n": 2, "x": 0, "y": 0, "rot": 0, "got": false}, {"id": "chain_mail", "n": 1, "x": 3, "y": 0, "rot": 0, "got": false}] as Array[Dictionary]
	var floor_: RootHouseFloor = m.house_box().board()
	t.eq([RootHouseFloor.box_at(Vector2(1, 1)), RootHouseFloor.box_at(Vector2(431, 359)), RootHouseFloor.box_at(Vector2(216, 144))], [Vector2i.ZERO, Vector2i(4, 3), Vector2i(2, 1)], "框跟着鼠标，贴边往里收")
	floor_.pick(Vector2i(3, 0))
	t.eq([floor_.cut, r.travel.clock.total, int(r.root_house.cuts), key(m, "Cut").disabled], [Vector2i(3, 0), clock, 0, false], "框住了：还没扣")
	key(m, "Cut").pressed.emit()
	t.eq([r.travel.clock.total, int(r.root_house.cuts)], [clock + 1, 1], "确认才扣")
	t.check(m.house_box() != null and m.house_box().find_child("Found", true, false) != null and m.gift_popup() == null, "露出一角：写名字，拿不走")
	t.check(f.save_and_quit() and f.continue_run(), "在里面存退、续玩")
	r = f.run
	m = game.base()
	still(m)
	t.check(m.house_box() != null and int(r.root_house.cuts) == 1 and (r.root_house.open as Array).size() == 4, "续玩时窗自己开着，地板没变")
	m.house_box().board().pick(Vector2i(0, 0))
	key(m, "Cut").pressed.emit()
	m._show_gifts()
	t.check(m.gift_popup() != null and r.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"root_knot").size() >= 2, "拿到：弹提示，东西在地上")
	m.close_gifts()
	still(m)
	t.check(m.house_box() != null, "关掉提示，窗还在")
	key(m, "Leave").pressed.emit()
	still(m)
	t.check(not RootHouse.inside(r) and m.house_box() == null and not m._house_button.visible and not m._view.store_labels.has(node), "走了：键和记号都没了")
	r.fail(&"abandon")
	f.resume()
	f.finish_result()
	t.check(MetaSave.read(f.items, f.meta_path).root_house_learned, "记进存档")
	var camp = game.base()
	camp.open_shelf("codex")
	camp._codex_filter_btns.cores.pressed.emit()
	t.check(camp._journal_page.find_child("RootHouseKnowledge", true, false) != null, "图鉴有一条")
	game.queue_free()
	S.cleanup(PREFIX)
