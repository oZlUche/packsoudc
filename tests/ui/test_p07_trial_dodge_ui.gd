## P07-T22 trial window ([P07TrialDodgeWindow]), zh and en, pressed through its keys: practice badge; goal folded;
## the four attacks listed with kind, segments and loss; no reveal before a plan; guesses (at most two, locked after the
## reveal starts); the feint step by step (no roll shown before the step), resend gives the same receipt, one step back,
## reveal all: done; the plain fight: not yet, two hint levels; the sample key cycles and clears the old verdict; split
## B: comparison only, no hint key; the pad's back closes and gives the focus back; opened twice; uid counter, global
## random stream and user:// untouched.
## Fit: zh / en x small / medium / large in five states: keys not cut and inside their column, columns and key row not
## on top of each other, every line inside its column.
extends RefCounted

const W := preload("res://ui/game/p07_trial_dodge_window.gd")
const T := preload("res://core/run/faith/p07_trial_dodge.gd")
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


static func _press(b: Variant) -> bool:
	if b == null or not is_instance_valid(b) or (b as Button).disabled:
		return false
	(b as Button).pressed.emit()
	return true


static func _pad_back(w: P07TrialDodgeWindow) -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	w.call("_input", ev)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func frame_trial_dodge_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T22 · 试闪窗（中、英，按键操作）：标明演练；目标折叠；四条来袭列类型、段数、损失；没选方案不能揭晓；最多猜两条、揭晓后锁定；假退逐步揭晓、揭晓前不露取样；重发同一笔不再扣；退一步；一次走完：达成；普通开战：未达成、两级提示；换样本清旧结论；拆分 B 只作对照；手柄返回关窗并还焦；连开两次；编号、随机流、user:// 不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	var opener := Button.new()
	opener.text = "open"
	root.add_child(opener)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7222)
		var r0 := randi()
		seed(7222)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialDodgeWindow = W.open(opener)
		if w == null:
			t.check(false, "%s：开出试闪窗" % tag)
			continue
		var lg := W.lang()
		t.eq([w._badge.text, w.title], [W.tx("badge"), T.text("title", lg)], "%s：标明仅演练" % tag)
		t.check(not w.list_text().contains(T.text("goal", lg)) and _press(w.goal_key) and w.list_text().contains(T.text("goal", lg)), "%s：目标折叠，展开给目标" % tag)
		t.check(w.trial.events.all(func(e): return w.list_text().contains(T.event_line(e, lg))), "%s：四条来袭都列出" % tag)
		t.check(w.next_key.disabled and w.all_key.disabled, "%s：没选方案不能揭晓" % tag)
		t.check(_press(w.guess_keys["B"]) and _press(w.guess_keys["D"]) and _press(w.guess_keys["A"]) and w.trial.guess == ["B", "D"], "%s：最多猜两条" % tag)
		t.check(w.message == W.tx("m_no") % T.text("x_guess", lg), "%s：第三条被拒并说明" % tag)
		t.check(_press(w.plan_keys[T.PLAN_FEINT]) and w.trial.plan == T.PLAN_FEINT and w.trial.guess == ["B", "D"], "%s：选假退，猜测保留" % tag)
		t.check(not w.report_text().contains("99"), "%s：揭晓前不露取样" % tag)
		t.check(_press(w.next_key) and _press(w.next_key) and w.trial.cursor == 2 and w.guess_keys["C"].disabled, "%s：逐步揭晓两步，猜测锁定" % tag)
		t.check(w.report_text().contains(T.receipt_line(w.trial.receipts[1], lg)), "%s：B 的回执" % tag)
		var st: int = w.trial.mine["stamina"]
		t.check(_press(w.resend_key) and w.message == W.tx("m_replay") and int(w.trial.mine["stamina"]) == st and int(w.trial.mine["sure"]) == 1, "%s：重发 B，原样返回，不再扣不再回" % tag)
		t.check(_press(w.step_back_key) and w.trial.cursor == 1 and int(w.trial.mine["sure"]) == 2, "%s：退一步，从初态重放" % tag)
		t.check(_press(w.all_key) and w.trial.done() and bool(w.trial.verdict["ok"]), "%s：一次走完，达成" % tag)
		t.check(w.report_text().contains(T.text("pass", lg)) and w.report_text().contains(T.text("guess", lg) % [2, 2]) and w.hint_key == null, "%s：达成、猜中 2/2、没有提示键" % tag)
		t.check(_press(w.plan_keys[T.PLAN_PLAIN]) and not w.trial.done() and not w.report_text().contains(T.text("pass", lg)), "%s：换方案清旧结论" % tag)
		t.check(_press(w.all_key) and w.report_text().contains(T.text("fail", lg)), "%s：普通开战未达成" % tag)
		t.check(_press(w.hint_key) and w.report_text().contains(T.text("h_not_sure", lg) % "B") and w.report_text().contains(T.text("h_regain", lg) % [0, 6]), "%s：一级提示指出 B 没闪、少回 6" % tag)
		t.check(_press(w.hint_key) and w.report_text().contains(T.text("h2_one", lg)) and w.hint_key == null, "%s：二级提示解释独立出手" % tag)
		t.check(_press(w.sample_key) and w.trial.sample == "swap_ab" and w.trial.plan == "" and not w.report_text().contains(T.text("fail", lg)), "%s：换样本清旧结论" % tag)
		w.trial.switch_to("split_b")
		w.choose(T.PLAN_FEINT)
		w.all_now()
		t.check(w.report_text().contains(T.text("compare", lg)) and w.hint_key == null, "%s：拆分 B 只作对照，不给提示" % tag)
		_pad_back(w)
		t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点还给打开它的键" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		_close(w)
		var a: P07TrialDodgeWindow = W.open(opener)
		t.check(a.trial.plan == "" and a.trial.cursor == 0 and a.trial.sample == "base", "%s：再开一次是新的" % tag)
		_close(a)
	opener.get_parent().remove_child(opener)
	opener.free()
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


