extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "q44_field_rest"


static func run(t: TestCase) -> void:
	_positive_save(t)
	_time_gates(t)
	_difficulty_and_crossing(t)
	_negative_states(t)


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "loadouts"])


static func _fresh(c: TestSupport.Content, prefix: String) -> Array:
	for seed_ in range(1, 80):
		Support.cleanup(prefix)
		var f := Support.flow(c, prefix)
		var run := f.begin(c.chapter, null, seed_)
		if run == null:
			continue
		if not f.pick_spawn(run.map.entry_ids[0]):
			continue
		Support.settle(f)
		if run.phase == RunState.Phase.ON_MAP and f.screen == GameFlow.Screen.MAP and not run.is_over():
			return [f, run]
		run.dispose()
	return []


static func _make_hurt(run: RunState) -> void:
	if run.vitality.maximum <= 1:
		run.vitality.set_max(5, &"q44_test")
	run.vitality.current = run.vitality.maximum - 1


static func _positive_save(t: TestCase) -> void:
	t.begin("Q44 · 原地休整：地图动作、一次结算、存退、旧局与新一轮")
	var c := _content()
	var got := _fresh(c, PREFIX + "_pos")
	if got.is_empty():
		t.check(false, "开得了局")
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	run.difficulty = null
	_make_hurt(run)
	var cd := CountdownModule.of(run)
	t.not_null(cd, "有倒计时模块")
	if cd == null:
		Support.cleanup(PREFIX + "_pos")
		return
	var p: Dictionary = f.field_rest_preview()
	t.check(bool(p.get("visible", false)) and bool(p.get("enabled", false)), "体力未满时入口可见可用")
	t.eq(int(p.get("left_after", -1)), cd.left() - 2, "预告按当前累计行动点 + 2 计算")
	var total0 := run.travel.clock.total
	var left0 := cd.left()
	var vitality0 := run.vitality.current
	var pos0 := run.travel.current_id
	var expl0 := run.travel.exploration
	var dist0 := run.travel.distance
	var paid0 := run.travel.paid_steps
	t.check(f.field_rest(), "点击原地休整")
	t.eq(run.travel.clock.total, total0 + 2, "行动钟只加 2")
	t.eq(run.vitality.current, vitality0 + 1, "探索体力实收 +1")
	t.check(run.field_rest_used, "本章已用")
	t.eq(cd.left(), left0 - 2, "倒计时按实际扣")
	t.eq(run.travel.current_id, pos0, "位置不变")
	t.eq(run.travel.exploration, expl0, "探索步不变")
	t.eq(run.travel.distance, dist0, "行走距离不变")
	t.eq(run.travel.paid_steps, paid0, "携包步数 / 免费步计数不变")
	var total_once := run.travel.clock.total
	var vitality_once := run.vitality.current
	t.check(not f.field_rest(), "同章不能二次休整")
	t.eq(run.travel.clock.total, total_once, "二次拒绝不扣时")
	t.eq(run.vitality.current, vitality_once, "二次拒绝不回血")
	t.check(not bool(f.field_rest_preview().get("visible", false)), "已用后入口收起")
	t.check(f.save_and_quit(), "存档回主菜单")
	t.check(f.continue_run(), "续玩")
	var loaded := f.run
	t.check(loaded != null and loaded.field_rest_used, "续玩保留已用")
	if loaded != null:
		t.eq(loaded.travel.clock.total, total_once, "续玩保留行动钟")
		t.eq(loaded.vitality.current, vitality_once, "续玩保留体力")
		var d := loaded.to_dict()
		d.erase("field_rest_used")
		var old := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
		t.check(old != null and old.field_rest_used, "旧局缺字段不补送次数")
		if old != null:
			old.dispose()
	var got_new := _fresh(c, PREFIX + "_new")
	t.check(not got_new.is_empty(), "新开一局")
	if not got_new.is_empty():
		var fresh_run: RunState = got_new[1]
		t.check(not fresh_run.field_rest_used, "新一轮恢复可用")
	Support.cleanup(PREFIX + "_pos")
	Support.cleanup(PREFIX + "_new")


static func _time_gates(t: TestCase) -> void:
	t.begin("Q44 · 时间门槛：剩 3 可用至 1，剩 2 / 1 拒绝，点击重查")
	var c := _content()
	var got := _fresh(c, PREFIX + "_time")
	if got.is_empty():
		t.check(false, "开得了局")
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	run.difficulty = null
	_make_hurt(run)
	var cd := CountdownModule.of(run)
	if cd == null:
		t.check(false, "有倒计时模块")
		Support.cleanup(PREFIX + "_time")
		return
	var limit := cd.limit()
	t.check(limit >= 4, "倒计时上限足够测门槛")
	run.travel.clock.total = limit - 3
	var p3 := FieldRest.preview(run)
	t.check(bool(p3.get("enabled", false)) and int(p3.get("left", -1)) == 3 and int(p3.get("left_after", -1)) == 1, "剩 3 可休整并剩 1")
	run.travel.clock.total = limit - 2
	var total2 := run.travel.clock.total
	var v2 := run.vitality.current
	t.check(not f.field_rest(), "剩 2 时点击重查并拒绝")
	t.eq(run.travel.clock.total, total2, "剩 2 拒绝不扣行动钟")
	t.eq(run.vitality.current, v2, "剩 2 拒绝不回体力")
	t.check(not run.field_rest_used, "拒绝不消耗次数")
	var p2 := FieldRest.preview(run)
	t.check(bool(p2.get("visible", false)) and not bool(p2.get("enabled", false)) and String(p2.get("reason", "")) == "time_exhausted", "剩 2 明示时间耗尽")
	run.travel.clock.total = limit - 1
	var p1 := FieldRest.preview(run)
	t.check(not bool(p1.get("enabled", false)) and String(p1.get("reason", "")) == "time_exhausted", "剩 1 拒绝")
	run.travel.clock.total = limit - 3
	t.check(f.field_rest(), "剩 3 执行休整")
	t.eq(cd.left(), 1, "休整后倒计时剩 1")
	Support.cleanup(PREFIX + "_time")


