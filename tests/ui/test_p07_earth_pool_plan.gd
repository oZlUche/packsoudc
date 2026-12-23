## P07-1Q practice window ([P07EarthPoolPlanWindow]), zh and en: marked "practice only" and "not a deck
## editor"; the departure page lists the earth normal cards that may be kept away (real names), the
## protected ones with the reason, and default / draft / in effect this trip; choosing, replacing,
## cancelling and restoring the draft never draw and never show future cards; [Depart] copies the draft;
## each batch says what the keep-away did (kept out, a pick with its own rules), the cards are keys with
## real names and the kept-away card is not among them; [Reroll] lists the batch before and the rerolls
## left; changing the draft during the trip only reaches the next departure; [Save and load] keeps the
## trip; a batch on display must be taken first; no internal id on screen; closing drops everything; the
## sample, the global random stream and the uid counter untouched. Fit: zh / en x small / medium / large,
## every key inside the window and not cut, the two columns and the key row apart.
extends RefCounted

const W := preload("res://ui/game/p07_earth_pool_plan_window.gd")
const PLAN := preload("res://core/run/faith/p07_earth_pool_plan.gd")
const TOOL := preload("res://tools/p07/earth_pool_plan.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.close_window()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## The window says this template's longest fixed piece (either column)
static func _has(w: P07EarthPoolPlanWindow, key: String) -> bool:
	var best := ""
	for piece in W.tx(key).split("%"):
		var p := piece.substr(1) if piece.length() > 0 and piece[0] in ["s", "d"] else piece
		if p.length() > best.length():
			best = p
	return w.report_text().contains(best) or w.list_text().contains(best)


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _snap(run: RunState) -> String:
	return JSON.stringify([LevelModule.of(run).to_dict(), run.rng.to_dict(), run.run_seed, run.selected_faith, run.faith_rerolls])


## Numbers as the save text has them (the real save reads god_state numbers back as floats: 1 vs 1.0)
static func _norm(d: Dictionary) -> Variant:
	return JSON.parse_string(JSON.stringify(d))


## The card keys show the batch on display by real name, in order
static func _keys_match(w: P07EarthPoolPlanWindow) -> bool:
	var ids: Array = w.plan.practice_level().offer_ids
	if ids.size() != w.card_keys.size() or ids.is_empty():
		return false
	for i in ids.size():
		if w.card_keys[i].text != w.card_name(StringName(ids[i])) or w.card_keys[i].text.contains("god_"):
			return false
	return true


static func _deal_normal(w: P07EarthPoolPlanWindow) -> Dictionary:
	for _i in 6:
		var row: Dictionary = w.plan.trip.batches[-1] if not w.plan.trip.batches.is_empty() else {}
		if not row.is_empty() and String(row["kind"]) == PLAN.K_NORMAL and String(row["picked"]) == "":
			return row
		if not w.plan.practice_level().offer_ids.is_empty():
			w.card_keys[TOOL.policy(w.plan.practice_level().offer_ids)].pressed.emit()
		w.next_key.pressed.emit()
	return {}


static func frame_plan_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1Q · 出征前暂避窗（中、英）：标明仅演练、不是卡组编辑；清单真名、受保护写原因；选 / 换 / 取消 / 恢复默认不发牌；出发复制草稿；每批写清暂避做了什么、牌键真名且没有暂避的牌；重选；途中改草稿只影响下趟；存档再读照旧；先拿再发；不露内部编号；关窗全丢；样例、随机流、编号不动")
	var keep_lang := UiText.lang
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例开得出来")
		return
	var r := LevelModule.of(src).rules()
	var snap := _snap(src)
	var uid := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(1717)
		var r0 := randi()
		seed(1717)
		var w: P07EarthPoolPlanWindow = W.open(root, src)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出暂避窗" % lang)
		if w == null:
			continue
		t.eq(w._badge.text, W.tx("badge"), "%s：标明仅演练、不是完整卡组编辑" % lang)
		t.eq(Array(w.option_keys.keys()), Array(PLAN.options(r)), "%s：可暂避的键就是牌表里的大地普通牌（不含受保护的）" % lang)
		var names_ok := true
		for cid in w.option_keys:
			names_ok = names_ok and (w.option_keys[cid] as Button).text == w.card_name(cid) and not (w.option_keys[cid] as Button).text.contains("god_")
		t.check(names_ok, "%s：清单用真名" % lang)
		var compress := w.card_name(&"god_earth_compress")
		var refine := w.card_name(&"god_earth_refine")
		t.check(w.list_text().contains(compress) and w.list_text().contains(refine) and _has(w, "h_guarded"), "%s：压实受保护，写明凝练要先拿到它" % lang)
		t.check(_has(w, "l_default") and _has(w, "l_draft_none") and _has(w, "l_no_trip") and _has(w, "h_not_here"), "%s：默认 / 草稿 / 本趟三行，质变和通用牌照原样" % lang)
		t.check(w.card_keys.is_empty() and w.plan.run == null and LevelModule.of(src).draws == 0, "%s：打开不发牌、不出发" % lang)
		t.check(w.depart_key.text == W.tx("depart") and w.next_key.disabled and w.reroll_key.disabled and w.reload_key.disabled and w.restore_key.disabled,
			"%s：还没出发时只能出发（恢复默认也不用按）" % lang)
		# draft: choose, replace, cancel, refused, restore
		(w.option_keys[TOOL.HIT] as Button).pressed.emit()
		t.check(w.plan.draft() == TOOL.HIT and (w.option_keys[TOOL.HIT] as Button).button_pressed and w.list_text().contains(W.tx("l_draft") % w.card_name(TOOL.HIT)),
			"%s：点一张，草稿就是它" % lang)
		t.check(w.list_text().contains(w.effect_of(TOOL.HIT)) and w.effect_of(TOOL.HIT) != "", "%s：写出草稿那张牌的效果" % lang)
		(w.option_keys[TOOL.NEXT] as Button).pressed.emit()
		t.check(w.plan.draft() == TOOL.NEXT and not (w.option_keys[TOOL.HIT] as Button).button_pressed and (w.option_keys[TOOL.NEXT] as Button).button_pressed,
			"%s：点另一张，替换" % lang)
		(w.option_keys[TOOL.NEXT] as Button).pressed.emit()
		t.check(w.plan.draft() == &"" and _has(w, "l_draft_none") and w.report_text().contains(W.tx("f_cancel") % w.card_name(TOOL.NEXT)), "%s：再点同一张，取消" % lang)
		w.choose(&"god_earth_compress")
		t.check(w.plan.draft() == &"" and w.report_text().contains(W.tx("f_refused").split("%")[0]), "%s：受保护的选不上，说明原因" % lang)
		(w.option_keys[TOOL.HIT] as Button).pressed.emit()
		t.check(not w.restore_key.disabled, "%s：有草稿时可以恢复默认" % lang)
		w.restore_key.pressed.emit()
		t.check(w.plan.draft() == &"" and _has(w, "l_draft_none") and w.restore_key.disabled, "%s：恢复默认" % lang)
		t.check(w.card_keys.is_empty() and LevelModule.of(src).draws == 0 and w.plan.run == null, "%s：改草稿一直没有发牌、没有显示以后的牌" % lang)
		# depart with HIT
		(w.option_keys[TOOL.HIT] as Button).pressed.emit()
		w.depart_key.pressed.emit()
		t.check(w.plan.trip != null and w.plan.trip.ban == TOOL.HIT and w.list_text().contains(W.tx("l_trip") % w.card_name(TOOL.HIT)), "%s：出发，本趟暂避草稿那张" % lang)
		t.check(w.depart_key.text == W.tx("redepart") and not w.next_key.disabled and not w.reload_key.disabled, "%s：出发后可以发牌、存读" % lang)
		w.next_key.pressed.emit()
		var first: Dictionary = w.plan.trip.batches[-1]
		t.check(_keys_match(w), "%s：第一批的牌是键，真名" % lang)
		t.check(String(first["kind"]) != PLAN.K_NORMAL and w.report_text().contains(W.tx("v_kind") % W.tx("k_" + String(first["kind"]))),
			"%s：开局质变位按自己的规则，写明" % lang)
		t.check(w.next_key.disabled, "%s：摆着一批时下一批按不了" % lang)
		t.eq(String(w.next_batch().get("reason", "")), PLAN.X_PICK_FIRST, "%s：先拿再发" % lang)
		t.check(w.report_text().contains(W.tx("f_pick_first")), "%s：写明先拿一张" % lang)
		w.card_keys[0].pressed.emit()
		t.check(w.report_text().contains(W.tx("b_took") % w.card_name(StringName(String(first["picked"])))), "%s：拿的牌记在这一批下面" % lang)
		var row := _deal_normal(w)
		t.check(not row.is_empty() and String(row["state"]) == PLAN.V_APPLIED, "%s：普通选牌批次，暂避生效" % lang)
		t.check(w.report_text().contains(W.tx("v_applied") % w.card_name(TOOL.HIT)), "%s：写明这一批不出它" % lang)
		t.check(_keys_match(w) and not w.card_keys.any(func(k): return k.text == w.card_name(TOOL.HIT)), "%s：牌键里没有暂避的牌" % lang)
		var left0 := w.plan.practice_level().rerolls_left()
		t.check(not w.reroll_key.disabled and w.reroll_key.text.contains(str(left0)), "%s：重选键写着剩余次数" % lang)
		w.reroll_key.pressed.emit()
		t.check(w.plan.practice_level().rerolls_left() == left0 - 1 and w.report_text().contains(W.tx("b_reroll").split("%")[0]) and _keys_match(w)
			and not w.card_keys.any(func(k): return k.text == w.card_name(TOOL.HIT)), "%s：重选一次，前后两批记下，暂避照样" % lang)
		w.card_keys[0].pressed.emit()
		# draft changed during the trip
		(w.option_keys[TOOL.NEXT] as Button).pressed.emit()
		t.check(w.plan.trip.ban == TOOL.HIT and _has(w, "l_differs") and w.list_text().contains(W.tx("l_trip") % w.card_name(TOOL.HIT)), "%s：途中改草稿，本趟照旧，写明只影响下趟" % lang)
		var trip0 := JSON.stringify(w.plan.trip.to_dict())
		var lv0: Variant = _norm(w.plan.practice_level().to_dict())
		w.reload_key.pressed.emit()
		t.eq(JSON.stringify(w.plan.trip.to_dict()), trip0, "%s：存档再读，本趟快照照旧（草稿没重读）" % lang)
		t.eq(_norm(w.plan.practice_level().to_dict()), lv0, "%s：存档再读，局状态照旧" % lang)
		t.check(w.report_text().contains(W.tx("f_reloaded")), "%s：写明存档再读、这一趟照旧" % lang)
		row = _deal_normal(w)
		t.check(not row.is_empty() and not (row["dealt"] as Array).has(String(TOOL.HIT)), "%s：读档后接着发，暂避还在" % lang)
		var all_text := w.report_text() + w.list_text()
		t.check(not all_text.contains("god_") and not all_text.contains("card_"), "%s：画面上没有内部编号" % lang)
		w.depart_key.pressed.emit()
		t.check(w.plan.trip.ban == TOOL.NEXT and w.plan.trip.batches.is_empty() and w.card_keys.is_empty() and w.list_text().contains(W.tx("l_trip") % w.card_name(TOOL.NEXT)),
			"%s：重新出发，新的一趟按现在的草稿" % lang)
		var plan := w.plan
		w.back_key.pressed.emit()
		t.check(w.is_closed() and plan.is_closed() and plan.run == null, "%s：返回，草稿和这一趟都丢掉" % lang)
		_close(w)
		t.eq(randi(), r0, "%s：全局随机流没动" % lang)
	t.eq(_snap(src), snap, "样例没动")
	t.eq(ItemInstance._next_uid, uid, "物品编号计数没动")
	_mute(root, false)
	UiText.lang = keep_lang
	src.dispose()


static func frame_plan_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1Q · 暂避窗中英 × 小中大：可暂避的键、牌键、六个按键都不截字、都在窗口里；两栏和按键行互不重叠；键不伸出各自的栏")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例开得出来")
		return
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07EarthPoolPlanWindow = W.open(root, src)
			if w == null:
				t.check(false, "%s：开出暂避窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			(w.option_keys[TOOL.HIT] as Button).pressed.emit()
			w.depart_key.pressed.emit()
			_deal_normal(w)
			w.reroll_key.pressed.emit()
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = []
			keys.append_array(w.controls.get_children())
			var chips: Array = w.option_keys.values()
			var cards: Array = w.card_keys.duplicate()
			t.check(not cards.is_empty(), "%s：摆着一批牌" % tag)
			T0._fit(t, keys + chips + cards, tag)
			var frame := stone.get_global_rect()
			var bad: Array = []
			for k in keys + cards:
				if not frame.encloses((k as Control).get_global_rect()):
					bad.append((k as Button).text)
			t.eq(bad, [], "%s：牌键和六个按键都在窗口里" % tag)
			var left := (w._list.get_parent() as Control).get_global_rect()
			var right := (w._right.get_parent() as Control).get_global_rect()
			var row := w.controls.get_global_rect()
			t.check(frame.encloses(left) and frame.encloses(right) and frame.encloses(row), "%s：两栏和按键行在窗口里" % tag)
			t.check(not left.intersects(right) and not left.intersects(row) and not right.intersects(row), "%s：两栏和按键行互不重叠" % tag)
			var wide: Array = []
			for c in chips:
				if (c as Control).get_global_rect().end.x > left.end.x + 0.5:
					wide.append((c as Button).text)
			for c in cards:
				if (c as Control).get_global_rect().end.x > right.end.x + 0.5:
					wide.append((c as Button).text)
			t.eq(wide, [], "%s：可暂避的键不伸出左栏，牌键不伸出右栏" % tag)
			_close(w)
	_mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	src.dispose()
