## P07-1L trial draw window ([P07EarthPoolDrawWindow]), zh and en: marked "practice only" and "this
## sample only"; choosing a card never draws; [Trial draw] shows default vs banned side by side with real
## names and effects, the swapped cards or "the same batch"; [Reroll both] shows the batch before and the
## rerolls left on each side, refusals name the side and change nothing (no rerolls; only one side can,
## constructed); fold / unfold keeps the result; changing the ban, the sample or [Start over] drops both
## sides; read-only samples say why with the draw key off; closing drops everything; samples, random
## streams and the BAN scope untouched. Fit: zh / en x small / medium / large, every key inside the
## window and not cut, sample rows, columns and the key row apart, the two sides side by side.
extends RefCounted

const W := preload("res://ui/game/p07_earth_pool_draw_window.gd")
const D := preload("res://core/run/faith/p07_earth_pool_draw.gd")
const TOOL := preload("res://tools/p07/earth_pool_draw.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.close_window()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## The window says this template's longest fixed piece (right or left column)
static func _has(w: P07EarthPoolDrawWindow, key: String) -> bool:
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


## Every card of [param side] shows its real name and its effect in that column
static func _cards_shown(w: P07EarthPoolDrawWindow, side: String) -> bool:
	var text := w.column_text(side)
	for cid in w.trial.sides[side]["now"]:
		var id := StringName(cid)
		if not text.contains(w.card_name(id)) or w.effect_of(id) == "" or not text.contains(w.effect_of(id)) or text.contains(String(id)):
			return false
	return true


static func _state(w: P07EarthPoolDrawWindow) -> String:
	var t := w.trial
	return JSON.stringify([LevelModule.of(t.run_of(D.DEFAULT)).to_dict(), LevelModule.of(t.run_of(D.BANNED)).to_dict(), t.sides])


static func frame_draw_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1L · 试抽窗（中、英）：标明仅演练、只对这份样例；选牌不抽；对照试抽并排两批（真名 + 效果、换掉的牌 / 完全一样）；同时再选一次（前后两批、两边剩余次数）；拒绝说清哪一侧、两边不动；收起展开不变；改禁用 / 换样例 / 重练丢掉两边；只读样例写原因；关窗全丢；样例与随机流不动")
	var keep_lang := UiText.lang
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	t.eq(samples.size(), TOOL.SAMPLES.size(), "九份样例")
	if samples.is_empty():
		return
	var snap := TOOL.snapshot(runs)
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7070)
		var r0 := randi()
		seed(7070)
		var w: P07EarthPoolDrawWindow = W.open(root, samples, TOOL.ROW_A)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出试抽窗" % lang)
		if w == null:
			continue
		t.eq([w._badge.text, w.at, w.draft.ban, w.trial.drawn()], [W.tx("badge"), 0, &"", false], "%s：写着「%s」，刚升级的样例，没有草稿，没抽" % [lang, W.tx("badge")])
		t.check(_has(w, "r_none") and not w.draw_key.disabled and w.reroll_key.disabled and w.fold_key.disabled and w.retry_key.disabled,
			"%s：只亮对照试抽，再选 / 收起 / 重练灰着" % lang)
		t.eq(w.tab_keys.size(), samples.size(), "%s：每份样例一个键" % lang)
		(w.option_keys[TOOL.HIT] as Button).pressed.emit()
		t.check(w.draft.ban == TOOL.HIT and w.trial.ban == TOOL.HIT and not w.trial.drawn() and LevelModule.of(w.sample_run()).offer_ids.is_empty(),
			"%s：点名字只改草稿，不抽牌" % lang)
		t.check(w.list_text().contains(W.tx("l_draft") % [w.card_name(TOOL.HIT), P07EarthPoolPreview.LIMIT]) and w.list_text().contains(w.effect_of(TOOL.HIT)),
			"%s：左栏写暂时禁用哪张和它的效果" % lang)
		w.draw_key.pressed.emit()
		var trial := w.trial
		t.check(trial.drawn() and w._cols.visible and w.draw_key.disabled and not w.reroll_key.disabled, "%s：对照试抽：两栏出来" % lang)
		t.check(w.column_text(D.DEFAULT).begins_with(W.tx("c_default")) and w.column_text(D.BANNED).begins_with(W.tx("c_banned") % w.card_name(TOOL.HIT)),
			"%s：左边写默认，右边写暂时禁用哪张" % lang)
		t.check(_cards_shown(w, D.DEFAULT) and _cards_shown(w, D.BANNED), "%s：两边每张牌都写真名和效果，不写编号" % lang)
		var d := trial.diff()
		t.check(w._diff.text.contains(W.tx("x_gone") % w.card_name(TOOL.HIT)) and w._diff.text.contains(W.tx("x_came") % w.card_name(StringName((d["came"] as Array)[0]))),
			"%s：两栏上方指出换掉的牌和换来的牌" % lang)
		t.check(_has(w, "x_note") and w._badge.text == W.tx("badge"), "%s：标明只是这份样例的结果、不能预告出征" % lang)
		var first: Array = (trial.sides[D.DEFAULT]["first"] as Array).duplicate()
		w.reroll_key.pressed.emit()
		t.check(w.flash == W.tx("f_rerolled") and int(trial.sides[D.DEFAULT]["rerolls_left"]) == TOOL.REROLLS - 1 and int(trial.sides[D.BANNED]["rerolls_left"]) == TOOL.REROLLS - 1,
			"%s：再选一次：两边各花一次" % lang)
		t.check(w.column_text(D.DEFAULT).contains(W.tx("c_before") % w._names(first)) and w.column_text(D.BANNED).contains(W.tx("c_left_used") % [TOOL.REROLLS, TOOL.REROLLS - 1])
			and _cards_shown(w, D.DEFAULT) and _cards_shown(w, D.BANNED), "%s：两边写重选之前那一批、剩余 %d → %d、新的一批带效果" % [lang, TOOL.REROLLS, TOOL.REROLLS - 1])
		var shown := w.report_text()
		w.fold_key.pressed.emit()
		t.check(w.folded and not w._cols.visible and trial.drawn() and w.fold_key.text == W.tx("unfold") and _has(w, "r_folded") and w.reroll_key.disabled,
			"%s：收起：结果留着不显示" % lang)
		w.fold_key.pressed.emit()
		t.eq(w.report_text(), shown.replace(W.tx("f_rerolled") + "\n\n", ""), "%s：展开：还是原来那一批" % lang)
		w.reroll_key.pressed.emit()
		var keep := _state(w)
		w.reroll_key.pressed.emit()
		t.check(w.flash == W.tx("f_no_rerolls") % W.tx("c_default") and _state(w) == keep, "%s：次数用完：说哪一侧没次数，两边都没动" % lang)
		w.retry_key.pressed.emit()
		t.check(not trial.drawn() and w.draft.ban == TOOL.HIT and w.flash == W.tx("f_retry") and not w._cols.visible and w.retry_key.disabled, "%s：重练：两边丢掉，草稿留着" % lang)
		w.draw_key.pressed.emit()
		t.eq(trial.sides[D.DEFAULT]["first"], first, "%s：重练后再抽：从原样例起步，同一批" % lang)
		# constructed: only the default side can reroll
		var bl := trial.level_of(D.BANNED)
		bl.rerolls_used = bl.rerolls_total()
		keep = _state(w)
		w.reroll_key.pressed.emit()
		t.check(w.flash == W.tx("f_no_rerolls") % (W.tx("c_banned") % w.card_name(TOOL.HIT)) and _state(w) == keep, "%s：构造边界：只有一侧能再选 → 说是禁用那边，两边都不动" % lang)
		(w.option_keys[TOOL.SAME] as Button).pressed.emit()
		t.check(w.draft.ban == TOOL.SAME and not trial.drawn() and _has(w, "f_dropped_draw"), "%s：换一张禁用：两边丢掉并说明" % lang)
		w.draw_key.pressed.emit()
		t.check(bool(trial.diff()["same"]) and w._diff.text == W.tx("x_same_ban") % w.card_name(TOOL.SAME), "%s：两边一样时写「完全一样」，不强求不同" % lang)
		w.restore_key.pressed.emit()
		t.check(w.draft.ban == &"" and not trial.drawn() and w.restore_key.disabled, "%s：恢复默认：没有禁用，两边丢掉" % lang)
		w.draw_key.pressed.emit()
		t.check(bool(trial.diff()["same"]) and w._diff.text == W.tx("x_same") and w.column_text(D.BANNED).begins_with(W.tx("c_banned_none")), "%s：不禁用：两边一样" % lang)
		w.tab_keys[1].pressed.emit()
		t.check(w.at == 1 and not trial.drawn() and w.tab_keys[1].button_pressed and not w.tab_keys[0].button_pressed, "%s：换样例：两边丢掉" % lang)
		w.draw_key.pressed.emit()
		keep = _state(w)
		w.reroll_key.pressed.emit()
		t.check(w.flash == W.tx("f_no_rerolls") % W.tx("c_default") and _state(w) == keep, "%s：没有重选的样例：再选被拒，两边都不动" % lang)
		w.tab_keys[2].pressed.emit()
		t.check(w.option_keys.is_empty() and _has(w, "n_none") and not w.draw_key.disabled, "%s：大地只剩一张：没有可禁用的牌，仍能看默认" % lang)
		var reasons := {"dealt": "o_dealt", "qual": "o_qual", "generic": "o_generic", "repick": "o_repick", "select": "o_special", "faithless": "o_not_earth"}
		for i in range(TOOL.ROW_A, samples.size()):
			var key := String(samples[i]["key"])
			w.tab_keys[i].pressed.emit()
			var got := w.trial_draw()
			t.check(w.draw_key.disabled and not trial.drawn() and String(got["reason"]) != "" and w._head.text.contains(W.tx(reasons[key])),
				"%s：%s：只读，写原因，对照试抽灰着" % [lang, key])
		w.tab_keys[0].pressed.emit()
		(w.option_keys[TOOL.HIT] as Button).pressed.emit()
		w.draw_key.pressed.emit()
		w.back_key.pressed.emit()
		t.check(w.is_closed() and trial.is_closed() and not trial.drawn() and w.draft.is_closed(), "%s：返回 = 关窗，草稿和两份副本全丢" % lang)
		_close(w)
		t.eq(randi(), r0, "%s：全局随机流没动" % lang)
		t.eq(TOOL.snapshot(runs), snap, "%s：九份样例的选牌状态、随机流、重选次数没动" % lang)
	_mute(root, false)
	t.check(EarthPool.BAN_SCOPE.is_empty(), "出征前 BAN 可写范围仍为空")
	for one in runs:
		one.dispose()
	UiText.lang = keep_lang


