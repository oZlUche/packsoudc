## P07-T02 sun trial window ([P07TrialSunWindow]), zh and en: marked as practice; opens on the free choice with the goal
## folded, both weapons' strike times and the day / night boundaries shown, nothing fought; [Try it] opens and folds the
## goal keeping the choice and the result; the result sets the original path and the carry side by side and keeps the
## day loss, the night gain and the net apart; the other weapon striking first that night is listed as leaving it; the
## goal is judged from the result; a miss names the gap ("never received" apart from "received, nothing more"), [Hint]
## adds one level per press up to two and never changes the choice; [Again] gives the same result; any change clears
## the result; [Undo], switching the sample, [Reset] and [Back] leave no old result; [Back] gives the opener its focus;
## the uid counter and the global random stream stay. Fit: zh / en x small / medium / large in five states.
extends RefCounted

const W := preload("res://ui/game/p07_trial_sun_window.gd")
const T := preload("res://core/run/faith/p07_trial_sun.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _clean(text: String) -> bool:
	return not text.contains("【【") and not text.contains("】】") and not text.contains("%" + "%") and not text.contains("%s") and not text.contains("%d")


static func frame_trial_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T02 · 日神试一试窗（中、英）：标明演练；先看两件出手时刻与昼夜分界；试一试展开与收起；打之前不出结果；原样与借明并排、少打实增净差分列；放过不截走；按结果判达标；没接到与挡光分开；两级提示不替玩家选；重试一致；改选、撤销、换样本、重置、返回都清旧结果；返回还焦点；编号与随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7272)
		var r0 := randi()
		seed(7272)
		var opener := Button.new()
		opener.text = "opener"
		root.add_child(opener)
		opener.grab_focus()
		var w: P07TrialSunWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出日神试一试窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.sample, w.recv, w.length, w.goal_open, w.result, w.hint_level], [T.S_A1, "b", T.L_NIGHT, false, {}, 0], "%s：借样开场，接收后一件，一昼一夜，目标折叠，没打" % lang)
		t.eq(w.sample_keys.size(), T.SAMPLES.size(), "%s：六个样本" % lang)
		var list := w.list_text()
		t.check(list.contains(w.phase_line()) and list.contains(w.time_lines()[0]) and list.contains(w.time_lines()[1]), "%s：先看昼夜分界与两件出手时刻" % lang)
		t.check(w.time_lines()[0].contains("2") and w.time_lines()[1].contains("7"), "%s：钟摆刃 2 秒起、大锤 7 秒" % lang)
		t.check(not list.contains(W.tx("goal")) and w.report_text().contains(W.tx("e_none")), "%s：目标折叠，右栏说还没打" % lang)
		t.check(not w.hint_key.visible and w.again_key.disabled and w.undo_key.disabled, "%s：开场没有提示键，重试与撤销不可按" % lang)
		w.try_key.pressed.emit()
		t.check(w.goal_open and w.list_text().contains(W.tx("goal")) and w.report_text().contains(W.tx("e_none")), "%s：试一试只展开目标，不出结果" % lang)
		w.fight_key.pressed.emit()
		var a: Dictionary = w.result
		t.check(a["met"], "%s：借样大锤一昼一夜达标" % lang)
		var text := w.report_text()
		t.check(text.contains(W.tx("x_split") % ["6", "6", "0"]), "%s：白天少打 6 · 夜里实增 6 · 净差 0" % lang)
		t.check(text.contains(W.tx("cell") % ["2", w.weapon_name("a"), "46"]) and text.contains(W.tx("cell") % ["2", w.weapon_name("a"), "40"]), "%s：白昼第一下 46 → 40" % lang)
		t.check(text.contains(W.tx("cell") % ["7", w.weapon_name("b"), "80"]) and text.contains(W.tx("cell") % ["7", w.weapon_name("b"), "86"]), "%s：大锤夜里 80 → 86" % lang)
		t.check(text.contains(W.tx("v_met") % [w.weapon_name("b"), "6"]), "%s：达成：大锤夜里多打 6" % lang)
		var grid := w._right.get_node_or_null("Side") as GridContainer
		t.check(grid != null and grid.columns == 3 and grid.get_child_count() == 15, "%s：原样与借明并排（白昼第一下、夜里、共打出、结局）" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有残留占位符" % lang)
		t.check(w.hint_key.disabled, "%s：达标没有提示" % lang)
		var once := JSON.stringify(w.result)
		w.again_key.pressed.emit()
		t.eq(JSON.stringify(w.result), once, "%s：原条件重试一样，不继承借额" % lang)
		(w.recv_keys["a"] as Button).pressed.emit()
		t.eq([w.recv, w.result, w.hint_level], ["a", {}, 0], "%s：改接收者清掉旧结果" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("x_pass") % ["7", w.weapon_name("b")]), "%s：改接收钟摆刃：大锤先中写放过，仍达标" % lang)
		w.try_key.pressed.emit()
		t.check(not w.goal_open and not w.result.is_empty() and not w.report_text().contains(W.tx("v_met") % [w.weapon_name("a"), "6"]), "%s：收起目标：结果留着，不出判定" % lang)
		w.try_key.pressed.emit()
		(w.length_keys[T.L_DAY] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_no_night")), "%s：5 秒入夜前结束，不达标" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_night_at") % "6") and w.report_text().contains(W.tx("h_ends_before") % "5") and not w.report_text().contains(W.tx("h_change_length")), "%s：第一级：入夜时刻、战斗在那之前结束" % lang)
		var before := w.choice()
		w.hint_key.pressed.emit()
		t.check(w.hint_level == 2 and w.report_text().contains(W.tx("h_change_length")) and w.hint_key.disabled, "%s：第二级才说可调战斗时长" % lang)
		t.eq(w.choice(), before, "%s：提示不改选择" % lang)
		var n_hist := w.history.size()
		w.undo_key.pressed.emit()
		t.eq([w.length, w.result, w.history.size()], [T.L_NIGHT, {}, n_hist - 1], "%s：撤销回到一昼一夜" % lang)
		(w.sample_keys[T.S_GUARD] as Button).pressed.emit()
		t.eq([w.sample, w.result], [T.S_GUARD, {}], "%s：换样本清旧结果" % lang)
		t.check(w.list_text().contains(W.tx("f_shield")), "%s：夜里格挡更高的对手写明" % lang)
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_blocked")) and w.report_text().contains(W.tx("x_take_blocked")), "%s：接到了但全被挡住" % lang)
		w.hint_key.pressed.emit()
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_guard").split("%")[0]), "%s：第二级说所选一击穿不过防御" % lang)
		(w.length_keys[T.L_LONG] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.result["met"], "%s：同样本两昼两夜，第二夜穿过才达标（不是写死答案）" % lang)
		(w.sample_keys[T.S_DRAINED] as Button).pressed.emit()
		t.eq(w.recv_keys.size(), 1, "%s：单件样本只有一个接收者" % lang)
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_not_taken")) and not w.report_text().contains(W.tx("g_blocked")), "%s：没有接到，与挡光分开写" % lang)
		w.reset_key.pressed.emit()
		t.eq([w.sample, w.result, w.history, w.hint_level], [T.S_DRAINED, {}, [], 0], "%s：重置回该样本开场" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.result.is_empty(), "%s：返回关窗，不留结果" % lang)
		t.check(opener.has_focus(), "%s：焦点回到打开它的键" % lang)
		_close(w)
		var w2: P07TrialSunWindow = W.open(root)
		t.eq([w2.sample, w2.recv, w2.goal_open, w2.result, w2.history], [T.S_A1, "b", false, {}, []], "%s：再次开启从头开始" % lang)
		w2.back_key.pressed.emit()
		_close(w2)
		root.remove_child(opener)
		opener.free()
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	UiText.lang = keep_lang
	_mute(root, false)


