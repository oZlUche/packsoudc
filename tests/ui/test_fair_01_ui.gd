## FAIR-01 大集那一页：直接开营地，不走一局
extends RefCounted

const B := preload("res://tests/ui/test_array_bench_ui.gd")
const Base := preload("res://tests/ui/test_setup_180.gd")


static func _open(game: Node, stalls: Array, p_seed: int = 7) -> Node:
	var f: GameFlow = game.flow
	f.meta.fair = {"open": true, "n": 1, "seed": p_seed, "stalls": stalls, "done": {}}
	f._go(GameFlow.Screen.META)
	game.base().show_tab("fair")
	return game.base().fair_panel()


static func _bye(game: Node) -> void:
	game.queue_free()
	Base.Support.cleanup(B.PREFIX)


static func _find(p: Node, id: String) -> Node:
	return p._body.find_child(id, true, false)


static func frame_comes(t: TestCase, root: Window) -> void:
	t.begin("FAIR-01 · 大集开着才有这一页和那枚键；来的那次说一句，只说一次")
	var game := B._game(root)
	var f: GameFlow = game.flow
	f.meta.fair = {}
	f._go(GameFlow.Screen.META)
	t.check(not game.base()._sub_listed("fair") and not game.base()._fair_key.visible, "没来：什么都没有")
	var p := _open(game, CampFair.STALLS.slice(0, 6))
	t.check(p != null and p.is_visible_in_tree(), "来了：有这一页")
	if p == null:
		_bye(game)
		return
	t.check(game.base()._fair_key.visible, "出征页上有键")
	t.check(bool(f.meta.fair.get("told", false)), "说过一句")
	t.eq(p._list.get_child_count(), 6, "六个摊子")
	for id: String in CampFair.stalls(f.meta):
		p.show_stall(id)
		t.check(p._body.get_child_count() >= 2, "%s 有内容" % id)
	_bye(game)


static func frame_picks(t: TestCase, root: Window) -> void:
	t.begin("FAIR-01 · 点着挑：没挑齐按不动；再点一下放下；挑多了顶掉最早的；做过就换成结果")
	var game := B._game(root)
	var f: GameFlow = game.flow
	for inst: ItemInstance in f.meta.warehouse.items():
		f.meta.warehouse.remove(inst.uid)
	for id: StringName in [&"club", &"broadsword", &"cabbage", &"rope_coil"]:
		B._own(f, id)
	var p := _open(game, ["weigh", "grind", "books"])
	p.show_stall("weigh")
	t.eq(_find(p, "Flow").get_child_count(), 4, "四样")
	t.check((_find(p, "Go") as Button).disabled, "没挑")
	for id in ["cabbage", "club", "broadsword"]:
		p._pick(id, 3)
	t.check(not (_find(p, "Go") as Button).disabled, "齐了")
	p._pick("cabbage", 3)
	t.eq(p.picks, ["club", "broadsword"], "再点放下")
	p._pick("cabbage", 3)
	p._pick("rope_coil", 3)
	t.eq(p.picks, ["broadsword", "cabbage", "rope_coil"], "多了顶掉最早的")
	p.picks = ["club", "broadsword", "cabbage"]
	p._fill()
	var funds := f.meta.funds
	(_find(p, "Go") as Button).pressed.emit()
	t.eq(f.meta.funds, funds + 50, "猜对了")
	t.check(_find(p, "Top") != null and _find(p, "Go") == null, "换成结果")
	t.check((p._list.get_node("weigh/Done") as Label).text != "", "左边标上逛过了")
	p.show_stall("books")
	t.check(_find(p, "Tiles") == null, "没有纸：说一句")
	_bye(game)


static func frame_rings(t: TestCase, root: Window) -> void:
	t.begin("FAIR-01 · 套圈：买圈前看得见有几件，点下去才翻开；套中的弹【获得】")
	var game := B._game(root)
	var f: GameFlow = game.flow
	f.meta.funds = 100
	var p := _open(game, ["rings"], 3)
	t.check(not p.ground.live and p.ground._covered().size() == 8, "八件都盖着")
	(_find(p, "Go") as Button).pressed.emit()
	t.check(p.ground.live and f.meta.funds == 90, "买了圈")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(2.0, 1.0) * p.GROUND_CELL     # 圈心
	p.ground._gui_input(ev)
	t.eq(p.ground.at, Vector2i(1, 0), "圈比在鼠标底下")
	var hit := Vector2i(-1, -1)
	var ground := CampFair.lumps(f.meta, f.items)
	for y in 3:
		for x in 5:
			if hit.x < 0 and not CampFair.ringed(ground, [[x, y]]).is_empty():
				hit = Vector2i(x, y)
	p.lay(hit)
	t.check(p.ground._covered().size() < 8, "翻开了")
	t.check(game.base()._camp_gift_popup != null, "弹【获得】")
	game.base().close_camp_gift()
	_bye(game)


static func frame_lift(t: TestCase, root: Window) -> void:
	t.begin("FAIR-01 · 抬重：选包、双击上包算一次、拿下来又一次；重开这一页摆法还在；样品进不了仓库")
	var game := B._game(root)
	var f: GameFlow = game.flow
	var p := _open(game, ["lift", "tale"], 11)
	p.show_stall("lift")
	t.check(p.board == null and p.pile.item_count() == 12, "没选包：只有那堆东西（%d 件都摆得下）" % p.pile.item_count())
	(_find(p, "Pack_1") as Button).pressed.emit()
	t.eq(p.board.size, CampFair.PACKS[1], "选了第二只")
	var first: ItemInstance = p.pile.items()[0]
	t.check(p.quick_move(_find(p, "Pile"), first.uid), "双击上包")
	p._lifted()
	t.eq(CampFair.lift_moves(f.meta), 1, "一次")
	t.check(_find(p, "Packs") == null, "不能换包了")
	t.check(not p.drag.drop_filter.call(first, f.meta.warehouse.page(0)), "拖不进仓库")
	p.show_stall("tale")
	p.show_stall("lift")
	t.eq(p.board.item_count(), 1, "回来还在")
	p.quick_move(_find(p, "Pack"), first.uid)
	p._lifted()
	t.eq(CampFair.lift_moves(f.meta), 2, "拿下来也算")
	_bye(game)


static func frame_portrait(t: TestCase, root: Window) -> void:
	t.begin("FAIR-01 · 画像挂在陈列室墙上")
	var game := B._game(root)
	var f: GameFlow = game.flow
	f.meta.boss_kills = 1
	f.meta.gallery.hang("marcus", {"size": [6, 5], "rows": [["broadsword", 2, 1, 0]], "run_no": 3})
	f._go(GameFlow.Screen.META)
	game.base().show_tab("gallery")
	var g = game.base().gallery_panel()
	t.check(g._wall.find_child("Portraits", true, false) != null, "有画像那一栏")
	g.portrait_mode = true
	g._fill_wall()
	t.check(g._wall.find_child("Hook_0", true, false) != null, "挂着一张")
	t.eq((g._wall.find_child("Hook_0", true, false) as Button).tooltip_text, Names.of(f.character_of(&"marcus")), "写着是谁")
	_bye(game)
