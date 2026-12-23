## P07-T16 trial window ([P07TrialStarWindow]), zh and en, pressed through its keys: marked as practice; opens on the
## trial, goal folded, nothing picked, focus on point 1; the six battle points with a short word (1, 6 open; 11 too far,
## 14 hunter, 17 commission, 19 needs Far Reach); looking is free (chances with the real denominator, what is out and
## why, the cost); a refused point is said on top and keeps the pick; undo takes the pick back, a revealed change stays;
## a confirm shows the old type, what it became and the uses left; walking is the practice's own (the first fight and
## the shield from its record, the original run beside it, later fights at 4 a use); two hint levels by level, no point
## to change named; retry starts over from the same seed; a second callback of one confirm changes nothing; the
## keyboard picks a point and keeps its focus; back (key or pad) closes and gives the opener its focus back; reopening
## on a kept trial keeps the changes and a pair waiting, not the pick; the boundaries spend nothing; L2-07's own window
## still changes a star; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, nothing scrolls sideways, a hint scrolls into view.
extends RefCounted

const W := preload("res://ui/game/p07_trial_star_window.gd")
const T := preload("res://core/run/faith/p07_trial_star.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const CW := preload("res://ui/game/p07_star_reroll_window.gd")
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


## QA-Trial-Viewport T16: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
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


static func _focus(w: P07TrialStarWindow) -> String:
	var f := w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


static func _refused(w: P07TrialStarWindow, why: String) -> bool:
	return w.report_text().begins_with(W.tx("n_refused") % w.why_text(why))


static func _type(w: P07TrialStarWindow, id: int) -> String:
	return String(NodeEvents.effective_type(w.trial.practice.graph().get_node(id)))


static func frame_trial_star_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T16 · 改星留盾挑战窗（中、英，按键）：标明演练；开局原题、目标收起、未选、焦点在 1 号；六个战斗点写明可改或理由；看一处不扣，给实际分母与去掉原因；被拒在最上面且不变；撤销只退草稿；确认写原类、新类、余次；行走与判定取演练记录，附原样对照与后续战；两级提示按级编号不点名；重试同种子；同一确认回调两次不变；键盘选点保留焦点；返回与手柄返回交回焦点；按保留状态重开留改点与待选不留草稿；边界不扣；L2-07 原窗照常")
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
		seed(7216)
		var r0 := randi()
		seed(7216)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialStarWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出挑战窗" % tag)
			continue
		_fit(w)
		t.check(_keys_ok(w), "%s：送键前窗口有实际尺寸、变换可逆（%s）" % [tag, w.size])
		t.check(w.title == W.tx("title") and w._badge.text == W.tx("badge") and w.sample() == T.S_STD and not w.goal_open
			and w.result.is_empty() and w.refused.is_empty() and w.trial.draft == -1, "%s：标明演练，原题，目标收起，未选" % tag)
		t.eq(_focus(w), "point:1", "%s：焦点在 1 号" % tag)
		t.check(w.list_text().contains(W.tx("f_status") % [1, 2, 2, 0]) and w.list_text().contains(W.tx("f_plan"))
			and w.list_text().contains(W.tx("f_card") % [CW.card_name(K.P3), CW.card_rule(K.P3)]), "%s：第 1 章剩 2 次、在 0 号、规划中、持守成" % tag)
		var words := []
		for id in [1, 6, 11, 14, 17, 19]:
			var txt: String = w.point_keys[id].text
			words.append(txt.substr(txt.rfind("·") + 1).strip_edges())
		t.eq(words, [W.tx("st_ok"), W.tx("st_ok"), W.tx("st_far"), W.tx("st_hunter"), W.tx("st_anchor"), W.tx("st_needs_far")], "%s：六个战斗点各写可改或短理由" % tag)
		t.check(w.cancel_key.disabled and w.hint_key.disabled and w.report_text().contains(W.tx("p_none")), "%s：未选：撤销与提示不可按" % tag)
		w.toggle_goal()
		t.eq(w.verdict_line(), W.tx("v_plan"), "%s：目标展开：还没接敌" % tag)
		# 看一处：不扣
		t.check(w.press_point(1) and w.report_text().contains(W.tx("p_chance") % [CW.type_name(&"event"), 2, 7, 29])
			and w.report_text().contains(W.tx("p_cost") % [2, 1]) and w.trial.left() == 2 and w.point_keys[1].button_pressed, "%s：看 1 号：/7，确认会 2 → 1，未扣" % tag)
		w.press_point(6)
		t.check(w.report_text().contains(W.tx("p_out") % w._join([W.tx("o_same") % CW.type_name(&"battle"),
			W.tx("o_adjacent") % [CW.type_name(&"rest"), 9, CW.type_name(&"rest")]])), "%s：看 6 号：休息因邻接 9 号休息去掉" % tag)
		w.press_point(14)
		t.check(_refused(w, R.N_HUNTER) and w.trial.draft == 6, "%s：14 号被拒（猎手），草稿仍是 6" % tag)
		w.press_point(5)
		t.check(_refused(w, T.X_OFF) and w.trial.draft == 6 and w.choice_word() == W.tx("x_and").join(PackedStringArray(["1", "6"]))
			and w.refused_line().contains(W.tx("why_off_list") % w.choice_word()) and w.list_text().contains(W.tx("g_points") % w.choice_word()),
			"%s：5 号原规则可改但不在本题：被拒，明说本题只改 1、6（窗口里本就没有这个键）" % tag)
		w.undo_pick()
		t.check(w.trial.draft == -1 and w.trial.left() == 2, "%s：撤销：草稿退掉，不扣" % tag)
		# 键盘选 6 并确认
		w.point_keys[6].grab_focus()
		_key(w, "ui_accept")
		t.eq([w.trial.draft, _focus(w)], [6, "point:6"], "%s：回车选 6，焦点留在 6" % tag)
		w.confirm()
		var to6 := _type(w, 6)
		t.check(to6 != "battle" and w.trial.left() == 1 and w.report_text().contains(W.tx("r_applied") % [6, CW.type_name(&"battle"), CW.type_name(StringName(to6)), 1]),
			"%s：确认 6：战斗 → %s，剩 1 次" % [tag, to6])
		w.undo_pick()
		t.check(_refused(w, T.X_NO_DRAFT) and _type(w, 6) == to6 and w.trial.left() == 1, "%s：揭晓后不能撤回" % tag)
		w.end_plan()
		t.check(w.list_text().contains(W.tx("f_walk")) and w.pick_lines().is_empty(), "%s：出发后：写明只在起点改是演练限制，不再列选点" % tag)
		w.walk_all()
		t.eq(w.verdict_line(), W.tx("v_still") % [1, 11], "%s：只改 6：仍过早" % tag)
		t.check(w.report_text().contains(W.tx("c_base") % [1, 2, 16, 3]) and w.report_text().contains(W.tx("c_mine") % [1, 1, 8, 5])
			and w.report_text().contains(W.tx("c_later") % [11, 1, 4, 4]), "%s：原样 1/2/16，本次 1/1/8，后续战 11 号 4 盾" % tag)
		w.hint()
		w.hint()
		var hl := w.hint_lines()
		t.check(hl.size() == 3 and hl[0].begins_with(W.tx("h_n") % [1, 2]) and hl[1].begins_with(W.tx("h_n") % [1, 2]) and hl[2].begins_with(W.tx("h_n") % [2, 2])
			and hl[2].ends_with(W.tx("h_rule") % [8, 4]) and w.hint_key.disabled, "%s：一级两行（首战地点、盾）、二级一行（规则），按级编号" % tag)
		t.check(not "\n".join(hl).contains("6"), "%s：提示不点名改哪一处" % tag)
		# 重试：同种子
		w.reset()
		t.check(w.trial.left() == 2 and w.result.is_empty() and w.hint_lines().is_empty() and w.goal_open and _type(w, 6) == "battle"
			and w.trial.phase == T.PH_PLAN, "%s：重试回到起点，目标仍展开" % tag)
		w.press_point(1)
		w.confirm()
		var to1 := _type(w, 1)
		var again := w.confirm(w.last_req)
		t.check(bool(again.get("repeat", false)) and w.trial.left() == 1 and w.report_text().contains(W.tx("r_repeat")), "%s：同一确认回调两次：不扣不抽" % tag)
		# 关窗再开
		var kept := w.keep_state()
		w.press_point(6)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点交回" % tag)
		_close(w)
		opener.grab_focus()
		w = W.open(root, T.S_STD, JSON.parse_string(JSON.stringify(kept)))
		_fit(w)
		t.check(_keys_ok(w), "%s：重开后送键前变换可逆" % tag)
		t.check(_type(w, 1) == to1 and w.trial.left() == 1 and w.trial.draft == -1, "%s：按保留状态重开：1 号仍是 %s，草稿不在" % [tag, to1])
		w.press_point(1)
		t.check(_refused(w, R.N_CHANGED) and _type(w, 1) == to1, "%s：读回后不能再改 1 号重抽" % tag)
		w.toggle_goal()
		w.end_plan()
		w.step()
		w.back_step()
		w.step()
		w.walk_all()
		var j := w.trial.judge()
		t.check(w.verdict_line() == W.tx("v_met") % [11, 8] and (j["arrived"] as Array) == [1] and (w.trial.practice.record["battles"] as Array).size() == 1,
			"%s：往返一次再走完：达标，1 号只到达一次" % tag)
		t.check(w.report_text().contains(W.tx("c_cost") % [1, 16, 8]), "%s：代价：用掉 1 次，首战盾 16 → 8" % tag)
		# 两处都改：缺盾
		w.reset()
		w.press_point(1)
		w.confirm()
		w.press_point(6)
		w.confirm()
		w.end_plan()
		w.walk_all()
		t.eq(w.verdict_line(), W.tx("v_short") % [11, 0, 8], "%s：两处都改：缺盾 8" % tag)
		# 换种子
		w.pick_sample(T.S_SEED)
		t.check(w.result.is_empty() and w.hint_lines().is_empty() and w.trial.left() == 2, "%s：换样本清掉旧结果" % tag)
		w.press_point(1)
		w.confirm()
		t.check(_type(w, 1) != to1, "%s：换种子：1 号抽到别的（%s）" % [tag, _type(w, 1)])
		# 两种待选：读回仍是这两种
		w.pick_sample(T.S_TWO)
		w.press_point(1)
		w.confirm()
		var types: Array = w.result.get("types", [])
		w.end_plan()
		t.check(types.size() == 2 and _refused(w, R.W_PENDING) and w.choice_keys.size() == 2, "%s：两种待选：不能结束规划" % tag)
		var kept2 := w.keep_state()
		_close(w)
		w = W.open(root, T.S_STD, JSON.parse_string(JSON.stringify(kept2)))
		_fit(w)
		t.check(_keys_ok(w), "%s：重开后送键前变换可逆" % tag)
		t.check(str(w.trial.practice.pending().get("types", [])) == str(types) and w.choice_keys.size() == 2, "%s：读回：仍是这两种" % tag)
		w.choice_keys[0].grab_focus()
		_key(w, "ui_accept")
		t.check(_type(w, 1) == String(types[0]) and w.choice_keys.is_empty(),
			"%s：键盘采用第一种" % tag)
		# 边界
		for row in [[T.S_ONLY, 1, R.N_NO_CANDIDATE], [T.S_SPECIAL, 1, R.N_SPECIAL]]:
			w.pick_sample(String(row[0]))
			w.press_point(int(row[1]))
			t.check(_refused(w, String(row[2])) and w.trial.left() == 2, "%s：%s：被拒，不扣" % [tag, String(row[0])])
		w.pick_sample(T.S_FAIL)
		w.press_point(10)
		w.confirm()
		t.check(_refused(w, P.X_BUILD) and w.report_text().contains(W.tx("r_fail") % 10) and w.trial.left() == 2 and _type(w, 10) == "chest",
			"%s：改不成：不扣，10 号仍是宝箱" % tag)
		_key(w, "ui_cancel")
		t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点交回" % tag)
		_close(w)
		t.eq(randi(), r0, "%s：全局随机流未被消耗" % tag)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	t.eq(_user_files(), files0, "user:// 未写")
	# L2-07 的原窗照常改星
	UiText.lang = "zh"
	var cw: P07StarRerollWindow = CW.open(root)
	cw.pick_target(1)
	cw.change()
	t.eq(cw.practice.left(), 1, "L2-07 原窗照常改 1 号、扣自己的")
	_close(cw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang


static func _state(w: P07TrialStarWindow, step: String) -> void:
	var at: String = {"two": T.S_TWO, "fail": T.S_FAIL}.get(step, T.S_STD)
	if w.sample() != at:
		w.pick_sample(at)
	w.reset()
	if w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"look":
			w.press_point(6)
			w.press_point(14)
		"early":
			w.press_point(6)
			w.confirm()
			w.end_plan()
			w.walk_all()
			w.hint()
			w.hint()
		"met":
			w.press_point(1)
			w.confirm()
			w.end_plan()
			w.step()
			w.back_step()
		"two":
			w.press_point(1)
			w.confirm()
		"fail":
			w.press_point(10)
			w.confirm()


static func frame_trial_star_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T16 · 改星留盾挑战窗中英 × 小中大：开局、看点加被拒、仍过早加两级提示、改后往返、两种待选、改不成六个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行在所在栏里；不横着滚；按提示后右栏滚到最后一条")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialStarWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "look", "early", "met", "two", "fail"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.sample_keys.values() + w.point_keys.values() + w.choice_keys
				for k in [w.try_key, w.end_key, w.step_key, w.back_step_key, w.walk_key]:
					if k != null:
						list_keys.append(k)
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
						W.scroll_of(w._right).get_minimum_size()     # no frames here: the scroll's own size of its content is read again by hand
						T0._lay_out(stone)
					var tail := w._hint_tail.get_global_rect()
					t.check(right.grow(0.5).encloses(tail), "%s %s：按提示后右栏滚到最后一条提示（%s 在 %s 里）" % [tag, step, tail, right])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