static func frame_trial_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T02 · 日神试一试窗中英 × 小中大：开场、展开目标、达标、入夜前结束带两级提示、挡光五个状态下，键都不截字、都在窗口和所在栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialSunWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "goal", "met", "day_hints", "guard"]:
				match step:
					"goal":
						w.toggle_goal()
					"met":
						w.fight()
					"day_hints":
						w.pick_length(T.L_DAY)
						w.fight()
						w.hint()
						w.hint()
					"guard":
						w.pick_sample(T.S_GUARD)
						w.fight()
						w.hint()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children().filter(func(k): return (k as Control).visible)
				var list_keys: Array = w.sample_keys.values() + w.recv_keys.values() + w.length_keys.values() + [w.try_key]
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				badge.size.y = maxf(badge.size.y, w._badge.get_minimum_size().y)
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠" % [tag, step])
				var wide: Array = []
				for k in list_keys:
					var g := (k as Control).get_global_rect()
					if g.position.x < list.position.x - 0.5 or g.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：左栏的键不伸出栏外" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children():
					var g := (c as Control).get_global_rect()
					if g.end.x > right.end.x + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：右栏每行不伸出栏外" % [tag, step])
				var row_out: Array = []
				for k in row_keys:
					if not frame.encloses((k as Control).get_global_rect()):
						row_out.append((k as Button).text)
				t.eq(row_out, [], "%s %s：按键行每个键都在窗口里" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
