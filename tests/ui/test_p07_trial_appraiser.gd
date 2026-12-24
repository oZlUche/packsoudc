## P07-T14 trial window ([P07TrialAppraiserWindow]), zh and en, pressed through its keys: marked as practice; opens on
## the trial, goal folded, nothing picked, focus on No.1's first slot; before confirming only legality, cost and what is
## left (never a category or count); another piece's slot, a fixed slot, too many slots, a slot without options and an
## unloaded piece are refused on top and change nothing; one slot charges and is one short; two slots of No.1 meet the
## goal with the counts the rules give; a second callback of the same confirm changes nothing; retry starts over; the
## keyboard picks slots (accept / Tab) and keeps its focus; swapped order and swapped slots follow the piece; No.1 seen
## once: new + old costs one, all old is a free look again with none left; the next chapter gives three back and keeps
## what was seen but does not count; unloading and a same-name piece drop the selection; two hint levels, no piece
## named; back (key or pad) closes and gives the opener its focus back; reopening on the kept state keeps the record
## and drops the selection; L2-12's own window still runs every route; uid counter, global random stream and user://
## untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, nothing scrolls sideways, a hint scrolls into view.
extends RefCounted

const W := preload("res://ui/game/p07_trial_appraiser_window.gd")
const T := preload("res://core/run/faith/p07_trial_appraiser.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const CW := preload("res://ui/game/p07_appraiser_check_window.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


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


## QA-Trial-Viewport T14: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
static func _fit(w: Window) -> void:
	if _keys_ok(w):
		return
	var avail := Vector2(w.get_parent().get_viewport().get_visible_rect().size)
	var d := Vector2(W.DESIGN)
	w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	w.position = Vector2i((avail - Vector2(w.size)) * 0.5)


## Keys only go in through an invertible window transform
static func _keys_ok(w: Window) -> bool:
	return w.size.x > 1 and w.size.y > 1 and w.get_final_transform().determinant() != 0.0


## A key as the pad or the keyboard sends it: pressed, then released (a button acts on the release)
static func _key(w: Window, action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		w.push_input(ev)


static func _slot(w: P07TrialAppraiserWindow, uid: int, i: int) -> bool:
	return _press(w.slot_keys.get("%d:%d" % [uid, i], null))


static func _focus(w: P07TrialAppraiserWindow) -> String:
	var f := w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


static func _refused(w: P07TrialAppraiserWindow, why: String) -> bool:
	return w.report_text().begins_with(W.tx("n_refused") % w.why_text(why))


## No category or count is on screen (the precheck's head and the slot rows' "): numeric " part)
static func _hidden(w: P07TrialAppraiserWindow) -> bool:
	return (w.result.is_empty() and not w.report_text().contains(W.tx("r_head").split("%")[0])
		and not w.report_text().contains(W.tx("r_slot").split("%s")[1].split("%d")[0]))


static func _rows_ok(w: P07TrialAppraiserWindow) -> bool:
	if w.result.is_empty():
		return false
	var p := R.piece(w.state["pieces"], int(w.result["uid"]))
	for row in w.result["rows"]:
		var i := int(row["slot"])
		var v := R.view(String(p["id"]), p["rolls"], i)
		if str(row["view"]) != str(v) or not w.report_text().contains(W.tx("r_slot") % [i, CW.roll_text(p["rolls"][i]),
				int(v["numeric"]), int(v["space"])]):
			return false
	return true


static func frame_trial_appraiser_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T14 · 最后一次预查挑战窗（中、英，按键）：标明演练；开局原题、目标收起、未选、焦点在 1 号槽 0；确认前只给合法性、代价、余量；跨件、固定槽、超槽、无候选、已卸下被拒在最上面且不变；一槽照常扣、还差一槽；1 号两槽达标、类别数量按原规则；同一确认回调两次不变；重试；键盘选槽保留焦点；换顺序、换条件按实例；已看一槽对照；下一章不算；卸下、换同名件清选择；两级提示不点名；返回与手柄返回交回焦点；按保留状态重开留记录不留选择；L2-12 原窗各路线照常")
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
		seed(7214)
		var r0 := randi()
		seed(7214)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialAppraiserWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出挑战窗" % tag)
			continue
		_fit(w)
		t.check(_keys_ok(w), "%s：送键前窗口有实际尺寸、变换可逆" % tag)
		t.check(w.title == W.tx("title") and w._badge.text == W.tx("badge") and w.sample() == T.S_PAIR and not w.goal_open
			and w.result.is_empty() and w.refused.is_empty() and int(w.state["pick"]["uid"]) == 0, "%s：标明演练，原题，目标收起，未选" % tag)
		t.eq(_focus(w), "slot:1401:0", "%s：焦点在 1 号槽 0" % tag)
		t.check(w.list_text().contains(W.tx("f_chapter") % [1, 2, 1]) and w.list_text().contains(W.tx("f_appraise") % CW.tx("st_")),
			"%s：第 1 章用了 2 次剩 1 次；鉴定未用" % tag)
		t.check(w.slot_keys["1402:0"].text.ends_with(W.tx("st_fixed")) and w.slot_keys["1404:0"].text.ends_with(W.tx("st_slot_empty"))
			and w.slot_keys["1403:0"].text.ends_with(W.tx("st_seen")), "%s：每槽写明固定、无合法替代、看过" % tag)
		t.check(w.cancel_key.disabled and w.hint_key.disabled and w.report_text().contains(W.tx("p_none")) and _hidden(w), "%s：未选：取消与提示不可按，不露类别数量" % tag)
		w.toggle_goal()
		t.eq(w.verdict_line(), W.tx("v_untried"), "%s：目标展开：还没有用最后一次" % tag)
		# 选一槽：只给代价
		t.check(_slot(w, T.U_SW1, 0) and w.report_text().contains(W.tx("p_cost") % [1, 1, 0]) and _hidden(w)
			and w.slot_keys["1401:0"].button_pressed, "%s：1 号槽 0：新看 1 槽、花 1 次（1 → 0），不露类别数量" % tag)
		var before := str(w.state)
		_slot(w, T.U_SW2, 1)
		t.check(_refused(w, T.X_CROSS) and str(w.state) == before, "%s：再点 2 号的槽：被拒在最上面，选择不变" % tag)
		w.clear_pick()
		_slot(w, T.U_SW2, 0)
		t.check(_refused(w, R.X_FIXED) and int(w.state["pick"]["uid"]) == 0, "%s：2 号固定槽被拒" % tag)
		_slot(w, T.U_KITE, 0)
		t.check(_refused(w, R.X_SLOT_EMPTY), "%s：鸢盾槽 0 无合法替代被拒" % tag)
		# 一槽：照常扣，还差一槽
		_slot(w, T.U_SW1, 0)
		w.confirm()
		t.check(_rows_ok(w) and (w.result["rows"] as Array).size() == 1 and w.verdict_line() == W.tx("v_one") % w.piece_name(T.U_SW1)
			and R.left(w.state["rec"]) == 0, "%s：只看一槽：揭示 1 槽、照常扣、还差一槽" % tag)
		w.hint()
		w.hint()
		t.eq(w.hint_lines(), [W.tx("h_n") % [1, 2] + W.tx("h_checks"), W.tx("h_n") % [2, 2] + W.tx("h_same_piece")], "%s：提示先说缺次数，再说两槽同件" % tag)
		t.check(w.hint_key.disabled and not "\n".join(w.hint_lines()).contains(CW.item_name("bone_broadsword")), "%s：没有第三级，提示不点名" % tag)
		w.reset()
		t.check(R.left(w.state["rec"]) == 1 and w.result.is_empty() and w.hint_lines().is_empty() and w.goal_open and w.log_lines().is_empty(),
			"%s：重试回到初态，目标仍展开" % tag)
		# 键盘选两槽
		w.slot_keys["1401:0"].grab_focus()
		_key(w, "ui_accept")
		_key(w, "ui_focus_next")
		var second := _focus(w)
		_key(w, "ui_accept")
		t.eq([second, w.state["pick"], _focus(w)], ["slot:1401:1", {"uid": T.U_SW1, "slots": [0, 1]}, "slot:1401:1"], "%s：回车选、Tab 到下一槽、焦点跟着" % tag)
		t.check(w.report_text().contains(W.tx("p_cost") % [2, 1, 0]) and _hidden(w), "%s：两槽新看、花 1 次，仍不露类别数量" % tag)
		w.hint()
		t.eq(w.hint_lines(), [W.tx("h_n") % [1, 2] + W.tx("h_new")], "%s：选够两槽前的一级提示：缺新信息" % tag)
		w.confirm()
		t.check(_rows_ok(w) and (w.result["rows"] as Array).size() == 2 and w.verdict_line() == W.tx("v_met") % w.piece_name(T.U_SW1)
			and w.hint_key.disabled and w.hint_lines().is_empty(), "%s：达标：两槽类别数量按原规则，提示收起" % tag)
		var done := str(w.state)
		var again := w.confirm(w.last_req)
		t.check(bool(again.get("repeat", false)) and str(w.state) == done and R.spent(w.state["rec"], 1) == 3 and w.log_lines().size() == 1
			and w.report_text().contains(W.tx("r_repeat")), "%s：同一确认回调第二次：不扣、不记" % tag)
		# 关窗再开：留记录，不留选择
		var kept: Dictionary = w.state.duplicate(true)
		_slot(w, T.U_SW2, 1)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点交回" % tag)
		_close(w)
		opener.grab_focus()
		w = W.open(root, T.S_PAIR, kept)
		_fit(w)
		t.check(_keys_ok(w), "%s：重开后送键前窗口有实际尺寸、变换可逆" % tag)
		t.check(int(w.state["pick"]["uid"]) == 0 and R.left(w.state["rec"]) == 0 and w.log_lines().size() == 1 and bool(T.judge(w.state)["met"])
			and w.result.is_empty(), "%s：按保留状态重开：记录在，选择不在" % tag)
		w.toggle_goal()
		# 换顺序、换条件
		w.pick_sample(T.S_SWAPPED)
		t.check(w.list_text().find(w.piece_name(T.U_SW2)) < w.list_text().find(w.piece_name(T.U_SW1)), "%s：换顺序：2 号排前，编号跟件" % tag)
		_slot(w, T.U_SW1, 0)
		_slot(w, T.U_SW1, 1)
		w.confirm()
		t.eq(w.verdict_line(), W.tx("v_met") % w.piece_name(T.U_SW1), "%s：换顺序仍是 1 号" % tag)
		w.pick_sample(T.S_MOVED)
		_slot(w, T.U_SW1, 0)
		t.check(_refused(w, R.X_FIXED), "%s：换条件：1 号槽 0 固定" % tag)
		_slot(w, T.U_SW2, 0)
		_slot(w, T.U_SW2, 1)
		w.confirm()
		t.eq(w.verdict_line(), W.tx("v_met") % w.piece_name(T.U_SW2), "%s：换条件：2 号达标" % tag)
		# 无双样
		w.pick_sample(T.S_NO_P2)
		_slot(w, T.U_SW1, 0)
		_slot(w, T.U_SW1, 1)
		t.check(_refused(w, R.X_TOO_MANY) and w.verdict_line() == W.tx("v_practice") % W.tx("v_untried") and w.list_text().contains(W.tx("goal_none")), "%s：无双样：第二槽被拒；仅演练，不设目标，照样写差项" % tag)
		w.hint()
		w.hint()
		t.eq(w.hint_lines(), [W.tx("h_n") % [1, 2] + W.tx("h_one"), W.tx("h_n") % [2, 2] + W.tx("h_single")], "%s：无双样的提示" % tag)
		# 已看一槽
		w.pick_sample(T.S_EMPTY)
		t.check(w.list_text().contains(W.tx("n_empty")), "%s：板甲对照注明本来不能鉴定" % tag)
		w.pick_sample(T.S_SEEN)
		_slot(w, T.U_SW1, 0)
		_slot(w, T.U_SW1, 1)
		t.check(w.report_text().contains(W.tx("p_cost") % [1, 1, 0]), "%s：新旧各一：只新看 1 槽，仍花 1 次" % tag)
		w.confirm()
		t.eq(w.verdict_line(), W.tx("v_practice") % (W.tx("v_one") % w.piece_name(T.U_SW1)), "%s：已看一槽：仅演练，写出还差一槽" % tag)
		_slot(w, T.U_SW1, 0)
		_slot(w, T.U_SW1, 1)
		t.check(w.report_text().contains(W.tx("p_again")), "%s：全看过：余量为零也能回看" % tag)
		w.confirm()
		t.check(w.report_text().contains(W.tx("r_again")) and R.spent(w.state["rec"], 1) == 3, "%s：回看不扣" % tag)
		# 下一章
		w.pick_sample(T.S_PAIR)
		_slot(w, T.U_SW1, 0)
		w.confirm()
		w.next_chapter()
		t.check(w.list_text().contains(W.tx("f_chapter") % [2, 0, 3]) and w.slot_keys["1401:0"].text.ends_with(W.tx("st_seen")), "%s：下一章：三次回来，看过的仍是看过" % tag)
		_slot(w, T.U_SW1, 0)
		_slot(w, T.U_SW1, 1)
		w.confirm()
		w.hint()
		t.check(w.verdict_line() == W.tx("v_one") % w.piece_name(T.U_SW1) and w.hint_lines() == [W.tx("h_n") % [1, 2] + W.tx("h_chapter")],
			"%s：第 2 章的不算本题；提示只算第 1 章" % tag)
		# 卸下、换同名件
		w.reset()
		_slot(w, T.U_SW1, 0)
		w.unload_or_back(T.U_SW1)
		t.check(int(w.state["pick"]["uid"]) == 0 and w.list_text().contains(w.piece_name(T.U_SW1) + W.tx("x_gone")), "%s：卸下清掉选择" % tag)
		_slot(w, T.U_SW1, 0)
		t.check(_refused(w, R.X_GONE), "%s：已卸下的不能查" % tag)
		w.unload_or_back(T.U_SW1)
		_slot(w, T.U_SW1, 0)
		w.swap(T.U_SW1)
		var nu := T.U_SW1 + T.SWAP_UID
		t.check(int(w.state["pick"]["uid"]) == 0 and w.piece_name(nu) == W.tx("piece_no") % [CW.item_name("bone_broadsword"), 3]
			and not w.list_text().contains(w.piece_name(T.U_SW1)), "%s：换同名件：3 号占位，清掉选择" % tag)
		_slot(w, nu, 0)
		_slot(w, nu, 1)
		w.confirm()
		t.eq(w.verdict_line(), W.tx("v_met") % w.piece_name(nu), "%s：3 号两槽达标" % tag)
		# 手柄返回
		_key(w, "ui_cancel")
		t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点交回" % tag)
		_close(w)
		t.eq(randi(), r0, "%s：全局随机流未被消耗" % tag)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	t.eq(_user_files(), files0, "user:// 未写")
	# L2-12 的原窗仍按自己的路线走完
	UiText.lang = "zh"
	var cw: P07AppraiserCheckWindow = CW.open(root)
	for route in CW.ROUTES:
		cw.pick_route(String(route))
		t.eq((cw.st["acts"] as Array).size(), (CW.ROUTES[route]["acts"] as Array).size(), "L2-12 原窗路线 %s 每步照常" % route)
	_close(cw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang


static func _state(w: P07TrialAppraiserWindow, step: String) -> void:
	var at: String = {"no_p2": T.S_NO_P2, "empty": T.S_EMPTY, "seen": T.S_SEEN}.get(step, T.S_PAIR)
	if w.sample() != at:
		w.pick_sample(at)
	w.reset()
	if w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"one":
			w.press_slot(T.U_SW1, 0)
			w.confirm()
			w.hint()
			w.hint()
		"met":
			w.press_slot(T.U_SW1, 0)
			w.press_slot(T.U_SW1, 1)
			w.confirm()
		"no_p2":
			w.press_slot(T.U_SW1, 0)
			w.press_slot(T.U_SW1, 1)
			w.hint()
			w.hint()
		"empty":
			w.press_slot(T.U_PL1, 0)
		"seen":
			w.press_slot(T.U_SW1, 0)
			w.press_slot(T.U_SW1, 1)
			w.confirm()
			w.press_slot(T.U_SW1, 0)
			w.press_slot(T.U_SW1, 1)
			w.confirm()
			w.next_chapter()
			w.unload_or_back(T.U_SW2)


static func frame_trial_appraiser_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T14 · 最后一次预查挑战窗中英 × 小中大：开局、一槽加两级提示、达标、无双样加提示、无候选被拒、已看一槽回看后下一章并卸下六个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行在所在栏里；不横着滚；按提示后右栏滚到最后一条")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialAppraiserWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "one", "met", "no_p2", "empty", "seen"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.sample_keys.values() + w.slot_keys.values()
				for u in w.piece_keys:
					list_keys.append_array((w.piece_keys[u] as Dictionary).values())
				list_keys.append(w.next_key)
				list_keys.append(w.try_key)
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := W.scroll_of(w._list).get_global_rect()
				var right := W.scroll_of(w._right).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠（%s %s %s %s）" % [tag, step, badge, list, right, row])
				var one_line := w._badge.get_theme_font("font").get_string_size(w._badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w._badge.get_theme_font_size("font_size")).x
				t.check(one_line <= w._badge.size.x + 0.5, "%s %s：标题一行放得下（%.0f ≤ %.0f）" % [tag, step, one_line, w._badge.size.x])
				var wide: Array = []
				for k in list_keys:
					var kr := (k as Control).get_global_rect()
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x - W.PAD + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var spill: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					var edge := (right if w._right.is_ancestor_of(c) else list).end.x - W.PAD
					if cr.end.x > edge + 0.5:
						spill.append(c.name)
				t.eq(spill, [], "%s %s：每行离滚动条留出空隙" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
				if not w.hint_lines().is_empty():
					w._reveal = w._hint_tail
					w._follow = 6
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