static func frame_draw_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1L · 试抽窗中英 × 小中大：样例键（两行）、可禁用的键、六个按键都不截字、都在窗口里；两行样例键、两栏和按键行互不重叠；两边并排")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var runs: Array[RunState] = []
	var samples := TOOL.make_samples(runs)
	if samples.is_empty():
		t.check(false, "样例")
		return
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07EarthPoolDrawWindow = W.open(root, samples, TOOL.ROW_A)
			if w == null:
				t.check(false, "%s：开出试抽窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			(w.option_keys[TOOL.HIT] as Button).pressed.emit()
			w.draw_key.pressed.emit()
			w.reroll_key.pressed.emit()
			for folded in [false, true]:
				if folded:
					w.fold_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var keys: Array = []
				keys.append_array(w.controls.get_children())
				keys.append_array(w.tab_keys)
				var chips: Array = w.option_keys.values()
				T0._fit(t, keys + chips, "%s%s" % [tag, " folded" if folded else ""])
				var frame := stone.get_global_rect()
				var bad: Array = []
				for k in keys:
					if not frame.encloses((k as Control).get_global_rect()):
						bad.append((k as Button).text)
				t.eq(bad, [], "%s：样例键和六个按键都在窗口里" % tag)
				var row_a := (w.tab_keys[0].get_parent() as Control).get_global_rect()
				var row_b := (w.tab_keys[TOOL.ROW_A].get_parent() as Control).get_global_rect()
				var left := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				t.check(frame.encloses(left) and frame.encloses(right), "%s：两栏在窗口里" % tag)
				t.check(not row_a.intersects(row_b) and not row_b.intersects(left) and not row_b.intersects(right), "%s：两行样例键互不重叠、不压两栏" % tag)
				t.check(not left.intersects(right) and not left.intersects(row) and not right.intersects(row), "%s：两栏和按键行互不重叠" % tag)
				var wide: Array = []
				for c in chips:
					if (c as Control).get_global_rect().end.x > left.end.x + 0.5:
						wide.append((c as Button).text)
				t.eq(wide, [], "%s：可禁用的键不伸出左栏" % tag)
				if not folded:
					var a := (w.columns[D.DEFAULT] as Control).get_global_rect()
					var b := (w.columns[D.BANNED] as Control).get_global_rect()
					t.check(a.size.x > 0.0 and b.size.x > 0.0 and a.end.x <= b.position.x + 0.5 and absf(a.position.y - b.position.y) < 0.5 and b.end.x <= right.end.x + 0.5,
						"%s：默认和暂时禁用两边并排，不伸出右栏" % tag)
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	for one in runs:
		one.dispose()
