## POT-01 截图：食堂页摆着三样锅具、出征那边缺锅具的一行。
##   xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/pot_01_shot.gd -- <目录> zh|en
extends SceneTree

const F := preload("res://tests/ui/test_faction_specialty.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames := 25) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var game = F._game(root, {"greylamp": 100})
	var flow: GameFlow = game.flow
	UiText.lang = _lang
	for id in ["base_tour", "god_pick", "level_pick"]:
		flow.meta.coach_seen.append(id)
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	flow.meta.funds = 260
	flow.sync_canteen()
	flow.show_meta()
	game.base().show_tab("canteen")
	var c := flow.meta.canteen
	for id in Cookware.ORDER:
		flow.cookware(&"buy", id)
	flow.cookware(&"put", Cookware.STEAMER)
	c.pot.place(Cookware.spare(c, Cookware.GRIDDLE)[0], Vector2i(2, 1))
	var foods := [[&"spider_leg_meat", 4, 1], [&"meat_scrap", 2, 3], [&"mountain_yam", 1, 0], [&"mint_bundle", 0, 2], [&"wild_berry", 5, 5]]
	for f in foods:
		c.pot.place(T355._inst(flow.items, f[0], flow.meta.allocate_uid()), Vector2i(f[1], f[2]))
		for k in 2:
			c.store.try_add(T355._inst(flow.items, f[0], flow.meta.allocate_uid()), true)
	flow.canteen_save_menu("烤肉" if _lang == "zh" else "Roast")
	game.base()._canteen.refresh()
	await _shot("canteen")
	c.wares.remove_at(1)
	c.pot.clear()
	c.last = {"kind": Canteen.LAST_MENU, "name": c.menus[0]["name"], "cells": c.menus[0]["cells"]}
	game.base()._canteen.load_menu(0)
	await _shot("canteen_missing")
	c.empty_pot()
	F._setup(game)
	await _shot("setup")
	F._close(game)
	quit()
