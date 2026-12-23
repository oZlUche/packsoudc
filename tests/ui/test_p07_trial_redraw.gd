## P07-T31 appraiser window (program-driven, zh and en): opens with 08S3, the appraisal unused, four pieces (three swords
## of one name told apart by ids, the chain mail); the keys follow the appraisal's state (appraise; take or keep; after
## a refusal: this piece instead or end); a preview shows the draw's size only; the ways through the real keys and the
## verdict from the record and the final pieces; switching to the same piece or the mail is refused; a resend and an
## older copy's callback change nothing; read back keeps the choice, a chapter change closes it; A2 samples are compared
## only; step back, retry and sample switches; two hint levels; keyboard focus; Back / Esc return focus; every key takes
## the keyboard; zh/en x small/medium/large: keys keep their text and stay inside the window, the left column is not
## widened over the report.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T := preload("res://core/run/faith/p07_trial_redraw.gd")
const W := preload("res://ui/game/p07_trial_redraw_window.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")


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


static func _pick(w: P07TrialRedrawWindow, key: String, slot: int) -> void:
	_press(w.piece_keys[key])
	_press(w.slot_keys[slot])


static func frame_redraw_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T31 · 鉴宝师放弃初选换另一件演练窗（中、英）：开窗持另看一件、鉴定未用、四件装备；按状态给键；预览只给抽取规模；真实键走完换丙并按记录与最终身份判题；同件、链甲被拒；重发与旧副本回调不改状态；读回保留选择、换章关闭；A2 样本只对照；退一步、重开、换样本；两级提示；返回与 Esc 交回焦点；编号和随机流不动")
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
		var w := P07TrialRedrawWindow.open(host)
		var r := w.result()
		t.check(w != null and w.visible and r["held"] == ["08S3"] and not bool(r["left"]["used"]) and w.piece_keys.size() == 4
			and w.act_keys.has("appraise") and w.act_keys["appraise"].disabled, "%s：开窗持另看一件、鉴定未用、四件、未选不能鉴定" % lang)
		var names: Array = []
		for k in ["sw_a", "sw_b", "sw_c"]:
			names.append((w.piece_keys[k] as Button).text)
		t.check(names[0] != names[1] and names[1] != names[2] and names[0] != names[2], "%s：三把同名剑按编号区分" % lang)
		t.check(w.report_text().contains(W.tx("r_orig")) and w.report_text().contains(W.tx("r_empty")), "%s：原样栏在，还没有动作" % lang)
		_pick(w, "sw_a", 0)
		t.check(w.focused() == w.slot_keys[0] and not w.act_keys["appraise"].disabled and w.result()["state_a"] == A.ST_IDLE, "%s：选甲 0：只给规模，不提交" % lang)
		_press(w.act_keys["appraise"])
		r = w.result()
		t.check(r["state_a"] == A.ST_SHOWN and w.act_keys.has("take0") and w.act_keys.has("keep") and w.focused() == w.act_keys["take0"]
			and bool(r["left"]["used"]), "%s：甲 0 揭晓：采用或保留原条，鉴定已用" % lang)
		t.check(not w.act_keys.has("other"), "%s：未拒就不给换件键" % lang)
		_press(w.act_keys["keep"])
		r = w.result()
		t.check(r["state_a"] == A.ST_REFUSED and w.list_text().contains(W.tx("refused_note")) and bool(r["left"]["other"]), "%s：拒绝后说明只能再看一件、初选作废" % lang)
		_press(w.try_key)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_give")), "%s：提示一：停在拒绝之后" % lang)
		_press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_id")) and w.hint_key.disabled, "%s：提示二：另一件看编号" % lang)
		_pick(w, "sw_a", 0)
		_press(w.act_keys["other"])
		t.check(w.message == W.reason(A.X_SAME) and w.result()["state_a"] == A.ST_REFUSED, "%s：换甲自己被拒" % lang)
		_pick(w, "mail", 0)
		_press(w.act_keys["other"])
		t.check(w.message == W.reason(A.X_TRUNK), "%s：换链甲被拒（放不进皮箱）" % lang)
		_pick(w, "sw_c", 0)
		t.check(w.list_text().contains(W.tx("pv_other") % "3") and w.result()["state_a"] == A.ST_REFUSED, "%s：丙 0 预览只给规模" % lang)
		_press(w.move_keys["save"])
		t.check(w.result()["state_a"] == A.ST_REFUSED and bool(w.result()["left"]["other"]), "%s：读回后选择照旧" % lang)
		_pick(w, "sw_c", 0)
		_press(w.act_keys["other"])
		r = w.result()
		t.check(r["state_a"] == A.ST_SHOWN and int(r["record"]["round"]) == 2 and r["record"]["gave_up"] == r["record"]["first"]["drawn"]
			and (r["changed"] as Array).is_empty(), "%s：换丙 0：初选全部作废，甲没变" % lang)
		_press(w.move_keys["resend"])
		t.check(w.message == W.reason(T.W_REPLAY) and (w.trial["acts"] as Array).size() == 4, "%s：换件后重发不再记" % lang)
		_press(w.act_keys["take0"])
		r = w.result()
		t.check(r["state"] == T.ST_MET and r["changed"][0]["key"] == "sw_c" and w.report_text().contains(W.tx("v_met")), "%s：采用丙的新结果：达成" % lang)
		_press(w.undo_key)
		_press(w.act_keys["keep"])
		t.check(w.result()["state_a"] == A.ST_DONE and not w.act_keys.has("take0") and w.result()["gaps"] == [T.G_TAKE], "%s：二次拒绝就结束，不能取回" % lang)
		_press(w.retry_key)
		t.check((w.trial["acts"] as Array).is_empty() and int(w.trial["gen"]) == 2 and w.trial["goal"], "%s：重开：新副本，目标还开着" % lang)
		_press(w.move_keys["stale"])
		t.check(w.message == W.reason(T.W_STALE) and (w.trial["acts"] as Array).is_empty(), "%s：旧副本回调被拒" % lang)
		_pick(w, "sw_a", 0)
		_press(w.act_keys["appraise"])
		_press(w.act_keys["keep"])
		_press(w.move_keys["chapter"])
		t.check(int(w.result()["ch"]) == 2 and w.result()["state_a"] == A.ST_DONE and not w.act_keys.has("other"), "%s：换章关闭拒绝，不再给资格" % lang)
		_press(w.sample_keys[T.SM_FULL])
		_pick(w, "sw_a", 0)
		_press(w.act_keys["appraise"])
		t.check(w.act_keys.has("take1") and w.list_text().contains(W.tx("known_full") % [W.W.card_name("08S1"), W.W.card_name("08S2"), W.W.card_name("08S3")]),
			"%s：三张都有：并排两条" % lang)
		_press(w.act_keys["keep"])
		_pick(w, "sw_c", 0)
		_press(w.act_keys["other"])
		t.check(w.result()["state"] == T.ST_COMPARE and not w.act_keys.has("take1") and (w.result()["record"]["gave_up"] as Array).size() == 2,
			"%s：放弃两条也只得一条，只对照" % lang)
		_press(w.sample_keys[T.SM_NO_S3])
		_pick(w, "sw_a", 0)
		_press(w.act_keys["appraise"])
		_press(w.act_keys["keep"])
		t.check(w.result()["state_a"] == A.ST_DONE and not w.act_keys.has("other"), "%s：没有另看一件：拒绝即结束" % lang)
		_press(w.sample_keys[T.SM_ALONE])
		_pick(w, "sw_a", 0)
		_press(w.act_keys["appraise"])
		_press(w.act_keys["keep"])
		t.check((w.result()["others"] as Array).is_empty() and not bool(w.result()["left"]["other"]), "%s：没有第二件合格" % lang)
		_press(w.back_key)
		t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点回打开它的键" % lang)
		var w2 := P07TrialRedrawWindow.open(host)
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


