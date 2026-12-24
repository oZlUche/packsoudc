## P07-T12 trial window ([P07TrialHonorWindow]), zh and en, pressed through its keys and cells: marked as practice;
## opens on the gold start, goal folded, nothing confirmed, focus on [Confirm spot]; the arrow keys and a click point at
## the same cell (the focus follows the pointer, the edges stop it, Tab leaves the board); pointing changes only the
## preview; confirming compares the start with the spot, same board and points, and judges by instance (two cells of
## one dagger count once, other daggers never stand in); a refusal (same spot, taken, missing) names the cell and the
## reason on top, changes nothing and drops the last success; undo twice; switching keeps the spot on the same board;
## silver against gold on the same cell; hints one level per press, never a move; the benched, tight and bronze
## contrasts; back (key or pad) closes and gives the opener its focus back; reopening starts fresh; L2-20's own preview
## window still runs every route as its practice wants; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in eight states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, the board inside the left column, nothing scrolls sideways.
extends RefCounted

const W := preload("res://ui/game/p07_trial_honor_window.gd")
const H := preload("res://core/run/faith/p07_trial_honor.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")
const MW := preload("res://ui/game/p07_marcus_honor_preview_window.gd")
const MP := preload("res://core/run/faith/p07_marcus_honor_preview_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const START_ROWS := ["........", ".3311...", ".42M....", ".42SS55.", "........", "........"]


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


## QA-Trial-Viewport T12: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
static func _fit(w: Window) -> void:
	if w.size.x > 1 and w.size.y > 1 and w.get_final_transform().determinant() != 0.0:
		return
	var avail := Vector2(w.get_parent().get_viewport().get_visible_rect().size)
	var d := Vector2(W.DESIGN)
	w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	w.position = Vector2i((avail - Vector2(w.size)) * 0.5)


## Keys only go in through an invertible window transform
static func _keys_ok(w: Window) -> bool:
	return w.size.x > 1 and w.size.y > 1 and w.get_final_transform().determinant() != 0.0


static func _key(w: Window, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	w.push_input(ev)


static func _focus_cell(w: P07TrialHonorWindow) -> Variant:
	var f := w.gui_get_focus_owner()
	return f.get_meta("cell") if f != null and f.has_meta("cell") else null


## Nothing confirmed, nothing refused, no hint
static func _clean(w: P07TrialHonorWindow) -> bool:
	return w.result.is_empty() and w.refused.is_empty() and w.hint_level == 0 and w.hint_lines().is_empty()


## Click [param c] and confirm
static func _try(w: P07TrialHonorWindow, c: Vector2i) -> bool:
	return _press(w.cell_keys.get(c, null)) and _press(w.confirm_key)


static func _gaps(w: P07TrialHonorWindow) -> Array:
	return w.result["look"]["gaps"] if not w.result.is_empty() else []


static func _j(parts: Array) -> String:
	return W.tx("x_and").join(PackedStringArray(parts))


static func frame_trial_honor_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T12 · 两件受益挑战窗（中、英，按键与格子）：标明演练；开局金阶、目标收起、未确认、焦点在确认落点；方向键与点击指同一格，焦点跟着走，边上停住，Tab 离开棋盘；指向只改预览；确认按同盘同点数比两列、按实例判定（同一把匕首两格只算一次，其他匕首不能顶替）；原位、已占、缺格被拒写明格与原因、盘面不变、不沿用上一次成功；撤销两次；换样本在同盘保留落点；银金同格对照；提示逐级不挪；不参战、只剩 3 格、铜阶对照；返回键与手柄返回交回焦点；重开从头；L2-20 试摆窗各路线仍按其演练预期走完")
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
		seed(7212)
		var r0 := randi()
		seed(7212)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialHonorWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出挑战窗" % tag)
			continue
		_fit(w)
		t.check(_keys_ok(w), "%s：送键前窗口有实际尺寸、变换可逆（%s）" % [tag, w.size])
		var why := func(k: String) -> String: return P.text(k, W.lang())
		var tm := func(short: String) -> String: return W.tx("x_target_mark") % short
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练、不计分不发奖不记发现、军功点数是样本" % tag)
		t.check(w.sample() == H.S_GOLD and not w.goal_open and _clean(w) and w.state["at"] == S.PIN_AT and w.pointer == S.PIN_AT,
			"%s：开局金阶、目标收起、未确认、军功牌在 (3,2)" % tag)
		t.eq(w.board_rows(), START_ROWS, "%s：棋盘：K3 横占 (1,1)(2,1)，K4 竖占 (1,2)(1,3)" % tag)
		t.check(w.undo_key.disabled and w.hint_key.disabled and w.gui_get_focus_owner() == w.confirm_key, "%s：撤销、提示灭；焦点在确认落点" % tag)
		t.check(w.list_text().contains(W.tx("x_target") % [w.item_name("knife"), "K4", H.uid_of("K4"), "(1,2)" + W.tx("x_and") + "(1,3)"]),
			"%s：目标件按实例与足迹写出" % tag)
		t.check(w.drill_line() != "" and w.report_text().contains(w.drill_line()), "%s：操练另起一行，说明不算本题受益" % tag)
		# 目标
		t.check(_press(w.try_key) and w.goal_open and w.list_text().contains(W.tx("goal") % H.NEED_FREE) and _clean(w), "%s：试一试展开目标，不动选择" % tag)
		t.check(_press(w.confirm_key) and w.result.is_empty() and w.here_line() == W.tx("n_here") % (W.tx("gap_miss") % "K4"),
			"%s：起点确认原处被拒，另写原样还少 K4" % tag)
		w.reset()
		# 键盘：方向键走格，焦点同格
		w.cell_keys[S.PIN_AT].grab_focus()
		var trail: Array = []
		for a in ["ui_down", "ui_left", "ui_left", "ui_left", "ui_up"]:
			_key(w, a)
			trail.append([w.pointer, _focus_cell(w)])
		t.eq(trail, [[Vector2i(3, 3), Vector2i(3, 3)], [Vector2i(2, 3), Vector2i(2, 3)], [Vector2i(1, 3), Vector2i(1, 3)],
			[Vector2i(0, 3), Vector2i(0, 3)], [Vector2i(0, 2), Vector2i(0, 2)]], "%s：方向键每步指针与焦点同格" % tag)
		t.check(w.state["at"] == S.PIN_AT and _clean(w), "%s：只是指向：军功牌没动、没确认" % tag)
		t.eq(w.point_line(), W.tx("p_head") % ["(0,2)", 5, W.tx("p_clip") % 3, _j([tm.call("K3"), tm.call("K4")]), 4],
			"%s：预览 (0,2)：圈 5 格、切掉 3 格、K3 K4 亮、空格 4" % tag)
		_key(w, "ui_left")
		t.eq([w.pointer, _focus_cell(w)], [Vector2i(0, 2), Vector2i(0, 2)], "%s：左边停住" % tag)
		w.cell_keys[Vector2i(7, 5)].grab_focus()
		_key(w, "ui_right")
		_key(w, "ui_down")
		t.eq([w.pointer, _focus_cell(w)], [Vector2i(7, 5), Vector2i(7, 5)], "%s：右下角停住，不会指到盘外" % tag)
		w.cell_keys[Vector2i(0, 2)].grab_focus()
		_key(w, "ui_focus_next")
		t.check(w.gui_get_focus_owner() == w.confirm_key and w.pointer == Vector2i(0, 2), "%s：Tab 离开棋盘到确认落点，指针不变" % tag)
		w.cell_keys[Vector2i(0, 2)].grab_focus()
		_key(w, "ui_focus_prev")
		t.check(w.gui_get_focus_owner() == w.try_key and w.pointer == Vector2i(0, 2), "%s：Shift+Tab 离开棋盘到试一试，指针不变" % tag)
		# 确认达成
		t.check(_press(w.confirm_key) and bool(w.result["look"]["met"]) and w.verdict_line() == W.tx("v_met") % ["(0,2)", 4], "%s：(0,2) 达成" % tag)
		t.check(w.report_text().contains(W.tx("c_gain") % "K4") and w.report_text().contains(W.tx("c_kept") % "K3")
			and w.report_text().contains(W.tx("c_lost") % _j(["K1", "K2"])) and w.report_text().contains(W.tx("c_free") % [5, 4]),
			"%s：得到 K4、保留 K3、失去 K1 K2、空格 5 → 4" % tag)
		t.check(w.report_text().contains(W.tx("x_target_hits") % ["K4", 2]), "%s：K4 两格在圈里只算一件" % tag)
		t.eq(int(w.result["compare"]["before"]["points"]), int(w.result["compare"]["after"]["points"]), "%s：两列点数相同" % tag)
		# 点击：焦点跟到同一格
		t.check(_press(w.cell_keys[Vector2i(0, 1)]) and w.pointer == Vector2i(0, 1) and _focus_cell(w) == Vector2i(0, 1)
			and bool(w.result["look"]["met"]), "%s：点 (0,1)：指针与焦点同格，确认结果还在" % tag)
		t.check(_press(w.confirm_key) and bool(w.result["look"]["met"]) and w.history_line() == W.tx("g_hist") % "(3,2) → (0,2) → (0,1)",
			"%s：另一个解 (0,1) 也达成；历史三格" % tag)
		# 原位与已占
		t.check(_press(w.confirm_key) and w.result.is_empty() and w.refused_line().begins_with(W.tx("n_refused") % ["(0,1)", why.call(P.WHY_SAME)]),
			"%s：原位被拒" % tag)
		t.eq(w.here_line(), W.tx("n_here") % (W.tx("x_here_met") % 4), "%s：原位被拒时另写这一格现在的判定" % tag)
		t.check(_try(w, Vector2i(2, 2)) and w.result.is_empty() and w.refused_line() == W.tx("n_refused") % ["(2,2)", why.call(P.WHY_TAKEN)]
			and w.report_text().begins_with(w.refused_line()), "%s：已占被拒，原因写在最上面" % tag)
		t.check(w.state["at"] == Vector2i(0, 1) and (w.state["history"] as Array).size() == 2, "%s：被拒不改盘面与历史" % tag)
		t.check(_press(w.hint_key) and w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_layout") % why.call(P.WHY_TAKEN)], "%s：被拒后提示写原因" % tag)
		# 其他匕首不能顶替
		t.check(_try(w, Vector2i(4, 2)) and _gaps(w) == [H.G_MISS] and (w.result["look"]["lit"] as Array) == ["K1", "K5"]
			and (w.result["look"]["missing"] as Array) == ["K3", "K4"], "%s：(4,2) 亮两把别的匕首，K3 K4 仍缺" % tag)
		# 成功后被拒：不沿用上次结论
		t.check(_try(w, Vector2i(0, 2)) and bool(w.result["look"]["met"]), "%s：回到 (0,2) 达成" % tag)
		t.check(_try(w, Vector2i(1, 1)) and w.result.is_empty() and w.verdict_line() == "" and w.refused_line().ends_with(W.tx("n_dropped")),
			"%s：达成后点 K3 的格被拒：上一次的结论不再算" % tag)
		# 撤销两次
		var depth := (w.state["history"] as Array).size()
		t.check(_press(w.undo_key) and _press(w.undo_key) and (w.state["history"] as Array).size() == depth - 2 and _clean(w), "%s：撤销两次" % tag)
		t.check(_press(w.reset_key) and w.state["at"] == S.PIN_AT and (w.state["history"] as Array).is_empty() and w.undo_key.disabled
			and w.board_rows() == START_ROWS, "%s：恢复原样" % tag)
		# 银阶同格对照
		t.check(_try(w, Vector2i(0, 2)) and _press(w.sample_keys[H.S_SILVER]), "%s：金阶 (0,2) 后换银阶" % tag)
		t.check(w.sample() == H.S_SILVER and w.state["at"] == Vector2i(0, 2) and (w.state["history"] as Array) == [S.PIN_AT] and _clean(w),
			"%s：同盘换样本：落点与历史保留，结论清掉" % tag)
		t.eq(w.point_line(), W.tx("p_same") % ["(0,2)", 3, W.tx("p_clip") % 1, tm.call("K4"), 4], "%s：银阶同格只亮 K4" % tag)
		t.check(_try(w, Vector2i(0, 1)) and _gaps(w) == [H.G_MISS] and w.verdict_line() == W.tx("v_miss") % (W.tx("gap_miss") % "K4"),
			"%s：银阶 (0,1) 只亮 K3" % tag)
		t.check(_press(w.hint_key) and _press(w.hint_key) and w.hint_lines().size() == 3 and w.hint_lines()[2].contains(W.tx("h_gold") % 8)
			and w.state["at"] == Vector2i(0, 1) and w.sample() == H.S_SILVER and w.hint_key.disabled, "%s：第二级提示说金阶能到斜角，不替玩家换、不挪" % tag)
		# 对照样本
		t.check(_press(w.sample_keys[H.S_BENCH]) and w.state["at"] == S.PIN_AT and _try(w, Vector2i(0, 2))
			and w.report_text().contains(W.tx("x_skip") % ["K4", why.call(P.SKIP_BENCHED)]) and _gaps(w) == [H.G_MISS], "%s：K4 不参战：在圈里也不受益" % tag)
		t.check(_press(w.sample_keys[H.S_TIGHT]) and _try(w, Vector2i(0, 2)) and _gaps(w) == [H.G_ROOM]
			and w.verdict_line() == W.tx("v_miss") % (W.tx("gap_room") % 2), "%s：只剩 3 格：(0,2) 两件都受益但空格差 2" % tag)
		t.check(_press(w.sample_keys[H.S_MASKED]) and _try(w, S.MASK_AT) and w.refused_line() == W.tx("n_refused") % ["(7,2)", why.call(P.WHY_MISSING)],
			"%s：缺格被拒" % tag)
		t.check(_press(w.sample_keys[H.S_BRONZE]) and _try(w, Vector2i(0, 2)) and _gaps(w) == [H.G_INERT, H.G_MISS]
			and w.report_text().contains(W.tx("r_mods_none")) and w.report_text().contains(W.tx("m_gain") % "K4"), "%s：铜阶只标位置" % tag)
		# 收起目标
		t.check(_press(w.sample_keys[H.S_GOLD]) and _try(w, Vector2i(0, 1)) and _press(w.try_key) and not w.goal_open
			and w.verdict_line() == W.tx("v_free") and w.hint_key.disabled and not w.result.is_empty(), "%s：收起目标：对照留着，不判题" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		if lang == "zh":
			t.check(_press(w.back_key) and w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回到打开它的键" % tag)
		else:
			_key(w, "ui_cancel")
			t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点回到打开它的键" % tag)
		_close(w)
		var again: P07TrialHonorWindow = W.open(root)
		_fit(again)
		t.check(again.sample() == H.S_GOLD and again.state["at"] == S.PIN_AT and (again.state["history"] as Array).is_empty()
			and not again.goal_open and _clean(again), "%s：重开从金阶起点重来" % tag)
		_close(again)
	# L2-20 的试摆窗仍按自己的演练预期走完每条路线
	UiText.lang = "zh"
	var mw: P07MarcusHonorPreviewWindow = MW.open(root)
	var off: Array = []
	for route in MP.ROUTE_ORDER:
		mw.pick_route(String(route))
		var i := 0
		off.append_array(mw.practice.misses(i))
		while mw.practice.next_id() != "":
			mw.act(mw.practice.next_id())
			i += 1
			off.append_array(mw.practice.misses(i))
	t.eq(off, [], "L2-20 试摆窗七条路线逐步与其演练预期一致")
	_close(mw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")


static func _state(w: P07TrialHonorWindow, step: String) -> void:
	var at: String = {"tight": H.S_TIGHT, "bench": H.S_BENCH, "masked": H.S_MASKED, "bronze": H.S_BRONZE, "silver": H.S_SILVER}.get(step, H.S_GOLD)
	w.pick_sample(at)
	w.reset()
	if w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"met":
			w.press_cell(Vector2i(0, 2))
			w.confirm()
		"refused":
			w.press_cell(Vector2i(0, 2))
			w.confirm()
			w.press_cell(Vector2i(2, 2))
			w.confirm()
			w.hint()
		"silver":
			w.press_cell(Vector2i(0, 2))
			w.confirm()
			w.hint()
			w.hint()
		"tight":
			w.press_cell(Vector2i(0, 2))
			w.confirm()
			w.hint()
			w.hint()
		"bench", "bronze":
			w.press_cell(Vector2i(0, 2))
			w.confirm()
			w.hint()
		"masked":
			w.press_cell(S.MASK_AT)
			w.confirm()
			w.hint()


static func frame_trial_honor_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T12 · 两件受益挑战窗中英 × 小中大：开局、达成、被拒加提示、银阶两级提示、只剩 3 格、不参战、缺格、铜阶八个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行与棋盘在所在栏里；不横着滚")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialHonorWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "met", "refused", "silver", "tight", "bench", "masked", "bronze"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.sample_keys.values()
				if w.try_key != null:
					list_keys.append(w.try_key)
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
				for c in w._right.get_children() + w._top.get_children() + w._board_box.get_children() + w._facts.get_children():
					var cr := (c as Control).get_global_rect()
					var edge := (right if w._right.is_ancestor_of(c) else list).end.x - W.PAD
					if cr.end.x > edge + 0.5:
						spill.append(c.name)
				t.eq(spill, [], "%s %s：每行离滚动条留出空隙" % [tag, step])
				var g := w.board_grid.get_global_rect()
				t.check(g.end.x <= list.end.x - W.PAD + 0.5 and g.position.x >= list.position.x - 0.5, "%s %s：棋盘在左栏里" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
				if not w.hint_lines().is_empty():
					for _i in 6:
						w._process(0.0)
						T0._lay_out(stone)
					var tail := w._hint_tail.get_global_rect()
					t.check(right.grow(0.5).encloses(tail), "%s %s：按提示后右栏滚到最后一条提示（%s 在 %s 里）" % [tag, step, tail, right])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
