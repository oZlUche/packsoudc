## TECH-NEW-01 界面：战前屏的【预演】和【活结】
extends RefCounted

const J := preload("res://tests/run/test_joint_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "tech_new_01_ui"


## 一局新游戏屏；[param levels] = 已研究的几项
static func open_game(root: Window, levels: Dictionary):
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	Support.pass_tutorials(game.flow)
	game.flow.meta.tech_levels.merge(levels, true)
	game.flow.derive_techs()
	return game


static func close_game(game) -> void:
	game.queue_free()
	Support.cleanup(PREFIX)


static func of_board(board: GridInventory, id: StringName) -> ItemInstance:
	for it: ItemInstance in board.items():
		if it.def.id == id:
			return it
	return null


static func _act(acts: Array, id: StringName) -> ItemActions.Action:
	for a: ItemActions.Action in acts:
		if a.id == id:
			return a
	return null


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("战前屏：预演两次各写一行、键变灰；活结放下、拿回来，画面跟着变")
	var game = open_game(root, {"rehearsal": 2, "quick_release": 1})
	var f: GameFlow = game.flow
	t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "broadsword,knife", "seed": 3}), "", "进战前屏")
	var pre = game.overlay()
	var key := pre.find_child("RehearseKey", true, false) as Button
	var rows := pre.find_child("RehearsalRows", true, false) as Label
	t.check(key != null and not key.disabled and key.text.contains("2") and not rows.get_parent().visible, "一开始只有键")
	key.pressed.emit()
	t.check(rows.get_parent().visible and rows.text.contains("大约") and rows.text.count("\n") == 0 and key.text.contains("1"), rows.text)
	var knife := of_board(f.run.board, &"knife")
	var act := _act(pre._inv.board_actions(knife.uid), &"aside")
	t.check(act != null and act.enabled, "短刀能先放地上")
	if act != null:
		act.run.call()
	t.eq(pre._inv.board_view.aside_uid, knife.uid, "棋盘上画着")
	key.pressed.emit()
	t.check(rows.text.count("\n") == 1 and key.disabled, rows.text)
	t.eq(J.Bare.audit(pre, "prebattle"), [], "没有裸字")
	act = _act(pre._inv.board_actions(knife.uid), &"aside")
	act.run.call()
	t.eq(pre._inv.board_view.aside_uid, GridInventory.EMPTY_UID, "拿回来")
	NodeTrial.leave(f)
	close_game(game)
