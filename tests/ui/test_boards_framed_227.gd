## 227（作者 2026-10-21 17:25「所有的棋盘都要显示（包括格子）」）：全游戏每一块棋盘都有外框和格线 ——
## 运行时把有棋盘的屏开一遍，凡 [InventoryView]：外框（祖先里有 [BoardFrame]，或屏自己摆的框 [method BoardFrame.mark]），
## 且格缝；棕底仓库的外框是木架 / 仓库框（补测：不再直接放行）；源码里造 [InventoryView] 的文件都得接上框（测试除外）
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Setup180 := preload("res://tests/ui/test_setup_180.gd")
const Drawer139 := preload("res://tests/ui/test_base_drawer_139.gd")
const Steps177 := preload("res://tests/ui/test_result_steps_177.gd")
const PREFIX := "boards227"

## 造了 [InventoryView] 却不在本文件里套框的：面板由用它的屏套（[method GameScreen._mount_bag]、背包窗、战前）
const STATIC_EXEMPT := {
	"res://ui/game/inventory_panel.gd": "棋盘由 _mount_bag / 背包窗 / 战前各自套框",
	"res://ui/inventory/inventory_view.gd": "造视图的工厂 make 本身，框由调用的那一屏套",
}


## 仓库（棕底）棋盘认的外框：基地 / 结算的木架
const GROUND_FRAMES: Array[StringName] = [UiTheme.PANEL_SHELF]


## 一个视图过不过：返回空串 = 过，否则是缺什么
static func problem(v: InventoryView) -> String:
	var grounded := not v.ground.is_empty()
	if grounded:
		return "" if BoardFrame.framed(v) or in_ground_frame(v) else "仓库没有外框（木架 / 仓库框）"
	if not BoardFrame.framed(v):
		return "没有外框"
	if v.seams.is_empty():
		return "没有格缝"
	return ""


## 棕底棋盘的祖先里有没有木架 / 仓库框
static func in_ground_frame(v: Control) -> bool:
	var n := v.get_parent()
	while n != null:
		if n is Control and GROUND_FRAMES.has((n as Control).theme_type_variation):
			return true
		n = n.get_parent()
	return false


## [param n] 底下所有看得见的棋盘视图里不过的：["屏 · 路径：缺什么"]
static func audit(n: Node, label: String) -> Array[String]:
	var out: Array[String] = []
	for c in n.find_children("*", "InventoryView", true, false):
		var v := c as InventoryView
		if not v.is_visible_in_tree():
			continue
		var p := problem(v)
		if p != "":
			out.append("%s · %s：%s" % [label, n.get_path_to(v), p])
	return out


static func frame_node_screens(t: TestCase, root: Window) -> void:
	t.begin("227 · 节点屏的棋盘都有外框和格线：商店（货架、出售区、背包）、神坛祭品台、保险箱、铸炉三槽与出牌槽、搜刮 / 战利品")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var found := NodeScreens._seed_with(c, &"shop", kit.items)
	if found.is_empty():
		t.check(false, "找不到商店种子")
		return
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, kit, int(found["seed"]))
	f.pick_spawn(int(found["entry"]))
	f.step_to(int(found["next"]))
	if f.screen == GameFlow.Screen.EVENT:
		f.choose_event(0)
	t.eq(f.screen, GameFlow.Screen.SHOP, "进了商店")
	var cases := [
		["shop", f.last_payload, 3],     # 背包、整排货架、出售区
		["altar", {}, 2],
		["forge", {}, 5],     # 三槽 + 出牌槽 + 背包
		["container", {"container": GridInventory.new(Vector2i(3, 3), 0, false)}, 2],
	]
	if SafeModule.of(f.run) != null:
		cases.append(["safe", {}, 2])
	var bad: Array[String] = []
	for row in cases:
		var screen = load("res://ui/game/%s_screen.gd" % row[0]).new()
		screen.flow = f
		screen.font = UiPalette.cjk_font()
		root.add_child(screen)
		screen.open(row[1])
		var views: Array = screen.find_children("*", "InventoryView", true, false)
		t.check(views.size() >= 2, "%s：有 %d 块棋盘" % [row[0], views.size()])
		bad.append_array(audit(screen, String(row[0])))
		var frames: Array = screen.find_children("*", "BoardFrame", true, false)
		t.check(frames.size() >= int(row[2]) or row[0] == "container", "%s：%d 块 BoardFrame" % [row[0], frames.size()])
		screen.free()
	t.eq(bad, [] as Array[String], "都有外框和格线")
	Support.cleanup(PREFIX)


