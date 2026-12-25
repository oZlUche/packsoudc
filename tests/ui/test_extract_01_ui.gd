## EXTRACT-01：点信号烟 → 确认 → 接着等 → 结算
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const B := preload("res://tests/ui/test_bunkhouse_ui.gd")
const E := preload("res://tests/run/test_extract_01.gd")
const PREFIX := "extract_01_ui"


static func open(root: Window) -> Node:
	var game = Setup._game(root, PREFIX)
	game.flow.meta.grant_unlock(&"main:sunken_mine")
	game.flow.new_run()
	return game


static func still(m) -> void:
	m.close_level_pick()
	m.close_rules()
	m._view._hop.clear()
	m._view.finish_land()
	m._sync_station()
	m._sync_ways_out()


static func frame_smoke(t: TestCase, root: Window) -> void:
	t.begin("EXTRACT-01 · 信号烟：带着才有键，确认框写清代价，点着后等满进结算")
	var game = open(root)
	var f: GameFlow = game.flow
	var r := B.depart(t, game, 3)
	r.hunters = null
	var m = game.base()
	var id := E._camp(r)
	E.stand(r, id)
	E.clear(r)
	E.put(r, &"bag_small", Vector2i.ZERO)
	still(m)
	t.check(m._smoke_button == null or not m._smoke_button.visible, "没带烟，没有键")
	E.put(r, &"signal_smoke", Vector2i.ZERO)
	still(m)
	t.check(m._smoke_button != null and m._smoke_button.visible and not m._smoke_button.disabled, "带着就有")
	t.check(m.smoke_act() and m.confirm_open(), "先问一声")
	m.cancel_extract()
	t.check(r.smoke.is_empty() and SignalSmoke.carried(r) != null, "先不点：什么也没少")
	SignalSmoke.light(r)
	still(m)
	t.check(m._smoke_button.text.begins_with("接着等 · 还要 6"), "点着以后换成接着等")
	m.smoke_act()
	t.check(f.screen == GameFlow.Screen.RESULT and f.result.is_extracted(), "等满离开")
	game.free()
	S.cleanup(PREFIX)
