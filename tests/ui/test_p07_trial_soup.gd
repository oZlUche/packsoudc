## P07-T36 gardener soup window (program-driven, zh and en): opens on n4 with 06S1 alone, three kinds, 9 shield, the
## original 9; piece chips with source / counts / keep places, the soup_look preview before a confirm; the card's rows
## through the real keys (no soup, 06S1 alone 3 shield 6 short, with 06P2 met, the given pear refused); the same confirm
## again and a new confirm after the fight count nothing; step back, retry, sample and plan switches start again; two
## hint levels; the A2 comparison shows; Back / Esc return focus; every key takes the keyboard; zh/en x
## small/medium/large: keys keep their text and stay inside the window, the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_soup.gd")
const W := preload("res://ui/game/p07_trial_soup_window.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const PEAR := "mountain_pear@natural"
const GIFT := "mountain_pear@gift"
const BERRY := "red_berry_cluster"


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


static func _cook(w: P07TrialSoupWindow, pair: Array) -> void:
	for s in pair:
		_press(w.piece_keys[T.uid_of(w.trial, String(s))])
	if pair.is_empty():
		_press(w.plain_key)
	else:
		_press(w.soup_key)


static func frame_soup_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T36 · 花匠熬汤保盾演练窗（中、英）：开窗 n4、只持熬汤、三种 9 盾、原样 9；食材键与来源 / 计入 / 留籽名额，确认前预览；卡面四行按真实键；重发与开过战再确认不多扣；退一步、重开、换样本换方案从头；两级提示；喝汤对照；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialSoupWindow.open(host)
		var r := w.result()
		t.check(w != null and w.visible and int(r["kinds"]) == 3 and int(r["shield"]) == 9 and r["held"] == [T.S1] and w.piece_keys.size() == 6,
			"%s：开窗 n4、只持熬汤、三种 9 盾、六件食材" % lang)
		t.check(w.report_text().contains(W.tx("r_orig") % [W.W.card_name(T.S1), "3", "9"]) and not w.hint_key.visible, "%s：原样 9 盾，目标收着" % lang)
		t.check(w.list_text().contains(W.tx("keep_none") % W.W.card_name(T.P2)), "%s：没持留籽：写明" % lang)
		_press(w.try_key)
		_cook(w, [])
		t.check(w.result()["gaps"] == [T.G_SOUP] and w.report_text().contains(W.tx("g_soup")), "%s：不下锅：未熬汤" % lang)
		_press(w.retry_key)
		_cook(w, [PEAR, BERRY])
		t.check(int(w.result()["fight"]["open"]) == 3 and w.report_text().contains(W.tx("g_shield") % ["3", "6"]), "%s：单持下锅：3 盾，差 6" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_shield") % ["6", "1"]), "%s：一级提示：差在盾" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_order") % "3") and not w.can_hint(), "%s：二级提示：先扣料再计种" % lang)
		_press(w.plan_keys[T.PL_KEEP])
		t.check(w.list_text().contains(W.tx("keep_left") % [W.W.card_name(T.P2), "2"]), "%s：加留籽：本章名额 2" % lang)
		_press(w.piece_keys[T.uid_of(w.trial, PEAR)])
		_press(w.piece_keys[T.uid_of(w.trial, BERRY)])
		t.check(w.list_text().contains(W.tx("pv_two") % ["3", "9", "9"]) and (w.trial["acts"] as Array).is_empty(), "%s：确认前只预览，不扣" % lang)
		_press(w.soup_key)
		t.check(w.result()["state"] == T.ST_MET and w.report_text().contains(W.tx("v_met") % "9") and w.report_text().contains(W.tx("r_ready")), "%s：加留籽：9 盾达标，汤已备好" % lang)
		_press(w.resend_key)
		t.check(w.message == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 1, "%s：同一确认再发：只回第一次" % lang)
		w.pick(T.uid_of(w.trial, GIFT))
		w.cook()
		t.check((w.trial["acts"] as Array).size() == 1, "%s：开过战：新确认不扣" % lang)
		_press(w.undo_key)
		t.check((w.trial["acts"] as Array).is_empty() and (w.result()["fight"] as Dictionary).is_empty(), "%s：退一步：回到开战前" % lang)
		_cook(w, [GIFT, BERRY])
		t.check(w.message == W.reason(R.X_NOT_COUNTED) and (w.trial["acts"] as Array).is_empty(), "%s：赠梨：拒绝不扣" % lang)
		_press(w.sample_keys[T.SM_N2])
		t.check(String(w.trial["sample"]) == T.SM_N2 and String(w.trial["plan"]) == T.PL_KEEP and (w.trial["picks"] as Array).is_empty(), "%s：换样本：从头" % lang)
		_press(w.drink_key)
		t.check(w.drink_open and w.report_text().contains(W.tx("d_below")) and w.report_text().contains(W.tx("d_untriggered")), "%s：喝汤对照显示" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialSoupWindow.open(host)
		t.check((w2.trial["acts"] as Array).is_empty() and not w2.trial["goal"] and w2.trial["sample"] == T.SM_N4 and not w2.drink_open, "%s：重进从头开始" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func _all_keys(w: P07TrialSoupWindow) -> Array:
	var keys: Array = w.sample_keys.values() + w.plan_keys.values() + w.piece_keys.values()
	keys.append_array([w.soup_key, w.plain_key, w.eat_key, w.cancel_key, w.resend_key, w.try_key, w.drink_key])
	return keys


static func frame_soup_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T36 · 花匠熬汤演练窗：样本、方案、食材、开战类、试一试、对照和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialSoupWindow.open(host)
	var keys := _all_keys(w)
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_soup_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T36 · 花匠熬汤演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（加留籽开战、开提示、开对照）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialSoupWindow.open(host)
			_press(w.try_key)
			_press(w.plan_keys[T.PL_ONE])
			_cook(w, [PEAR, BERRY])
			_press(w.hint_key)
			_press(w.drink_key)
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array(_all_keys(w))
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
