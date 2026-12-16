## P07-1J change-faith practice window ([P07EarthConvertWindow]), zh and en: marked as practice; the same bag on the
## left; a god key previews (what goes, what stays, the guard that stops, how many redraws), again / Cancel hides;
## Convert goes through the altar; then batch by batch (click a card to read it, Take this card); the before / after
## check; start over; faithless and the refused samples with the altar's words; back; samples, uid counter and the
## global random stream untouched.
## Fit: zh / en x small / medium / large, keys not cut and inside the window, bag, column, hint and keys apart.
extends RefCounted

const W := preload("res://ui/game/p07_earth_convert_window.gd")
const C := preload("res://core/run/faith/p07_earth_convert.gd")
const TOOL := preload("res://tools/p07/earth_convert.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.practice.close()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## The text holds this template's longest fixed piece
static func _has(text: String, key: String) -> bool:
	var best := ""
	for piece in W.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return text.contains(best)


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


## Click the card, then Take this card
static func _take(w: P07EarthConvertWindow, cid: StringName) -> void:
	(w.card_keys[cid] as Button).pressed.emit()
	w.take_key.pressed.emit()


static func frame_convert_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1J · 改信演练窗（中、英）：标明演练；同一个背包；点神预览、再点 / 取消收起；确认改信走神坛；逐批补选（点牌看牌面、选这张）；前后对照；重练；无信者与不能改的样例写神坛原话；返回；样例、编号与随机流不动")
	var keep_lang := UiText.lang
	var samples := TOOL.make_samples()
	t.eq(samples.size(), 7, "七份样例")
	var snap := TOOL.snapshot(samples)
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7171)
		var r0 := randi()
		seed(7171)
		var w: P07EarthConvertWindow = W.open(root, samples)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出演练窗" % lang)
		if w == null:
			continue
		t.eq([w._badge.text, w.tab_keys.size()], [W.tx("badge"), 7], "%s：标明「确认只改这份演练局」；七个样例键" % lang)
		t.check(w.grid.inventory == w.practice.run().board and w.grid.inventory.items().size() == 4, "%s：左边是演练局的背包，4 件" % lang)
		t.eq(w.target_keys.keys(), [&"brute"], "%s：大地局只有蛮神一个改奉键" % lang)
		t.check(w.confirm_key.disabled and w.cancel_key.disabled and w.card_keys.is_empty(), "%s：没点神之前确认、取消都灰，不摆牌" % lang)
		var text := w._report.text
		t.check(_has(text, "r_follow") and _has(text, "r_keep") and _has(text, "r_temp") and _has(text, "r_altar_used") and _has(text, "r_no_peek"),
			"%s：写跟着大地的牌、保留什么、圆盾的守护、神坛用过、改信前不显示下一批" % lang)
		(w.target_keys[&"brute"] as Button).pressed.emit()
		text = w._report.text
		t.check(w.practice.shown == &"brute" and not w.confirm_key.disabled and not w.cancel_key.disabled, "%s：点蛮神：预览，确认、取消可按" % lang)
		t.check(text.begins_with(W.tx("r_p_head") % w.god_name(&"brute")) and text.contains(W.tx("r_p_redraw") % [2, 2]) and _has(text, "r_p_stop") and _has(text, "r_p_once"),
			"%s：预览写在最前：拿掉、保留、停掉守护、补选 2 + 2、一局一次" % lang)
		t.eq(w.practice.level().draws, 0, "%s：预览不抽牌" % lang)
		(w.target_keys[&"brute"] as Button).pressed.emit()
		t.check(w.practice.shown == &"" and w.confirm_key.disabled, "%s：再点一次收起" % lang)
		(w.target_keys[&"brute"] as Button).pressed.emit()
		w.cancel_key.pressed.emit()
		t.check(w.practice.shown == &"" and w.flash == W.tx("f_cancel") and w.practice.faith() == &"earth", "%s：取消：什么也没改" % lang)
		(w.target_keys[&"brute"] as Button).pressed.emit()
		w.confirm_key.pressed.emit()
		t.check(w.practice.faith() == &"brute" and w.flash == UiText.t("altar.converted") % w.god_name(&"brute"), "%s：确认改信：神坛那句「改奉蛮神」" % lang)
		t.check(not w._actions.visible and not w._targets.visible and w.card_keys.size() == 3, "%s：改完收起改奉与确认，摆出第一批补选" % lang)
		t.eq(w.confirm_convert(&"brute")["reason"], UiText.t("altar.convert_used"), "%s：再确认：神坛原话拒绝" % lang)
		t.eq(w.flash, UiText.t("altar.convert_used"), "%s：提示就是那句原话" % lang)
		var first: StringName = w.card_keys.keys()[0]
		(w.card_keys[first] as Button).pressed.emit()
		t.check(w._report.text.contains(w.card_text(first)) and not w.take_key.disabled, "%s：点牌：写牌面，「选这张」可按" % lang)
		t.check(w._report.text.contains(W.tx("r_d_progress") % [0, 2, 0, 2]) and _has(w._report.text, "k_repick_qual"), "%s：补选进度 0/2、0/2，这一批是补选质变" % lang)
		w.take_key.pressed.emit()
		t.check(w.flash == W.tx("f_picked") % w.card_name(first) and w.practice.picks == ([first] as Array[StringName]), "%s：选了第一张" % lang)
		while not w.practice.finished() and w.card_keys.size() > 0:
			_take(w, w.card_keys.keys()[0])
		text = w._report.text
		t.check(w.practice.finished() and _has(text, "r_f_head") and text.contains(W.tx("r_f_bag") % [4, w._items_text(w.practice.final_report()["items_kept"])]),
			"%s：补完：写前后对照，原来的 4 件都在" % lang)
		t.check(_has(text, "r_f_stopped") and _has(text, "r_f_new_none") and _has(text, "r_f_altar") and text.contains(W.tx("r_f_once") % UiText.t("altar.convert_used")),
			"%s：守护已停、没有多给也没重发、神坛状态一样、不能改回" % lang)
		t.eq(w._hint.text, W.tx("h_done") if w.flash == "" else w.flash, "%s：左下提示跟着最后一步" % lang)
		w.retry_key.pressed.emit()
		t.check(w.practice.faith() == &"earth" and w.practice.converted_to == &"" and w._targets.visible and w.flash == W.tx("f_retry"), "%s：重练：回到大地、没改信" % lang)
		w.tab_keys[1].pressed.emit()
		t.check(w.at == 1 and w.practice.faith() == &"brute" and _has(w._report.text, "r_on_display") and w.card_keys.is_empty(), "%s：换到蛮神局：写正摆着的三张，不摆选牌键" % lang)
		w.tab_keys[2].pressed.emit()
		text = w._report.text
		t.check(w.target_keys.values().all(func(k: Button) -> bool: return k.disabled) and not w._actions.visible, "%s：无信者：改奉键灰、没有确认" % lang)
		t.check(text.contains(W.tx("r_fl_why") % UiText.t("altar.no_faith")) and _has(text, "k_generic") and w.card_keys.size() == 3, "%s：写神坛原话；质变位改出三张通用牌" % lang)
		_take(w, w.card_keys.keys()[0])
		t.check(w.practice.level().pending() == 0 and _has(w._report.text, "k_none"), "%s：选了一张通用牌，不欠了" % lang)
		for i in [3, 4, 5, 6]:
			w.tab_keys[i].pressed.emit()
			t.check(w._report.text.begins_with(W.tx("r_refused") % w.practice.refusal()) and w.practice.refusal() != "" and not w._actions.visible,
				"%s：%s：写「不能改信」和神坛原话" % [lang, W.tx("t_" + String(samples[i]["key"]))])
		w.back_key.pressed.emit()
		t.check(w.is_closed() and w.is_queued_for_deletion() and w.practice.is_closed(), "%s：返回：窗口和演练都丢掉" % lang)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
		_close(w)
	t.eq(TOOL.snapshot(samples), snap, "样例局不动")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	_mute(root, false)
	UiText.lang = keep_lang
	TOOL.dispose(samples)


