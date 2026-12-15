## QA-Recovery-Hints（修复线）：真实地图屏上的「这趟没有线索」轻提示 —— 规则卡、选牌压着先不取，收起后告示卷出一次；不弹线索窗。
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
const PREFIX := "qa_hints_ui"


static func frame_no_sign_notice(t: TestCase, root: Window) -> void:
	t.begin("QA-Recovery-Hints：同章出发没有可寻地点 —— 地图屏不弹线索窗；规则卡、选牌收起后告示卷轻提示一次，再叫不重复")
	var c = NodeScreens._content()
	Support.cleanup(PREFIX)
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths(PREFIX)["run"])
	game.meta_path = String(Support.paths(PREFIX)["meta"])
	game.settings_path = String(Support.paths(PREFIX)["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.p06_entrust = true
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.meta.coach_seen.append(String(c.chapter.coach_for(&"map")))
	var run := flow.begin(c.chapter, NodeScreens._kit(c), 1)
	if run.phase == RunState.Phase.PICK_SPAWN:
		game.base().pick_spawn(run.map.entry_ids[0])
	var gear: ItemDef = LostPack._gear(c)[0]
	Entrust._on_ground(run, gear)
	flow.lost_pack_rules = {"eligible": [String(gear.id)], "chances": 3}
	run.fail(&"qa_hints")
	flow.resume()
	flow.meta.board = null
	flow.meta.lost_pack["remaining"] = 1
	flow.meta.lost_pack["charged_runs"] = ["run-qa-1", "run-qa-2"]
	flow.meta.lost_pack["danger"] = 99
	var run2 := flow.begin(c.chapter, NodeScreens._kit(c), 1)
	var map = game.base()
	if run2 != null and run2.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(run2.map.entry_ids[0])
	t.eq(flow.last_recovery, "no_location", "这趟没有可寻地点")
	t.check(not map.show_pack_hint(), "不弹线索窗")
	var text := UiText.t("lost_pack.no_sign") % [Names.of(gear), 1]
	if not map.rules_open():
		map.show_rules(true)
	map._maybe_no_sign()
	t.check(flow.no_sign_pending and not map.notice_widget().lines().has(text) and not map.notice_widget().pending().has(text), "规则卡压着：先不提示，也不消耗")
	map.close_rules()
	if map.level_pick_panel() != null:     # 开局那次选牌也压着
		map._maybe_no_sign()
		t.check(flow.no_sign_pending, "选牌压着：先不提示")
		map.level_pick_panel().choose(0)
		if map.level_pick_panel() != null:
			map.close_level_pick()
	map._maybe_no_sign()
	var shown: Array = map.notice_widget().lines() + map.notice_widget().pending()
	t.check(shown.has(text), "规则卡收起：告示卷「%s」" % text)
	map._maybe_no_sign()
	var again: Array = map.notice_widget().lines() + map.notice_widget().pending()
	t.eq(again.count(text), 1, "再叫不重复")
	game.get_parent().remove_child(game)
	game.free()
	Support.cleanup(PREFIX)
