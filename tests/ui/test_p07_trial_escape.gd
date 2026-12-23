## P07-T18 Andreus window (program-driven, zh and en): probe keys before the first act only, loot keys steal into
## picking with an estimate, Tidy back, the plain way against the chosen one, goal, the quote (ask / cancel) rolls
## nothing, confirm rolls once and is listed apart, send again / read back never roll again, drop, face again, the
## boundary keys, samples and seeds, undo, retry, two hint levels, keyboard focus following the acts, Back / Esc returns
## focus; every key takes the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window,
## the left column is not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_escape.gd")
const TRY := preload("res://core/run/faith/p07_escape_odds_try.gd")
const W := preload("res://ui/game/p07_trial_escape_window.gd")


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


static func _two(w: P07TrialEscapeWindow, keys: Array) -> void:
	for k in keys:
		_press(w.loot_keys[String(k)])
		_press(w.take_key)


static func frame_escape_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T18 · 安德烈乌斯脱身演练窗（中、英）：探头只在第一手前；偷进选物只预计、整理回页按实际；原样对照；试一试才判；报价取消不掷；确认只掷一次另列；重发与读回不重掷；丢件；再次接敌；边界键；换样本与种子；撤销、重试、两级提示；焦点跟着动作；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialEscapeWindow.open(host)
		t.check(w != null and w.visible and w.loot_keys.size() == 4 and w.take_key.disabled and not (w.probe_keys["1"] as Button).disabled,
			"%s：开窗四件东西、整理键灰、可探头" % lang)
		t.check(w.report_text().contains(W.tx("r_plain") % ["60", "2", "42"]), "%s：右栏写原样 60%%" % lang)
		_press(w.loot_keys[T.SALVE])
		t.check(w.result()["state"] == T.ST_PICKING and w.report_text().contains(W.tx("r_pct_est") % "75") and (w.probe_keys["1"] as Button).disabled,
			"%s：偷进选物：只预计 75，探头键灰" % lang)
		_press(w.take_key)
		_press(w.loot_keys[T.BANDAGE])
		_press(w.take_key)
		t.check(int(w.result()["pct"]) == 60 and not w.report_text().contains(w.verdict_line()), "%s：两件不探 60；目标收着时不判" % lang)
		_press(w.try_key)
		t.check(w.report_text().contains(W.tx("g_pct") % ["60", "10"]) and not w.hint_key.disabled, "%s：试一试后写少 10" % lang)
		_press(w.retry_key)
		_press(w.probe_keys["1"])
		t.check(w.list_text().contains(W.tx("probe_paid") % ["1", "1"]) and (w.probe_keys["2"] as Button).disabled and int(w.result()["left"]) == 3,
			"%s：探头 1：额外时间 1，不扣共享次数，不能再探" % lang)
		_two(w, [T.SALVE, T.BANDAGE])
		t.check(w.result()["state"] == T.ST_MET and w.report_text().contains(w.verdict_line()) and w.hint_key.disabled, "%s：先探 1 两件：70，达成" % lang)
		_press(w.ask_key)
		t.check(bool(w.trial["asking"]) and w.list_text().contains(W.tx("ask") % "70") and w.focused() == w.confirm_key, "%s：报价 70，焦点在确认上" % lang)
		_press(w.cancel_key)
		t.check(not bool(w.trial["asking"]) and (w.result()["try"] as Dictionary).is_empty(), "%s：取消：没掷" % lang)
		_press(w.seed_keys["s70"])
		_press(w.probe_keys["1"])
		_two(w, [T.SALVE, T.BANDAGE])
		_press(w.ask_key)
		_press(w.confirm_key)
		var r := w.result()
		t.check(int(r["try"]["roll"]) == 70 and not bool(r["try"]["ok"]) and r["state"] == T.ST_MET and w.report_text().contains(w.try_line()),
			"%s：首掷 70：没脱身另列，方案仍达成" % lang)
		_press(w.resend_key)
		_press(w.read_key)
		t.check(int(w.result()["try"]["roll"]) == 70 and int(T.copy_of(w.trial).try_state["ver"]) == 1, "%s：再发、读回都不重掷" % lang)
		_press(w.seed_keys["s69"])
		_press(w.probe_keys["1"])
		_two(w, [T.SALVE, T.BANDAGE])
		_press(w.ask_key)
		_press(w.confirm_key)
		t.check(bool(w.result()["try"]["ok"]) and String(w.result()["stage"]) == "escaped", "%s：首掷 69：脱身，同一方案另一去向" % lang)
		_press(w.more_keys["face"])
		_two(w, [T.SWORD_A])
		t.check(int(w.result()["enc"]) == 2 and int(w.result()["cells"]) == 3 and int(w.result()["weight"]) == 51 and w.report_text().contains(W.tx("r_old")),
			"%s：再次接敌：只算新偷的 3 格，旧物照算重量" % lang)
		_press(w.drop_keys[T.SALVE])
		t.check(int(w.result()["weight"]) == 50 and int(w.result()["cells"]) == 3, "%s：丢旧物只减重量" % lang)
		_press(w.undo_key)
		_press(w.undo_key)
		_press(w.undo_key)
		t.check(int(w.result()["cells"]) == 0 and String(w.result()["stage"]) == "page", "%s：撤销三步（丢、拿、偷）回到刚接敌" % lang)
		_press(w.sample_keys[T.S_W58])
		_press(w.probe_keys["1"])
		_two(w, [T.SALVE, T.BANDAGE])
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_pct") % ["60", "70"]), "%s：构造重 58：60，提示一" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_probe") % "10") and w.hint_key.disabled, "%s：提示二：格与负重分开讲" % lang)
		_press(w.retry_key)
		_press(w.more_keys["miss"])
		_press(w.ask_key)
		t.check(w.confirm_key.disabled and w.list_text().contains(W.reason(TRY.X_FORCED)), "%s：失手后不能试" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialEscapeWindow.open(host)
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


static func frame_escape_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T18 · 安德烈乌斯脱身演练窗：样本、种子、探头、东西、整理、丢掉、边界、报价、确认 / 取消、再发 / 读回、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialEscapeWindow.open(host)
	_two(w, [T.SALVE, T.BANDAGE])
	_press(w.ask_key)
	var keys: Array = w.sample_keys.values() + w.seed_keys.values() + w.probe_keys.values() + w.loot_keys.values() + w.drop_keys.values() \
		+ w.more_keys.values() + [w.take_key, w.ask_key, w.confirm_key, w.cancel_key, w.try_key]
	_press(w.confirm_key)
	keys.append_array([w.resend_key, w.read_key])
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_escape_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T18 · 安德烈乌斯脱身演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（报价中、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialEscapeWindow.open(host)
			_press(w.try_key)
			_two(w, [T.SALVE, T.BANDAGE])
			_press(w.hint_key)
			_press(w.ask_key)
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.take_key, w.ask_key, w.confirm_key, w.cancel_key, w.try_key])
			keys.append_array(w.sample_keys.values() + w.seed_keys.values() + w.probe_keys.values() + w.drop_keys.values() + w.more_keys.values())
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in w.controls.get_children():
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var left := w._list.get_parent() as Control
			t.check(left.get_global_rect().end.x <= (w._right.get_parent() as Control).get_global_rect().position.x + 0.5, "%s：左栏没被撑宽、不压右栏" % tag)
			for k in keys.slice(w.controls.get_child_count()) + w.loot_keys.values():
				t.check((k as Control).get_global_rect().end.x <= left.get_global_rect().end.x + 0.5, "%s：「%s」不出左栏" % [tag, (k as Button).text])
			w.close_window()
			host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
