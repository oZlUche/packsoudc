## P07-T01 hunt trial window ([P07TrialHuntWindow]), zh and en: marked as practice; opens on the free choice with the
## goal folded and nothing fought; [Try it] opens the goal line and folds it again keeping the choice and the result;
## nothing is shown before [Fight]; the result sets the original and the choice side by side by stage, both after-fight
## lines apart, what changed and what it cost; the goal is judged from the result, not the keys; a miss names the gap,
## [Hint] adds one level per press up to two and never changes the choice; [Again] gives the same result; any change
## clears the result and the hints; [Undo] takes back one change; switching the sample, [Reset] and [Back] leave no old
## result; [Back] gives the opener its focus back; opening twice starts fresh; the uid counter and the global random
## stream stay as they were. Fit: zh / en x small / medium / large in five states, keys not cut and inside the window.
extends RefCounted

const W := preload("res://ui/game/p07_trial_hunt_window.gd")
const H := preload("res://core/run/faith/p07_hunt_split.gd")
const T := preload("res://core/run/faith/p07_trial_hunt.gd")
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
	t.begin("P07-T01 · 狩猎试一试窗（中、英）：标明演练；先自由选、目标折叠；试一试展开与收起保留选择和结果；打之前不出结果；原样与所选按档并排；按结果判达标；差距与两级提示不替玩家选；重试一致；改选、撤销、换样本、重置、返回都清旧结果；返回还焦点；两次开启各自从头；编号与随机流不动")
	var keep_lang := UiText.lang
	var par := H.params()
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7171)
		var r0 := randi()
		seed(7171)
		var opener := Button.new()
		opener.text = "opener"
		root.add_child(opener)
		opener.grab_focus()
		var w: P07TrialHuntWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出试一试窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.sample, w.primary, w.secondary, w.length, w.goal_open, w.result, w.hint_level], [T.S_FULL, H.ARMOR, &"", T.L_LONG, false, {}, 0], "%s：满甲开场，主标是原推荐，不选副标，长战，目标折叠，没打" % lang)
		t.eq(w.sample_keys.size(), T.SAMPLES.size(), "%s：七个样本" % lang)
		t.check(not w.list_text().contains(W.tx("goal")) and w.report_text().contains(W.tx("e_none")), "%s：目标折叠时不出目标句，右栏说还没打" % lang)
		t.check(w.list_text().contains(W.tx("f_armor") % ["100", "100"]) and w.list_text().contains(W.tx("f_regen") % "10"), "%s：先看当前护甲、上限和恢复" % lang)
		t.check(not w.hint_key.visible and w.again_key.disabled and w.undo_key.disabled, "%s：开场没有提示键，重试和撤销不可按" % lang)
		w.try_key.pressed.emit()
		t.check(w.goal_open and w.list_text().contains(W.tx("goal")) and w.report_text().contains(W.tx("e_none")), "%s：试一试展开一句目标，仍不出结果" % lang)
		t.check(w.hint_key.visible and w.hint_key.disabled, "%s：没打之前提示不可按" % lang)
		# a miss: no second target
		w.fight_key.pressed.emit()
		var a: Dictionary = w.result
		t.check(not a.is_empty() and not a["met"], "%s：只拆护甲不达标" % lang)
		var text := w.report_text()
		t.check(text.contains(W.tx("tag_iso")) and text.contains(W.tx("v_miss") % W.tx("g_no_second")), "%s：标明隔离账本，差距是没选副标" % lang)
		t.check(text.contains(W.tx("sum_original") % (W.tx("c_armor") % "20")), "%s：原样战后护甲 −20" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有残留占位符" % lang)
		var before_hint := w.choice()
		w.hint_key.pressed.emit()
		t.eq(w.hint_level, 1, "%s：提示一级" % lang)
		t.check(w.report_text().contains(W.tx("h_title") % [1, 2]) and w.report_text().contains(W.tx("h_room_ok") % [W.tx("t_armor"), W.tx("f_armor") % ["100", "100"]]), "%s：第一级说护甲有余量" % lang)
		t.check(not w.report_text().contains(W.tx("h_change_second")), "%s：第一级还不指出可调的" % lang)
		w.hint_key.pressed.emit()
		t.check(w.hint_level == 2 and w.report_text().contains(W.tx("h_change_second")), "%s：第二级才指出可调副标" % lang)
		t.check(w.hint_key.disabled, "%s：两级用完提示不可按" % lang)
		w.hint_key.pressed.emit()
		t.eq([w.hint_level, w.choice()], [2, before_hint], "%s：多按不加级，提示不改选择" % lang)
		# pick the second target: the result and the hints go
		(w.second_keys[H.REGEN] as Button).pressed.emit()
		t.eq([w.secondary, w.result, w.hint_level], [H.REGEN, {}, 0], "%s：选副标恢复，清掉旧结果和提示" % lang)
		t.check(not w.undo_key.disabled, "%s：可以撤销" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result["met"], "%s：先甲后恢复达标" % lang)
		text = w.report_text()
		t.check(text.contains(W.tx("v_met") % ["10", "1"]), "%s：达成：护甲 −10，恢复 −1/秒" % lang)
		t.check(text.contains(W.tx("sum_chosen") % (W.tx("c_armor") % "10" + w._sep() + W.tx("c_regen") % "1")), "%s：所选战后各项分开写" % lang)
		t.check(text.contains(W.tx("x_cost") % [W.tx("t_armor"), "10"]), "%s：代价：护甲比原样少削 10" % lang)
		t.check(text.contains(W.tx("x_change") % [W.tx("c_s2"), W.tx("t_armor"), "90", "80", W.tx("t_regen"), W.tx("u_regen") % "10", W.tx("u_regen") % "9"]), "%s：改变的事件：第二档原样护甲 90→80，所选恢复 10→9" % lang)
		var grid := w._right.get_node_or_null("Side") as GridContainer
		t.check(grid != null and grid.columns == 3 and grid.get_child_count() == 12, "%s：原样与所选按档并排（档位、第一档、第二档、结局）" % lang)
		t.check(w.hint_key.disabled, "%s：达标没有提示" % lang)
		var once := JSON.stringify(w.result)
		w.again_key.pressed.emit()
		t.eq(JSON.stringify(w.result), once, "%s：原条件重试结果一样" % lang)
		# another way still counts
		(w.primary_keys[H.REGEN] as Button).pressed.emit()
		t.eq([w.primary, w.secondary, w.result], [H.REGEN, H.ARMOR, {}], "%s：主标改恢复，副标与它对调" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("v_met") % ["10", "1"]), "%s：换成先恢复后甲也达标（不是写死答案）" % lang)
		# fold keeps the choice and the result
		w.try_key.pressed.emit()
		t.check(not w.goal_open and not w.result.is_empty() and not w.report_text().contains(W.tx("v_met") % ["10", "1"]) and not w.hint_key.visible, "%s：收起目标：结果留着，不再出判定" % lang)
		w.try_key.pressed.emit()
		t.check(w.goal_open and w.report_text().contains(W.tx("v_met") % ["10", "1"]), "%s：再展开，判定回来" % lang)
		# short fight
		(w.length_keys[T.L_SHORT] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_short")), "%s：短战只到第一档，差距写清" % lang)
		t.check(w.report_text().contains(W.tx("st_none")), "%s：第二档一栏写没到" % lang)
		# undo
		var n_hist := w.history.size()
		w.undo_key.pressed.emit()
		t.eq([w.length, w.result, w.history.size()], [T.L_LONG, {}, n_hist - 1], "%s：撤销回到长战，清掉结果" % lang)
		# empty armour sample
		(w.sample_keys[T.S_BARE] as Button).pressed.emit()
		t.eq([w.sample, w.secondary, w.result], [T.S_BARE, &"", {}], "%s：换样本清旧结果，回到该样本开场" % lang)
		t.check(w.list_text().contains(W.tx("f_armor") % ["0", "100"]), "%s：空甲样本：护甲 0/100" % lang)
		(w.second_keys[H.REGEN] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_empty_armor")) and w.report_text().contains(W.tx("st_nothing")), "%s：空甲：资格在、实减零，差距写清" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_room_empty") % [W.tx("t_armor"), W.tx("f_armor") % ["0", "100"]]), "%s：空甲第一级提示：上限在但没有可少的" % lang)
		# real fight
		(w.sample_keys[T.S_PIERCE] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("w_armor_piercer")), "%s：实战样本标明你带穿甲锥" % lang)
		(w.second_keys[H.REGEN] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.result["met"] and w.report_text().contains(W.tx("tag_real")), "%s：实战穿甲先甲后恢复达标，标明实战" % lang)
		(w.sample_keys[T.S_ARMORED] as Button).pressed.emit()
		(w.second_keys[H.REGEN] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(not w.result["met"] and w.report_text().contains(W.tx("g_empty_armor")), "%s：手斧打带甲弓手：护甲先被打空，不达标" % lang)
		# reset
		w.reset_key.pressed.emit()
		t.eq([w.sample, w.secondary, w.result, w.history, w.hint_level], [T.S_ARMORED, &"", {}, [], 0], "%s：重置回该样本开场，无撤销" % lang)
		t.check(w.undo_key.disabled and w.again_key.disabled, "%s：重置后撤销、重试不可按" % lang)
		# back
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.result.is_empty(), "%s：返回关窗，不留结果" % lang)
		t.check(opener.has_focus(), "%s：返回后焦点回到打开它的键" % lang)
		_close(w)
		var w2: P07TrialHuntWindow = W.open(root)
		t.eq([w2.sample, w2.secondary, w2.goal_open, w2.result, w2.history], [T.S_FULL, &"", false, {}, []], "%s：再次开启从头开始" % lang)
		w2.back_key.pressed.emit()
		_close(w2)
		root.remove_child(opener)
		opener.free()
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.check(int(par["stage2"]) > int(par["stage1"]), "两档顺序来自真实数据")
	UiText.lang = keep_lang
	_mute(root, false)


static func frame_trial_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T01 · 试一试窗中英 × 小中大：开场、展开目标、隔离未达标带两级提示、实战达标、空甲五个状态下，键都不截字、都在窗口和所在栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialHuntWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出试一试窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "goal", "miss_hints", "real_met", "bare"]:
				match step:
					"goal":
						w.toggle_goal()
					"miss_hints":
						w.fight()
						w.hint()
						w.hint()
					"real_met":
						w.pick_sample(T.S_PIERCE)
						w.pick_secondary(H.REGEN)
						w.fight()
					"bare":
						w.pick_sample(T.S_BARE)
						w.pick_secondary(H.REGEN)
						w.fight()
						w.hint()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children().filter(func(k): return (k as Control).visible)
				var list_keys: Array = w.sample_keys.values() + w.primary_keys.values() + w.second_keys.values() + w.length_keys.values() + [w.try_key]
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
