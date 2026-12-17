## P07-T32 challenge window ([P07TrialCheckedgearWindow]), zh and en, pressed through its keys: the three same-named
## swords tagged, C refused on A's spot, Esc drops the selection, take A off then put C on (6 / 4%), hint 1, precheck
## C (9 / 6%, met), the fight compare only after its key, read back, undo, hint 2, next chapter, start over, the caps
## contrast (12 / 8%, the fifth fills in), the space contrast by layout, close and reopen with the saved state; the uid
## counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in four states: keys inside their column and not cut, the columns and the key
## row apart, the badge on one line, every line inside its column.
extends RefCounted

const W := preload("res://ui/game/p07_trial_checkedgear_window.gd")
const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const U := preload("res://tests/ui/test_p07_appraiser_check_ui.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _press(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _esc(w: P07TrialCheckedgearWindow) -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	w._input(ev)


static func _sp(w: P07TrialCheckedgearWindow) -> Array:
	var pl := T.plan(w.st)
	return [int(pl["shield"]), int(pl["pct"])]


static func frame_trial_checkedgear_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T32 · 预查后换装挑战窗（中、英，按键操作）：三把同名剑标 A/B/C；A 在位时 C 占不了位；Esc 放下所选；先卸 A 再穿 C；提示一；预查 C 达成；按键后才出开打对照；读回；撤销；提示二；换章；重新开始；上限对照；空间类布局对照；关窗再开带回状态；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := U._user_files()
	U._mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(3232)
		var want := randi()
		seed(3232)
		var w: P07TrialCheckedgearWindow = W.open(root)
		t.check(w != null, "%s：开窗" % lang)
		var ua := T.uid_of(w.st, T.OLD)
		var uc := T.uid_of(w.st, T.NEW)
		var ub := T.uid_of(w.st, "sw_b")
		t.check((w.piece_keys[ua] as Button).text.contains(" A") and (w.piece_keys[ub] as Button).text.contains(" B")
			and (w.piece_keys[uc] as Button).text.contains(" C"), "%s：三把同名剑标 A / B / C" % lang)
		t.eq(_sp(w), [9, 4], "%s：开局 9 / 4%%" % lang)
		t.check(w.list_text().contains(W.why_text(R.X_NO_SLOT)) and not w.list_text().contains(W.tx("why_pick_slot")), "%s：没词条的件写原因" % lang)
		_press(w.piece_keys, uc)
		_press(w.act_keys, "equip")
		t.eq([w.message, _sp(w)], [W.why_text(P.X_SPOT), [9, 4]], "%s：A 在位时 C 占不了位，不变" % lang)
		_esc(w)
		t.check(w.sel_uid == 0 and not w.is_closed(), "%s：Esc 放下所选" % lang)
		_press(w.piece_keys, ua)
		_press(w.act_keys, "unequip")
		_press(w.piece_keys, uc)
		_press(w.act_keys, "equip")
		t.eq(_sp(w), [6, 4], "%s：卸 A 穿 C：6 / 4%%" % lang)
		t.check(w.report_text().contains(T.text(T.N_UNCHECKED, lang)), "%s：C 写明本趟没预查" % lang)
		_press(w.act_keys, "hint1")
		t.check(w.report_text().contains(T.text("h_shield", lang)), "%s：提示一" % lang)
		_press(w.act_keys, "check")
		t.eq(w.message, W.tx("why_pick_slot"), "%s：没选槽先提醒" % lang)
		_press(w.slot_keys, 0)
		t.check((w.slot_keys[0] as Button).button_pressed, "%s：槽按下" % lang)
		_press(w.act_keys, "check")
		t.eq(_sp(w), [9, 6], "%s：预查 C：9 / 6%%" % lang)
		t.check(bool(T.judge(w.st)["met"]) and w.report_text().contains(T.text("met", lang).get_slice("%", 0)), "%s：达成" % lang)
		t.check(not w.report_text().contains(W.tx("g_fight")), "%s：按键前没有开打对照" % lang)
		_press(w.act_keys, "fight")
		t.check(w.report_text().contains(W.tx("g_fight")), "%s：开打对照" % lang)
		_press(w.act_keys, "read")
		t.eq([w.message, _sp(w)], [W.tx("read_ok"), [9, 6]], "%s：读回" % lang)
		t.check(not w.report_text().contains(W.tx("g_fight")), "%s：动作后对照收起" % lang)
		var saved: Dictionary = w.st.duplicate(true)
		_press(w.act_keys, "undo")
		t.eq(_sp(w), [6, 4], "%s：撤销预查" % lang)
		_press(w.act_keys, "hint2")
		t.check(w.report_text().contains(T.text("h_cols", lang)), "%s：提示二" % lang)
		_press(w.act_keys, "next")
		t.eq(T.practice_of(w.st).chapter(), 3, "%s：第 3 章" % lang)
		_press(w.act_keys, "next")
		t.eq(w.message, W.why_text(P.X_LAST), "%s：最后一章" % lang)
		_press(w.act_keys, "restart")
		t.eq([_sp(w), T.practice_of(w.st).chapter()], [[9, 4], 2], "%s：重新开始" % lang)
		_press(w.sample_keys, T.S_FRESH)
		for key in ["kite", "plate"]:
			_press(w.piece_keys, T.uid_of(w.st, key))
			_press(w.slot_keys, 1)
			_press(w.act_keys, "check")
		t.eq(_sp(w), [12, 8], "%s：五件预查：12 / 8%%" % lang)
		t.eq(w.column_lines().size(), 6, "%s：两栏各列一件超出" % lang)
		t.check(w.list_text().contains(T.text("no_goal", lang).get_slice("%", 0)), "%s：对照不设目标" % lang)
		_press(w.sample_keys, T.S_SPACE)
		var got: Array = []
		for lay in ["edge", "inner", "crowded"]:
			_press(w.layout_keys, lay)
			got.append(_sp(w)[0])
		t.eq(got, [6, 3, 3], "%s：空间类按布局 6 / 3 / 3" % lang)
		t.check(U._clean(w.list_text() + w.report_text()), "%s：没有漏填的占位" % lang)
		_press(w.act_keys, "close")
		t.check(w.is_closed(), "%s：关窗" % lang)
		U._close(w)
		var w2: P07TrialCheckedgearWindow = W.open(root, T.S_TRIAL, T.read_back(saved)["state"])
		t.eq(T.judge(w2.st)["met"], true, "%s：再开带回已达成" % lang)
		U._close(w2)
		t.eq(randi(), want, "%s：随机流不动" % lang)
	t.eq(ItemInstance._next_uid, uid0, "物品编号不动")
	t.eq(U._user_files(), files0, "存档目录不动")
	UiText.lang = keep_lang
	U._mute(root, false)


static func _state(w: P07TrialCheckedgearWindow, step: String) -> void:
	match step:
		"picked":
			w.select(T.uid_of(w.st, T.OLD))
		"swapped":
			w.unequip_selected()
			w.select(T.uid_of(w.st, T.NEW))
			w.equip_selected()
			w.toggle_slot(0)
		"done":
			w.check_selected()
			w.fight()
			w.show_hint(2)


static func frame_trial_checkedgear_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T32 · 挑战窗中英 × 小中大：开场、选件、换装、达成四个状态下，键不截字、在所在栏里；标题一行；两栏与按键行互不重叠；每行不伸出栏外")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	U._mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialCheckedgearWindow = W.open(root)
			var stone := w.get_child(0) as Control
			for step in ["start", "picked", "swapped", "done"]:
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
