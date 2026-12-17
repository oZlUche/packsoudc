## P07-T20 ransom window (program-driven, zh and en): goods keys put on / take back in order, Swap order, the Haggle
## chip (refused with the module's reason), the preview books nothing, the quote (ask / cancel), a stale quote, confirm
## once, a refusal for want of gold is listed with its request, send again / read back / new request never deal twice,
## the original copy beside, the fate by the receipt, the scale locked after the deal, samples, undo, retry, two hint
## levels, keyboard focus following the acts, Back / Esc returns focus; every key takes the keyboard; zh/en x
## small/medium/large: keys keep their text and stay inside the window, the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_ransom.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const W := preload("res://ui/game/p07_trial_ransom_window.gd")
const A := T.KEY_A
const B := T.KEY_B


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


static func _deal(w: P07TrialRansomWindow) -> void:
	_press(w.ask_key)
	_press(w.confirm_key)


static func frame_ransom_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T20 · 败后求饶演练窗（中、英）：放上、取回、调换；讨个价拒绝写原因；预览不记账；报价、取消、失效；确认只成交一次；拒付列请求；重发、读回、新请求不重复；原样副本对照；按回执推算去向；成交后锁盘；换样本；撤销、重开、两级提示；焦点跟着动作；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialRansomWindow.open(host)
		t.check(w != null and w.visible and w.put_keys.size() == 2 and w.swap_key.disabled and w.confirm_key == null,
			"%s：开窗两件可抵的东西，调换键灰，还没报价" % lang)
		t.check(w.report_text().contains(w.original_line()) and w.original_line().contains(W.tx("f_handed") % W.good_name(B)),
			"%s：右栏有原样副本（只交 B，B 交出）" % lang)
		_press(w.put_keys[A])
		t.check(w.focused() == w.put_keys[A] and (w.put_keys[A] as Button).text == W.tx("k_off") % [W.good_name(A), "1"],
			"%s：放上 A：键变取回、焦点留在这件上" % lang)
		_press(w.haggle_key)
		t.check(w.report_text().contains(W.tx("r_haggle_on") % ["40", "40"]) and w.report_text().contains(W.tx("r_pay") % ["0", "1"])
			and not bool(w.result()["dealt"]) and int(w.result()["left"]) == 1, "%s：讨价预览：再省 40，实付 0，扣 1 次；没记账" % lang)
		_press(w.ask_key)
		t.check(w.focused() == w.confirm_key and w.list_text().contains(W.tx("ask") % ["0", "1"]), "%s：报价，焦点在确认上" % lang)
		_press(w.cancel_key)
		t.check(w.confirm_key == null and (w.result()["log"] as Array).is_empty(), "%s：取消：没发请求" % lang)
		_press(w.ask_key)
		_press(w.put_keys[B])
		t.check(w.confirm_key.disabled and w.list_text().contains(W.tx("ask_stale")) and not bool(w.result()["haggle_on"]),
			"%s：报价后加 B：报价失效，讨价自动关" % lang)
		_press(w.cancel_key)
		_press(w.put_keys[B])
		_press(w.haggle_key)
		_deal(w)
		var r := w.result()
		t.check(r["state"] == T.ST_MET and int(r["left"]) == 0 and int(r["coins"]) == 40 and w.focused() == w.resend_key
			and w.report_text().contains(w.fate_line(r)), "%s：只交 A 讨价：成交，实付 0，留下 B，焦点到再发" % lang)
		_press(w.resend_key)
		_press(w.read_key)
		_press(w.new_key)
		r = w.result()
		t.check((r["log"] as Array).size() == 4 and int(r["left"]) == 0 and r["given"] == [A] and String(r["log"][3]["why"]) == M.X_DONE
			and w.report_text().contains(W.tx("l_replay")), "%s：重发、读回回首次结果；新请求拒绝；没重复交物扣次" % lang)
		_press(w.put_keys[B])
		t.check(w.put_keys[B].disabled and w.message == W.tx("r_dealt") and r["tray"] == [A], "%s：成交后锁盘，只能重开" % lang)
		_press(w.try_key)
		t.check(w.report_text().contains(W.tx("v_met") % W.good_name(B)), "%s：试一试：达成" % lang)
		_press(w.sample_keys[T.S_C39])
		_press(w.put_keys[A])
		_deal(w)
		r = w.result()
		t.check(not bool(r["dealt"]) and int(r["coins"]) == 39 and int(r["left"]) == 1 and w.report_text().contains(w.log_lines()[0])
			and w.log_lines()[0].contains(M.text(M.X_SHORT, lang) % 1), "%s：钱包 39：拒付，列请求 r1、还差 1，两件和次数都在" % lang)
		_press(w.haggle_key)
		_deal(w)
		t.check(String(w.result()["req"]) == "r2" and w.result()["state"] == T.ST_MET, "%s：改盘后 r2 成交" % lang)
		_press(w.sample_keys[T.S_ZERO])
		_press(w.put_keys[A])
		_press(w.haggle_key)
		t.check(w.message == M.text(M.H_NO_LEFT, lang) and not bool(w.result()["haggle_on"]), "%s：没有余量：讨价拒绝写原因" % lang)
		_press(w.sample_keys[T.S_SAME])
		_press(w.put_keys[A])
		_press(w.put_keys[B])
		t.check(w.report_text().contains(W.tx("r_neg") % [W.good_name(A), "35"]), "%s：同价：先放的 A 加抵" % lang)
		_press(w.swap_key)
		t.check(w.report_text().contains(W.tx("r_neg") % [W.good_name(B), "35"]) and w.focused() == w.swap_key, "%s：调换后 B 加抵，焦点留在调换上" % lang)
		_press(w.sample_keys[T.S_PLAIN])
		_press(w.put_keys[B])
		_deal(w)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_lost") % W.good_name(B)), "%s：只交 B：提示一说交出了 B" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_haggle") % ["40", "100", "40"]) and w.hint_key.disabled, "%s：提示二讲谈判和讨价" % lang)
		_press(w.undo_key)
		t.check(not bool(w.result()["dealt"]) and (w.result()["log"] as Array).is_empty(), "%s：撤销确认：没成交" % lang)
		_press(w.retry_key)
		t.check((w.result()["tray"] as Array).is_empty() and (w.trial["acts"] as Array).is_empty(), "%s：重开副本：空盘" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialRansomWindow.open(host)
		t.check((w2.trial["acts"] as Array).is_empty() and not w2.trial["goal"], "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_ransom_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T20 · 败后求饶演练窗：样本、两件东西、调换、讨价、报价、确认 / 取消、再发 / 读回 / 新请求、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialRansomWindow.open(host)
	_press(w.put_keys[A])
	_press(w.put_keys[B])
	_press(w.ask_key)
	var keys: Array = w.sample_keys.values() + w.put_keys.values() + [w.swap_key, w.haggle_key, w.ask_key, w.confirm_key, w.cancel_key, w.try_key]
	_press(w.confirm_key)
	keys.append_array([w.resend_key, w.read_key, w.new_key])
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_ransom_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T20 · 败后求饶演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（报价中、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialRansomWindow.open(host)
			_press(w.try_key)
			_press(w.put_keys[A])
			_press(w.put_keys[B])
			_press(w.hint_key)
			_press(w.ask_key)
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.swap_key, w.haggle_key, w.ask_key, w.confirm_key, w.cancel_key, w.try_key])
			keys.append_array(w.sample_keys.values())
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in w.controls.get_children():
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var left := w._list.get_parent() as Control
			t.check(left.get_global_rect().end.x <= (w._right.get_parent() as Control).get_global_rect().position.x + 0.5, "%s：左栏没被撑宽、不压右栏" % tag)
			for k in keys.slice(w.controls.get_child_count()) + w.put_keys.values():
				t.check((k as Control).get_global_rect().end.x <= left.get_global_rect().end.x + 0.5, "%s：「%s」不出左栏" % [tag, (k as Button).text])
			w.close_window()
			host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
