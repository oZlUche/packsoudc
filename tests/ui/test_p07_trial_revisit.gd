## P07-T28 Andreus window (program-driven, zh and en): opens on E after the slip with the recovery page; the map keys
## walk one step; the page's own choices come from the module; the card's three ways through the real keys and the
## verdict from the module's state; refusals (walking before escaping, A straight to B, re-challenging away from E) keep
## everything and say why; a resend and an older page change nothing; another enemy is not the original; A2 samples are
## compared only; step back, retry and sample switches replay from the saved state; two hint levels; keyboard focus; Back
## / Esc return focus; every key takes the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the
## window, the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_revisit.gd")
const W := preload("res://ui/game/p07_trial_revisit_window.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")


static func _host(root: Window) -> Control:
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var key := Button.new()
	key.name = "Opener"
	host.add_child(key)
	key.grab_focus()
	return host


static func _mute(root: Window, on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _press(k: Variant) -> void:
	(k as Button).pressed.emit()


static func frame_revisit_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T28 · 安德烈乌斯原地再挑战演练窗（中、英）：开窗在 E、余 1、倒计时 3、0 步，先看恢复页；地点键走一步；本页选择来自模块；三种去向按真实键执行，按原敌、遭遇号、首件、位置、步数、余量判题；被拒动作不改状态并说明原因；重发与旧页面不改状态；换敌不算原敌；A2 样本只对照；退一步、重开、换样本从存档重放；两级提示；返回与 Esc 交回焦点；编号和随机流不动")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var host := _host(root)
		var opener := host.get_node("Opener") as Button
		_mute(root, true)
		seed(20261217)
		var rand0 := randi()
		seed(20261217)
		var uid0 := ItemInstance._next_uid
		var w := P07TrialRevisitWindow.open(host)
		var m: Dictionary = w.result()["mine"]
		t.check(w != null and w.visible and m["pos"] == "E" and int(m["left"]) == 1 and int(m["countdown"]) == 3 and int(m["steps"]) == 0
			and w.map_keys["E"].button_pressed, "%s：开窗在 E，余 1、倒计时 3、0 步" % lang)
		t.check(w.report_text().contains(W.tx("r_page")) and w.report_text().contains(W.tx("r_next") % "70") and w.report_text().contains(W.tx("r_none")),
			"%s：先给恢复页，同一敌人下一手 70%%，还没有动作" % lang)
		t.check(w.row_keys.has(R.A_FREE) == false and w.row_keys.has(R.A_SLIP) and w.row_keys[R.A_SLIP].disabled, "%s：本页选择来自模块（已脱身：溜走灰）" % lang)
		_press(w.map_keys["B"])
		var r := w.result()
		t.check(r["mine"]["pos"] == "B" and r["gaps"] == [T.G_MEET] and w.focused() == w.map_keys["B"]
			and w.report_text().contains(W.tx("l_walk") % ["B", "2", "1"]), "%s：直接走 B：1 步、余时 2，未再接敌" % lang)
		_press(w.try_key)
		t.check(w.report_text().contains(w.verdict_line()) and w.report_text().contains(W.tx("g_meet")), "%s：试一试：还差再接敌" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_meet") % "0"), "%s：提示一先指出差的是再次接敌" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_again")) and w.hint_key.disabled, "%s：提示二：再挑战与换敌的区别" % lang)
		_press(w.move_keys["again"])
		t.check(w.message == W.reason(P.X_NO_STAGE) and w.result()["mine"]["pos"] == "B", "%s：离点后再挑战被拒，原样不动" % lang)
		_press(w.retry_key)
		t.check((w.trial["acts"] as Array).is_empty() and int(w.trial["hint"]) == 0 and w.trial["goal"], "%s：重开：从存档开始，不带旧提示，目标还开着" % lang)
		_press(w.move_keys["again"])
		t.check(w.focused() == w.move_keys["again"] and int(w.result()["mine"]["enc"]) == 2 and int(w.result()["mine"]["steps"]) == 0
			and not w.row_keys[R.A_FREE].disabled and w.report_text().contains(W.tx("l_again") % "2"), "%s：再次挑战：不费步，第 2 次接敌，免费脱身回来" % lang)
		_press(w.map_keys["B"])
		t.check(w.message == W.reason(P.X_NO_STAGE) and w.result()["mine"]["pos"] == "E", "%s：未脱身先走被拒" % lang)
		_press(w.row_keys[R.A_FREE])
		_press(w.map_keys["B"])
		r = w.result()
		t.check(r["state"] == T.ST_MET and w.report_text().contains(W.tx("v_met") % "1"), "%s：再挑战、免费脱身、走 B：达成" % lang)
		_press(w.move_keys["resend"])
		t.check(w.message == W.reason(T.W_REPLAY) and w.result()["state"] == T.ST_MET, "%s：同一次确认再发：回到第一次结果，不变" % lang)
		_press(w.undo_key)
		_press(w.undo_key)
		t.check(w.result()["mine"]["pos"] == "E" and not bool(w.result()["mine"]["stay"]), "%s：退两步：回到再挑战后" % lang)
		_press(w.move_keys["stale"])
		t.check(w.message == W.reason(P.X_STALE) and not bool(w.result()["mine"]["stay"]), "%s：旧页面上的确认不发出" % lang)
		_press(w.retry_key)
		_press(w.map_keys["A"])
		_press(w.map_keys["B"])
		t.check(w.message == W.reason(P.X_BAD) and w.result()["mine"]["pos"] == "A", "%s：从 A 直去 B 被拒" % lang)
		_press(w.retry_key)
		_press(w.move_keys["swap"])
		_press(w.row_keys[R.A_FREE])
		_press(w.map_keys["B"])
		t.check(w.result()["gaps"] == [T.G_ENEMY] and int(w.result()["mine"]["inst"]) == 2, "%s：换敌后走 B：不算原敌" % lang)
		_press(w.sample_keys[T.SM_DROP])
		t.check((w.trial["acts"] as Array).is_empty() and w.trial["sample"] == T.SM_DROP and w.list_text().contains(W.tx("carried") % W.tx("none")),
			"%s：换样本从头开始，首件已丢" % lang)
		_press(w.move_keys["again"])
		_press(w.row_keys[R.A_FREE])
		_press(w.map_keys["B"])
		t.check(w.result()["state"] == T.ST_COMPARE and w.report_text().contains(w.compare_line()), "%s：首件已丢只对照" % lang)
		_press(w.sample_keys[T.SM_PLAIN])
		_press(w.map_keys["B"])
		t.check(w.message == W.reason(P.X_NO_STAGE) and w.list_text().contains(W.tx("known_plain")), "%s：马库斯没跑掉：不能走路" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialRevisitWindow.open(host)
		t.check((w2.trial["acts"] as Array).is_empty() and not w2.trial["goal"] and w2.trial["sample"] == T.SM_MAIN, "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_revisit_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T28 · 安德烈乌斯原地再挑战演练窗：样本、地点、本页选择、接敌与场上、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialRevisitWindow.open(host)
	_press(w.move_keys["again"])
	var keys: Array = w.sample_keys.values() + w.map_keys.values() + w.row_keys.values() + w.move_keys.values() + [w.try_key]
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_revisit_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T28 · 安德烈乌斯原地再挑战演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（再挑战后、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialRevisitWindow.open(host)
			_press(w.try_key)
			_press(w.move_keys["again"])
			_press(w.hint_key)
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append(w.try_key)
			keys.append_array(w.sample_keys.values() + w.map_keys.values() + w.row_keys.values() + w.move_keys.values())
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in w.controls.get_children():
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var left := w._list.get_parent() as Control
			t.check(left.get_global_rect().end.x <= (w._right.get_parent() as Control).get_global_rect().position.x + 0.5, "%s：左栏没被撑宽、不压右栏" % tag)
			for k in keys.slice(w.controls.get_child_count()):
				t.check((k as Control).get_global_rect().end.x <= left.get_global_rect().end.x + 0.5, "%s：「%s」不出左栏" % [tag, (k as Button).text])
			w.close_window()
			host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