static func frame_kinds(t: TestCase, root: Window) -> void:
	t.begin("227 · 框的种类：棋盘皮带、槽和出售区素框；铸炉夜里用深色；浅内垫浅缝、铜面板深内垫深缝；没写种类按棋盘 / 非棋盘自己挑")
	var board := InventoryView.new()
	board.inventory = GridInventory.new(Vector2i(4, 3), 0, true)
	var slot := InventoryView.new()
	slot.inventory = GridInventory.new(Vector2i(2, 2), 0, false)
	var host := VBoxContainer.new()
	root.add_child(host)
	host.add_child(board)
	host.add_child(slot)
	var fb := BoardFrame.wrap(board)
	var fs := BoardFrame.wrap(slot)
	t.eq([fb.kind, fs.kind], ["player", "plain"], "棋盘 → player，槽 → plain")
	t.eq([fb.get_index(), fs.get_index()], [0, 1], "框占原来的位置")
	t.check(board.get_parent() == fb and slot.get_parent() == fs, "视图进了框")
	t.eq(board.seams, BoardFrame.light_seams(), "浅框浅缝")
	var sb := fb.get_theme_stylebox("panel") as StyleBoxTexture
	t.check(sb != null and is_equal_approx(sb.content_margin_left, 24.0), "皮带框缩进 24（cells_offset）")
	t.eq(fs.inset(), 16.0, "素框缩进 16")
	var dark := InventoryView.new()
	dark.inventory = GridInventory.new(Vector2i(2, 2), 0, false)
	host.add_child(dark)
	var fd := BoardFrame.wrap(dark, "plain", true)
	t.check(fd.dark and (fd.get_theme_stylebox("panel") as StyleBoxTexture) != null, "深色素框有图（board 的 plain_dark）")
	t.eq(dark.seams, BoardFrame.light_seams(), "plain_dark 内垫是浅灰：浅缝")
	var bronze := InventoryView.new()
	bronze.inventory = GridInventory.new(Vector2i(2, 2), 0, true)
	host.add_child(bronze)
	BoardFrame.around(bronze, "player")
	t.eq(bronze.seams, BoardFrame.dark_seams(), "铜面板深框深缝")
	var own := InventoryView.new()
	own.inventory = GridInventory.new(Vector2i(2, 2), 0, false)
	host.add_child(own)
	t.check(not BoardFrame.framed(own), "没套框的不算")
	BoardFrame.mark(own, host)
	t.check(BoardFrame.framed(own) and own.seams == BoardFrame.light_seams(), "屏自己摆框的登记一下就算，格缝浅色")
	host.free()


static func frame_setup_pages(t: TestCase, root: Window) -> void:
	t.begin("227 · 开局第一页的棋盘预览、第二页的棋盘都套皮带框 + 格缝，仓库照旧棕底")
	var game = Setup180._game(root, PREFIX + "s")
	var setup = game.base()
	var bad: Array[String] = []
	for page in 2:
		setup.show_page(page)
		bad.append_array(audit(setup, "开局第 %d 页" % (page + 1)))
	t.check(setup._preview_view != null and BoardFrame.framed(setup._preview_view), "第一页预览有框")
	t.check(setup._board_view != null and BoardFrame.framed(setup._board_view), "第二页棋盘有框")
	t.eq(bad, [] as Array[String], "都有外框和格线")
	game.free()
	Support.cleanup(PREFIX + "s")


static func frame_base_pages(t: TestCase, root: Window) -> void:
	t.begin("227 补测 · 基地家、仓库页、出售页：仓库（棕底）棋盘也得在木架里，丢了框要报")
	var f := Drawer139._flow()
	for id in [&"knife", &"bandage"]:
		var def := f.items.get_def(id)
		if def != null:
			f.meta.warehouse.try_add(ItemInstance.create(def))
	var base = Drawer139._screen(f, root)
	var bad: Array[String] = audit(base, "基地家")
	var seen := 0
	for tab in ["warehouse"]:     # 268：出售页删了
		base.show_tab(tab)
		bad.append_array(audit(base, "基地 %s" % tab))
		for c in base.find_children("*", "InventoryView", true, false):
			if (c as InventoryView).is_visible_in_tree() and not (c as InventoryView).ground.is_empty():
				seen += 1
	t.check(seen > 0, "仓库页有棕底棋盘（%d）" % seen)
	t.eq(bad, [] as Array[String], "都有外框")
	var bare := InventoryView.new()
	bare.inventory = GridInventory.new(Vector2i(3, 3), 0, false)
	bare.ground = InventoryView.GROUND_WAREHOUSE
	base.add_child(bare)
	t.check(problem(bare) != "", "棕底棋盘没套木架：报出来")
	base.free()
	Drawer139._cleanup()


