## MAP03-A 雷鸣山径：从出征页选山径出发，地图屏上这一步会切断免费撤离、钱又不够付费点时先弹确认；钱够只在浮窗写明
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "map03_ridge_ui"


static func _map(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.meta.grant_unlock(&"main:clockwork_hourglass")
	flow.meta.grant_unlock(&"main:thunder_ridge")
	flow.new_run()
	var setup = game.base()
	var picked := false
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"thunder_ridge":
			setup.choose_chapter(gi)
			picked = true
	Support.depart(setup)
	var map = game.base()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	return [game, flow, map, picked]


static func frame_oneway_warn(t: TestCase, root: Window) -> void:
	t.begin("MAP03-A 地图屏：切断免费撤离且钱不够 → 先问；「先留下」不走；「继续往上」走")
	var got := _map(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	t.check(got[3], "出征页能选雷鸣山径")
	var run: RunState = flow.run
	if run == null or run.chapter.id != &"thunder_ridge" or not map.has_method("open_oneway_warn"):
		t.check(false, "进了山径地图")
		game.queue_free()
		return
	var step: Array = []
	for from in run.map.node_ids():
		for to in run.map.neighbors(from):
			run.travel.start_at(from)
			if int(OneWayExits.cut_off(run, to).get("fee", -1)) > 0:
				step = [from, to]
				break
		if not step.is_empty():
			break
	t.eq(step.size(), 2, "找到切断免费撤离的一步")
	if step.size() != 2:
		game.queue_free()
		return
	run.travel.start_at(step[0])
	var fee := int(OneWayExits.cut_off(run, step[1])["fee"])
	run.wallet.balance = fee
	t.check(not map.oneway_warn_due(step[1]), "钱够：不弹")
	run.wallet.balance = 0
	t.check(map.oneway_warn_due(step[1]), "钱不够：要弹")
	if map._rules != null:
		map.close_rules()
	var blockers := {"bag": map._bag != null, "confirm": map._confirm != null, "pause": map._pause != null, "rules": map._rules != null, "ask": map._ask != null}
	t.check(not blockers.values().has(true), "地图上没有别的窗挡着 %s" % blockers)
	map._on_node_pressed(step[1], MOUSE_BUTTON_LEFT, false)
	t.check(map.oneway_warn_open(), "点上去：先弹「往上就回不来了」")
	t.eq(run.travel.current_id, step[0], "还没走")
	var body: RichTextLabel = map._confirm.find_child("Body", true, false) as RichTextLabel if map._confirm != null else null
	var text := body.get_parsed_text() if body != null else ""
	t.check(text.contains(UiText.t("map.oneway_short")), "写了钱不够（%s）" % text)
	t.check(text.contains(str(fee)), "写了价格 %d" % fee)
	t.check(map.escape(), "Esc 收起")
	t.check(not map.oneway_warn_open(), "收起了")
	t.eq(run.travel.current_id, step[0], "先留下：没走")
	map._on_node_pressed(step[1], MOUSE_BUTTON_LEFT, false)
	map.oneway_go(step[1])
	t.eq(run.travel.current_id, step[1], "继续往上：走到了")
	game.queue_free()
	Support.cleanup(PREFIX)
