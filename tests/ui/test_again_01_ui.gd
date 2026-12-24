## AGAIN-01：四页上的【照上回】—— 做满三次才露；食堂、酿桶点一下摆好、缺的画浅影、【补齐】写价；铁匠铺、集市先列后做
extends RefCounted

const Fac := preload("res://tests/ui/test_faction_specialty.gd")
const T := preload("res://tests/meta/test_brew_01.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")
const A := preload("res://tests/run/test_again_01.gd")
const POT: Array[Dictionary] = [{"id": "wild_berry", "x": 0, "y": 0, "rot": 0}, {"id": "wild_scallion", "x": 1, "y": 0, "rot": 0}, {"id": "meat_scrap", "x": 0, "y": 1, "rot": 0}]


## 四处都做满三次的一个营地；[param have] = 食材给几份
static func open_camp(root: Window, have: int = 1):
	var game = Fac._game(root, {"greylamp": 50})
	var f: GameFlow = game.flow
	f.meta.commissions.grants[String(Canteen.ID)] = true
	f.meta.commissions.grants["market"] = true
	f.meta.commissions.grants["smithy"] = true
	f.sync_canteen()
	f.meta.funds = 5000
	f.meta.tech_levels["market"] = 3
	f.derive_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	var cells: Array[Dictionary] = []
	for i in 6:
		cells.append({"id": String(T.MIX[&"berry_wine"][i]), "x": i % 3, "y": floori(i / 3.0), "rot": 0})
	for k in 3:
		SameAgain.note_brew(f.meta.same, cells)
		SameAgain.note_pot(f.meta.same, POT)
		SameAgain.note_forge(f.meta.same, A.SMELT, {}, BrewBarrel.now(f.meta))
		for id: StringName in A.BASKET:
			SameAgain.note_buy(f.meta.same, id, A.BASKET[id], BrewBarrel.now(f.meta))
		T._trips(f, 1)
	f.meta.canteen.last = {"kind": Canteen.LAST_FREE, "name": "", "cells": POT.duplicate(true)}
	T355.give(f, T.F, have)
	T355.give(f, T.V, have)
	A._goods(f, &"silver_ore", 6)
	f.show_meta()
	return game


static func frame_canteen(t: TestCase, root: Window) -> void:
	t.begin("AGAIN-01 · 食堂和酿桶：点一下摆好，缺的画浅影，【补齐】写价，补完接着摆")
	var game = open_camp(root)
	var f: GameFlow = game.flow
	game.base().show_tab("canteen")
	game.base().close_guide()
	var panel = game.base()._canteen
	var card = panel.again
	t.check(card.is_visible_in_tree() and not card._scroll.visible and not card._fill_row.visible, "没点以前只有一颗键")
	card.key.pressed.emit()
	t.eq([f.meta.canteen.food_count(), f.meta.canteen.eaten], [2, false], "有的摆上，没开饭")
	t.eq([card._scroll.visible, card.shown["miss"]], [true, 1], "写差一份")
	var price := Market.price_of(f.market(), f.items.get_def(&"meat_scrap"))
	t.eq([card._fill_row.visible, card._fill_cost.amount], [true, price], "补齐多少钱")
	f.meta.commissions.grants.erase("market")
	t.eq(AgainDesk.plan(f, SameAgain.POT)["fill"], {}, "集市没开：不出【补齐】")
	f.meta.commissions.grants["market"] = true
	card.fill_key.pressed.emit()
	t.eq([f.meta.canteen.food_count(), 5000 - f.meta.funds, card._scroll.visible], [3, price, false], "补完摆齐")
	panel._eat_btn.pressed.emit()
	t.check(f.meta.canteen.eaten and not card.visible, "开了饭收起")
	panel._brew_btn.pressed.emit()
	var brew = panel.brew
	T355.give(f, T.F, 2)
	T355.give(f, T.V, 2)
	brew.refresh()
	t.check(brew.again.is_visible_in_tree(), "酿桶也有")
	brew.again.key.pressed.emit()
	brew.refresh()
	t.eq([f.meta.canteen.barrel.grid.item_count(), brew._ghosts.shown().size()], [4, 2], "缺两格画浅影")
	brew.again.fill_key.pressed.emit()
	brew.refresh()
	t.eq([f.meta.canteen.barrel.grid.item_count(), brew._ghosts.shown().size(), brew._go.disabled], [6, 0, false], "补齐，能封")
	brew._go.pressed.emit()
	brew.refresh()
	t.check(f.meta.canteen.barrel.is_sealed() and brew.again.key.disabled, "封着时按不了")
	brew.act(&"open")
	brew.refresh()
	t.check(not brew.again.key.disabled, "取出来以后直接能点")
	game.queue_free()


static func frame_shops(t: TestCase, root: Window) -> void:
	t.begin("AGAIN-01 · 铁匠铺和集市：先列要什么、多少钱，再点一次才做；离开页面就收回去")
	var game = open_camp(root)
	var f: GameFlow = game.flow
	game.base().show_tab("smithy")
	game.base().close_guide()
	var card = game.base()._smithy.again
	t.check(card.is_visible_in_tree(), "铁匠铺有")
	card.key.pressed.emit()
	t.eq([T._have(f, &"silver_ore"), card._cost.visible, card._cost.amount, card.key.text], [6, true, 20, UiText.t("same.forge") % 1], "先报价，没动料")
	card.key.pressed.emit()
	t.eq([T._have(f, &"silver_ore"), T._have(f, &"silver_ingot"), 5000 - f.meta.funds, card.armed], [4, 1, 20, false], "再点一次才打")
	game.base()._smithy.open_recipe(A.SMELT)
	t.check(not card.visible, "点开一张配方就让开")
	game.base().show_tab("market")
	var shop = game.base()._market.again
	shop.key.pressed.emit()
	t.check(shop.armed and shop._rows.get_child_count() == A.BASKET.size() and shop.key.text == UiText.t("same.buy"), "列出那几样")
	game.base().show_tab("smithy")
	t.check(not shop.armed, "离开就收回")
	game.base().show_tab("market")
	var had := f.meta.funds
	shop.refresh()
	shop.key.pressed.emit()
	var cost: int = shop._cost.amount
	t.eq(f.meta.funds, had, "看报价不花钱")
	shop.key.pressed.emit()
	t.eq([had - f.meta.funds, T._have(f, &"iron_ore")], [cost, 3], "买下，花的就是写的")
	game.queue_free()
