## P07-T10 scavenger's way back window (program-driven, zh and en): place keys step, walk on / stop, pockets before,
## look again / let it be after a miss, the side-by-side table only at the end, goal, real reasons (several at once),
## refusals shown with their reason and nothing spent, undo, retry, two hint levels, Back / Esc returns focus; every key
## takes the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_return.gd")
const W := preload("res://ui/game/p07_trial_return_window.gd")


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


static func _press(w: P07TrialReturnWindow, list: Array) -> void:
	for a in list:
		if a is int:
			(w.place_keys[int(a)] as Button).pressed.emit()
			continue
		match String(a):
			"arm":
				w.arm_key.pressed.emit()
			"disarm":
				w.disarm_key.pressed.emit()
			"again":
				w.again_key.pressed.emit()
			"pass":
				w.pass_key.pressed.emit()
			"on":
				w.on_key.pressed.emit()
			"stop":
				w.stop_key.pressed.emit()
			"walk":
				w.walk_key.pressed.emit()


static func frame_return_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T10 · 拾荒者返程演练窗（中、英）：按地图走、事前翻口袋、落空后再找或算了、到终点才并排对照；试一试才判；原因可同时成立；拒绝写原因不扣时间；撤销、重试、两级提示；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialReturnWindow.open(host)
		t.check(w != null and w.visible and int(w.snapshot()["here"]) == 8 and int(w.snapshot()["left"]) == 5, "%s：开窗在 8，剩 5 点时间" % lang)
		t.check(w.list_text().contains(W.tx("spot_open") % ["4", "35"]) and w.report_text().contains(W.tx("e_none") % "6"), "%s：写出 4 号点 35%%，右栏只说到终点后对照" % lang)
		_press(w, [4])
		t.check(w.again_key != null and w.list_text().contains(W.tx("ask_again") % ["1", "20"]), "%s：落空后才出现再找一遍" % lang)
		(w.place_keys[5] as Button).pressed.emit()
		t.check(w.message == W.reason(T.W_PENDING) and int(w.snapshot()["here"]) == 4 and int(w.snapshot()["left"]) == 4, "%s：没决定就走：写原因，不动不扣" % lang)
		_press(w, ["pass", 5, 6])
		var r := w.result()
		t.check(r["state"] == T.ST_NOT_YET and not w.report_text().contains(w.verdict_line(r)), "%s：目标收着时只给对照，不判" % lang)
		t.check(w.report_text().contains(W.tx("c_base")) and w.report_text().contains(W.tx("r_fee")) and w.report_text().contains(W.tx("w_not_found") % (W.tx("why_miss") % "1")), "%s：并排对照 + 实际原因" % lang)
		w.try_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("v_not")), "%s：试一试后写还差" % lang)
		w.retry_key.pressed.emit()
		_press(w, ["arm"])
		t.check(bool(w.snapshot()["pocket"]) and int(w.snapshot()["left"]) == 5 and w.list_text().contains(W.tx("armed") % ["1", "50"]), "%s：翻口袋只准备，不先扣" % lang)
		w.arm()
		t.check(w.message == W.reason(T.W_ARMED), "%s：重复确认被拒" % lang)
		_press(w, [4, 5, 6])
		t.check(w.result()["state"] == T.ST_MET and w.report_text().contains(w.verdict_line(w.result())) and w.hint_key.disabled, "%s：先翻口袋：找到，多花 1，达成，提示键灰" % lang)
		w.undo_key.pressed.emit()
		t.check(w.result()["state"] == T.ST_GOING and int(w.snapshot()["here"]) == 5, "%s：撤销把结果一起撤掉" % lang)
		(w.sample_keys[T.S_DRY] as Button).pressed.emit()
		_press(w, ["arm", 4, "again"])
		t.check(w.again_key == null, "%s：两次都不中：没有第三次" % lang)
		_press(w, [5, 6])
		var rep := w.report_text()
		t.check(rep.contains(W.tx("w_not_found") % (W.tx("why_miss") % "2")) and rep.contains(W.tx("w_over") % ["2", "1"]), "%s：未找到与超时同时写出" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_spare") % ["3", "2"]) and not w.report_text().contains(W.tx("h_both") % ["2", "1"]), "%s：提示一：机会与可支配时间" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_both") % ["2", "1"]) and w.hint_key.disabled, "%s：提示二：事前与落空后的区别；最多两级" % lang)
		(w.sample_keys[T.S_FULL] as Button).pressed.emit()
		t.check(w.arm_key.disabled and w.list_text().contains(W.tx("spot_full") % ["4", "3"]), "%s：本章已满：翻口袋灰、写明不再判" % lang)
		_press(w, [4, 5, 6])
		t.check(w.report_text().contains(W.tx("w_no_chance") % (W.tx("why_full") % "3")), "%s：无机会按实际原因" % lang)
		(w.sample_keys[T.S_LUCKY] as Button).pressed.emit()
		_press(w, ["walk", 5])
		t.check(int(w.snapshot()["here"]) == 4 and not w.on_key.disabled and not w.stop_key.disabled, "%s：连续行走在落物处停下，可继续或停" % lang)
		_press(w, ["on", 6])
		t.check(w.result()["state"] == T.ST_MET and int(w.result()["mine"]["judges"]) == 1, "%s：继续走到终点，4 号点只判一次" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialReturnWindow.open(host)
		t.check(int(w2.snapshot()["here"]) == 8 and not w2.trial["goal"] and w2.trial["sample"] == T.S_LATE, "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_return_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T10 · 拾荒者返程演练窗：地图格、样本、连续行走、翻口袋、再找一遍、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialReturnWindow.open(host)
	_press(w, [4])
	var keys: Array = w.place_keys.values() + w.sample_keys.values() + [w.walk_key, w.on_key, w.stop_key, w.arm_key, w.disarm_key,
		w.again_key, w.pass_key, w.try_key]
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check((k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % (k as Button).text)
	w.close_window()
	host.queue_free()


static func frame_return_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T10 · 拾荒者返程演练窗中英 × 小中大：各键不截字、都在窗口里（到终点后、开提示、落空待定）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialReturnWindow.open(host)
			w.try_key.pressed.emit()
			_press(w, [4, "again", 5, 6])
			w.hint_key.pressed.emit()
			w.undo_key.pressed.emit()
			w.undo_key.pressed.emit()
			w.undo_key.pressed.emit()
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.walk_key, w.on_key, w.stop_key, w.arm_key, w.disarm_key, w.again_key, w.pass_key, w.try_key])
			keys.append_array(w.sample_keys.values())
			keys.append_array(w.place_keys.values())
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in w.controls.get_children():
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var left := w._list.get_parent() as Control
			for k in w.sample_keys.values() + w.place_keys.values():
				t.check((k as Control).get_global_rect().end.x <= left.get_global_rect().end.x + 0.5, "%s：「%s」不出左栏" % [tag, (k as Button).text])
			w.close_window()
			host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
