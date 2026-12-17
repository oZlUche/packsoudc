## P07-T15 Brutus window (program-driven, zh and en): road keys walk, quotes move nothing, a pickup and the fight,
## a preview before the fight, goal, the original way against the chosen one, refusals shown with their reason and
## nothing spent, samples (D 20 / 22, A2), 03S2 arm / cancel, undo, retry, two hint levels, keyboard focus following
## the road, Back / Esc returns focus; every key takes the keyboard; zh/en x small/medium/large: keys keep their text
## and stay inside the window, the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_brutus.gd")
const ROAD := preload("res://core/run/faith/p07_trial_brutus_road.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const W := preload("res://ui/game/p07_trial_brutus_window.gd")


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


static func _walk(w: P07TrialBrutusWindow, ids: Array) -> void:
	for id in ids:
		(w.node_keys[int(id)] as Button).pressed.emit()


static func frame_brutus_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T15 · 布鲁图斯轻装演练窗（中、英）：点相邻点走、报价不动；取货与开战；开战前只预览；原样对照；试一试才判；拒绝写原因不扣；样本切换；疾走准备与取消；撤销、重试、两级提示；焦点跟着路走；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialBrutusWindow.open(host)
		t.check(w != null and w.visible and w.node_keys.size() == 5 and w.fight_key.disabled and (w.node_keys[2] as Button).disabled and not (w.node_keys[1] as Button).disabled,
			"%s：开窗在起点，只有 A 可走，开战键灰" % lang)
		t.check(w.report_text().contains(W.tx("r_orig") % ["4", "16", "1"]), "%s：右栏写原样：耗时 4、盾 16、存次 1" % lang)
		_walk(w, [1, 2, 3])
		t.check(int(w.result()["stored"]) == 1 and w.list_text().contains(W.tx("here") % ["C", "31", "64", W.tx("light"), "1", "0", "0"]), "%s：走到 C：存次 1、31/64 低于半载" % lang)
		(w.pick_keys["c_crate"] as Button).pressed.emit()
		t.check(w.result()["state"] == T.ST_PREVIEW and w.report_text().contains(W.tx("r_preview") % ["52", "64", "16"]), "%s：在 C 取货：只预览盾 16" % lang)
		t.check(w.list_text().contains(W.p2_text(R.P_NOT_LIGHT)), "%s：去 D 的报价写不轻装、存次留着" % lang)
		_walk(w, [4])
		w.fight_key.pressed.emit()
		var r := w.result()
		t.check(r["state"] == T.ST_NOT_YET and int(r["time"]) == 4 and not w.report_text().contains(w.verdict_line()), "%s：原样开战：超时；目标收着时不判" % lang)
		w.try_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("g_time") % ["4", "3"]) and not w.hint_key.disabled, "%s：试一试后写超时" % lang)
		t.check(w.node_keys.values().all(func(k): return (k as Button).disabled) and w.fight_key.disabled, "%s：开战后路和开战键都灰" % lang)
		w.retry_key.pressed.emit()
		_walk(w, [1, 2, 3, 4])
		(w.pick_keys["d_crate"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.result()["state"] == T.ST_MET and w.report_text().contains(W.tx("v_met") % ["3", "16"]) and w.hint_key.disabled, "%s：在 D 取货：耗时 3、盾 16，达成，提示键灰" % lang)
		w.retry_key.pressed.emit()
		_walk(w, [1, 2, 3])
		(w.pick_keys["c_crate"] as Button).pressed.emit()
		_walk(w, [4])
		w.take("d_crate")
		t.check(w.message == W.reason(T.W_ONE_ONLY) and int(w.result()["weight"]) == 52 and w.list_text().contains(W.reason(T.W_ONE_ONLY)), "%s：再取 D：拒绝写原因，不加重" % lang)
		w.fight_key.pressed.emit()
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_diff") % ["4", "16", "4", "16"]) and not w.report_text().contains(W.tx("h_rule")), "%s：提示一：和原样比、缺哪项" % lang)
		w.hint_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("h_rule")) and w.hint_key.disabled and int(w.trial["hint"]) == 2, "%s：提示二：步费看出发、盾看开战" % lang)
		w.undo_key.pressed.emit()
		w.undo_key.pressed.emit()
		t.check(int(w.snapshot()["here"]) == 3 and int(w.result()["weight"]) == 52, "%s：撤销两步回到 C、货还在身上" % lang)
		(w.sample_keys[ROAD.S_D20] as Button).pressed.emit()
		t.check(String(w.trial["sample"]) == ROAD.S_D20 and (w.trial["acts"] as Array).is_empty(), "%s：换样本从头" % lang)
		_walk(w, [1, 2, 3, 4])
		(w.pick_keys["d_crate"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(int(w.result()["shield"]) == 8 and w.report_text().contains(W.tx("g_shield") % ["8", "16"]), "%s：D 货 20：51/64 只得 8 盾" % lang)
		(w.sample_keys[ROAD.S_DASH] as Button).pressed.emit()
		_walk(w, [1, 2, 3])
		w.dash_key.pressed.emit()
		t.check(bool(w.trial["dash"]) and w.list_text().contains(W.tx("armed") % "3") and w.dash_key.text == W.tx("k_disarm") and w.focused() == w.dash_key, "%s：准备疾走：写付 3 金，键变取消、焦点在它上" % lang)
		w.dash_key.pressed.emit()
		t.check(not bool(w.trial["dash"]) and int(w.result()["gold"]) == 3, "%s：取消疾走不扣钱" % lang)
		w.dash_key.pressed.emit()
		_walk(w, [4])
		t.check(int(w.result()["gold"]) == 0 and int(w.result()["stored"]) == 1, "%s：疾走过长路：扣 3 金，存次留着" % lang)
		(w.sample_keys[ROAD.S_POOR] as Button).pressed.emit()
		_walk(w, [1, 2, 3])
		w.dash_key.pressed.emit()
		_walk(w, [4])
		t.check(w.message == W.reason(R.W_NO_GOLD) and int(w.result()["gold"]) == 2 and int(w.snapshot()["here"]) == 3, "%s：2 金疾走：拒绝，不扣" % lang)
		(w.sample_keys[ROAD.S_ROAD] as Button).pressed.emit()
		_walk(w, [1])
		t.check(w.focused() == w.node_keys[1], "%s：走到 A，焦点在 A 上" % lang)
		_walk(w, [2, 3])
		(w.pick_keys["c_crate"] as Button).pressed.emit()
		t.check(w.focused() == w.node_keys[3], "%s：取货后货键没了，焦点回到 C" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialBrutusWindow.open(host)
		t.check((w2.trial["acts"] as Array).is_empty() and not w2.trial["goal"] and String(w2.trial["sample"]) == ROAD.S_ROAD, "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_brutus_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T15 · 布鲁图斯轻装演练窗：样本、路上各点、取货、疾走、开战、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialBrutusWindow.open(host, ROAD.S_DASH)
	_walk(w, [1, 2, 3])
	var keys: Array = w.sample_keys.values() + w.node_keys.values() + w.pick_keys.values() + [w.dash_key, w.fight_key, w.try_key]
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check((k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % (k as Button).text)
	w.close_window()
	host.queue_free()


static func frame_brutus_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T15 · 布鲁图斯轻装演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（疾走准备中、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialBrutusWindow.open(host, ROAD.S_DASH)
			w.try_key.pressed.emit()
			_walk(w, [1, 2, 3])
			w.dash_key.pressed.emit()
			w.hint_key.pressed.emit()
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.dash_key, w.fight_key, w.try_key])
			keys.append_array(w.sample_keys.values())
			keys.append_array(w.node_keys.values())
			keys.append_array(w.pick_keys.values())
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in w.controls.get_children():
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var left := w._list.get_parent() as Control
			t.check(left.get_global_rect().end.x <= (w._right.get_parent() as Control).get_global_rect().position.x + 0.5, "%s：左栏没被撑宽、不压右栏" % tag)
			for k in w.sample_keys.values() + w.node_keys.values() + w.pick_keys.values() + [w.dash_key, w.fight_key, w.try_key]:
				t.check((k as Control).get_global_rect().end.x <= left.get_global_rect().end.x + 0.5, "%s：「%s」不出左栏" % [tag, (k as Button).text])
			w.close_window()
			host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
