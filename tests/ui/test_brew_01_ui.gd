## BREW-01：食堂页里换到酿桶 —— 放进、封、早开先问、开出来写获得、酿过的照样摆、没酿过的只有半句提示
extends RefCounted

const Fac := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/meta/test_brew_01.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")


static func _open(root: Window):
	var game = Fac._game(root, {"greylamp": 50})
	var flow: GameFlow = game.flow
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	flow.sync_canteen()
	T355.give(flow, T.S, 4)
	T355.give(flow, T.W, 1)
	T355.give(flow, T.V, 3)
	flow.show_meta()
	game.base().show_tab("canteen")
	return game


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("BREW-01 · 食堂页换到酿桶，从摆到开走一遍")
	var game = _open(root)
	var flow: GameFlow = game.flow
	var panel = game.base()._canteen
	var brew = panel.brew
	var b := flow.meta.canteen.barrel
	t.check(not brew.visible and panel._pot_frame.visible, "先看见锅")
	game.base().close_guide()
	panel._brew_btn.pressed.emit()
	t.not_null(game.base().find_child("FirstMetNote", true, false), "HINT-01：头一回换到酿桶，旁边说一句")
	t.check(brew.visible and not panel._pot_frame.visible and not panel._side.visible and panel.store_view.is_visible_in_tree(), "换到酿桶，食材仓库还在")
	t.check(brew._go.disabled and brew._book.get_child_count() == 8, "空桶封不上；八条都只有提示")
	t.check(brew._book.get_child(5) is Label and (brew._book.get_child(5) as Label).text.contains(UiText.t("brew.hint_frost_cider")), "四角都很冷")
	(brew._shelf.get_node("snow_down/Put") as Button).pressed.emit()
	brew.refresh()
	t.eq([b.grid.item_count(), T._have(flow, T.S)], [1, 3], "点【放进】")
	brew.view.item_double_clicked.emit(brew.view, b.grid.items()[0].uid)
	brew.refresh()
	t.eq([b.grid.item_count(), T._have(flow, T.S)], [0, 4], "双击拿出来")
	var leaf: ItemInstance = flow.meta.canteen.store.items()[0]
	t.check(InventoryService.move(flow.meta.canteen.store, leaf.uid, b.grid, Vector2i(1, 1)), "从食材仓库拖进来")
	t.eq(flow.meta.uid_count(leaf.uid), 1, "只有一件")
	var disk = JSON.parse_string(FileAccess.get_file_as_string(flow.meta_path))
	t.check(JSON.stringify(disk).contains("\"barrel\""), "拖完就存了")
	T._lay(flow, T.MIX[&"frost_cider"])
	brew.refresh()
	t.check(not brew._go.disabled, "能封了")
	brew._go.pressed.emit()
	brew.refresh()
	t.check(brew._state.text.contains(UiText.t("brew.unknown")) and brew._state.text.contains(UiText.t("brew.wait") % 4), "没酿过的不说是什么：%s" % brew._state.text)
	brew._go.pressed.emit()
	t.check(is_instance_valid(brew.early) and b.is_sealed(), "没到时候先问一句")
	brew.early.queue_free()
	T._trips(flow, 4)
	brew.refresh()
	brew._go.pressed.emit()
	brew.refresh()
	var name_ := Names.of(flow.items.get_def(&"frost_cider"))
	t.eq([brew._said.text, T._have(flow, &"frost_cider")], [UiText.t("brew.got") % [name_, 3], 3], "获得三瓶")
	var lay := brew._book.get_node("frost_cider/Relay") as Button
	t.check(not lay.disabled, "材料够：能照样摆")
	lay.pressed.emit()
	brew.refresh()
	t.eq([BrewBarrel.judge(b.grid), T._have(flow, T.S)], [&"frost_cider", 0], "照原样摆好")
	panel._brew_btn.pressed.emit()
	t.check(panel._pot_frame.visible and not brew.visible, "回锅边")
	Fac._close(game)
