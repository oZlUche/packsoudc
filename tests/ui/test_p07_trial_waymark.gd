## P07-T34 waymark window (program-driven, zh and en): opens at 0 with two changes, no waymark, five targets and the
## sample map; a pick shows the distance and the chances only; 9 needs Far Reach; a confirm from two or three edges
## gives a waymark, one from one edge none; the ways through the real keys and the verdict from step_to's receipts and
## the clock; no road from 0 to 6 is refused; a resend and an older copy's callback change nothing; read back keeps the
## walk, a chapter change lets the waymarks lapse; the Take Back sample waits for take or keep and is compared only;
## step back, retry and sample switches; two hint levels; keyboard focus; Back / Esc return focus; every key takes the
## keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window, the left column is not widened
## over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const W := preload("res://ui/game/p07_trial_waymark_window.gd")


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


static func _pick(w: P07TrialWaymarkWindow, id: int, far: bool) -> void:
	_press(w.target_keys[id])
	if bool(w.trial["far"]) != far:
		_press(w.far_key)


static func _confirm(w: P07TrialWaymarkWindow, id: int, far: bool) -> void:
	_pick(w, id, far)
	_press(w.act_keys["confirm"])


static func frame_waymark_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T34 · 占星师两枚路标演练窗（中、英）：开窗在 0 号、两次改星、无路标、五个目标和样例地图；预览只给距离与机会；9 号要远引；2/3 条边外改星给路标、1 条边不给；真实键走完按收据与时钟判题；0 到 6 无路被拒；重发与旧副本回调不改状态；读回保留、换章路标作废；悔棋样本等你定且只对照；退一步、重开、换样本；两级提示；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialWaymarkWindow.open(host)
		var r := w.result()
		t.check(w != null and w.visible and int(r["here"]) == 0 and int(r["left"]) == 2 and (r["markers"] as Array).is_empty()
			and w.target_keys.size() == 5 and w.map_view != null and w.act_keys["confirm"].disabled, "%s：开窗在 0 号、两次、无路标、五个目标、地图在" % lang)
		t.check(w.report_text().contains(W.tx("r_orig") % W.W.card_name("04P2")) and w.report_text().contains(W.tx("r_empty")), "%s：原样栏在，还没有动作" % lang)
		_pick(w, 6, false)
		t.check(w.focused() == w.target_keys[6] and not w.act_keys["confirm"].disabled and (w.result()["rows"] as Array).is_empty()
			and w.list_text().contains(W.W.chances_line(T.preview(w.trial)["chances"])), "%s：选 6 号：只给机会，不提交" % lang)
		_pick(w, 9, false)
		t.check(w.act_keys["confirm"].disabled and w.list_text().contains(W.tx("pv_why") % W.reason("needs_far")), "%s：9 号不开远引不能确认" % lang)
		_press(w.far_key)
		t.check(w.focused() == w.far_key and not w.act_keys["confirm"].disabled, "%s：开远引后 9 号可确认" % lang)
		_press(w.act_keys["cancel"])
		t.check(int(w.trial["target"]) == -1 and not bool(w.trial["far"]), "%s：取消选择不花次数" % lang)
		_confirm(w, 1, false)
		t.check((w.result()["markers"] as Array).is_empty() and int(w.result()["left"]) == 1, "%s：1 条边外改星不给路标，次数照扣" % lang)
		_press(w.undo_key)
		_confirm(w, 6, false)
		r = w.result()
		t.check((r["markers"] as Array).size() == 1 and int(r["left"]) == 1, "%s：2 条边外改 6 号得一枚路标" % lang)
		_press(w.move_keys["resend"])
		t.check(w.message == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 1 and int(w.result()["left"]) == 1, "%s：同一次确认再发不再记" % lang)
		_press(w.step_keys[T.GOAL_AT])
		t.check(w.message == W.reason("no_road") and int(w.result()["here"]) == 0, "%s：0 号直接走 6 号无路被拒" % lang)
		_press(w.try_key)
		_confirm(w, 9, true)
		_press(w.step_keys[3])
		t.check(w.focused() == w.step_keys[T.GOAL_AT] and (w.result()["walk"]["used"] as Array) == [6], "%s：第一步用掉指向 6 的路标，键盘落在走到 6 号" % lang)
		_press(w.move_keys["save"])
		r = w.result()
		t.check(int(r["here"]) == 3 and (r["markers"] as Array).size() == 1 and int(r["walk"]["time"]) == 0, "%s：读回后位置、剩下的路标照旧" % lang)
		_press(w.step_keys[T.GOAL_AT])
		r = w.result()
		t.check(r["state"] == T.ST_MET and int(r["original"]["walk"]["time"]) == 2 and w.report_text().contains(W.tx("v_met"))
			and not w.step_keys.has(T.GOAL_AT), "%s：两步到 6、两枚不同路标、用时 0：达成；原样用时 2" % lang)
		t.check(not w.hint_key.visible or w.hint_key.disabled, "%s：达成后不给提示" % lang)
		for _i in 4:     # back to "6 changed": step to 6, read back, step to 3 and the change of 9 go
			_press(w.undo_key)
		_press(w.step_keys[3])
		_press(w.step_keys[T.GOAL_AT])
		r = w.result()
		t.check(r["gaps"] == [T.G_MARKS, T.G_TIME] and w.report_text().contains(W.tx("v_not") % ((W.tx("g_marks") + ("；" if lang == "zh" else "; ") + W.tx("g_time")))),
			"%s：只用一枚：还差路标和用时" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_short") % ["6", "2", "1", "1"]), "%s：提示一：位置、步数、用时、路标" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_dist") % ["1", "6", "2", "1"]) and w.hint_key.disabled, "%s：提示二：每步离路标目标的距离" % lang)
		_press(w.retry_key)
		t.check((w.trial["acts"] as Array).is_empty() and int(w.trial["gen"]) == 2 and w.trial["goal"], "%s：重开：新副本，目标还开着" % lang)
		_press(w.move_keys["stale"])
		t.check(w.message == W.reason(T.W_STALE) and (w.trial["acts"] as Array).is_empty() and int(w.result()["here"]) == 0, "%s：旧副本回调被拒" % lang)
		_confirm(w, 6, false)
		_press(w.move_keys["chapter"])
		t.check(int(w.result()["ch"]) == 2 and (w.result()["markers"] as Array).is_empty() and int(w.result()["left"]) == 2, "%s：换章：路标作废、次数重算" % lang)
		_press(w.sample_keys[T.SM_REGRET])
		t.check(w.focused() == w.sample_keys[T.SM_REGRET] and w.list_text().contains(W.tx("known_regret") % W.W.card_name("04S3")), "%s：悔棋样本说明在" % lang)
		_confirm(w, 6, false)
		t.check(w.act_keys.has("adopt") and w.act_keys.has("keep") and w.focused() == w.act_keys["adopt"] and (w.result()["markers"] as Array).is_empty(),
			"%s：悔棋：单个结果等你定，还没有路标" % lang)
		_press(w.act_keys["keep"])
		t.check((w.result()["markers"] as Array).is_empty() and int(w.result()["left"]) == 1, "%s：保留原类型不给路标，次数照扣" % lang)
		_press(w.undo_key)
		_press(w.act_keys["adopt"])
		t.check((w.result()["markers"] as Array).size() == 1, "%s：采用新类型给路标" % lang)
		_confirm(w, 9, true)
		_press(w.act_keys["adopt"])
		_press(w.step_keys[3])
		_press(w.step_keys[T.GOAL_AT])
		t.check(w.result()["state"] == T.ST_COMPARE and w.report_text().contains(W.tx("r_compare") % ["2", "0", "2"]), "%s：悔棋样本同路只对照" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialWaymarkWindow.open(host)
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


static func _all_keys(w: P07TrialWaymarkWindow) -> Array:
	var keys: Array = w.sample_keys.values() + w.target_keys.values() + w.act_keys.values() + w.step_keys.values() + w.move_keys.values()
	keys.append(w.far_key)
	keys.append(w.try_key)
	return keys


static func frame_waymark_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T34 · 占星师路标演练窗：样本、目标、远引、确认取消、走一步、读回换章、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialWaymarkWindow.open(host)
	_confirm(w, 6, false)
	_pick(w, 9, true)
	var keys := _all_keys(w)
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_waymark_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T34 · 占星师路标演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（改 6 号、选 9 号开远引、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialWaymarkWindow.open(host)
			_press(w.try_key)
			_confirm(w, 6, false)
			_pick(w, 9, true)
			_press(w.hint_key)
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