static func _state(w: P07TrialDodgeWindow, step: String) -> void:
	w.trial.switch_to("base")
	w.goal_open = false
	w.message = ""
	match step:
		"start":
			w.toggle_goal()
		"guess":
			w.guess("B")
			w.guess("D")
			w.guess("A")
		"mid":
			w.choose(T.PLAN_FEINT)
			w.next_now()
			w.next_now()
			w.resend_now()
		"hints":
			w.choose(T.PLAN_PLAIN)
			w.all_now()
			w.hint_now()
			w.hint_now()
		"split":
			w.trial.switch_to("split_b")
			w.choose(T.PLAN_FEINT)
			w.all_now()
	w._refresh()


static func frame_trial_dodge_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T22 · 试闪窗中英 × 小中大：目标、猜测、揭晓中、两级提示、拆分五个状态下，键都不截字、都在栏里；两栏、按键行互不重叠；每行不伸出栏外")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialDodgeWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出试闪窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "guess", "mid", "hints", "split"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.restart_key.get_parent() as Control
				T0._fit(t, W._buttons(w._list) + W._buttons(w._right) + row.get_children(), "%s %s" % [tag, step])
				var rr := row.get_global_rect()
				t.check(stone.get_global_rect().encloses(rr) and not list.intersects(right) and not list.intersects(rr) and not right.intersects(rr), "%s %s：两栏、按键行在窗里、互不重叠" % [tag, step])
				var wide: Array = []
				for c in W._buttons(w._list) + w._list.get_children() + w._right.get_children() + W._buttons(w._right):
					var cr := (c as Control).get_global_rect()
					var col := list if w._list.is_ancestor_of(c) else right
					if cr.position.x < col.position.x - 0.5 or cr.end.x > col.end.x + 0.5:
						wide.append(String(c.name))
				t.eq(wide, [], "%s %s：不伸出栏外" % [tag, step])
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
