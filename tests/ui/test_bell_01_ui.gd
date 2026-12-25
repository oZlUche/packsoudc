## BELL-01 界面：事件屏和营地上的校钟 —— 按下改字、欠不起的灰掉、用过收起；日晷悬浮窗写着还欠多少
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "bell_01"


static func open(root: Window, spec: Dictionary):
	Support.cleanup(PREFIX)
	var p := Support.paths(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	game.flow.meta.commissions.rep["society"] = 75
	NodeTrial.enter(game.flow, spec)
	return game


static func close(game) -> void:
	NodeTrial.leave(game.flow)
	game.queue_free()
	Support.cleanup(PREFIX)


static func _key(screen: Node) -> Button:
	return screen.find_child("BellKey", true, false) as Button


static func frame_search(t: TestCase, root: Window) -> void:
	t.begin("BELL-01 · 搜索点：按下写明怎么还，再按松开")
	var game = open(root, {"kind": "search"})
	var s = game.overlay()
	var plain: String = s._option_btns[0].text
	t.check(_key(s) != null and not _key(s).disabled, "有校钟")
	s.toggle_bell()
	t.check(s._option_btns[0].text.contains(UiText.t("bell.plan_one") % 1), "写明还多少：%s" % s._option_btns[0].text)
	t.check(not s._option_btns[1].text.contains(UiText.t("bell.plan_one") % 1), "离开不改字")
	s.toggle_bell()
	t.eq(s._option_btns[0].text, plain, "松开就回去")
	s.toggle_bell()
	var host := root.get_tree().get_first_node_in_group(HudHost.GROUP) as HudHost
	s._bar_shade.offset_top = -7.0
	host.arranged.emit()
	t.eq(s._bar_shade.offset_top, HudHost.strip_height_in(root.get_tree()), "重画过几次，遮罩照样跟着顶栏走")
	t.check(s._bar_shade.is_inside_tree() and not s._bar_shade.is_queued_for_deletion(), "跟着走的是现在这块")
	var was: int = game.flow.run.travel.clock.total
	t.check(s.choose(0), "搜")
	t.eq(game.flow.run.travel.clock.total, was, "钟没走")
	t.eq(BellModule.of(game.flow.run).owed(), 1, "欠 1")
	close(game)


static func frame_camp(t: TestCase, root: Window) -> void:
	t.begin("BELL-01 · 营地：两件都改字；欠完收起；欠不起的灰掉")
	var game = open(root, {"kind": "rest", "vitality": 1})
	var s = game.overlay()
	t.check(_key(s) != null, "有校钟")
	s.toggle_bell()
	t.check(s.piece(&"tent").effect.contains(UiText.t("bell.plan_two") % [1, 1]), "帐篷：%s" % s.piece(&"tent").effect)
	t.check(s.click(&"tent"), "歇")
	t.eq(BellModule.of(game.flow.run).owed(), 2, "欠 2")
	s = game.overlay()
	t.check(_key(s) == null, "用过就收起")
	close(game)
	game = open(root, {"kind": "rest", "vitality": 1})
	var run: RunState = game.flow.run
	run.travel.clock.spend(CountdownModule.of(run).left() - 2)
	s = game.overlay()
	s.toggle_bell()
	t.check(not s.piece(&"tent").enabled and s.piece(&"tent").why == UiText.t("bell.no_time"), "剩 2 欠不起 2")
	t.check(s.piece(&"fire").enabled, "欠 1 可以")
	run.travel.clock.spend(1)
	s.toggle_bell()
	t.check(_key(s).disabled, "剩 1：校钟灰掉")
	close(game)
