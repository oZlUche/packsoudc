## P07-T08 scouting window (program-driven, zh and en): keys walk, quote then pay, settle, the side-by-side table, goal,
## undo of a payment, retry, two hint levels, refusals shown with their reason, Back / Esc returns focus; every key takes
## the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_scout.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")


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


static func _press(w: P07TrialScoutWindow, steps: Array) -> void:
	for s in steps:
		if s is int:
			(w.peek_keys[int(s)] as Button).pressed.emit()
			w.pay_key.pressed.emit()
		else:
			(w.place_keys[String(s)] as Button).pressed.emit()


static func frame_scout_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T08 · 侦察演练窗（中、英）：按地图走、先报价再付、结算后并排对照；试一试才判；撤销付款、重试、两级提示；拒绝写原因；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialScoutWindow.open(host)
		t.check(w != null and w.visible and w.rec()["at"] == "S" and w.settle_key.disabled, "%s：开窗在 S，结算键灰" % lang)
		t.check(w.report_text().contains(P07TrialScoutWindow.tx("e_none")), "%s：没结算前右栏只说怎么得到对照" % lang)
		_press(w, ["A", "E"])
		w.settle_key.pressed.emit()
		var r: Dictionary = w.trial["settled"]
		t.check(r.get("state") == T.NOT_YET and not w.report_text().contains(w.verdict_line(r)), "%s：目标收着时只给对照，不判" % lang)
		t.check(w.report_text().contains(P07TrialScoutWindow.tx("c_base")) and w.report_text().contains(P07TrialScoutWindow.tx("r_foe")), "%s：并排列出同牌直达和这条路" % lang)
		w.try_key.pressed.emit()
		t.check(w.report_text().contains(w.verdict_line(r)) and w.report_text().contains(P07TrialScoutWindow.tx("v_late") % ["1.6", "2.4"]), "%s：试一试后才写还差：它 1.6 秒比你早" % lang)
		w.retry_key.pressed.emit()
		_press(w, ["A"])
		(w.peek_keys[3] as Button).pressed.emit()
		t.check(int(w.rec()["paid"]) == 0 and w.list_text().contains(w.quote_line()) and not w.pay_key.disabled, "%s：选探 3 只报价，没付" % lang)
		w.skip_key.pressed.emit()
		t.check(int(w.trial["quote"]) == 0 and w.pay_key.disabled, "%s：不探：报价清掉" % lang)
		_press(w, [3])
		t.check(int(w.rec()["paid"]) == 3, "%s：付了才算 3 点" % lang)
		w.undo_key.pressed.emit()
		t.check(int(w.rec()["paid"]) == 0 and int(w.rec()["probe"]) == 0, "%s：撤销付款" % lang)
		_press(w, [3, "E"])
		w.settle_key.pressed.emit()
		t.check(T.verdict(w.trial) == T.MET and w.report_text().contains(w.verdict_line(w.trial["settled"])) and w.hint_key.disabled, "%s：A 探 3 直达：达成，提示键灰" % lang)
		w.undo_key.pressed.emit()
		t.check(T.verdict(w.trial) == T.NONE and w.rec()["at"] == "A", "%s：撤销把结果一起撤掉" % lang)
		(w.place_keys["B"] as Button).pressed.emit()
		t.check(w.message == SC.text(SC.X_NOT_NEXT, P07TrialScoutWindow.lang()) and w.rec()["at"] == "A", "%s：A → B 不相邻：写原因、不动" % lang)
		(w.peek_keys[1] as Button).pressed.emit()
		t.check(w.message == SC.text(SC.X_PROBED, P07TrialScoutWindow.lang()), "%s：已探过，再探被拒" % lang)
		w.retry_key.pressed.emit()
		_press(w, ["A", "C", "B", 3, "E"])
		w.settle_key.pressed.emit()
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(P07TrialScoutWindow.tx("h_gap_budget") % ["5", "4"]) and not w.report_text().contains(P07TrialScoutWindow.tx("h_together") % "5"), "%s：提示一：路费、探头、超出" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(P07TrialScoutWindow.tx("h_together") % "5") and w.hint_key.disabled, "%s：提示二：来向与探头一起改首动；最多两级" % lang)
		t.check(w.rec()["at"] == "E" and int(w.rec()["paid"]) == 3, "%s：提示不改路线和支付" % lang)
		(w.sample_keys["no_way"] as Button).pressed.emit()
		t.check(T.verdict(w.trial) == T.NO_ROUTE and w.report_text().contains(P07TrialScoutWindow.tx("e_no_way")), "%s：无入口：不给结果" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialScoutWindow.open(host)
		t.check(w2.rec()["at"] == "S" and not w2.trial["goal"] and w2.trial["sample"] == "two_ways", "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_scout_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T08 · 侦察演练窗：地图格、探头、付/不探、地图样本、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialScoutWindow.open(host)
	_press(w, ["A"])
	(w.peek_keys[1] as Button).pressed.emit()
	var keys: Array = w.place_keys.values() + w.peek_keys.values() + w.sample_keys.values() + [w.pay_key, w.skip_key, w.try_key]
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check((k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % (k as Button).text)
	w.close_window()
	host.queue_free()


static func frame_scout_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T08 · 侦察演练窗中英 × 小中大：各键不截字、都在窗口里（结算后、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialScoutWindow.open(host)
			w.try_key.pressed.emit()
			_press(w, ["A", "C", "B", 3, "E"])
			w.settle_key.pressed.emit()
			w.hint_key.pressed.emit()
			(w.peek_keys[1] as Button).pressed.emit()
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.pay_key, w.skip_key, w.try_key])
			keys.append_array(w.peek_keys.values())
			keys.append_array(w.sample_keys.values())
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
