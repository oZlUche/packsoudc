## P07-1I practice window ([P07EarthChoicesWindow]), zh and en: badge "does not affect your expedition";
## the batch drawn is shown by real card names; a click previews (who gains, armor and damage on separate
## lines, random boons as possible kinds, "not a battle report"), another click compares, the same click
## hides; confirm once; pieces move only after confirming and the report lists the change; keep / start
## over / tabs / back; sample runs and the global random stream untouched.
## Fit: zh / en x small / medium / large, every key inside the window and not cut, columns apart.
extends RefCounted

const W := preload("res://ui/game/p07_earth_choices_window.gd")
const C := preload("res://core/run/faith/p07_earth_choices.gd")
const TOOL := preload("res://tools/p07/earth_choices.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const ROCK := &"god_earth_rock"
const PILLAR := &"god_earth_pillar"
const TWIN := TOOL.UID_BASE + 2


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.practice().close()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## The report holds this template's longest fixed piece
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


static func frame_choices_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1I · 演练窗（中、英）：标明不影响出征；这一批用真名；点选预览、换一张对比、再点收起；确认一次；确认后才能挪，右栏列得失；保留原摆法、重练、换样例、返回；样例与随机流不动")
	var keep_lang := UiText.lang
	var samples := TOOL.make_samples()
	t.eq(samples.size(), 6, "六份样例")
	var snap := TOOL.snapshot(samples)
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7070)
		var r0 := randi()
		seed(7070)
		var w: P07EarthChoicesWindow = W.open(root, samples)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出演练窗" % lang)
		if w == null:
			continue
		var p := w.practice()
		t.eq([w._badge.text, w.at, p.chosen, p.shown], [W.tx("badge"), 0, &"", &""], "%s：写着「%s」，开局样例，没选没预览" % [lang, W.tx("badge")])
		var cards: Array = p.batch()["cards"]
		t.eq(w.card_keys.keys(), cards, "%s：这一批每张一颗键" % lang)
		var ids_shown: Array = []
		for cid in w.card_keys:
			var label := (w.card_keys[cid] as Button).text
			if label.contains("god_earth") or label != Names.of(p.level().card_def(cid)):
				ids_shown.append(cid)
		t.eq(ids_shown, [], "%s：键上写真名，不写编号" % lang)
		t.check(_has(w._report.text, "r_kind_qual") and _has(w._report.text, "r_pick_hint") and w.confirm_key.disabled, "%s：右栏写质变批次和怎么看，确认键灰着" % lang)
		(w.card_keys[ROCK] as Button).pressed.emit()
		var text := w._report.text
		t.check(p.shown == ROCK and (w.card_keys[ROCK] as Button).button_pressed and not w.confirm_key.disabled, "%s：点磐石 = 预览，确认键亮" % lang)
		t.check(text.contains(W.tx("r_preview") % w.card_name(ROCK)) and text.contains(w.card_text(ROCK)), "%s：写牌名和牌面" % lang)
		t.check(text.contains(W.tx("r_armor").split("%")[0]) and text.contains("+48") and text.contains(w._name(TOOL.UID_BASE)), "%s：护甲一行写合计 +48 和盾" % lang)
		t.check(not text.contains(W.tx("r_sky").split("%")[0]) and _has(text, "r_not_report"), "%s：磐石没有伤害一行；写明不是战报" % lang)
		(w.card_keys[PILLAR] as Button).pressed.emit()
		text = w._report.text
		t.check(p.shown == PILLAR and not (w.card_keys[ROCK] as Button).button_pressed and (w.card_keys[PILLAR] as Button).button_pressed, "%s：点支柱换成支柱的预览" % lang)
		t.check(_has(text, "r_boons") and _has(text, "r_maybe") and text.contains(w._name(TWIN)) and not text.contains("+48"), "%s：支柱写随机增益、可能是哪些，点名双刃" % lang)
		(w.card_keys[PILLAR] as Button).pressed.emit()
		t.check(p.shown == &"" and _has(w._report.text, "r_pick_hint") and w.confirm_key.disabled, "%s：再点支柱收起" % lang)
		t.eq(p.level().draws, 1, "%s：看了三次，抽牌计数还是 1" % lang)
		t.eq(w.move_piece(TWIN, Vector2i(5, 0)), false, "%s：没确认就挪：拒绝" % lang)
		t.eq(w.flash, W.tx("f_first"), "%s：提示先选牌" % lang)
		(w.card_keys[ROCK] as Button).pressed.emit()
		w.confirm_key.pressed.emit()
		t.check(p.chosen == ROCK and _has(w._report.text, "r_chosen") and w.flash == W.tx("f_confirmed") % w.card_name(ROCK), "%s：确认磐石" % lang)
		t.check((w.card_keys[ROCK] as Button).button_pressed and not (w.card_keys[ROCK] as Button).disabled and (w.card_keys[PILLAR] as Button).disabled and w.confirm_key.disabled,
			"%s：磐石键亮着，别的牌和确认键灰" % lang)
		t.eq([w.confirm_card(PILLAR), w.flash], [false, W.tx("f_done")], "%s：再确认：拒绝，提示按重练" % lang)
		t.check(_has(w._report.text, "r_same") and w.keep_key.disabled, "%s：刚确认：没有变化，保留键灰" % lang)
		t.check(w.move_piece(TWIN, Vector2i(5, 0)), "%s：确认后挪双刃到边上" % lang)
		text = w._report.text
		t.check(_has(text, "r_changed") and text.contains(W.tx("r_d_armor") % [0, 32]) and text.contains(W.tx("r_total").split("%")[0]) and not w.keep_key.disabled,
			"%s：右栏写双刃护甲 0 → 32 和合计" % lang)
		t.check(text.find(W.tx("r_changed")) < text.find(w.card_text(ROCK)) and text.find(W.tx("r_total").split("%")[0]) < text.find(w.card_text(ROCK)),
			"%s：变化与合计写在牌面前，大字号不用往下翻" % lang)
		w.keep_key.pressed.emit()
		t.check(_has(w._report.text, "r_same") and w.flash == W.tx("f_kept"), "%s：保留原摆法" % lang)
		w.retry_key.pressed.emit()
		t.check(p.chosen == &"" and w.flash == W.tx("f_retry") and w.card_keys.keys() == cards and not (w.card_keys[ROCK] as Button).disabled, "%s：重练：同一批牌，又能选" % lang)
		w.tab_keys[5].pressed.emit()
		t.check(p.is_closed() and w.at == 5 and w.practice() != p and _has(w._report.text, "r_special") and w.card_keys.is_empty(), "%s：换到甄选样例：旧演练丢掉，写明甄选不在这里" % lang)
		w.tab_keys[4].pressed.emit()
		t.check(_has(w._report.text, "r_kind_generic") and w.card_keys.size() > 0, "%s：质变用完样例：写改出通用牌" % lang)
		w.tab_keys[1].pressed.emit()
		t.check(_has(w._report.text, "r_kind_normal"), "%s：同级样例：写先选普通牌" % lang)
		var last := w.practice()
		w.back_key.pressed.emit()
		t.check(last.is_closed() and w.is_queued_for_deletion(), "%s：返回：演练丢掉、窗口关掉" % lang)
		t.eq(randi(), r0, "%s：全局随机流没动" % lang)
		_close(w)
	_mute(root, false)
	t.eq(TOOL.snapshot(samples), snap, "样例局原样")
	UiText.lang = keep_lang
	TOOL.dispose(samples)


