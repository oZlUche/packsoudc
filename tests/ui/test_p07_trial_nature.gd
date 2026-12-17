## P07-T04 nature trial window ([P07TrialNatureWindow]), zh and en: marked as practice; opens on the free choice with the
## goal folded, the heal, the foe's blows and what the nature rule has shown, nothing fought; [Try it] opens and folds the
## goal keeping the choice and the result; the result sets each heal on the original path and the chosen one side by side
## (restored, renewal each way, sent and taken), the grafted heal's four reads on one line and the guard / the reaping /
## the foe's wither back on the original path; the goal is judged from the result; a miss names the gap ("kept", "one
## stack", "at full", "sent but not taken"); [Hint] adds one level per press up to two and never changes the choice;
## [Again] gives the same result; any change clears the result; [Undo], switching the heal, [Reset] and [Back] leave no old
## result; [Back] gives the opener its focus; the uid counter and the global random stream stay. Fit: zh / en x small /
## medium / large in five states.
extends RefCounted

const W := preload("res://ui/game/p07_trial_nature_window.gd")
const T := preload("res://core/run/faith/p07_trial_nature.gd")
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
	t.begin("P07-T04 · 自然试一试窗（中、英）：标明演练；先看治疗、对手出手与规则；试一试展开与收起；打之前不出结果；逐笔实回、新生、转出与实收并排；切回原样比较护佑、收割与枯萎；按结果判达标；保留 / 只一层 / 满血 / 转出未落下分开；两级提示不替玩家选；重试一致；改选、撤销、换治疗、重置、返回都清旧结果；返回还焦点；编号与随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7474)
		var r0 := randi()
		seed(7474)
		var opener := Button.new()
		opener.text = "opener"
		root.add_child(opener)
		opener.grab_focus()
		var w: P07TrialNatureWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出自然试一试窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.heal, w.foe, w.graft, w.goal_open, w.result, w.hint_level], [T.H_TEN, T.F_PLAIN, true, false, {}, 0], "%s：一瓶 10、普通对手、接枝开场，目标折叠，没打" % lang)
		t.eq([w.heal_keys.size(), w.foe_keys.size(), w.choice_keys.size()], [7, 4, 2], "%s：七种治疗、四种对手特性、留与接" % lang)
		var list := w.list_text()
		t.check(list.contains(w.heal_lines()[0]) and list.contains(w.foe_line()) and list.contains(w.rule_lines()[1]), "%s：先看治疗、对手出手与新生规则" % lang)
		t.check(not list.contains(W.tx("goal") % [W.renewal(), W.wither()]) and w.report_text().contains(W.tx("e_none")), "%s：目标折叠，右栏说还没打" % lang)
		t.check(not w.hint_key.visible and w.again_key.disabled and w.undo_key.disabled, "%s：开场没有提示键，重试与撤销不可按" % lang)
		w.try_key.pressed.emit()
		t.check(w.goal_open and w.list_text().contains(W.tx("goal") % [W.renewal(), W.wither()]) and w.report_text().contains(W.tx("e_none")), "%s：试一试只展开目标，不出结果" % lang)
		w.fight_key.pressed.emit()
		var a: Dictionary = w.result
		t.check(a["met"], "%s：一瓶 10 接枝达标" % lang)
		var text := w.report_text()
		t.check(text.contains(W.tx("x_four") % ["1", "10", W.renewal(), "10", "5", "5"]), "%s：实回 10 · 新生 10 · 转出 5 · 实收 5" % lang)
		t.check(text.contains(W.tx("x_cmp_wither") % [W.wither(), "120", "125"]), "%s：切回原样：对手枯萎 120 → 125" % lang)
		t.check(text.contains(W.tx("v_met") % ["1", "5", W.renewal(), "5", W.wither()]), "%s：达成：留 5 层新生、对手实收 5 层枯萎" % lang)
		var grid := w._right.get_node_or_null("Heals") as GridContainer
		t.check(grid != null and grid.columns == 5 and grid.get_child_count() == 5 * 2, "%s：逐笔并排（表头 + 1 笔）" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有残留占位符" % lang)
		t.check(w.hint_key.disabled, "%s：达标没有提示" % lang)
		var once := JSON.stringify(w.result["rows"])
		w.again_key.pressed.emit()
		t.eq(JSON.stringify(w.result["rows"]), once, "%s：原条件重试一样" % lang)
		(w.heal_keys[T.H_FIVE] as Button).pressed.emit()
		t.eq([w.heal, w.result, w.hint_level], [T.H_FIVE, {}, 0], "%s：换治疗清掉旧结果" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("x_four") % ["1", "5", W.renewal(), "5", "2", "2"]), "%s：一瓶 5：留 3 转 2，也达标" % lang)
		(w.foe_keys[T.F_GUARD] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("x_cmp_guard") % [W.card("guard"), "10", "5", "2.5", "3", "1.5"]), "%s：护佑：原样 5 层换 2.5、接枝 3 层换 1.5，仍达标" % lang)
		w.try_key.pressed.emit()
		t.check(not w.goal_open and not w.result.is_empty() and not w.report_text().contains(W.tx("v_met").split("%")[0]), "%s：收起目标：结果留着，不出判定" % lang)
		w.try_key.pressed.emit()
		(w.foe_keys[T.F_IMMUNE] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_not_taken")) and w.report_text().contains("2 · 0"), "%s：免疫：转出 2、实收 0，不达标" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_heal_row") % ["1", "5", "5", W.tx("h_enough")]) and not w.report_text().contains(W.tx("h_change_foe")), "%s：第一级：哪一笔真的够 2 层" % lang)
		var before := w.choice()
		w.hint_key.pressed.emit()
		t.check(w.hint_level == 2 and w.report_text().contains(W.tx("h_landed") % ["2", "0"]) and w.report_text().contains(W.tx("h_change_foe")) and w.hint_key.disabled,
			"%s：第二级才说对手落了几层与可调对手" % lang)
		t.eq(w.choice(), before, "%s：提示不改选择" % lang)
		var n_hist := w.history.size()
		w.undo_key.pressed.emit()
		t.eq([w.foe, w.result, w.history.size()], [T.F_GUARD, {}, n_hist - 1], "%s：撤销回到护佑局面" % lang)
		(w.choice_keys[false] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_kept")), "%s：保留新生：和原样一样，不达标" % lang)
		w.hint_key.pressed.emit()
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_could_take") % ["120", W.wither()]) and w.report_text().contains(W.tx("h_try_graft")), "%s：第二级：对手能接收，可调做法" % lang)
		(w.heal_keys[T.H_ONE] as Button).pressed.emit()
		t.eq([w.heal, w.foe, w.graft, w.result], [T.H_ONE, T.F_PLAIN, true, {}], "%s：换治疗回到该治疗开场" % lang)
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_one_stack")), "%s：只实回 1：不接枝，机会留着" % lang)
		(w.heal_keys[T.H_FULL] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("x_no_real") % W.renewal()) and w.list_text().contains(W.tx("x_potion") % ["1", "10"]), "%s：满血：名义 10、实回 0" % lang)
		(w.heal_keys[T.H_TWICE] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and int(w.result["rows"][1]["move"]) == 0, "%s：第二笔不重复接枝" % lang)
		w.reset_key.pressed.emit()
		t.eq([w.heal, w.foe, w.result, w.history, w.hint_level], [T.H_TWICE, T.F_PLAIN, {}, [], 0], "%s：重置回该治疗开场" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.result.is_empty(), "%s：返回关窗，不留结果" % lang)
		t.check(opener.has_focus(), "%s：焦点回到打开它的键" % lang)
		_close(w)
		var w2: P07TrialNatureWindow = W.open(root)
		t.eq([w2.heal, w2.graft, w2.goal_open, w2.result, w2.history], [T.H_TEN, true, false, {}, []], "%s：再次开启从头开始" % lang)
		w2.back_key.pressed.emit()
		_close(w2)
		root.remove_child(opener)
		opener.free()
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	UiText.lang = keep_lang
	_mute(root, false)


static func frame_trial_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T04 · 自然试一试窗中英 × 小中大：开场、展开目标、护佑局面达标、免疫带两级提示、持续回复收割五个状态下，键都不截字、都在窗口和所在栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialNatureWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "goal", "guard_met", "immune_hints", "regen_harvest"]:
				match step:
					"goal":
						w.toggle_goal()
					"guard_met":
						w.pick_foe(T.F_GUARD)
						w.fight()
					"immune_hints":
						w.pick_foe(T.F_IMMUNE)
						w.fight()
						w.hint()
						w.hint()
					"regen_harvest":
						w.pick_heal(T.H_REGEN)
						w.pick_foe(T.F_HARVEST)
						w.fight()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children().filter(func(k): return (k as Control).visible)
				var list_keys: Array = w.heal_keys.values() + w.foe_keys.values() + w.choice_keys.values() + [w.try_key]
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
