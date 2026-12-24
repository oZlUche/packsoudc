## USE-01 截图：悬浮窗的图标行、固定后展开、仓库筛选【眼下用得到】
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/use_01_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"

const Camp := preload("res://tests/ui/test_camp_tidy_01.gd")


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	Camp.open_up(f)
	f.meta.funds = 3000
	f.meta.canteen.menus.append({"name": "Honey" if _lang == "en" else "蜜烤", "cells": [{"id": "wild_honey", "at": [0, 0], "rot": 0}]})
	for id: StringName in [&"iron_ore", &"iron_ore", &"ironwood_branch", &"wild_honey", &"linen_bolt", &"crystal_shards", &"crystal_shards", &"shortsword", &"glowcap"]:
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def(id), 0))
	var want: ItemDef = null
	for d in f.tech_defs:
		var need := TechService.needed(f.meta, d)
		if want == null and need.size() > 1:
			for req in d.requires:
				f.meta.tech_levels[String(req)] = 1
			f.meta.tracked_tech = d.id
			for id: String in need:
				want = f.items.get_def(StringName(id))
				f.meta.warehouse.admit(ItemInstance.create(want, 0))
	f.show_meta("warehouse")
	for i in 60:
		await process_frame
	var base: Control = game.base()
	var tip: HoverTip = null
	for one: HoverTip in base.find_children("*", "HoverTip", true, false):
		tip = one
	for id: StringName in [want.id, &"iron_ore", &"wild_honey"]:
		tip.hide_tip()
		tip.show_kind(f.items.get_def(id), Vector2(500, 200))
		tip.set_process(false)
		await _shot("%s_icons" % ("tracked" if id == want.id else String(id)), 20)
		tip.pin(tip._panel)
		tip._queue_refit()
		await _shot("%s_open" % ("tracked" if id == want.id else String(id)), 20)
	tip.hide_tip()
	base.warehouse_tools().set_now(true)
	await _shot("filter", 30)
	quit()
