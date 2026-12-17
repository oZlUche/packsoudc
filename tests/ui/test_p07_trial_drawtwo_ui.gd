## P07-T30 challenge window ([P07TrialDrawtwoWindow]), zh and en, pressed through its keys: the two same-named
## swords tagged, a preview free and backed out (keyboard Esc too), B slot 2 refused, A slot 1 revealed, Back after the
## reveal chooses nothing, read back shows the same two, keep the original (goal met), the hints on a taken run, the
## next chapter gives nothing back, the no-card contrast, start over, close and reopen with the saved state; the uid
## counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in four states: keys inside their column and not cut, the columns and the key
## row apart, the badge on one line, every line inside its column.
extends RefCounted

const W := preload("res://ui/game/p07_trial_drawtwo_window.gd")
const T := preload("res://core/run/faith/p07_trial_drawtwo.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const U := preload("res://tests/ui/test_p07_appraiser_check_ui.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _press(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _esc(w: P07TrialDrawtwoWindow) -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	w._input(ev)


static func frame_trial_drawtwo_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T30 · 一次鉴定看两条挑战窗（中、英，按键操作）：同名剑标 A/B；预览免费、返回（含 Esc）；B 第 2 槽凑不齐两条；A 第 1 槽揭晓；揭晓后返回不代选；读回同两条；保留原条达成；采用后的两级提示；换章不返还；未持牌对照；重新开始；关窗再开带回状态；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := U._user_files()
	U._mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(3030)
		var want := randi()
		seed(3030)
		var w: P07TrialDrawtwoWindow = W.open(root)
		t.check(w != null, "%s：开窗" % lang)
		t.check(w._badge.text == W.tx("badge"), "%s：标明演练" % lang)
		var ua := T.uid_of(w.st, T.SW_A)
		var ub := T.uid_of(w.st, T.SW_B)
		t.check(w.piece_keys.has(ua) and w.piece_keys.has(ub), "%s：两把同名剑都有键" % lang)
		t.check((w.piece_keys[ua] as Button).text.ends_with("A") and (w.piece_keys[ub] as Button).text.ends_with("B"), "%s：标 A / B" % lang)
		var rec0: Dictionary = T.practice_of(w.st).record.duplicate(true)
		_press(w.piece_keys, ua)
		t.check(w.report_text().contains(W.tx("legal") % 3), "%s：预览 3 条合法" % lang)
		t.check((w.piece_keys[ua] as Button).button_pressed, "%s：A 按下" % lang)
		_press(w.act_keys, "back")
		t.eq(T.practice_of(w.st).record, rec0, "%s：预览、返回不扣" % lang)
		_press(w.piece_keys, ub)
		_press(w.slot_keys, 1)
		_press(w.act_keys, "reveal")
		t.eq(w.message, W.why_text(A.X_S2_FEW), "%s：B 第 2 槽凑不齐两条" % lang)
		t.eq(T.practice_of(w.st).record, rec0, "%s：被拒不扣" % lang)
		_esc(w)
		t.check((w.st["sel"] as Dictionary).is_empty() and not w.is_closed(), "%s：Esc 返回选件" % lang)
		_press(w.piece_keys, ua)
		_press(w.slot_keys, 0)
		_press(w.act_keys, "reveal")
		t.eq(T.phase(w.st), T.X_SHOWN, "%s：揭晓两条" % lang)
		t.eq(w.choice_keys.keys(), [T.KEEP, 0, 1], "%s：三种选择" % lang)
		t.check((w.choice_keys[T.KEEP] as Control).has_focus() or not w.is_inside_tree(), "%s：焦点在保留原条" % lang)
		var ids: Array = A.shown(T.practice_of(w.st).record).duplicate(true)
		_press(w.act_keys, "back")
		_esc(w)
		t.eq([T.phase(w.st), w.message], [T.X_SHOWN, W.tx("no_pending")], "%s：揭晓后返回、Esc 都不代选" % lang)
		_press(w.act_keys, "next")
		t.eq(w.message, W.why_text(A.X_PENDING), "%s：待选时不能换章" % lang)
		_press(w.act_keys, "read")
		t.eq([A.shown(T.practice_of(w.st).record), w.message], [ids, W.tx("read_ok")], "%s：读回同两条" % lang)
		_press(w.choice_keys, T.KEEP)
		t.eq(T.judge(w.st)["met"], true, "%s：保留原条达成" % lang)
		t.check(w.report_text().contains(T.text("met", lang)), "%s：达成行" % lang)
		var saved: Dictionary = w.st.duplicate(true)
		_press(w.act_keys, "next")
		t.check(w.report_text().contains(W.tx("next_ok") % 2), "%s：第 2 章，不返还" % lang)
		t.check(w.list_text().contains(W.tx("g_pieces") % [2, 0]), "%s：剩 0 次" % lang)
		_press(w.act_keys, "restart")
		_press(w.piece_keys, ua)
		_press(w.act_keys, "reveal")
		_press(w.choice_keys, 0)
		_press(w.act_keys, "hint1")
		_press(w.act_keys, "hint2")
		t.check(w.report_text().contains(T.text("h_took", lang)) and w.report_text().contains(T.text("h_count", lang)), "%s：采用后两级提示" % lang)
		_press(w.sample_keys, T.S_NO_CARD)
		_press(w.piece_keys, ua)
		_press(w.act_keys, "reveal")
		t.eq(w.message, W.why_text("not_held"), "%s：未持牌对照被拒" % lang)
		t.check(w.list_text().contains(T.text("no_goal", lang)), "%s：对照不设目标" % lang)
		t.check(U._clean(w.list_text() + w.report_text()), "%s：没有漏填的占位" % lang)
		_press(w.act_keys, "close")
		t.check(w.is_closed(), "%s：关窗" % lang)
		U._close(w)
		var w2: P07TrialDrawtwoWindow = W.open(root, T.S_TRIAL, T.read_back(saved)["state"])
		t.eq(T.judge(w2.st)["met"], true, "%s：再开带回已达成" % lang)
		U._close(w2)
		t.eq(randi(), want, "%s：随机流不动" % lang)
	t.eq(ItemInstance._next_uid, uid0, "物品编号不动")
	t.eq(U._user_files(), files0, "存档目录不动")
	UiText.lang = keep_lang
	U._mute(root, false)


static func _state(w: P07TrialDrawtwoWindow, step: String) -> void:
	var ua := T.uid_of(w.st, T.SW_A)
	match step:
		"preview":
			w.select(ua)
		"shown":
			w.reveal()
		"done":
			w.choose(T.KEEP)
			w.show_hint(2)


static func frame_trial_drawtwo_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T30 · 挑战窗中英 × 小中大：开场、预览、揭晓、保留后四个状态下，键不截字、在所在栏里；标题一行；两栏与按键行互不重叠；每行不伸出栏外")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	U._mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialDrawtwoWindow = W.open(root)
			var stone := w.get_child(0) as Control
			for step in ["start", "preview", "shown", "done"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var ks: Array = w.keys().values()
				T0._fit(t, ks, "%s %s" % [tag, step])
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row: Rect2 = ((w.act_keys["close"] as Control).get_parent() as Control).get_global_rect()
				var badge := w._badge.get_global_rect()
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list),
					"%s %s：两栏、按键行、标题互不重叠" % [tag, step])
				var one_line := w._badge.get_theme_font("font").get_string_size(w._badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w._badge.get_theme_font_size("font_size")).x
				t.check(one_line <= w._badge.size.x + 0.5, "%s %s：标题一行（%.0f ≤ %.0f）" % [tag, step, one_line, w._badge.size.x])
				var wide: Array = []
				for k in ks:
					if w._list.is_ancestor_of(k):
						var kr := (k as Control).get_global_rect()
						if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x + 0.5:
							wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					if cr.end.x > (list.end.x if w._list.is_ancestor_of(c) else right.end.x) + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：每行不伸出栏外" % [tag, step])
			U._close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	U._mute(root, false)
