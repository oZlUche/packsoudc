## P07-T38 gardener soil window (program-driven, zh and en): opens with 06S3, 20 gold, nothing counted; the card's two
## deals through the real keys (keep / move × no n2 / n2 by hand), the preview with the lapsed target and the kinds that
## stop counting on separate lines, cancel spends nothing; refusals keep everything; the same soil again and an old one
## count nothing; two hint levels; the A2 comparison shows; two rounds of open and close, then the original practice
## still runs the same; Back / Esc return focus; every key takes the keyboard; zh/en x small/medium/large: keys keep
## their text and stay inside the window, the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_soil.gd")
const W := preload("res://ui/game/p07_trial_soil_window.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")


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


static func _chip(w: P07TrialSoilWindow, tag: String) -> void:
	_press(w.piece_keys[T.uid_of(w.trial, tag)])


static func _two(w: P07TrialSoilWindow, wild: bool) -> void:
	if not w.retry_key.disabled:
		_press(w.retry_key)
	_press(w.trade_keys["bean"])
	_chip(w, "black_bean@shop")
	_press(w.soil_key)
	if wild:
		_press(w.trade_keys["wild"])
	_press(w.trade_keys["cab"])


static func frame_soil_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T38 · 花匠借地演练窗（中、英）：开窗持借地、20 金、无计入；两笔交易四格按真实键；预览分开写失效目标与退出种类，取消不扣；拒绝不改；重发与旧号不认；两级提示；成交对照；两轮开关后原演练照旧；返回与 Esc 交回焦点；编号和随机流不动")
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
		var orig0 := P.run_route("soil", P.USE, {"cards": [T.S3]}).to_dict()
		for turn in 2:
			var w := P07TrialSoilWindow.open(host)
			var r := w.result()
			t.check(w != null and w.visible and int(r["gold"]) == 20 and int(r["shield"]) == 0 and r["held"] == [T.S3] and w.piece_keys.size() == 3,
				"%s 第 %d 轮：开窗持借地、20 金、无计入、三件随身" % [lang, turn + 1])
			t.check(w.report_text().contains(W.tx("r_target_none")) and not w.hint_key.visible and (w.trial["acts"] as Array).is_empty(),
				"%s 第 %d 轮：从头开始，目标收着" % [lang, turn + 1])
			_press(w.try_key)
			_two(w, false)
			t.check(w.list_text().contains(W.tx("deal_open") % [W.piece_name(w._piece(T.uid_of(w.trial, "cabbage@shop"))), W.tx("deal_free")]),
				"%s：第二笔未决定：写明本笔和借地未用" % lang)
			_chip(w, "cabbage@shop")
			var lt := w.list_text()
			t.check(lt.contains(W.tx("pv_lose") % W.item("black_bean")) and lt.contains(W.tx("pv_gain") % W.item("cabbage"))
				and lt.contains(W.tx("pv_lapse") % W.piece_name(w._piece(T.uid_of(w.trial, "black_bean@shop")))), "%s：预览：失效目标与退出种类分两行" % lang)
			_press(w.cancel_key)
			t.check(int(w.result()["gold"]) == 16 and String(w.result()["target"]["id"]) == "black_bean" and (w.trial["acts"] as Array).size() == 3,
				"%s：取消：不扣、不改目标，本笔 2 金不退" % lang)
			_press(w.keep_key)
			t.check(int(w.result()["shield"]) == 3 and w.report_text().contains(W.tx("g_cabbage")), "%s：保留：黑豆 3 盾，差白菜" % lang)
			_press(w.hint_key)
			t.check(w.report_text().contains(W.tx("h_cabbage")) and w.report_text().contains(W.tx("h_shield") % "3"), "%s：一级提示：缺白菜、差 3" % lang)
			_press(w.hint_key)
			t.check(w.report_text().contains(W.tx("h_src_wild")) and not w.can_hint(), "%s：二级提示：可用来源" % lang)
			_two(w, true)
			_chip(w, "cabbage@shop")
			_press(w.soil_key)
			t.check(w.result()["state"] == T.ST_MET and w.report_text().contains(W.tx("v_met") % "6") and w.focused() == w.resend_key,
				"%s：亲采后改借：6 盾达标，焦点到重发" % lang)
			_press(w.resend_key)
			t.check(w.message == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 5, "%s：同一次借地再发：只回第一次" % lang)
			var cid := w.last_soil()
			_press(w.undo_key)
			w.resend(cid)
			t.check(w.message == W.reason(T.W_OLD) and String(w.result()["target"]["id"]) == "black_bean", "%s：退一步后旧借地：不认" % lang)
			_chip(w, "black_bean@own")
			_press(w.soil_key)
			t.check(w.message == W.reason(R.X_NOT_HERE) and (w.trial["acts"] as Array).size() == 4, "%s：自带同名黑豆：拒绝不改" % lang)
			_press(w.plan_keys[T.PL_NONE])
			_press(w.trade_keys["bean"])
			_chip(w, "black_bean@shop")
			_press(w.soil_key)
			t.check(w.message == W.reason(R.X_NOT_HELD) and int(w.result()["gold"]) == 18, "%s：不持牌：拒绝，成交的 2 金不退" % lang)
			_press(w.plan_keys[T.PL_CARD])
			_press(w.deal_key)
			t.check(w.deal_open and w.report_text().contains(W.tx("a_walked")) and w.report_text().contains(W.tx("s_end")), "%s：成交对照显示" % lang)
			if turn == 0:
				_press(w.back_key)
			else:
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.pressed = true
				w._handle(ev)
			t.check(w.is_closed() and opener.has_focus(), "%s 第 %d 轮：%s关窗，焦点回打开它的键" % [lang, turn + 1, "返回" if turn == 0 else "Esc "])
		t.eq(P.run_route("soil", P.USE, {"cards": [T.S3]}).to_dict(), orig0, "%s：关窗后原演练照旧" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func _all_keys(w: P07TrialSoilWindow) -> Array:
	var keys: Array = w.plan_keys.values() + w.piece_keys.values() + w.trade_keys.values()
	keys.append_array([w.soil_key, w.keep_key, w.drop_key, w.pick_key, w.sell_key, w.cancel_key, w.resend_key, w.try_key, w.deal_key])
	return keys


static func frame_soil_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T38 · 花匠借地演练窗：方案、背包、交易、借地类、试一试、对照和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialSoilWindow.open(host)
	var keys := _all_keys(w)
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_soil_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T38 · 花匠借地演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（两笔交易、预览、开提示、开对照）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialSoilWindow.open(host)
			_press(w.try_key)
			_two(w, true)
			_chip(w, "cabbage@shop")
			_press(w.hint_key)
			_press(w.deal_key)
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
