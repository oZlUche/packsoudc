## P07-T24 trial window ([P07TrialLoadHideWindow]), zh and en, pressed through its keys: marked as practice; opens on
## the trial with a 44% preview, nothing judged, goal folded, focus on A's cell; the keyboard unloads and keeps A with
## the focus kept; confirmed as is: 1 short, the load locked; two hints; choose again; the light piece meets 45%; the
## first hit with sample 44 (5 → 2 layers, next 30%), the same event again (no more), sample 45 (loss 6, 5 layers, next
## 45%) from the same snapshot; only the last piece off meets, only A off misses the goods, only B off meets; two
## retries; A and B swapped follow the instance; back (key or pad) closes and gives the opener its focus back; opening
## twice starts fresh; L2-17's own window still opens; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in five states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, nothing scrolls sideways, a hint scrolls into view.
extends RefCounted

const W := preload("res://ui/game/p07_trial_loadhide_window.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")
const AW := preload("res://ui/game/p07_andreus_combos_window.gd")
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


## QA-Trial-Viewport T24: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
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


static func _focus(w: P07TrialLoadHideWindow) -> String:
	var f := w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


static func _pct(w: P07TrialLoadHideWindow) -> int:
	return int(T.preview(w.state)["pct"])


static func frame_trial_loadhide_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T24 · 留住委托货挑战窗（中、英，按键）：标明演练；开局预览 44%、不判、焦点在 A 格；键盘卸下又带回 A；原样确认差 1 点并锁定；两级提示；退出重选；轻件达标；取样 44 闪过剩 2 层下次 30%、同一事件不再减、取样 45 实损 6 仍 5 层；只卸最后一件、只卸 A、只卸 B；两次重试；换位置按实例；返回与手柄返回交回焦点；两次打开都是新起点；L2-17 原窗照常打开")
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
		seed(7224)
		var r0 := randi()
		seed(7224)
		var tag: String = lang
		for n in 2:
			opener.grab_focus()
			var w: P07TrialLoadHideWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			_fit(w)
			t.check(_keys_ok(w), "%s：送键前窗口有实际尺寸、变换可逆" % tag)
			t.check(w.title == W.tx("title") and w._badge.text == W.tx("badge") and w.state == T.fresh() and not w.goal_open
				and w.verdict_line() == "" and w.report_text().contains(W.tx("preview")), "%s 第 %d 次打开：标明演练，新起点，只预览" % [tag, n + 1])
			t.eq([_pct(w), _focus(w)], [44, "cell:0,1"], "%s：预览 44%%，焦点在 A 格" % tag)
			if n == 1:
				_key(w, "ui_cancel")
				t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点交回" % tag)
				_close(w)
				continue
			w.toggle_goal()
			w.find_key("cell:0,1").grab_focus()
			_key(w, "ui_accept")
			t.eq([_pct(w), T.held(w.state, T.U_A), _focus(w)], [46, false, "cell:0,1"], "%s：键盘卸下 A，46%%，焦点不动" % tag)
			_key(w, "ui_accept")
			t.eq([_pct(w), T.held(w.state, T.U_A)], [44, true], "%s：键盘带回 A" % tag)
			w.confirm()
			t.eq(w.verdict_line(), T.text("g_pct", lang) % [44, 1], "%s：原样确认差 1 点" % tag)
			w.press_cell(Vector2i(2, 1))
			t.check(w.report_text().begins_with(W.tx("n_refused") % W.tx("why_locked")) and T.held(w.state, T.U_LAST), "%s：开战后不能改装" % tag)
			w.hint()
			w.hint()
			t.eq(w.hint_lines(), [W.tx("h_n") % [1, 2] + T.hint(w.state, 1, lang), W.tx("h_n") % [2, 2] + T.hint(w.state, 2, lang)], "%s：两级提示" % tag)
			w.back_out()
			w.swap_light()
			w.confirm()
			t.check(T.judge(w.state)["met"] and w.verdict_line() == T.text("met", lang) % 45 and w.hint_lines().is_empty(), "%s：轻件 45%% 达标，无提示" % tag)
			w.roll(44)
			t.eq([w.hit["dodged"], w.hit["layers_after"], w.hit["next"]], [true, 2, 30], "%s：取样 44 闪过，剩 2 层，下次 30%%" % tag)
			w.again()
			t.eq([w.hit["replay"], w.hit["layers_after"]], [true, 2], "%s：同一事件不再减层" % tag)
			w.roll(45)
			t.eq([w.hit["dodged"], w.hit["loss"], w.hit["layers_after"], w.hit["next"], T.judge(w.state)["met"]], [false, 6, 5, 45, true], "%s：取样 45 实损 6，仍 5 层，首轮仍达标" % tag)
			w.back_out()
			w.swap_light()
			var verdicts: Array = []
			for c in [Vector2i(2, 1), Vector2i(0, 1), Vector2i(1, 1)]:
				w.press_cell(c)
				w.confirm()
				verdicts.append([int(w.state["locked"]["pct"]), T.judge(w.state)["gap"]])
				w.back_out()
				w.press_cell(c)
			t.eq(verdicts, [[46, T.G_NONE], [46, T.G_GOODS], [46, T.G_NONE]], "%s：只卸最后一件达标、只卸 A 缺货、只卸 B 达标" % tag)
			w.reset()
			w.reset()
			t.check(w.state == T.fresh() and w.hit.is_empty() and w.refused == "", "%s：两次重试回到起点" % tag)
			w.pick_sample(T.S_SWAPPED)
			w.press_cell(Vector2i(0, 1))
			w.confirm()
			t.check(T.judge(w.state)["met"] and T.held(w.state, T.U_A), "%s：换位置后 (0,1) 是 B，卸下仍达标" % tag)
			w.close_window()
			t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点交回" % tag)
			_close(w)
		t.eq(randi(), r0, "%s：全局随机流未被消耗" % tag)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	t.eq(_user_files(), files0, "user:// 未写")
	UiText.lang = "zh"
	var aw = AW.open(root)
	t.check(aw != null, "L2-17 原窗照常打开")
	_close(aw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang


static func _state(w: P07TrialLoadHideWindow, step: String) -> void:
	w.pick_sample(T.S_SWAPPED if step == "swapped" else T.S_BASE)
	w.reset()
	if w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"short":
			w.confirm()
			w.hint()
			w.hint()
		"met":
			w.swap_light()
			w.confirm()
			w.roll(44)
		"goods":
			w.press_cell(Vector2i(0, 1))
			w.confirm()
			w.hint()
		"swapped":
			w.confirm()
			w.hint()
			w.roll(45)


static func frame_trial_loadhide_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T24 · 留住委托货挑战窗中英 × 小中大：开局、原样确认加两级提示、达标后取样 44、卸 A、换位置加取样 45 五个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行在所在栏里；不横着滚；按提示后右栏滚到最后一条")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialLoadHideWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "short", "met", "goods", "swapped"]:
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