static func frame_storeroom(t: TestCase, root: Window) -> void:
	t.begin("227 补测 · 结算第二页储物间：仓库（棕底）棋盘在木架里")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "r", 10000.0)
	f.last_absorbed = {"lit": 0}
	var screen = load("res://ui/game/result_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.RESULT
	screen.size = Vector2(1600, 1000)
	root.add_child(screen)
	screen.open({"result": Steps177._extracted_result(Steps177._defs(c)[0])})
	screen.ledger().reveal_all()
	screen.to_step(2)
	var grounded: Array = screen.find_children("*", "InventoryView", true, false).filter(
			func(v): return (v as InventoryView).is_visible_in_tree() and not (v as InventoryView).ground.is_empty())
	t.check(not grounded.is_empty(), "储物间有棕底棋盘（%d）" % grounded.size())
	t.eq(audit(screen, "储物间"), [] as Array[String], "都有外框")
	screen.free()
	Support.cleanup(PREFIX + "r")


static func frame_notice_cap_tent(t: TestCase, root: Window) -> void:
	t.begin("233 复测：帐篷屏、石碑屏（226 批四：神坛碑顶）告示只留一卷（第二卷会压住布招牌 / 碑顶），别的叠层照旧两卷")
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := Support.flow(c, PREFIX + "n")
	f.begin(c.chapter, kit, 1)
	f.pick_spawn(f.run.map.entry_ids[0])
	var box := {"container": GridInventory.new(Vector2i(3, 3), 0, false)}
	for row in [["shop", 1, {}], ["altar", 1, {}], ["container", NoticeLayer.MAX_LINES, box]]:
		var screen = load("res://ui/game/%s_screen.gd" % row[0]).new()
		screen.flow = f
		screen.font = UiPalette.cjk_font()
		root.add_child(screen)
		screen.open(row[2])
		t.eq(screen.notice_cap(), int(row[1]), "%s：最多 %d 卷" % [row[0], row[1]])
		screen.say("一")
		screen.warn("二")
		NoticeLayer.post(screen.overlay_frame().content, "三")
		t.eq(screen.notice_layer().lines().size(), 1, "%s：连说三句，一次一张" % row[0])
		t.eq(screen.notice_layer().lines() + screen.notice_layer().pending(), ["一", "二", "三"] as Array[String], "11-30 逐条：一句不丢，按先后排队")
		screen.notice_layer().clear()
		screen.tell("要你知道的 " + row[0])
		screen.say("回话")
		t.eq(screen.notice_layer().lines().size(), int(row[1]), "%s：两种一共挂 %d 行" % [row[0], row[1]])
		screen.free()
	Support.cleanup(PREFIX + "n")


static func frame_static_sources(t: TestCase, _root: Window) -> void:
	t.begin("227 · 源码守门：ui 下凡是造了 InventoryView / LootView 的文件，都接了 BoardFrame（wrap / around / mark）或仓库棕底（面板除外）")
	var bad: Array[String] = []
	var files: Array[String] = []
	_collect("res://ui", files)
	for path in files:
		if STATIC_EXEMPT.has(path):
			continue
		var src := FileAccess.get_file_as_string(path)
		if not (src.contains("InventoryView.new()") or src.contains("InventoryView.make(") or src.contains("LootView.new()")):
			continue
		if not (src.contains("BoardFrame.") or src.contains(".ground = ")):
			bad.append(path)
	t.eq(bad, [] as Array[String], "%d 个文件都接了框" % files.size())
	for path in STATIC_EXEMPT:
		t.check(FileAccess.file_exists(path), "豁免的文件还在：%s" % path)


static func _collect(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		_collect(dir.path_join(sub), out)
