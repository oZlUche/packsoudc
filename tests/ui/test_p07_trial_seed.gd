## P07-T13 gardener window (program-driven, zh and en): piece keys pick (preview only), Eat / Cancel, the card switch,
## the same acts with and without the card, goal, refusals shown with their reason and nothing spent, boundaries,
## undo, retry, two hint levels, keyboard focus between the two pears, Back / Esc returns focus; every key takes the
## keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_seed.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_trial_seed_window.gd")
const GIFT_PEAR := 3
const PUMPKIN := 4
const BERRY := 5
const PEAR := 6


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


static func _eat(w: P07TrialSeedWindow, uids: Array) -> void:
	for u in uids:
		(w.piece_keys[int(u)] as Button).pressed.emit()
		w.eat_key.pressed.emit()


static func frame_seed_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T13 · 花匠留籽演练窗（中、英）：点一份只预览、吃下或取消；有牌/无牌同一组动作对照；试一试才判；拒绝写原因不扣东西；边界；撤销、重试、两级提示；两份山梨之间键盘焦点；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialSeedWindow.open(host)
		t.check(w != null and w.visible and w.piece_keys.size() == 6 and w.result()["pool"] == 9 and w.eat_key.disabled, "%s：开窗六份、盾 9，吃下键灰" % lang)
		(w.piece_keys[GIFT_PEAR] as Button).pressed.emit()
		t.check((w.trial["acts"] as Array).is_empty() and w.list_text().contains(w.preview_line()) and w.preview_line() != "", "%s：点赠送山梨只预览" % lang)
		w.cancel_key.pressed.emit()
		t.check(int(w.trial["pick"]) == 0 and (w.trial["acts"] as Array).is_empty(), "%s：取消：什么也没吃" % lang)
		_eat(w, [BERRY, PEAR])
		var r := w.result()
		t.check(r["state"] == T.ST_MET and not w.report_text().contains(w.verdict_line()), "%s：目标收着时不判" % lang)
		t.check(w.report_text().contains(W.tx("c_plain")) and w.report_text().contains("9 → 6 → 3") and w.report_text().contains("9 → 9 → 9"), "%s：同一组动作：无牌 9→6→3、持牌 9→9→9" % lang)
		w.try_key.pressed.emit()
		t.check(w.report_text().contains(w.verdict_line()) and w.hint_key.disabled, "%s：试一试后写达成，提示键灰" % lang)
		(w.card_keys[1] as Button).pressed.emit()
		t.check(not w.trial["card"] and w.result()["pool"] == 3 and w.report_text().contains(W.tx("g_seeds") % ["0", "2"]), "%s：切成不持牌：盾 3，缺留籽" % lang)
		(w.card_keys[0] as Button).pressed.emit()
		w.retry_key.pressed.emit()
		(w.piece_keys[PUMPKIN] as Button).pressed.emit()
		t.check(w.eat_key.disabled and w.list_text().contains(W.reason(R.X_NOT_EDIBLE)), "%s：大南瓜：预览写不能生吃，吃下键灰" % lang)
		w.confirm()
		t.check(w.message == W.reason(R.X_NOT_EDIBLE) and (w.trial["acts"] as Array).is_empty(), "%s：硬按也拒绝，不扣" % lang)
		_eat(w, [BERRY, GIFT_PEAR])
		t.check(w.result()["state"] == T.ST_NOT_YET and w.result()["pool"] == 9 and w.report_text().contains(W.tx("g_seeds") % ["1", "2"]), "%s：赠送山梨：盾 9、只留一种籽" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_seeds") % ["1", "2"]) and not w.report_text().contains(W.tx("h_title") % "2"), "%s：提示一：缺哪项" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_title") % "2") and w.hint_key.disabled and (w.trial["acts"] as Array).size() == 2, "%s：提示二：两份山梨与先后；不代选" % lang)
		(w.more_keys["n3"] as Button).pressed.emit()
		t.check((w.more_keys["n3"] as Button).disabled and w.report_text().contains(W.tx("r_kinds") % "4"), "%s：再搜 n3：四种，键变灰" % lang)
		w.end_key.pressed.emit()
		t.check(int(w.result()["chapter"]) == 2 and w.result()["pool"] == 0 and w.end_key.disabled, "%s：换章：旧种类不计" % lang)
		w.undo_key.pressed.emit()
		w.undo_key.pressed.emit()
		t.check((w.trial["acts"] as Array).size() == 2 and int(w.result()["chapter"]) == 1, "%s：撤销两步" % lang)
		w.retry_key.pressed.emit()
		(w.piece_keys[GIFT_PEAR] as Button).pressed.emit()
		t.check(w.focused() == w.piece_keys[GIFT_PEAR], "%s：选中赠送山梨，焦点在它上" % lang)
		(w.piece_keys[PEAR] as Button).pressed.emit()
		t.check(w.focused() == w.piece_keys[PEAR] and int(w.trial["pick"]) == PEAR, "%s：换到亲采山梨，焦点跟过去" % lang)
		w.eat_key.pressed.emit()
		t.check(w.focused() == w.piece_keys[PEAR] and String(w.snapshot()["rows"][PEAR - 1]["gone"]) == "eaten", "%s：吃下后焦点回到这份" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialSeedWindow.open(host)
		t.check((w2.trial["acts"] as Array).is_empty() and not w2.trial["goal"] and bool(w2.trial["card"]), "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_seed_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T13 · 花匠留籽演练窗：每份作物、持牌、吃下/取消、边界、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialSeedWindow.open(host)
	(w.piece_keys[PEAR] as Button).pressed.emit()
	var keys: Array = w.piece_keys.values() + w.card_keys + w.more_keys.values() + [w.eat_key, w.cancel_key, w.end_key, w.try_key]
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check((k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % (k as Button).text)
	w.close_window()
	host.queue_free()


static func frame_seed_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T13 · 花匠留籽演练窗中英 × 小中大：各键不截字、都在窗口里（预览中、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialSeedWindow.open(host)
			w.try_key.pressed.emit()
			_eat(w, [BERRY, GIFT_PEAR])
			w.hint_key.pressed.emit()
			(w.piece_keys[PEAR] as Button).pressed.emit()
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.eat_key, w.cancel_key, w.end_key, w.try_key])
			keys.append_array(w.card_keys)
			keys.append_array(w.more_keys.values())
			keys.append_array(w.piece_keys.values())
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in w.controls.get_children():
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var left := w._list.get_parent() as Control
			t.check(left.get_global_rect().end.x <= (w._right.get_parent() as Control).get_global_rect().position.x + 0.5, "%s：左栏没被撑宽、不压右栏" % tag)
			for k in w.piece_keys.values() + w.card_keys:
				t.check((k as Control).get_global_rect().end.x <= left.get_global_rect().end.x + 0.5, "%s：「%s」不出左栏" % [tag, (k as Button).text])
			w.close_window()
			host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
