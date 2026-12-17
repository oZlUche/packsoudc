## P07-T03 brute trial window ([P07TrialBruteWindow]), zh and en: marked as practice; opens on the free choice with the
## goal folded, the rage's real numbers, the foe's blows and when you strike shown, nothing fought; [Try it] opens and
## folds the goal keeping the choice and the result; the result splits the gain that is held, sets the original path and
## the chosen one side by side hit by hit (the stacks each had, what the foe lost, the change) and marks the early cost
## and the late gain, with the sums apart; the goal is judged from the result; a miss names the gap ("not held", "over
## before the rage ran out", "no hit between", "no per-stack damage"); [Hint] adds one level per press up to two and never
## changes the choice; [Again] gives the same result; any change clears the result; [Undo], switching the sample, [Reset]
## and [Back] leave no old result; [Back] gives the opener its focus; the uid counter and the global random stream stay.
## Fit: zh / en x small / medium / large in five states.
extends RefCounted

const W := preload("res://ui/game/p07_trial_brute_window.gd")
const T := preload("res://core/run/faith/p07_trial_brute.gd")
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


static func _col(a: Dictionary, key: String) -> Array:
	return (a["rows"] as Array).map(func(r: Dictionary) -> int: return int(r[key]))


static func frame_trial_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T03 · 蛮神试一试窗（中、英）：标明演练；先看怒气数字、对手出手与自己的出手时刻；试一试展开与收起；打之前不出结果；逐击并排、早段代价与晚击受益分列；按结果判达标；不压 / 入前结束 / 两段间无出手 / 无按层增伤分开；两级提示不替玩家选；重试一致；改选、撤销、换样本、重置、返回都清旧结果；返回还焦点；编号与随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7373)
		var r0 := randi()
		seed(7373)
		var opener := Button.new()
		opener.text = "opener"
		root.add_child(opener)
		opener.grab_focus()
		var w: P07TrialBruteWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出蛮神试一试窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.sample, w.rhythm, w.length, w.held, w.goal_open, w.result, w.hint_level], [T.S_FAST, T.R_FAST, T.L_FULL, true, false, {}, 0],
			"%s：借样 8 层开场，每 2 秒、打满 8 秒、压怒，目标折叠，没打" % lang)
		t.eq([w.sample_keys.size(), w.rhythm_keys.size(), w.length_keys.size(), w.hold_keys.size()], [6, 3, 2, 2], "%s：六个样本、三档节奏、两档时长、压与不压" % lang)
		var list := w.list_text()
		t.check(list.contains(w.rage_line()) and w.rage_line().contains("0.5") and w.rage_line().contains("4"), "%s：怒气数字从真实规则读出（每层 +0.5%%、持续 4 秒）" % lang)
		t.check(list.contains(w.foe_line()) and list.contains(w.time_line()) and w.time_line().contains("6"), "%s：先看对手出手与自己的出手时刻" % lang)
		t.check(not list.contains(W.tx("goal")) and w.report_text().contains(W.tx("e_none")), "%s：目标折叠，右栏说还没打" % lang)
		t.check(not w.hint_key.visible and w.again_key.disabled and w.undo_key.disabled, "%s：开场没有提示键，重试与撤销不可按" % lang)
		w.try_key.pressed.emit()
		t.check(w.goal_open and w.list_text().contains(W.tx("goal")) and w.report_text().contains(W.tx("e_none")), "%s：试一试只展开目标，不出结果" % lang)
		w.fight_key.pressed.emit()
		var a: Dictionary = w.result
		t.check(a["met"], "%s：每 2 秒打满压怒达标" % lang)
		var text := w.report_text()
		t.check(text.contains(w.split_line(a)) and w.split_line(a).contains("3") and w.split_line(a).contains("7"), "%s：写出暂存第 3 秒进入、第 7 秒散" % lang)
		t.eq([_col(a, "base_stacks").slice(0, 3), _col(a, "stacks").slice(0, 3)], [[8, 8, 0], [4, 8, 4]], "%s：2、4、6 秒 8、8、0 对 4、8、4" % lang)
		t.check(text.contains(W.tx("c_hit") % ["4", "40.8"] + W.tx("c_wait") % "4"), "%s：第 2 秒写 4 层（暂存 4）" % lang)
		t.check(text.contains(W.tx("p_early").strip_edges()) and text.contains(W.tx("p_late").strip_edges()), "%s：标出早段代价与晚击受益" % lang)
		t.check(text.contains(W.tx("x_sum") % ["0.8", "0.8", "0"]), "%s：早段代价 0.8 · 晚击受益 0.8 · 净差 0" % lang)
		t.check(text.contains(W.tx("v_met") % ["6", "0.8"]), "%s：达成：第 6 秒那一击多掉 0.8" % lang)
		var grid := w._right.get_node_or_null("Timeline") as GridContainer
		t.check(grid != null and grid.columns == 4 and grid.get_child_count() == 4 * 5, "%s：逐击并排（表头 + 4 击）" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有残留占位符" % lang)
		t.check(w.hint_key.disabled, "%s：达标没有提示" % lang)
		var once := JSON.stringify(w.result["rows"])
		w.again_key.pressed.emit()
		t.eq(JSON.stringify(w.result["rows"]), once, "%s：原条件重试一样" % lang)
		(w.rhythm_keys[T.R_SLOW] as Button).pressed.emit()
		t.eq([w.rhythm, w.result, w.hint_level], [T.R_SLOW, {}, 0], "%s：改节奏清掉旧结果" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("v_met") % ["5.2", "0.8"]), "%s：慢手第 5.2 秒也达标" % lang)
		w.try_key.pressed.emit()
		t.check(not w.goal_open and not w.result.is_empty() and not w.report_text().contains(W.tx("v_met") % ["5.2", "0.8"]), "%s：收起目标：结果留着，不出判定" % lang)
		w.try_key.pressed.emit()
		(w.length_keys[T.L_EARLY] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_ended")) and int(w.result["cost"]) > 0, "%s：4.5 秒结束，没有晚击，早段代价照列" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_ends_before").split("%")[0]) and not w.report_text().contains(W.tx("h_change_length")), "%s：第一级：怒气散前就结束" % lang)
		var before := w.choice()
		w.hint_key.pressed.emit()
		t.check(w.hint_level == 2 and w.report_text().contains(W.tx("h_per_stack") % "0.5") and w.report_text().contains(W.tx("h_change_length")) and w.hint_key.disabled,
			"%s：第二级才说每层增伤与可调时长" % lang)
		t.eq(w.choice(), before, "%s：提示不改选择" % lang)
		var n_hist := w.history.size()
		w.undo_key.pressed.emit()
		t.eq([w.length, w.result, w.history.size()], [T.L_FULL, {}, n_hist - 1], "%s：撤销回到打满" % lang)
		(w.hold_keys[false] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_not_held")), "%s：保持原样：和原样一样，不达标" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_late_hit") % ["5.2", "7"]), "%s：第一级：原样第 5.2 秒那一击已没有这笔怒气" % lang)
		(w.sample_keys[T.S_ODD] as Button).pressed.emit()
		t.eq([w.sample, w.result, w.held, w.rhythm], [T.S_ODD, {}, true, T.R_FAST], "%s：换样本清旧结果、回到样本开场" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("c_wait") % "2"), "%s：获 5 层，即用 3、暂存 2" % lang)
		(w.rhythm_keys[T.R_QUICK] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.eq(_col(w.result, "stacks"), [0, 3, 3, 5, 5, 2, 2, 0], "%s：每秒一击：3、5、7 秒用这一拍更新前的层数" % lang)
		(w.sample_keys[T.S_BARE] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_no_source")) and w.report_text().contains((W.tx("p_stacks") % "+4").strip_edges()),
			"%s：没有按层增伤：只写层数多少" % lang)
		w.hint_key.pressed.emit()
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_no_source")) and w.report_text().contains(W.tx("h_change_sample")), "%s：第二级：这场没有按层增伤，可换样本" % lang)
		(w.sample_keys[T.S_BLOCK] as Button).pressed.emit()
		(w.rhythm_keys[T.R_SLOW] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_no_late")) and w.list_text().contains(W.tx("f_block") % "20"), "%s：1.4 秒才得层、慢手：两段之间没有出手" % lang)
		w.reset_key.pressed.emit()
		t.eq([w.sample, w.rhythm, w.result, w.history, w.hint_level], [T.S_BLOCK, T.R_FAST, {}, [], 0], "%s：重置回该样本开场" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.result.is_empty(), "%s：返回关窗，不留结果" % lang)
		t.check(opener.has_focus(), "%s：焦点回到打开它的键" % lang)
		_close(w)
		var w2: P07TrialBruteWindow = W.open(root)
		t.eq([w2.sample, w2.held, w2.goal_open, w2.result, w2.history], [T.S_FAST, true, false, {}, []], "%s：再次开启从头开始" % lang)
		w2.back_key.pressed.emit()
		_close(w2)
		root.remove_child(opener)
		opener.free()
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	UiText.lang = keep_lang
	_mute(root, false)


static func frame_trial_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T03 · 蛮神试一试窗中英 × 小中大：开场、展开目标、达标、提前结束带两级提示、每秒一击带血样本五个状态下，键都不截字、都在窗口和所在栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialBruteWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "goal", "met", "early_hints", "blood_quick"]:
				match step:
					"goal":
						w.toggle_goal()
					"met":
						w.fight()
					"early_hints":
						w.pick_length(T.L_EARLY)
						w.fight()
						w.hint()
						w.hint()
					"blood_quick":
						w.pick_sample(T.S_BLOOD)
						w.pick_rhythm(T.R_QUICK)
						w.fight()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children().filter(func(k): return (k as Control).visible)
				var list_keys: Array = w.sample_keys.values() + w.rhythm_keys.values() + w.length_keys.values() + w.hold_keys.values() + [w.try_key]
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