static func frame_convert_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1J · 演练窗中英 × 小中大：预览、补选中、补完、无信者四个状态下，键都不截字、都在窗口里；背包、右栏、提示、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var samples := TOOL.make_samples()
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07EarthConvertWindow = W.open(root, samples)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["preview", "redraw", "done", "faithless"]:
				match step:
					"preview":
						(w.target_keys[&"brute"] as Button).pressed.emit()
					"redraw":
						w.confirm_key.pressed.emit()
						(w.card_keys[w.card_keys.keys()[0]] as Button).pressed.emit()
					"done":
						while not w.practice.finished() and w.card_keys.size() > 0:
							_take(w, w.card_keys.keys()[0])
					"faithless":
						w.tab_keys[2].pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var keys: Array = []
				for k in w.controls.get_children():
					keys.append(k)
				keys.append_array(w.tab_keys)
				for k in [w.confirm_key, w.cancel_key, w.take_key]:
					if (k as Control).is_visible_in_tree():
						keys.append(k)
				var chips: Array = w.card_keys.values() + w.target_keys.values()
				T0._fit(t, keys + chips, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var bad: Array = []
				for k in keys + chips:
					if not frame.encloses((k as Control).get_global_rect()):
						bad.append((k as Button).text)
				t.eq(bad, [], "%s %s：键都在窗口里" % [tag, step])
				var side := w._side.get_global_rect()
				var bag_rect := (stone.find_child("Bag", true, false) as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				var hint := w._hint.get_global_rect()
				t.check(frame.encloses(side) and frame.encloses(bag_rect) and frame.encloses(row), "%s %s：右栏、背包、按键行在窗口里" % [tag, step])
				t.check(not side.intersects(bag_rect) and not side.intersects(row) and not side.intersects(hint) and not bag_rect.intersects(hint) and not hint.intersects(row),
					"%s %s：右栏、背包、提示、按键行互不重叠（右栏 %s，背包 %s，提示 %s，按键行 %s）" % [tag, step, side, bag_rect, hint, row])
				var tabs_bottom := 0.0
				for k in w.tab_keys:
					tabs_bottom = maxf(tabs_bottom, (k as Control).get_global_rect().end.y)
				t.check(tabs_bottom <= side.position.y + 0.5 and tabs_bottom <= bag_rect.position.y + 0.5, "%s %s：样例键在右栏和背包上面" % [tag, step])
				var wide: Array = []
				for c in chips + [w.confirm_key, w.cancel_key, w.take_key]:
					if (c as Control).is_visible_in_tree() and (c as Control).get_global_rect().end.x > side.end.x + 0.5:
						wide.append((c as Button).text)
				t.eq(wide, [], "%s %s：牌键、改奉键不伸出右栏" % [tag, step])
			_close(w)
	_mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	TOOL.dispose(samples)
