## P07-T27 trial window ([P07TrialCaseworkWindow]), zh and en, pressed through its keys: marked as practice; opens on the
## trial, insight told, 3/3, goal folded, focus on the steal; copies by the keyboard; the first hand at 100% and its
## pick, no next hand before it; the same hand twice charges once; the second hand's rate before its confirm; met at
## 90% with 2, the plain start beside it; read back changes nothing; a stale hand refused; another foe from hand 1 and
## back in order; an empty-handed foe charges nothing; 1 copy is short with two hints, 3 copies one too many; no
## insight has no goal; another fight's miss still meets the goal and is told apart; back (key or pad) closes and gives
## the opener its focus back; opening twice starts fresh; L2-15's own window still opens; uid counter, global random
## stream and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, nothing scrolls sideways, a hint scrolls into view.
extends RefCounted

const W := preload("res://ui/game/p07_trial_casework_window.gd")
const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const PW := preload("res://ui/game/p07_theft_pool_window.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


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


static func _press(w: P07TrialCaseworkWindow, nm: String) -> bool:
	var b := w.find_key(nm)
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## QA-Trial-Viewport T27: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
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


static func _key(w: Window, action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		w.push_input(ev)


static func _focus(w: P07TrialCaseworkWindow) -> String:
	var f := w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


static func _pick_first(w: P07TrialCaseworkWindow) -> bool:
	var o := T.offer(w.state)
	return not o.is_empty() and _press(w, "pick:" + String(o[0]))


static func _run(w: P07TrialCaseworkWindow, n: int) -> void:
	_press(w, "case:%d" % n)
	_press(w, "steal")
	_pick_first(w)
	_press(w, "steal")
	_pick_first(w)


static func _refused(w: P07TrialCaseworkWindow, why: String) -> bool:
	return w.report_text().begins_with(W.tx("n_refused") % w.why_text(why))


static func frame_trial_casework_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T27 · 踩点挑战窗（中、英，按键）：标明演练；开局有洞察、3/3、目标收起、焦点在偷取；键盘选份数；首手 100% 待选时不能下一手；同一手重发只扣一次；第二手先报价再确认；2 份 90% 达标并对照原样；读回不变；旧手序拒绝；换敌从第一手、回来按原手序；空手敌人不扣；1 份差 10 点两级提示；3 份多花一份；无洞察不设目标；另一场失手照扣仍达标并另列；返回与手柄返回交回焦点；两次打开都是新起点；L2-15 原窗照常打开")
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
		seed(7227)
		var r0 := randi()
		seed(7227)
		var tag: String = lang
		for n in 2:
			opener.grab_focus()
			var w: P07TrialCaseworkWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			_fit(w)
			t.check(_keys_ok(w), "%s 第 %d 次打开：送键前窗口有实际尺寸、变换可逆（%s）" % [tag, n + 1, w.size])
			t.check(w.title == W.tx("title") and w._badge.text == W.tx("badge") and w.state == T.fresh() and not w.goal_open
				and w.refused == "" and w.verdict_line() == "" and w.list_text().contains(W.tx("insight_on")), "%s 第 %d 次打开：标明演练，新起点，有洞察，目标收起" % [tag, n + 1])
			t.eq([w.state["left"], _focus(w)], [3, "steal"], "%s：3/3，焦点在偷取" % tag)
			if n == 1:
				_key(w, "ui_cancel")
				t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点交回" % tag)
				_close(w)
				continue
			w.toggle_goal()
			t.check(w.list_text().contains(T.text("goal", lang)) and w.verdict_line() == T.text("untried", lang), "%s：展开目标；未确认第二手不达标" % tag)
			w.find_key("case:2").grab_focus()
			_key(w, "ui_accept")
			t.eq([w.state["case"], _focus(w)], [2, "case:2"], "%s：键盘选 2 份，焦点留在原键" % tag)
			_press(w, "steal")
			t.check(int(w.state["left"]) == 2 and w.find_key("case:3").disabled and _focus(w).begins_with("pick:"), "%s：首手 100%% 偷到，份数锁定，焦点到选物" % tag)
			w.steal()
			t.check(_refused(w, H.X_BUSY) and int(w.state["left"]) == 2, "%s：未选完不能下一手，没有扣" % tag)
			w.resend()
			t.check(int(w.state["left"]) == 2 and w.report_text().contains(W.tx("replay")), "%s：同一手重发只扣一次" % tag)
			_pick_first(w)
			t.check(w.list_text().contains(W.tx("rate") % [2, 90]) and w.verdict_line() == T.text("untried", lang), "%s：第二手先报 90%%，未确认不判" % tag)
			_press(w, "steal")
			t.check(T.judge(w.state)["met"] and w.verdict_line() == T.text("met", lang) % [90, 2] and w.report_text().contains(W.tx("g_cmp"))
				and w.hint_lines().is_empty() and w.hint_key.disabled, "%s：确认 90%% 用 2 份达标，对照原样，无提示" % tag)
			_pick_first(w)
			t.check(w.list_text().contains(W.tx("rate") % [3, 40]), "%s：第三手 40%%" % tag)
			var before: Dictionary = w.state.duplicate(true)
			w.read_back()
			t.eq(w.state, before, "%s：存退读回不变" % tag)
			w.send_stale()
			t.check(_refused(w, H.X_STALE) and int(w.state["left"]) == 1, "%s：旧手序拒绝，没有扣" % tag)
			_press(w, "face:E2")
			t.check(w.list_text().contains(W.tx("rate") % [1, 100]), "%s：换敌从第一手开始" % tag)
			_press(w, "steal")
			_pick_first(w)
			_press(w, "face:E1")
			t.check(w.list_text().contains(W.tx("rate") % [3, 40]) and w.find_key("steal").disabled, "%s：回到原敌按原手序，余量用完" % tag)
			w.reset()
			t.check(int(w.state["left"]) == 3 and int(w.state["case"]) == 2 and (w.state["receipts"] as Array).is_empty() and w.refused == "", "%s：重试清空结果，保留份数" % tag)
			_press(w, "face:E3")
			_press(w, "steal")
			t.check(_refused(w, H.X_EMPTY) and int(w.state["left"]) == 3, "%s：空手的敌人不扣" % tag)
			w.reset()
			_run(w, 1)
			t.eq(w.verdict_line(), T.text("g_short", lang) % [80, 10], "%s：1 份差 10 个百分点" % tag)
			w.hint()
			w.hint()
			t.eq(w.hint_lines(), [W.tx("h_n") % [1, 2] + T.hint(w.state, 1, lang), W.tx("h_n") % [2, 2] + T.hint(w.state, 2, lang)], "%s：两级提示" % tag)
			w.reset()
			_run(w, 3)
			t.eq([w.verdict_line(), w.hint_level], [T.text("g_spent", lang) % [95, 1], 0], "%s：3 份多花一份，提示清掉" % tag)
			w.pick_sample(T.S_PLAIN)
			_run(w, 3)
			t.check(w.find_key("try") == null and w.verdict_line() == "" and int(T.second(w.state)["pct"]) == 85
				and w.list_text().contains(W.tx("insight_off")), "%s：无洞察最高 85%%，不设目标" % tag)
			w.pick_sample(T.S_R90)
			_run(w, 2)
			t.check(T.judge(w.state)["met"] and not T.second(w.state)["hit"] and int(w.state["left"]) == 1
				and w.report_text().contains(T.text("miss", lang)), "%s：另一场失手照扣 1，目标仍按概率判，成败另列" % tag)
			w.close_window()
			t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点交回" % tag)
			_close(w)
		t.eq(randi(), r0, "%s：全局随机流未被消耗" % tag)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	t.eq(_user_files(), files0, "user:// 未写")
	UiText.lang = "zh"
	var pw = PW.open(root)
	t.check(pw != null, "L2-15 原窗照常打开")
	_close(pw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang


static func _state(w: P07TrialCaseworkWindow, step: String) -> void:
	w.pick_sample(T.S_PLAIN if step == "plain" else (T.S_R90 if step == "miss" else T.S_INSIGHT))
	w.reset()
	if w.find_key("try") != null and w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"first":
			_press(w, "case:2")
			_press(w, "steal")
		"short":
			_run(w, 1)
			w.hint()
			w.hint()
		"met", "miss":
			_run(w, 2)
		"plain":
			_run(w, 3)


static func frame_trial_casework_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T27 · 踩点挑战窗中英 × 小中大：开局、首手待选、差 10 点加两级提示、达标、失手、无洞察六个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行在所在栏里；不横着滚；按提示后右栏滚到最后一条")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialCaseworkWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "first", "short", "met", "miss", "plain"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.keys.values()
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