static func _all_keys(w: P07TrialRedrawWindow) -> Array:
	var keys: Array = w.sample_keys.values() + w.piece_keys.values() + w.slot_keys.values() + w.act_keys.values() + w.move_keys.values()
	keys.append(w.try_key)
	return keys


static func frame_redraw_keys(t: TestCase, root: Window) -> void:
	t.begin("P07-T31 · 鉴宝师换另一件演练窗：样本、装备、槽位、鉴定类、读回换章、试一试和底部各键都能拿键盘焦点")
	var host := _host(root)
	var w := P07TrialRedrawWindow.open(host)
	_pick(w, "sw_a", 0)
	_press(w.act_keys["appraise"])
	_press(w.act_keys["keep"])
	_pick(w, "sw_c", 0)
	var keys := _all_keys(w)
	for c in w.controls.get_children():
		keys.append(c)
	for k in keys:
		t.check(is_instance_valid(k) and (k as Control).focus_mode == Control.FOCUS_ALL, "「%s」能拿键盘焦点" % ((k as Button).text if is_instance_valid(k) else "?"))
	w.close_window()
	host.queue_free()


static func frame_redraw_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T31 · 鉴宝师换另一件演练窗中英 × 小中大：各键不截字、都在窗口里、左栏不压右栏（三张都有、并排两条、开提示）")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var host := _host(root)
			var w := P07TrialRedrawWindow.open(host, T.SM_FULL)
			_press(w.try_key)
			_pick(w, "sw_a", 0)
			_press(w.act_keys["appraise"])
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
