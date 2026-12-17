## P07-T25 trial window ([P07TrialRestackWindow]), zh and en, pressed through its keys: practice badge; the first
## wave already played (receipts with the cooldown, no sample of the 1.5 s attack until the end); no step before a
## choice; attack now step by step, then all: not yet, the sample and the cooldown reason shown, two hint levels; undo
## the choice; wait 0.1 s: done; resend keeps everything; the variant key (call: no second refill); retry; hide goal
## (free practice, no hint key); the sample key; the pad's back closes and gives the focus back; opened twice; uid
## counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in five states.
extends RefCounted

const W := preload("res://ui/game/p07_trial_restack_window.gd")
const T := preload("res://core/run/faith/p07_trial_restack.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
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


static func _pad_back(w: P07TrialRestackWindow) -> void:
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


static func frame_trial_restack_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T25 · 试补层窗（中、英，按键操作）：标明演练；第一波已走，回执带冷却，1.5 秒来袭结算前不露取样；没选不能走；立即出手逐击再走完：未达成，展开取样和冷却原因，两级提示；撤销选择；等 0.1 秒：达成；重发不变；4.0 秒那一击换成调用不补层；重试；隐藏目标自由演练无提示；换样本；手柄返回关窗还焦；连开两次；编号、随机流、user:// 不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	var opener := Button.new()
	opener.text = "open"
	root.add_child(opener)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7225)
		var r0 := randi()
		seed(7225)
		var tag: String = lang
		opener.grab_focus()
		var w: P07TrialRestackWindow = W.open(opener)
		if w == null:
			t.check(false, "%s：开出试补层窗" % tag)
			continue
		var lg := W.lang()
		var tr_ := w.trial
		t.eq([w._badge.text, w.title], [W.tx("badge"), T.text("title", lg)], "%s：标明仅演练" % tag)
		t.check(_press(w.goal_key) and w.list_text().contains(T.text("goal", lg)), "%s：展开目标" % tag)
		t.check(w.report_text().contains(T.receipt_line(tr_.receipts[2], false, lg)) and not w.report_text().contains(T.receipt_line(tr_.receipts[3], true, lg)), "%s：第一波回执在，1.5 秒来袭不露取样" % tag)
		t.check(w.next_key.disabled and w.all_key.disabled, "%s：没选不能走" % tag)
		t.check(w.plan_keys[T.ROUTE_WAIT].has_focus(), "%s：焦点在「等 0.1 秒」" % tag)
		t.check(_press(w.plan_keys[T.ROUTE_NOW]) and _press(w.next_key) and tr_.cursor == 5, "%s：立即出手，走一击" % tag)
		t.check(w.report_text().contains(T.text("r_cool", lg) % "0.1") and not w.report_text().contains(T.text("why_cool", lg) % "4.0"), "%s：先显示冷却还剩，原因结算后才说" % tag)
		t.check(_press(w.all_key) and tr_.done() and not bool(tr_.verdict["ok"]), "%s：走完，未达成" % tag)
		var rep := w.report_text()
		t.check(rep.contains(T.text("fail", lg)) and rep.contains(T.text("why_cool", lg) % "4.0") and rep.contains(T.receipt_line(tr_.receipts[7], true, lg)), "%s：展开取样和没计数的原因" % tag)
		t.check(_press(w.hint_key) and w.report_text().contains(T.text("h_missed", lg) % "3.9"), "%s：一级提示指出 3.9 秒没计数" % tag)
		t.check(_press(w.hint_key) and w.report_text().contains(T.text("h2_cool", lg) % "4.0") and w.hint_key == null, "%s：二级提示对照冷却终点" % tag)
		t.check(_press(w.undo_key) and tr_.route == "" and tr_.cursor == 4 and not w.report_text().contains(T.text("fail", lg)), "%s：撤销选择，回到 1.5 秒后的快照" % tag)
		t.check(_press(w.plan_keys[T.ROUTE_WAIT]) and _press(w.all_key) and bool(tr_.verdict["ok"]) and w.report_text().contains(T.text("pass", lg)), "%s：等 0.1 秒，达成" % tag)
		var lost: int = tr_.state["lost"]
		t.check(_press(w.resend_key) and w.message == W.tx("m_replay") and int(tr_.state["lost"]) == lost, "%s：重发最后一笔，不变" % tag)
		t.check(_press(w.retry_key) and tr_.cursor == 4 and tr_.route == T.ROUTE_WAIT and not tr_.done(), "%s：重试，同一选择从快照重来" % tag)
		for _k in 3:
			_press(w.variant_key)
		t.check(tr_.variant == D.M_CALL and _press(w.all_key) and (tr_.verdict["fired"] as Array).size() == 1, "%s：4.0 秒换成调用，不补层" % tag)
		t.check(_press(w.hide_key) and not tr_.goal_shown and w.report_text().contains(T.text("free", lg)) and w.hint_key == null, "%s：隐藏目标，自由演练不给提示" % tag)
		t.check(_press(w.sample_key) and tr_.sample == "roll9" and tr_.route == "", "%s：换样本清旧结论" % tag)
		_pad_back(w)
		t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点还给打开它的键" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		_close(w)
		var a: P07TrialRestackWindow = W.open(opener)
		t.check(a.trial.route == "" and a.trial.sample == "base" and a.trial.cursor == 4, "%s：再开一次是新的" % tag)
		_close(a)
	opener.get_parent().remove_child(opener)
	opener.free()
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


static func _state(w: P07TrialRestackWindow, step: String) -> void:
	w.trial.switch_to("base")
	w.goal_open = false
	w.message = ""
	match step:
		"start":
			w.toggle_goal()
		"mid":
			w.choose(T.ROUTE_NOW)
			w.next_now()
			w.next_now()
		"hints":
			w.choose(T.ROUTE_NOW)
			w.all_now()
			w.hint_now()
			w.hint_now()
		"variant":
			w.choose(T.ROUTE_WAIT)
			for _k in 3:
				w.next_variant()
		"four":
			w.trial.switch_to("four")
			w.all_now()
	w._refresh()


static func frame_trial_restack_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T25 · 试补层窗中英 × 小中大：目标、走到一半、两级提示、换出手、连续四次补层五个状态下，键都不截字、都在栏里；两栏、按键行互不重叠；每行不伸出栏外")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialRestackWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出试补层窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "mid", "hints", "variant", "four"]:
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
