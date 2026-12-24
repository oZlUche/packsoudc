## RETURN-01 界面：结算第二页和基地「仓库」页都有【收拾】；选、做、退回都从单子上按；不到 8 次没有这颗键
extends RefCounted

const J := preload("res://tests/run/test_joint_01.gd")
const Ui := preload("res://tests/ui/test_tech_new_01_ui.gd")
const Support := preload("res://tests/run/flow_support.gd")
const IDS := [&"bag_leather", &"bag_leather", &"bag_leather", &"broadsword", &"knife", &"iron_ore", &"iron_ore", &"red_berry_cluster", &"silver_goblet", &"silver_brooch", &"bandage", &"copper_ore"]


## 撤离一局，带回 [constant IDS]，翻到结算第二页（截图工具也用）
static func come_home(root: Window, extractions: int):
	var game = Ui.open_game(root, {})
	var f: GameFlow = game.flow
	NodeTrial.enter(f, {"kind": "rest", "items": "", "seed": 3})
	f.meta.extractions = extractions
	f.meta.commissions.gated = false
	for id: StringName in [Canteen.ID, Alchemy.ID]:
		f.meta.commissions.grants[String(id)] = true
	f.run.board.clear()
	for id: StringName in IDS:
		if id != &"copper_ore":
			f.meta.codex[String(id)] = 30
		var it := ItemInstance.create(f.run.items.get_def(id), 0)
		if not f.run.board.try_add(it, true):
			push_error("摆不下 %s" % id)
	f.run.force_extract()
	f.resume()
	if game.base().step() == 1:
		game.base().to_step(2)
	return game


static func _key(node: Node, id: String) -> Button:
	return node.find_child(id, true, false) as Button


static func frame_result(t: TestCase, root: Window) -> void:
	t.begin("结算第二页：开单子，挑出来的写明为什么，选卖和炼先写得多少，做完、退回、再做")
	var game = come_home(root, 8)
	var f: GameFlow = game.flow
	var page = game.base()
	var key := _key(page, "HomeKey")
	t.check(key != null and key.visible, "有【收拾】")
	var funds := f.meta.funds
	var n := f.meta.board.item_count()
	key.pressed.emit()
	var sheet: Control = page.home_sheet()
	t.check(sheet != null and sheet.find_child("Keep", true, false) != null and sheet.find_child("Pile_treasure", true, false) != null, "单子")
	t.check((sheet.find_child("Why", true, false) as Label).text.contains(UiText.t("home.why_first")), "头一次见的铜矿留着")
	t.eq(J.Bare.audit(sheet, "home"), [], "没有裸字")
	var pile := sheet.find_child("Pile_treasure", true, false)
	t.check(_key(pile, "Way_store").button_pressed and _key(pile, "Way_dust") == null, "默认放仓库；珍宝不能炼")
	_key(pile, "Way_sell").pressed.emit()
	var coin := pile.find_children("*", "CoinLabel", true, false)
	t.check(coin.size() == 1 and (coin[0] as CoinLabel).amount == 680, "先写明 680 金")
	_key(sheet.find_child("Pile_material", true, false), "Way_dust").pressed.emit()
	t.eq(f.meta.funds, funds, "选了还没动")
	_key(sheet, "HomeGo").pressed.emit()
	t.eq([f.meta.funds, f.meta.has_pending_board()], [funds + 680, false], "做完")
	t.check(f.meta.dust > 0 and sheet.find_child("Done_sold", true, false) != null, "小结")
	t.eq(page.confirm_key(false), false, "单子开着，确认键不点继续")
	t.check(page.escape() and page.home_sheet() == null, "Esc 合上")
	t.check(key.visible, "离开前还在")
	key.pressed.emit()
	sheet = page.home_sheet()
	_key(sheet, "HomeUndo").pressed.emit()
	t.eq([f.meta.funds, f.meta.dust, f.meta.board.item_count()], [funds, 0, n], "全部退回")
	t.check(page._wh.board_view().inventory == f.meta.board, "棋盘重画了")
	t.check(_key(sheet.find_child("Pile_treasure", true, false), "Way_sell").button_pressed, "上回选的还选着")
	_key(sheet, "HomeGo").pressed.emit()
	page.close_home_tidy()
	page.proceed()
	t.check(f.home_done.is_empty() and f.meta.funds == funds + 680, "离开就定了")
	Ui.close_game(game)


static func frame_gate(t: TestCase, root: Window) -> void:
	t.begin("不到 8 次成功撤离没有【收拾】；基地「仓库」页也能收拾")
	var game = come_home(root, 5)
	t.check(not _key(game.base(), "HomeKey").visible, "第 6 次没有")
	Ui.close_game(game)
	game = come_home(root, 7)
	t.check(_key(game.base(), "HomeKey").visible, "第 8 次有了")
	game.base().proceed()
	var home = game.base()
	home.show_tab("warehouse")
	t.check(_key(home._wh, "HomeKey").visible, "没清的带回基地，这里也有")
	_key(home._wh, "HomeKey").pressed.emit()
	_key(home.home_sheet(), "HomeGo").pressed.emit()
	t.check(not game.flow.meta.has_pending_board(), "都放好了")
	t.check(home.escape() and home.home_sheet() == null, "Esc 合上")
	Ui.close_game(game)
