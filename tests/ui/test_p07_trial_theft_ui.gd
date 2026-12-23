## P07-T19 trial window ([P07TrialTheftWindow]), zh and en, pressed through its keys: practice badge; the goal folded,
## unfolded it says only the goal; the steal key has the focus; before the win no seed, roll, next steal or pool list
## is shown; E1: steal, #11, steal, #12, win: done, the batch's rows, 1 chance left; retry clears the verdict and
## gives the same first steal; a wrong route (one take) shows "not yet", the first hint (chances / kept) and the second
## (explains, picks nothing); E3: free, nothing foretold, the loot intact; the pad's back closes; uid counter, global
## random stream and user:// untouched.
## Fit: zh / en x small / medium / large in five states: keys not cut and inside their column, title and columns not
## on top of each other, every line inside its column.
extends RefCounted

const W := preload("res://ui/game/p07_trial_theft_window.gd")
const T := preload("res://core/run/faith/p07_trial_theft.gd")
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


static func _press(b: Button) -> bool:
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _pad_back(w: P07TrialTheftWindow) -> void:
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


static func _offer_key(w: P07TrialTheftWindow, uid: int) -> Button:
	return w.offer_keys.get(w.trial.key_of(uid), null)


static func frame_trial_theft_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T19 · 试偷窗（中、英，按键操作）：标明演练；目标折叠、展开只说目标；焦点在偷一手；结算前不露种子、取样、下一手和剩余池；E1 偷 #11、偷 #12、模拟获胜：达成，列原批次去向，剩 1 次；重试清旧结论、第一手不变；只拿一件：未达成，一级提示、二级提示；E3 查空免扣、战后原物都在；手柄返回关窗；编号、随机流、user:// 不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7219)
		var r0 := randi()
		seed(7219)
		var tag: String = lang
		var w: P07TrialTheftWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出试偷窗" % tag)
			continue
		var lg := W.lang()
		t.eq([w._badge.text, w.title], [W.tx("badge"), T.text("title", lg)], "%s：标明仅演练" % tag)
		t.check(w.steal_key.has_focus(), "%s：打开后焦点在「偷一手」" % tag)
		w.goal_key.grab_focus()
		t.check(not w.list_text().contains(T.text("goal", lg)) and _press(w.goal_key) and w.list_text().contains(T.text("goal", lg)), "%s：目标折叠，展开后给出目标" % tag)
		t.check(w.goal_key.has_focus(), "%s：刷新后焦点留在原来的键上" % tag)
		w.steal_key.grab_focus()
		t.check(_press(w.steal_key) and w.offer_keys.size() == 2 and w.trial.practice.left == 2, "%s：偷一手，给两件，花 1 次" % tag)
		var shown := w.list_text() + "\n" + w.report_text()
		t.check(not shown.contains(str(w.trial.practice.seeds["E1"])) and not shown.contains("#12") and not shown.contains("%"), "%s：结算前不露种子、取样、没给过的 #12" % tag)
		t.check(w.win_key.disabled and w.steal_key.disabled, "%s：选物前不能再偷或结算" % tag)
		t.check(_press(_offer_key(w, 11)) and w.drop_keys.size() == 1, "%s：拿 #11" % tag)
		t.check(_press(w.steal_key) and _offer_key(w, 12) != null and _press(_offer_key(w, 12)), "%s：第二手偷到，拿 #12" % tag)
		t.check(_press(w.win_key) and w.trial.settled() and bool(w.trial.verdict["ok"]), "%s：模拟获胜，达成" % tag)
		var rep := w.report_text()
		t.check(rep.contains(T.text("pass", lg)) and rep.contains(T.text("d_won", lg)) and rep.contains(T.text("sum", lg) % [2, 1, 2, 0, 2]), "%s：列原批次去向与费用" % tag)
		t.check(w.hint_key == null, "%s：达成后没有提示键" % tag)
		t.check(_press(w.retry_key) and not w.trial.settled() and not w.report_text().contains(T.text("pass", lg)) and w.trial.practice.left == 3, "%s：重试清旧结论" % tag)
		t.check(_press(w.steal_key) and _press(_offer_key(w, 11)) and _press(w.win_key), "%s：只拿一件就结算" % tag)
		t.check(w.report_text().contains(T.text("fail", lg)) and not w.report_text().contains(T.hint_lines(w.trial.verdict, lg)[0]), "%s：未达成，提示先不给" % tag)
		t.check(_press(w.hint_key) and w.report_text().contains(T.text("h_chances", lg) % 1) and w.report_text().contains(T.text("h_kept", lg) % 1), "%s：一级提示指出机会和保留件数" % tag)
		t.check(_press(w.hint_key) and w.report_text().contains(T.text("h2_same", lg)) and w.hint_key == null, "%s：二级提示解释同名实例" % tag)
		t.check(_press(w.sample_keys["E3"]) and w.trial.enemy == "E3" and not w.report_text().contains(T.text("fail", lg)), "%s：换样本 E3，旧结论清掉" % tag)
		t.check(_press(w.steal_key) and w.trial.practice.left == 3 and w.message != "", "%s：E3 没东西可偷，不扣" % tag)
		t.check(_press(w.win_key) and w.trial.practice.won_loot.size() == 3, "%s：E3 战后原物都在" % tag)
		_pad_back(w)
		t.check(w.is_closed(), "%s：手柄返回关窗" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		_close(w)
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


## Drive the window to [param step]
static func _state(w: P07TrialTheftWindow, step: String) -> void:
	w.switch_to("E1")
	match step:
		"goal":
			w.goal_open = true
			w.toggle_goal()
			w.toggle_goal()
		"offer":
			w.steal_now()
		"kept":
			w.steal_now()
			w.pick(w.trial.key_of(11))
			w.steal_now()
			w.pick(w.trial.key_of(13))
		"hints":
			w.steal_now()
			w.pick(w.trial.key_of(11))
			w.steal_now()
			w.pick(w.trial.key_of(13))
			w.drop(w.trial.key_of(13))
			w.steal_now()
			w.win_now()
			w.hint_now()
			w.hint_now()
		"e3":
			w.switch_to("E3")
			w.steal_now()
			w.win_now()


static func frame_trial_theft_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T19 · 试偷窗中英 × 小中大：目标、两件候选、已拿两件、失手后两级提示、E3 五个状态下，键都不截字、都在所在栏里；标题、两栏、按键行互不重叠；每行不伸出栏外")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialTheftWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出试偷窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["goal", "offer", "kept", "hints", "e3"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.retry_key.get_parent() as Control
				var keys: Array = W._buttons(w._list) + W._buttons(w._right) + row.get_children()
				T0._fit(t, keys, "%s %s" % [tag, step])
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
