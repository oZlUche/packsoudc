extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Preview := preload("res://tests/run/test_action_preview.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Planner := preload("res://ui/game/layout_trial_window.gd")
const Matcher := preload("res://core/run/blueprint_match.gd")
const Builder := preload("res://core/run/blueprint_grid.gd")


static func run_reserve(t: TestCase) -> void:
	t.begin("先留原件，替代不抢后位")
	var slots := [{"uid":9,"kind":&"a"}, {"uid":2,"kind":&"a"}]
	var catalog := {2:&"a", 7:&"a", 5:&"a", 9:&"b"}
	t.eq(Matcher.match_slots(slots, catalog, true), [5, 2], "同款最小 UID")
	t.check(Matcher.match_slots(slots, catalog, false).is_empty(), "严格模式拒绝")
	t.check(Matcher.match_slots(slots, {2:&"a"}, true).is_empty(), "不复用")
	t.check(Matcher.match_slots([slots[0],slots[0]], catalog, true).is_empty(), "重复原件")


static func _press(win: Window, label: String) -> bool:
	for button in win.find_children("*", "Button", true, false):
		if button.text == label:
			button.pressed.emit()
			return true
	return false


static func frame_blueprint(t: TestCase, root: Window) -> void:
	t.begin("试摆跨窗记布局、复原、撤销、同款替代和实物提交")
	var c := Base._content()
	var s := Preview._run(c, 5)
	t.check(s.pick_spawn(s.map.entry_ids[0]), "出生")
	s.board.clear()
	var bag := Bags._put(s.board, c.items, &"studded_satchel", Vector2i.ZERO)
	var old := Bags._put(s.board, c.items, &"riposte_buckler", Vector2i.ZERO)
	var win := Planner.new()
	root.add_child(win)
	win.start(s)
	t.check(_press(win, "记布局"), "记录按钮")
	win.hide()
	win.free()
	var trial := Trial.new(s)
	t.check(trial.move(old.uid, Vector2i.ZERO, 0, [], true), "暂存")
	t.check(trial.recall_layout(false), "复原原件")
	t.check(trial.board.has_item(old.uid), "原件在位")
	t.check(trial.undo() and not trial.board.has_item(old.uid), "一次撤销")
	t.check(not Trial.new(s, true).remember_layout(), "演示隔离")
	var layout: Array = s.get_meta(&"trial_blueprint")
	var ids: Array[int] = []
	for row in layout:
		ids.append(row.uid)
	var stock := {old.uid:old, bag.uid:bag}
	s.board.lock_all = true
	var shifted := layout.duplicate(true)
	shifted[0].at = Vector2i.RIGHT
	t.check(Builder.rebuild(s.board, stock, shifted, ids, 0) == null, "锁定禁止移位")
	s.board.lock_all = false
	stock[100000] = null
	stock[100001] = null
	t.check(Builder.rebuild(s.board, stock, layout, ids, 1) == null, "暂存容量")
	s.board.remove(old.uid)
	var fresh := ItemInstance.create(old.def)
	fresh.set_quality(2)
	t.check(s.storage.admit(fresh), "同款实物在地面")
	var before := RunSave.to_text(s)
	win = Planner.new()
	root.add_child(win)
	win.start(s)
	t.check(_press(win, "复原"), "严格复原按钮")
	t.check(not win.trial.board.has_item(fresh.uid), "缺件无变更")
	t.check(_press(win, "允许同款"), "可替代按钮")
	t.check(win.trial.board.has_item(fresh.uid), "草稿采用实物")
	t.eq(RunSave.to_text(s), before, "尚未写入")
	t.check(_press(win, UiText.t("trial.apply")), "正式确认")
	t.check(s.board.get_item(fresh.uid) == fresh, "保留引用")
	t.eq(fresh.quality(), 2, "不覆盖品质")
	t.check(not s.storage.has_item(fresh.uid), "不重复持有")
	t.check(s.board.get_item(bag.uid) == bag, "原包保留")
	s.dispose()
