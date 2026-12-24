## FAVOR-01 截图：委托簿的声望页 —— 只写下一样，和【看全部】展开一方
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/favor_01_shot.gd -- <输出目录> <zh|en>
extends "res://tools/bag_pack_04_shot.gd"

const Camp := preload("res://tests/ui/test_camp_tidy_01.gd")


func _go() -> void:
	await process_frame
	var game: Node = Ui.open_game(root, {})
	UiText.lang = _lang
	var f: GameFlow = game.flow
	Camp.open_up(f)
	for id in ["hunters", "envoy", "pantheon", "growers", "cartographers"]:
		f.meta.commissions.arrived[id] = 1
	f.meta.commissions.rep.merge({"legion": 32, "society": 58, "greylamp": 8, "cartographers": 80, "growers": 41, "hunters": 100, "envoy": 12, "pantheon": 66}, true)
	f.show_meta("commissions")
	for i in 60:
		await process_frame
	for i in 12:     # 新来的几方各有一张通知，一张张收掉
		for b in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and (b as Button).text == UiText.t("arrive.ok"):
				b.pressed.emit()
		for k in 10:
			await process_frame
	var panel: Control = game.base().commission_panel()
	panel.show_sub("reputation")
	await _shot("next", 30)
	panel.show_all_rep(&"greylamp")
	await _shot("all", 30)
	quit()
