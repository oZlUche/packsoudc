## P07-T29 appraiser window (program-driven, zh and en): opens on chapter 1 with 08P4, three checks left, the original
## 10 %, not looked; piece chips (two swords of one name told by their ids), slot chips and the cost before a confirm
## (no result); the card's rows through the real keys and the verdict crossing the cut, the counted pieces and the real
## fall; the kite's slot 0 refused with nothing spent; cancel spends nothing; a resend and an older chapter's confirm
## count nothing; next chapter restores the checks and turns old slots into looks again; A2 samples are compared only;
## step back, retry and sample switches replay from the start; two hint levels; keyboard focus; Back / Esc return focus;
## every key takes the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window, the left
## column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_searchrisk.gd")
const W := preload("res://ui/game/p07_trial_searchrisk_window.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")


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


static func _checks(w: P07TrialSearchriskWindow, steps: Array) -> void:
	for st in steps:
		_press(w.piece_keys[String(st[0])])
		for s in st[1]:
			_press(w.slot_keys[int(s)])
		_press(w.confirm_key)


static func frame_searchrisk_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T29 · 鉴宝师三次预查降搜索遇敌率演练窗（中、英）：开窗第 1 章、08P4、剩 3 次、原样 10%、未看风险；装备与槽位键，确认前只给花费；卡面各行按真实键执行，按 p4_cut、计件与真实降幅交叉判题；鸢盾 0 号槽被拒不扣次；取消不扣；重发与上一章确认不重复计；换章恢复次数、旧槽变再看；A2 样本只对照；退一步、重开、换样本从头重放；两级提示；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialSearchriskWindow.open(host)
		var r := w.result()
		t.check(w != null and w.visible and int(r["ch"]) == 1 and int(r["left"]) == 3 and r["held"] == ["08P4"] and w.piece_keys.size() == 3,
			"%s：开窗第 1 章、剩 3 次、持 08P4、三件装备" % lang)
		t.check(w.report_text().contains(W.tx("r_risk_o") % ["1", "10%"]) and w.report_text().contains(W.tx("r_unlooked"))
			and w.report_text().contains(W.tx("r_empty")), "%s：原样 10%%，还没看风险、没有动作" % lang)
		var la := (w.piece_keys["sw_a"] as Button).text
		var lb := (w.piece_keys["sw_b"] as Button).text
		t.check(la != lb and la.contains("1") and lb.contains("2"), "%s：两把同名剑按编号区分" % lang)
		_press(w.piece_keys["sw_a"])
		_press(w.slot_keys[0])
		t.check(w.focused() == w.slot_keys[0] and w.list_text().contains(W.tx("pv_cost") % "1") and int(w.result()["left"]) == 3
			and not w.report_text().contains(W.tx("r_risk_m") % ["1", "10%"]), "%s：选 A 0 号槽：只给花费，不给结果" % lang)
		_press(w.cancel_key)
		t.check(String(w.trial["key"]) == "" and int(w.result()["left"]) == 3 and (w.trial["acts"] as Array).is_empty(), "%s：取消不扣次" % lang)
		_checks(w, [["kite", [0]]])
		t.check(w.message == W.reason(R.X_SLOT_EMPTY) and int(w.result()["left"]) == 3 and (w.trial["acts"] as Array).is_empty(),
			"%s：鸢盾 0 号槽被拒，不扣次" % lang)
		_press(w.cancel_key)
		_checks(w, T.ROUTES["a0_b0_b1"])
		_press(w.look_key)
		r = w.result()
		t.check(float(r["risk"]["now"]) == 8.0 and int(r["left"]) == 0 and w.report_text().contains(W.tx("r_risk_m") % ["1", "8%"]), "%s：A 0、B 0、B 1：8%%，次数用完" % lang)
		_press(w.try_key)
		t.check(w.report_text().contains(W.tx("g_fall") % ["2", "1"]), "%s：试一试：只降 2 个百分点，差 1" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_short") % ["1", "0"]), "%s：提示一：差 1 个百分点、剩 0 次" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_piece") % "3") and w.hint_key.disabled, "%s：提示二：按件计" % lang)
		_checks(w, [["sw_a", [0]]])
		t.check(int(w.result()["left"]) == 0 and int(w.result()["risk"]["cut"]) == 2 and (w.trial["acts"] as Array).size() == 4, "%s：次数用完后再看 A 0 仍可，不多计" % lang)
		_press(w.retry_key)
		t.check((w.trial["acts"] as Array).is_empty() and int(w.trial["hint"]) == 0 and w.trial["goal"], "%s：重开：从头开始，不带旧提示，目标还开着" % lang)
		_checks(w, T.ROUTES["a0_b1_k1"])
		t.check(w.focused() == w.look_key and w.report_text().contains(W.tx("g_look")), "%s：确认后焦点到看风险，未看前还差看风险" % lang)
		_press(w.look_key)
		r = w.result()
		t.check(r["state"] == T.ST_MET and w.report_text().contains(W.tx("r_fall") % ["3", "30%"]) and w.report_text().contains(W.tx("v_met")),
			"%s：A 0、B 1、鸢盾 1：7%%，降 3 个百分点（30%%），达成" % lang)
		_press(w.k_keys[2])
		t.check(not w.trial["looked"] and w.focused() == w.k_keys[2], "%s：换搜索序号要重新看" % lang)
		_press(w.look_key)
		t.check(w.report_text().contains(W.tx("r_risk_m") % ["3", "47%"]) and w.result()["state"] == T.ST_MET, "%s：第 3 次搜索 50%% → 47%%，仍达成" % lang)
		_press(w.resend_key)
		t.check(w.message == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 3, "%s：同一次确认再发：不重复计" % lang)
		_press(w.chapter_key)
		r = w.result()
		t.check(int(r["ch"]) == 2 and int(r["left"]) == 3 and int(r["risk"]["cut"]) == 0, "%s：进入第 2 章：恢复 3 次、行家减幅清零" % lang)
		_press(w.resend_key)
		t.check(w.message == W.reason(T.W_OLD) and (w.trial["acts"] as Array).size() == 4, "%s：上一章的确认在新章不认" % lang)
		_press(w.piece_keys["sw_a"])
		_press(w.slot_keys[0])
		t.check(w.list_text().contains(W.tx("pv_again")), "%s：旧槽在新章是再看" % lang)
		_press(w.undo_key)
		t.check(int(w.result()["ch"]) == 1 and w.result()["state"] == T.ST_MET, "%s：退一步回到第 1 章达成" % lang)
		_press(w.sample_keys[T.SM_BOTH])
		_checks(w, [["sw_b", [0, 1]]])
		_press(w.look_key)
		t.check(w.result()["state"] == T.ST_COMPARE and int(w.result()["risk"]["cut"]) == 1 and w.report_text().contains(w.compare_line()),
			"%s：双样 + 行家：B 两槽只算一件，只对照" % lang)
		_press(w.sample_keys[T.SM_NONE])
		_checks(w, T.ROUTES["a0_b1_k1"])
		_press(w.look_key)
		t.check(float(w.result()["risk"]["now"]) == 10.0 and w.result()["state"] == T.ST_COMPARE and w.list_text().contains(W.tx("known_none") % W.W.card_name(R.P4)),
			"%s：没有行家：三件也不降" % lang)
		_press(w.sample_keys[T.SM_CARRY])
		_checks(w, [["sw_b", [1]]])
		t.check(int(w.result()["ch"]) == 2 and int(w.result()["risk"]["cut"]) == 1 and int(w.result()["left"]) == 2, "%s：上一章看过 B 0，换章后 B 1 计入" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialSearchriskWindow.open(host)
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


static func _all_keys(w: P07TrialSearchriskWindow) -> Array:
	var keys: Array = w.sample_keys.values() + w.piece_keys.values() + w.slot_keys.values() + w.k_keys.values()
	keys.append_array([w.confirm_key, w.cancel_key, w.resend_key, w.chapter_key, w.look_key, w.try_key])
	return keys


static func frame_searchrisk_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T29 · 鉴宝师三次预查演练窗：样本、装备、槽位、确认类、搜索序号、看风险、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialSearchriskWindow.open(host)
	_press(w.piece_keys["sw_b"])
	var keys := _all_keys(w)
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_searchrisk_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T29 · 鉴宝师三次预查演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（三件预查、看风险、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialSearchriskWindow.open(host)
			_press(w.try_key)
			_checks(w, [["sw_a", [0]], ["sw_b", [1]]])
			_press(w.look_key)
			_press(w.hint_key)
			_press(w.piece_keys["sw_b"])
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