static func _difficulty_and_crossing(t: TestCase) -> void:
	t.begin("Q44 · 难度累计取整与免费出口关闭线预告")
	var c := _content()
	var got := _fresh(c, PREFIX + "_diff")
	if got.is_empty():
		t.check(false, "开得了局")
		return
	var run: RunState = got[1]
	_make_hurt(run)
	var cd := CountdownModule.of(run)
	if cd == null:
		t.check(false, "有倒计时模块")
		Support.cleanup(PREFIX + "_diff")
		return
	var diff := DifficultyDef.new()
	diff.countdown_percent = 50
	run.difficulty = diff
	run.travel.clock.total = 1
	var limit := cd.limit()
	var p := FieldRest.preview(run)
	t.eq(int(p.get("left", -1)), limit - cd.spent_at(1), "当前剩余按 spent_at(累计)")
	t.eq(int(p.get("left_after", -1)), maxi(0, limit - cd.spent_at(3)), "本次剩余按 spent_at(累计 + 2)")
	t.check(int(p.get("left", -1)) - int(p.get("left_after", -1)) >= 2, "累计取整后的时间差如实预告")
	var zero := DifficultyDef.new()
	zero.countdown_percent = 0
	run.difficulty = zero
	var closing := cd.closing_extract_id()
	t.check(closing >= 0, "有免费撤离点")
	if closing >= 0:
		var at := PaidExtracts.closes_at(run.map.get_node(closing))
		t.check(at > 1, "关闭线足够验证跨线")
		if at > 1:
			run.travel.clock.total = limit - (at + 1)
			var pc := FieldRest.preview(run)
			t.check(bool(pc.get("enabled", false)), "跨线前仍可休整")
			t.eq(int(pc.get("closing_extract", -1)), closing, "预告将关闭的免费出口")
			t.eq(int(pc.get("left_after", -1)), at - 1, "预告跨线后的剩余时间")
	Support.cleanup(PREFIX + "_diff")


static func _negative_states(t: TestCase) -> void:
	t.begin("Q44 · 负向：满体力、教程、计时暂停、待处理、战斗屏、已失败均不扣费")
	var c := _content()
	var got := _fresh(c, PREFIX + "_neg")
	if got.is_empty():
		t.check(false, "开得了局")
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	run.difficulty = null
	run.vitality.current = run.vitality.maximum
	var total := run.travel.clock.total
	var p := FieldRest.preview(run)
	t.eq(String(p.get("reason", "")), "full", "满体力入口收起")
	t.check(not bool(p.get("visible", false)), "满体力不显示")
	t.check(not f.field_rest(), "满体力拒绝")
	t.eq(run.travel.clock.total, total, "满体力不扣费")
	_make_hurt(run)
	var real_ch := run.chapter
	var tut: ChapterDef = real_ch.duplicate()
	tut.hidden_by_unlock = &"q44_tutorial"
	run.chapter = tut
	p = FieldRest.preview(run)
	t.eq(String(p.get("reason", "")), "tutorial", "教程章不提供")
	t.check(not f.field_rest(), "教程章不扣费")
	run.chapter = real_ch
	total = run.travel.clock.total
	run.set_module_enabled(CountdownModule.ID, false)
	p = FieldRest.preview(run)
	var paused_reason := String(p.get("reason", ""))
	t.check(paused_reason == "countdown_paused" or paused_reason == "no_countdown", "计时暂停不提供")
	t.check(not f.field_rest(), "计时暂停不扣费")
	t.eq(run.travel.clock.total, total, "暂停时行动钟不变")
	run.set_module_enabled(CountdownModule.ID, true)
	run.events.pending = {"node": run.travel.current_id, "event": "q44_test", "type": "event"}
	p = FieldRest.preview(run)
	t.eq(String(p.get("reason", "")), "busy", "待处理事件不能触发")
	t.check(not f.field_rest(), "待处理事件拒绝")
	run.events.pending = {}
	run.events.pending_battle = {"node": run.travel.current_id, "type": &"battle", "content": {}, "kind": "node", "loss_cost": 1}
	p = FieldRest.preview(run)
	t.eq(String(p.get("reason", "")), "busy", "待战斗不能触发")
	t.check(not f.field_rest(), "待战斗拒绝")
	run.events.pending_battle = {}
	f.screen = GameFlow.Screen.BATTLE
	total = run.travel.clock.total
	t.check(not f.field_rest(), "战斗屏不能触发")
	t.eq(run.travel.clock.total, total, "战斗屏不扣费")
	f.screen = GameFlow.Screen.MAP
	run.vitality.current = 1
	var vfail := run.vitality.current
	var tfail := run.travel.clock.total
	var failed := run.fail(&"q44_test_fail")
	t.check(failed and run.is_over(), "构造已失败")
	t.check(not f.field_rest(), "已失败不能休整或复活")
	t.eq(run.travel.clock.total, tfail, "已失败不扣时")
	t.eq(run.vitality.current, vfail, "已失败不回体力")
	Support.cleanup(PREFIX + "_neg")
