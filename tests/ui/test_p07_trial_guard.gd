## P07-T09 trial window ([P07TrialGuardWindow]), zh and en, pressed through its keys: marked as practice; opens on the
## first sample with all three shields on, Marcus, the goal folded and nothing confirmed; live roles (main in full,
## seconds 40%), the group, the other source and the winner; [Try it] opens and folds the goal and keeps the choice;
## [Confirm] writes the verdict on top and what changed against all three on; hints one level per press, never a
## change; every change clears the confirmed comparison and the hints; take off, put back, swap, stop / restore,
## character, the contrast sample's source; undo and start over; the contrast sample can be left for the first at any
## time; back closes and gives the opener its focus back; opening twice starts fresh; a preview-only visit and an early
## exit change nothing; L2-19's own Guard window still runs on its own; uid counter, global random stream and user://
## untouched. Fit: zh / en x small / medium / large in six states: keys not cut, everything inside the window and its
## column, title on one line, columns and key row apart, the table inside the right column, nothing scrolls sideways.
extends RefCounted

const W := preload("res://ui/game/p07_trial_guard_window.gd")
const T := preload("res://core/run/faith/p07_trial_guard.gd")
const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const MW := preload("res://ui/game/p07_marcus_guard_window.gd")
const MP := preload("res://core/run/faith/p07_marcus_guard_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const KITE := T.UID0 + 1
const R2 := T.UID0 + 2
const R3 := T.UID0 + 3


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _mute(root: Node, quiet: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _press(b: Button) -> bool:
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## Nothing confirmed and no hint shown
static func _clean(w: P07TrialGuardWindow) -> bool:
	return w.result.is_empty() and w.hint_level == 0 and w.hint_lines().is_empty() and w.report_text().contains(W.tx("e_confirm")) \
		and w.hint_key.disabled


static func _at(w: P07TrialGuardWindow, sample: String, places: Array) -> bool:
	return String(w.state["sample"]) == sample and w.state["places"] == places


static func frame_trial_guard_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T09 · 留盾位挑战窗（中、英，按键）：标明演练；开局留位样本三面全装、马库斯、目标收起、未确认；实时列主盾全额、副盾折算、盾组、其他来源与胜者；试一试展开收起不动选择；确认给结论和与全装的差别；提示逐级、不改选择；任何改动清掉确认和提示；取下、放回、对调、失效与恢复、换角色、对照来源；撤销、重来；对照样本随时回到第一题；返回交回焦点；连开两次从头；只看不确认、提前退出都不改正式状态；L2-19 协防演练窗仍能单独运行")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	var opener := Button.new()
	opener.text = "opener"
	opener.focus_mode = Control.FOCUS_ALL
	root.add_child(opener)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7209)
		var r0 := randi()
		seed(7209)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialGuardWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出挑战窗" % tag)
			continue
		var kite := w.shield(KITE)
		var r2 := w.shield(R2)
		var r3 := w.shield(R3)
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练、不计分不发奖不记发现" % tag)
		t.check(_at(w, T.S_THREE, [KITE, R2, R3]) and String(w.state["ch"]) == T.MARCUS and not w.goal_open and _clean(w),
			"%s：开局留位、三面全装、马库斯、未确认、目标收起" % tag)
		t.check(w.undo_key.disabled and w.hint_key.disabled, "%s：开局撤销、提示都灭" % tag)
		t.check(w.gui_get_focus_owner() == w.confirm_key, "%s：打开后焦点在【确认对照】" % tag)
		t.check(w.list_text().contains(W.tx("f_cand") % [kite, "9"]) and w.list_text().contains(W.tx("f_cand") % [r2, "5"]), "%s：候选与真实格挡" % tag)
		t.eq(w.table_rows()[0], [W.tx("c_place") % 1, "%s · 9" % kite, W.tx("r_main"), "9"], "%s：位 1 鸢盾 1 主盾全额 9" % tag)
		t.eq(w.table_rows()[2], [W.tx("c_place") % 3, "%s · 5" % r3, W.tx("r_second"), W.tx("x_part") % ["5", "2"]], "%s：位 3 圆盾 3 副盾 5 × 40%% → 2" % tag)
		t.check(w.report_text().contains(W.tx("l_win_group") % ["13", kite]), "%s：实时写出盾组 13 胜出、主盾鸢盾 1" % tag)
		# 目标收起时确认：只列对照
		t.check(_press(w.confirm_key) and w.verdict_line() == W.tx("v_folded") and w.hint_key.disabled, "%s：目标收起时确认只列对照" % tag)
		t.check(_press(w.try_key) and w.goal_open and w.list_text().contains(W.tx("goal") % "11"), "%s：试一试展开目标" % tag)
		t.check(not w.result.is_empty() and _at(w, T.S_THREE, [KITE, R2, R3]), "%s：展开目标不动选择和对照" % tag)
		t.check(w.verdict_line() == W.tx("v_miss") % W.tx("gap_no_room"), "%s：全装：三处都占着" % tag)
		t.check(_press(w.hint_key) and w.hint_level == 1 and w.hint_lines()[0].contains(W.tx("h_room")), "%s：提示一级：差在空位" % tag)
		t.check(_press(w.hint_key) and w.hint_level == 2 and w.hint_key.disabled and w.hint_lines().size() == 3, "%s：提示二级：加主盾全额与副盾算法，到顶" % tag)
		t.check(_at(w, T.S_THREE, [KITE, R2, R3]), "%s：提示不改选择" % tag)
		t.check(_press(w.take_keys[2]) and _clean(w) and _at(w, T.S_THREE, [KITE, R2, 0]), "%s：取下位 3：确认和提示清掉" % tag)
		t.check(_press(w.confirm_key) and bool(w.result["look"]["met"]) and w.verdict_line() == W.tx("v_met") % [W.tx("v_place") % 3, "11", "11"],
			"%s：空出位 3，盾组 11 胜出，达成" % tag)
		t.check(w.report_text().contains(W.tx("c_removed") % [r3, W.tx("w_second"), "2"]) and w.report_text().contains(W.tx("c_lost") % "2")
			and w.report_text().contains(W.tx("c_main_same") % kite), "%s：对照：取下圆盾 3（副盾 2），少挡 2，主盾不变" % tag)
		t.check(w.hint_key.disabled, "%s：达成后没有提示" % tag)
		t.check(_press(w.undo_key) and _at(w, T.S_THREE, [KITE, R2, R3]) and _clean(w), "%s：撤销回到全装" % tag)
		t.check(_press(w.take_keys[0]) and _press(w.confirm_key) and w.verdict_line() == W.tx("v_miss") % (W.tx("gap_low") % "11"), "%s：取下鸢盾：盾组不到 11" % tag)
		t.check(w.report_text().contains(W.tx("c_main") % [kite, r2]), "%s：主盾换成圆盾 2" % tag)
		t.check(_press(w.put_keys[KITE]) and _at(w, T.S_THREE, [KITE, R2, R3]), "%s：放回鸢盾到空位" % tag)
		t.check(_press(w.swap_keys["12"]) and _at(w, T.S_THREE, [KITE, R3, R2]), "%s：对调 2 ↔ 3：各带自己的身份" % tag)
		t.check(_press(w.ch_keys[T.OTHER_CH]) and w.report_text().contains(W.tx("l_group_plain") % "9") and w.report_text().contains(W.tx("l_marcus") % "13"),
			"%s：换其他角色：原规则 9，写出马库斯同选择 13" % tag)
		t.check(_press(w.confirm_key) and w.verdict_line() == W.tx("v_other") % "9" and w.hint_key.disabled, "%s：其他角色只作对照：不判本题、不给提示" % tag)
		t.check(_press(w.ch_keys[T.MARCUS]) and String(w.state["ch"]) == T.MARCUS and _at(w, T.S_THREE, [KITE, R3, R2]), "%s：换回马库斯，摆法不变" % tag)
		t.check(_press(w.reset_key) and _at(w, T.S_THREE, [KITE, R2, R3]) and _clean(w) and w.undo_key.disabled, "%s：重来：回到样本起点，没有可撤销" % tag)
		# 对照样本
		t.check(_press(w.sample_keys[T.S_TIED]) and _clean(w) and w.list_text().contains(W.tx("n_tied")), "%s：换到同值对照：标明对照、可能无解" % tag)
		t.check(_press(w.take_keys[1]) and _press(w.confirm_key) and w.verdict_line() == W.tx("v_miss") % W.tx("gap_other_wins"), "%s：同值 11：格挡来自其他来源" % tag)
		t.check(_press(w.less_key) and _press(w.confirm_key) and bool(w.result["look"]["met"]), "%s：调到 10：原解成立" % tag)
		var top := T.OTHER_MAX
		for _i in top:
			_press(w.more_key)
		t.check(w.other_points() == top and w.more_key.disabled, "%s：独立来源到 12 为止，+1 键灭" % tag)
		t.check(_press(w.sample_keys[T.S_THREE]) and _at(w, T.S_THREE, [KITE, R2, R3]) and int(w.state["other"]) == 0, "%s：随时回到第一题" % tag)
		# 非盾层与失效
		t.check(_press(w.sample_keys[T.S_EDGE]) and w.report_text().contains(W.tx("l_other") % [w.source_name(w.live()["guard"]), "2"]),
			"%s：非盾层：锁子甲是其他来源 2，不进组" % tag)
		t.check(_press(w.off_keys[0]) and w.off_keys[0].text == W.tx("k_on") and w.table_rows()[0][2] == W.tx("r_dropped") % G.text(G.DROP_INACTIVE, lang),
			"%s：鸢盾失效：仍在位 1，标为不进组：已失效" % tag)
		t.check(_press(w.confirm_key) and (w.result["look"]["gaps"] as Array) == [T.G_NO_ROOM, T.G_LOW], "%s：失效仍占位：三处都占着、不到 11" % tag)
		t.check(_press(w.off_keys[0]) and w.report_text().contains(W.tx("l_win_group") % ["13", kite]), "%s：恢复后 13" % tag)
		for i in 3:
			_press(w.take_keys[i])
		t.check(_press(w.confirm_key) and (w.result["look"]["gaps"] as Array) == [T.G_NO_SHIELD, T.G_LOW] and w.report_text().contains(W.tx("l_group_none")),
			"%s：三面都取下：没有能用的盾，锁子甲给 2" % tag)
		t.check(_press(w.back_key) and w.is_closed() and w.result.is_empty() and w.history.is_empty(), "%s：返回关窗，不留结果和撤销记录" % tag)
		t.check(opener.has_focus(), "%s：焦点交回打开它的键" % tag)
		_close(w)
		# 连开两次：第二次从头
		var w2: P07TrialGuardWindow = W.open(root)
		t.check(_at(w2, T.S_THREE, [KITE, R2, R3]) and _clean(w2) and not w2.goal_open and w2.history.is_empty(), "%s：再开一次从头开始" % tag)
		# 只看不确认
		t.check(_press(w2.sample_keys[T.S_TIED]) and _press(w2.take_keys[0]) and w2.result.is_empty(), "%s：只改选择不确认" % tag)
		w2.close_window()
		_close(w2)
		t.check(opener.has_focus(), "%s：只看不确认也交回焦点" % tag)
		# 指定样本打开
		var w3: P07TrialGuardWindow = W.open(root, T.S_EDGE)
		t.check(_at(w3, T.S_EDGE, [KITE, R2, R3]) and _clean(w3), "%s：可直接从非盾层样本打开" % tag)
		w3.close_window()
		_close(w3)
		t.eq(randi(), r0, "%s：全局随机流不动" % tag)
	# 原演练仍能单独运行
	UiText.lang = "zh"
	var mw: P07MarcusGuardWindow = MW.open(root, "other_wins")
	var walked: Array = MP.walk("other_wins", mw.practice.db)
	while mw.practice.next_id() != "":
		mw.practice.step_next()
	var snap: Dictionary = mw.practice.snapshot()
	var last: Dictionary = walked[-1]["snap"]
	t.eq([snap["win"], snap["from"], snap["uid"]], [last["win"], last["from"], last["uid"]], "L2-19 协防演练窗单独走完：与演练模块一致")
	_close(mw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")


static func _state(w: P07TrialGuardWindow, step: String) -> void:
	w.reset()
	if not w.goal_open:
		w.toggle_goal()
	match step:
		"start":
			w.toggle_goal()
		"met":
			w.pick_sample(T.S_THREE)
			w.take_off(1)
			w.confirm()
		"hints":
			w.pick_sample(T.S_THREE)
			w.confirm()
			w.hint()
			w.hint()
		"tied":
			w.pick_sample(T.S_TIED)
			w.take_off(1)
			w.confirm()
			w.hint()
			w.hint()
		"edge_off":
			w.pick_sample(T.S_EDGE)
			w.toggle_off(0)
			w.confirm()
			w.hint()
			w.hint()
		"swap_other":
			w.pick_sample(T.S_THREE)
			w.swap_places(0, 2)
			w.take_off(1)
			w.pick_ch(T.OTHER_CH)
			w.confirm()
			w.hint()


static func frame_trial_guard_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T09 · 留盾位挑战窗中英 × 小中大：开局、达成、两级提示、同值对照、失效占位、对调换角色六个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行和对照表在所在栏里；不横着滚")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialGuardWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "met", "hints", "tied", "edge_off", "swap_other"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.sample_keys.values() + w.take_keys.values() + w.off_keys.values() + w.put_keys.values() + w.swap_keys.values() \
					+ w.ch_keys.values() + [w.try_key]
				if w.less_key != null:
					list_keys += [w.less_key, w.more_key]
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := W.scroll_of(w._list).get_global_rect()
				var right := W.scroll_of(w._right).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠" % [tag, step])
				var one_line := w._badge.get_theme_font("font").get_string_size(w._badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w._badge.get_theme_font_size("font_size")).x
				t.check(one_line <= w._badge.size.x + 0.5, "%s %s：标题一行放得下（%.0f ≤ %.0f）" % [tag, step, one_line, w._badge.size.x])
				var wide: Array = []
				for k in list_keys:
					var kr := (k as Control).get_global_rect()
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var spill: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					var edge := (list if w._list.is_ancestor_of(c) else right).end.x - W.PAD
					if cr.end.x > edge + 0.5:
						spill.append(c.name)
				t.eq(spill, [], "%s %s：每行离滚动条留出空隙" % [tag, step])
				if w._grid != null:
					var g := w._grid.get_global_rect()
					var cells_out: Array = []
					for c in w._grid.get_children():
						if (c as Control).get_global_rect().end.x > g.end.x + 0.5:
							cells_out.append((c as Label).text)
					t.check(g.end.x <= right.end.x - W.PAD + 0.5 and cells_out.is_empty(), "%s %s：对照表与格子在右栏里" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