static func frame_choices_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1I · 演练窗中英 × 小中大：样例键、牌键、确认 / 撤销 / 返回 / 保留 / 重练都不截字、都在窗口里；右栏、棋盘、按键行互不重叠")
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
			var w: P07EarthChoicesWindow = W.open(root, samples)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["look", "moved"]:
				if step == "look":
					(w.card_keys[PILLAR] as Button).pressed.emit()
				else:
					w.confirm_key.pressed.emit()
					w.move_piece(TWIN, Vector2i(5, 0))
				for _i in 6:
					T0._lay_out(stone)
				var keys: Array = []
				for k in w.controls.get_children():
					if (k as Control).visible:
						keys.append(k)
				keys.append_array(w.tab_keys)
				keys.append_array([w.confirm_key, w.keep_key, w.retry_key])
				var chips: Array = w.card_keys.values()
				T0._fit(t, keys + chips, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var bad: Array = []
				for k in keys + chips:
					if not frame.encloses((k as Control).get_global_rect()):
						bad.append((k as Button).text)
				t.eq(bad, [], "%s %s：键都在窗口里" % [tag, step])
				var side := (w._report.get_parent().get_parent() as Control).get_global_rect()
				var board := w.grid.get_global_rect()
				var row := w.controls.get_global_rect()
				t.check(frame.encloses(side) and frame.encloses(board) and frame.encloses(row), "%s %s：右栏、棋盘、按键行在窗口里（窗 %s，右栏 %s，棋盘 %s，按键行 %s）" % [tag, step, frame, side, board, row])
				t.check(not side.intersects(board) and not side.intersects(row) and not board.intersects(row), "%s %s：右栏、棋盘、按键行互不重叠" % [tag, step])
				t.check(side.encloses(w._badge.get_global_rect()) and not w._hint.get_global_rect().intersects(side), "%s %s：「不影响出征」在右栏顶上，左上的提示不压右栏" % [tag, step])
				t.check(not w._hint.get_global_rect().intersects(board), "%s %s：左上的提示不压棋盘" % [tag, step])
				var wide: Array = []
				for c in chips + w.tab_keys + [w.confirm_key, w.keep_key, w.retry_key]:
					if (c as Control).get_global_rect().end.x > side.end.x + 0.5:
						wide.append((c as Button).text)
				t.eq(wide, [], "%s %s：样例键、牌键不伸出右栏" % [tag, step])
			_close(w)
	_mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	TOOL.dispose(samples)
