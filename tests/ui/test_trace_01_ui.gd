## TRACE-01 界面：山径的「放绳梯」键只在用得上时露出来，按一下就能往回走；图例和地图画着修好的样子；六处齐了陈列室有木牌
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const T1 := preload("res://tests/run/test_trace_01.gd")


static func frame_ladder(t: TestCase, root: Window) -> void:
	t.begin("TRACE-01 · 山径的绳梯键、图例和地图上的样子")
	var game = F._game(root, {})
	var flow: GameFlow = game.flow
	flow.meta.grant_unlock(&"main:thunder_ridge")
	T1._finish(flow.meta, &"thunder_ridge")
	flow.meta.mark_rules_seen(&"thunder_ridge")
	var run := flow.begin(TestSupport.on_map(flow.chapter_of(&"thunder_ridge"), "ridge_one_way"), null, 1)
	var map = game.base()
	if run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(run.map.entry_ids[0])
	map._drop_level_pick()
	t.check(map.find_child("LadderKey", true, false) == null, "出生点下面没有路：不露")
	t.eq(map._view.mended, {"key": "ladder", "nodes": [run.travel.current_id] as Array[int], "edge": []}, "绳梯画在出生点旁边")
	var from := run.travel.current_id
	run.travel.current_id = run.travel.available_moves()[0]
	map._refresh_role_actions()
	var key := map.find_child("LadderKey", true, false) as Button
	t.check(key != null, "上了一层：键露出来")
	if key != null:
		map.drop_ladder()
		t.check(run.travel.available_moves().has(from), "按一下：能往回走")
		t.eq(map._view.mended["nodes"], [run.travel.current_id] as Array[int], "绳梯画到放下的地方")
		map._refresh_role_actions()
		t.check(not run.map.layout_meta["mended"].is_empty() and not MendedPlaces.can_drop_ladder(run), "用过了")
	F._close(game)


static func frame_plaque(t: TestCase, root: Window) -> void:
	t.begin("TRACE-01 · 陈列室的木牌：差一处没有，六处齐了有六行；没打赢过首领也进得去")
	var f: GameFlow = W178._flow()
	for id: StringName in MendedPlaces.PLACES:
		t.check(not f.gallery_listed(), "还差：没有这一页")
		T1._finish(f.meta, id)
	t.check(f.gallery_listed(), "齐了：有这一页")
	var camp: Control = W178._screen(f, root)
	camp.show_tab("gallery")
	var p = camp.gallery_panel()
	t.check(p._plaque.visible and p._plaque.get_child(0).get_child_count() == 7, "一行标题、六行地名")
	f.meta.mended.erase("free_mode")
	p.refresh()
	t.check(not p._plaque.visible, "差一处：收起来")
	camp.queue_free()
