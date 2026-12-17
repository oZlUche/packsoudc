## P07-T39 gardener swap window (program-driven, zh and en): opens with 06S4, three pieces, nothing counted; n2 then a
## fresh black bean for the pear through the real keys (6, met), the brought black bean as the cost and a black bean as
## the target refused without using the chance; on to n1, the preview with the piece given, the old target and the new
## one apart, cancel keeps 12, the swap gives 9; the same swap again and an old one count nothing; two hint levels; the
## A2 comparison shows; two rounds of open and close, then the original practice still runs the same; Back / Esc
## return focus; every key takes the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the
## window, the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_graft_offer.gd")
const W := preload("res://ui/game/p07_trial_graft_offer_window.gd")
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


static func _a1(w: P07TrialGraftOfferWindow, give: int, aim: int) -> void:
	if not w.retry_key.disabled:
		_press(w.retry_key)
	_press(w.route_keys["wild"])
	if give > 0:
		_press(w.piece_keys[give])
		_press(w.piece_keys[aim])
		_press(w.graft_key)


static func frame_graft_offer_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T39 · 花匠以新换旧演练窗（中、英）：开窗持以新换旧、三件随身；n2 后新黑豆换山梨 6 盾；自带黑豆当成本、目标同种拒绝不耗机会；n1 预览三项分开，取消 12、确认 9；重发与旧号不认；两级提示；代价对照；两轮开关后原演练照旧；返回与 Esc 交回焦点；编号和随机流不动")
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
		var orig0 := P.run_route("graft", P.USE, {"cards": [T.S4]}).to_dict()
		for turn in 2:
			var w := P07TrialGraftOfferWindow.open(host)
			var r := w.result()
			t.check(w != null and w.visible and int(r["shield"]) == 0 and r["held"] == [T.S4] and w.piece_keys.size() == 3 and (w.trial["acts"] as Array).is_empty(),
				"%s 第 %d 轮：开窗持以新换旧、三件随身、从头开始" % [lang, turn + 1])
			_press(w.try_key)
			_a1(w, 1, 3)
			t.check(w.message == W.reason(R.X_NOT_HERE) and not bool(w.result()["harvest_used"]), "%s：自带黑豆当成本：拒绝，机会还在" % lang)
			_press(w.cancel_key)
			_press(w.piece_keys[4])
			_press(w.piece_keys[1])
			_press(w.graft_key)
			t.check(w.message == W.reason(R.X_SAME) and (w.result()["given"] as Array).is_empty(), "%s：目标也选黑豆：拒绝" % lang)
			_press(w.cancel_key)
			_press(w.piece_keys[4])
			_press(w.piece_keys[3])
			_press(w.graft_key)
			t.check(w.result()["state"] == T.ST_MET and int(w.result()["shield"]) == 6 and w.report_text().contains(W.tx("v_met")) and w.focused() == w.resend_key,
				"%s：新黑豆换山梨：6 盾达成，焦点到重发" % lang)
			_press(w.resend_key)
			t.check(w.message == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 2, "%s：同一次交换再发：只回第一次" % lang)
			_press(w.route_keys["next"])
			_press(w.piece_keys[8])
			_press(w.piece_keys[2])
			var lt := w.list_text()
			t.check(lt.contains(W.tx("pv_give") % W.piece_name(w._piece(8))) and lt.contains(W.tx("pv_lapse") % W.piece_name(w._piece(3)))
				and lt.contains(W.tx("pv_aim") % W.piece_name(w._piece(2))) and lt.contains(W.tx("pv_shield") % ["12", "9"]), "%s：预览三项分开，12 → 9" % lang)
			_press(w.cancel_key)
			t.check(int(w.result()["shield"]) == 12 and int(w.result()["target"]["uid"]) == 3, "%s：取消：原状 12" % lang)
			_press(w.piece_keys[8])
			_press(w.piece_keys[2])
			_press(w.graft_key)
			t.check(int(w.result()["shield"]) == 9 and w.report_text().contains(W.tx("v_met")), "%s：确认：9 盾，A1 判定不因减盾变错" % lang)
			var cid := w.last_graft()
			_press(w.undo_key)
			w.resend(cid)
			t.check(w.message == W.reason(T.W_OLD) and int(w.result()["shield"]) == 12, "%s：退一步后旧交换：不认" % lang)
			_a1(w, 0, 0)
			_press(w.hint_key)
			t.check(w.report_text().contains(W.tx("h_pear")), "%s：一级提示：缺山梨" % lang)
			_press(w.hint_key)
			t.check(w.report_text().contains(W.tx("h_give")) and not w.can_hint(), "%s：二级提示：能交出的范围" % lang)
			_press(w.cost_key)
			t.check(w.cost_open and w.report_text().contains(W.tx("a_again")) and w.report_text().contains(W.tx("s_end")), "%s：代价对照显示" % lang)
			if turn == 0:
				_press(w.back_key)
			else:
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.pressed = true
				w._handle(ev)
			t.check(w.is_closed() and opener.has_focus(), "%s 第 %d 轮：关窗，焦点回打开它的键" % [lang, turn + 1])
		t.eq(P.run_route("graft", P.USE, {"cards": [T.S4]}).to_dict(), orig0, "%s：关窗后原演练照旧" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func _all_keys(w: P07TrialGraftOfferWindow) -> Array:
	var keys: Array = w.piece_keys.values() + w.route_keys.values()
	keys.append_array([w.graft_key, w.cancel_key, w.resend_key, w.try_key, w.cost_key])
	return keys


static func frame_graft_offer_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T39 · 花匠以新换旧演练窗：路线、背包、交换类、试一试、对照和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialGraftOfferWindow.open(host)
	var keys := _all_keys(w)
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_graft_offer_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T39 · 花匠以新换旧演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（去 n1、预览、开提示、开对照）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialGraftOfferWindow.open(host)
			_press(w.try_key)
			_a1(w, 4, 3)
			_press(w.route_keys["next"])
			_press(w.piece_keys[8])
			_press(w.piece_keys[2])
			_press(w.hint_key)
			_press(w.cost_key)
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
