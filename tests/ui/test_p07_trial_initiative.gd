## P07-T26 Andreus window (program-driven, zh and en): the scene chips, the ambush pick (plain / rush), the guess of
## who acts first, Next / Reveal all / Send again, both columns in time order read from the receipts (the ambush cut,
## both first acts, every Wait receipt), first acts and Wait extra in their own lines, side by side, the guess never
## judged, goal, the A2 comparisons with no verdict, a resend counts once, step back replays the prefix, scene switch and
## retry rebuild the hit marks, two hint levels, keyboard focus following the acts, Back / Esc returns focus; every key
## takes the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window, the left column is
## not widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const W := preload("res://ui/game/p07_trial_initiative_window.gd")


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


static func frame_initiative_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T26 · 安德烈乌斯偷袭与抢先演练窗（中、英）：先选一套偷袭才能揭晓；先猜谁先出手、猜错不判；分步与一次揭晓一致；两栏按时间顺序写偷袭、首动和每次乘机回执；首动与乘机分栏；两栏对照；A2 场景只对照；重发只记一次；退一步重放前缀；换题、重开重建命中标记；两级提示；焦点跟着动作；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialInitiativeWindow.open(host)
		t.check(w != null and w.visible and w.step_key.disabled and w.all_key.disabled and w.list_text().contains(W.tx("need_pick")),
			"%s：开窗没选偷袭，揭晓键灰" % lang)
		t.check(w.list_text().contains(W.tx("known") % ["200", "99"]), "%s：写出固定条件" % lang)
		t.check(not w.next_step() and w.list_text().contains(W.tx("r_no_pick")), "%s：没选就揭晓被拒，写出原因" % lang)
		_press(w.pick_keys["rush"])
		t.check(w.focused() == w.pick_keys["rush"] and not w.step_key.disabled, "%s：选抢先，焦点留在选项上，可以揭晓" % lang)
		_press(w.guess_keys["foe"])
		_press(w.step_key)
		var r := w.result()
		t.check(int(r["shown"]) == 1 and w.focused() == w.step_key and w.report_text().contains(W.tx("l_raid") % ["0.0", "20", "160"])
			and (r["mine"]["waits"] as Array).is_empty(), "%s：第一步是偷袭：削 20%%、剩 160，不算自主命中" % lang)
		t.check(w.report_text().contains(W.tx("r_guess_wait") % W.tx("who_foe")), "%s：还没首动，猜的等揭晓后对照" % lang)
		for _n in 3:
			_press(w.step_key)
		r = w.result()
		var stepped: Array = r["mine"]["waits"]
		t.check(stepped == [8, 0] and w.report_text().contains(W.tx("l_hit_early") % ["0.9", "8"])
			and w.report_text().contains(W.tx("l_blow") % ["1.2", "99"]) and w.report_text().contains(W.tx("l_hit_done") % "3.0") and w.step_key.disabled,
			"%s：四步揭晓：0.9 秒命中 +8，1.2 秒敌方出手，3.0 秒再命中 +0" % lang)
		t.check(w.report_text().contains(W.tx("r_guess") % [W.tx("who_foe"), W.tx("who_me"), W.tx("wrong")]) and r["state"] == T.ST_MET, "%s：猜错照样达成" % lang)
		t.check(r["original"]["waits"] == [4, 0] and w.report_text().contains(W.tx("l_hit_late") % ["2.4", "4"]), "%s：原样栏普通偷袭：2.4 秒命中只 +4" % lang)
		t.check(w.report_text().contains(w.first_line(r["mine"])) and w.report_text().contains(w.wait_line(r["mine"]))
			and w.report_text().contains(W.tx("r_diff") % ["20", "1.5", "4"]), "%s：首动与乘机分栏，两栏对照少削 20、早 1.5 秒、多 4" % lang)
		_press(w.retry_key)
		_press(w.pick_keys["rush"])
		_press(w.all_key)
		t.check(w.result()["mine"]["waits"] == stepped and w.focused() == w.resend_key, "%s：一次揭晓与分步一致，焦点到重发" % lang)
		_press(w.try_key)
		t.check(w.report_text().contains(W.tx("v_met") % ["0.9", "1.2"]), "%s：试一试：达成" % lang)
		_press(w.pick_keys["plain"])
		t.check(w.result()["state"] == T.ST_NOT_YET and w.report_text().contains(w.verdict_line())
			and w.report_text().contains(W.tx("g_order") % "1.2"), "%s：重选普通：同样揭晓，未达成，敌方先出手" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_who") % ["1.2", "2.4"]), "%s：提示一先问谁先出手" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_rush") % ["1.5", "2.4", "0.9", "1.2"]) and w.hint_key.disabled, "%s：提示二：抢先早 1.5 秒" % lang)
		_press(w.resend_key)
		t.check(w.result()["mine"]["waits"] == [4, 0] and w.report_text().contains(W.tx("l_replay") % "4.5"), "%s：重发只回首次结果" % lang)
		_press(w.undo_key)
		_press(w.undo_key)
		t.check(int(w.result()["shown"]) == 0 and not bool(w.result()["mine"]["wait_done"]), "%s：退两步回到初态，乘机没被串用" % lang)
		_press(w.scene_keys[T.SC_MISS])
		t.check((w.trial["acts"] as Array).is_empty() and String(w.trial["pick"]) == "" and int(w.trial["hint"]) == 0, "%s：换题从头开始，不带旧提示" % lang)
		_press(w.pick_keys["rush"])
		_press(w.all_key)
		t.check(w.result()["state"] == T.ST_COMPARE and w.result()["mine"]["waits"] == [4] and w.report_text().contains(w.compare_line())
			and not w.report_text().contains(W.tx("g_order") % "1.2"), "%s：首击落空：3.0 秒再命中只 +4，只对照不判" % lang)
		_press(w.scene_keys[T.SC_TIE_ME])
		_press(w.pick_keys["rush"])
		_press(w.all_key)
		t.check(w.result()["mine"]["waits"] == [8, 0] and w.report_text().contains(W.tx("lead_tie")), "%s：同刻并列、我方先输入：+8，写同刻" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialInitiativeWindow.open(host)
		t.check((w2.trial["acts"] as Array).is_empty() and not w2.trial["goal"] and String(w2.trial["pick"]) == "", "%s：重进从头开始，目标收着" % lang)
		var ev := InputEventKey.new()
		ev.keycode = KEY_ESCAPE
		ev.pressed = true
		w2._handle(ev)
		t.check(w2.is_closed() and opener.has_focus(), "%s：Esc 关窗，焦点回去" % lang)
		t.eq([ItemInstance._next_uid, randi()], [uid0, rand0], "%s：物品编号、全局随机流没动" % lang)
		_mute(root, false)
		host.queue_free()
	UiText.lang = keep


static func frame_initiative_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T26 · 安德烈乌斯偷袭与抢先演练窗：题目、偷袭、猜测、下一步、全部揭晓、重发、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialInitiativeWindow.open(host)
	_press(w.pick_keys["rush"])
	_press(w.step_key)
	var keys: Array = w.scene_keys.values() + w.pick_keys.values() + w.guess_keys.values() + [w.step_key, w.all_key, w.resend_key, w.try_key]
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_initiative_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T26 · 安德烈乌斯偷袭与抢先演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（揭晓一步、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialInitiativeWindow.open(host)
			_press(w.try_key)
			_press(w.pick_keys["plain"])
			_press(w.guess_keys["me"])
			_press(w.step_key)
			_press(w.hint_key)
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			keys.append_array([w.step_key, w.all_key, w.resend_key, w.try_key])
			keys.append_array(w.scene_keys.values() + w.pick_keys.values() + w.guess_keys.values())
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
