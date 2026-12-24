## P07-1M try window ([P07EarthLayoutWindow]) on a stand-in pick page, zh and en: says "only trying, go
## back to pick"; the batch in dealt order by real names, earth cards already taken; a click shows who
## gains (sure numbers, then random boons), the layout stays when switching cards; moves list gains and
## losses against the run's layout; restore / undo / back; back hands focus to the page and says why once;
## no window for the cases that may not open; the live run changing or the page leaving closes it at once.
## Fit: zh / en x small / medium / large, every key inside the window and not cut, columns apart.
extends RefCounted

const W := preload("res://ui/game/p07_earth_layout_window.gd")
const L := preload("res://core/run/faith/p07_earth_layout.gd")
const TOOL := preload("res://tools/p07/earth_layout.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const ROCK := &"god_earth_rock"
const LIGHT := &"god_earth_light"
const PILLAR := &"god_earth_pillar"
const SWORD := TOOL.SWORD
const SALVE := TOOL.SALVE
const RATION := TOOL.RATION


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if not w.is_closed():
		w.back_key.pressed.emit()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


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


## A stand-in pick page with a focused key: [page, key]
static func _page(root: Window) -> Array:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(page)
	var key := Button.new()
	key.text = "pick"
	page.add_child(key)
	key.grab_focus()
	return [page, key]


static func _drop_page(page: Control) -> void:
	if is_instance_valid(page):
		if page.get_parent() != null:
			page.get_parent().remove_child(page)
		page.free()


static func frame_layout_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1M · 试摆窗（中、英）：写「只试摆，返回后再选牌」；这一批照发出的顺序、用真名；点牌看谁得到、换牌摆法保留；挪动列出得失；恢复、撤销、返回（焦点回选牌页）；不该开的不开；本局变了或离开页面立刻关")
	var keep_lang := UiText.lang
	var samples := TOOL.make_samples()
	var snap := TOOL.snapshot(samples)
	var opening := TOOL.sample(samples, "opening")
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(6060)
		var r0 := randi()
		seed(6060)
		var pk := _page(root)
		var page: Control = pk[0]
		var backs: Array = []
		var w: P07EarthLayoutWindow = W.open(page, opening, func(why: String): backs.append(why))
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出试摆窗" % lang)
		if w == null:
			_drop_page(page)
			continue
		var p := w.practice()
		t.eq([w._badge.text, p.shown, w.restore_key.disabled], [W.tx("badge"), &"", true], "%s：写着「%s」，没显示牌，恢复键灰着" % [lang, W.tx("badge")])
		t.eq(w.card_keys.keys(), Array(w.practice().cards), "%s：开局能出的每张一颗牌键，照发出的顺序" % lang)
		var ids_shown: Array = []
		for cid in w.card_keys:
			var label := (w.card_keys[cid] as Button).text
			if label.contains("god_earth") or not label.contains(Names.of(p.level().card_def(cid))):
				ids_shown.append(cid)
		t.eq(ids_shown, [], "%s：键上写真名，不写编号" % lang)
		t.eq(w._taken.text, W.tx("taken") % W.tx("none"), "%s：已拿的大地牌：无" % lang)
		t.check(_has(w._report.text, "pick_hint") and _has(w._report.text, "r_note"), "%s：右栏写怎么看，写明不是战报" % lang)
		(w.card_keys[ROCK] as Button).pressed.emit()
		var text := w._report.text
		t.check(p.shown == ROCK and (w.card_keys[ROCK] as Button).button_pressed and text.contains(W.tx("r_card") % w.card_name(ROCK)), "%s：点磐石，写牌名" % lang)
		t.check(_has(text, "r_sure") and text.contains("+48") and text.contains("+24") and text.contains(w._name(SWORD)) and _has(text, "r_same"), "%s：一定有：护甲 +48，短剑 +24；摆法没动" % lang)
		t.check(text.contains(w.card_text(ROCK)), "%s：写牌面" % lang)
		(w.card_keys[LIGHT] as Button).pressed.emit()
		t.check(p.shown == LIGHT and not (w.card_keys[ROCK] as Button).button_pressed and _has(w._report.text, "r_none"), "%s：举重若轻：没有按件的数，看牌面" % lang)
		(w.card_keys[LIGHT] as Button).pressed.emit()
		t.check(p.shown == &"" and _has(w._report.text, "pick_hint"), "%s：再点收起" % lang)
		(w.card_keys[ROCK] as Button).pressed.emit()
		t.check(w.move_piece(SWORD, Vector2i(1, 1)) and not w.restore_key.disabled, "%s：短剑往里，恢复键亮" % lang)
		text = w._report.text
		t.check(_has(text, "r_on_now") and _has(text, "r_moved") and text.contains("24 → 0") and text.contains("− "), "%s：磐石：列出短剑护甲 24 → 0" % lang)
		(w.card_keys[PILLAR] as Button).pressed.emit()
		text = w._report.text
		t.check(p.shown == PILLAR and p.board.get_item(SWORD).origin == Vector2i(1, 1) and _has(text, "r_maybe") and text.contains("+ "), "%s：换支柱，摆法保留，短剑写「可能（随机）」" % lang)
		t.check(not w.move_piece(SWORD, Vector2i(5, 4)) and w._hint.text == UiText.t("trial.invalid"), "%s：出界被拒，左上写原因" % lang)
		t.check(w.move_piece(RATION, Vector2i(2, 0)) and w._list.get_child_count() == 1 and _has(w._report.text, "off"), "%s：挤出纱布：暂存栏一件，右栏写不在背包里" % lang)
		(w.controls.get_child(0) as Button).pressed.emit()
		t.check(p.bench().is_empty(), "%s：撤销键：纱布回来" % lang)
		w.restore_key.pressed.emit()
		t.check(JSON.stringify(p.board.to_dict()) == JSON.stringify(opening.board.to_dict()) and w.restore_key.disabled and w._hint.text == W.tx("f_restored"), "%s：恢复原布局" % lang)
		(pk[1] as Button).release_focus()     # whatever took focus while the window was up
		w.back_key.pressed.emit()
		t.check(w.is_closed() and backs == [""] and (pk[1] as Button).has_focus() and p.is_closed(), "%s：返回：关窗、只回报一次、焦点回到选牌页" % lang)
		_close(w)
		var shut := 0
		for key in TOOL.SHUT:
			var kids := page.get_child_count()
			if W.open(page, TOOL.sample(samples, key)) == null and page.get_child_count() == kids:
				shut += 1
		t.eq(shut, TOOL.SHUT.size(), "%s：普通、没发牌、选定、重选、通用、没信仰都不开窗" % lang)
		var live := TOOL.full_copy(opening)
		var w2: P07EarthLayoutWindow = W.open(page, live, func(why: String): backs.append(why))
		(w2.card_keys[ROCK] as Button).pressed.emit()
		LevelModule.of(live).pick(0)
		t.check(w2.is_closed() and backs.back() == L.R_STALE and w2.practice().is_closed(), "%s：本局真选了：窗口立刻关，回报失效" % lang)
		_close(w2)
		live.dispose()
		var w3: P07EarthLayoutWindow = W.open(page, opening, func(why: String): backs.append(why))
		root.remove_child(page)
		t.check(w3.is_closed() and backs.back() == L.R_STALE, "%s：离开选牌页：窗口立刻关" % lang)
		_close(w3)
		_drop_page(page)
		t.eq(randi(), r0, "%s：全局随机流没动" % lang)
	_mute(root, false)
	t.eq(TOOL.snapshot(samples), snap, "样例局原样")
	UiText.lang = keep_lang
	TOOL.dispose(samples)


static func frame_layout_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1M · 试摆窗中英 × 小中大：牌键、撤销 / 恢复原布局 / 返回不截字、都在窗口里；右栏、棋盘、按键行互不重叠；右栏的说明区留得出位置")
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
			for key in ["opening", "levelup"]:
				var pk := _page(root)
				var page: Control = pk[0]
				var w: P07EarthLayoutWindow = W.open(page, TOOL.sample(samples, key))
				if w == null:
					t.check(false, "%s %s：开出试摆窗" % [tag, key])
					_drop_page(page)
					continue
				var stone := w.get_child(0) as Control
				(w.card_keys[w.practice().cards[1]] as Button).pressed.emit()
				w.move_piece(SALVE, Vector2i(3, 2))
				w.move_piece(RATION, Vector2i(2, 0))
				for _i in 6:
					T0._lay_out(stone)
				var keys: Array = []
				for k in w.controls.get_children():
					if (k as Control).visible:
						keys.append(k)
				var chips: Array = w.card_keys.values()
				T0._fit(t, keys + chips, "%s %s" % [tag, key])
				var frame := stone.get_global_rect()
				var bad: Array = []
				for k in keys + chips:
					if not frame.encloses((k as Control).get_global_rect()):
						bad.append((k as Button).text)
				t.eq(bad, [], "%s %s：键都在窗口里" % [tag, key])
				var side_box := w._report.get_parent().get_parent() as Control
				var side := side_box.get_global_rect()
				var scroll := (w._report.get_parent() as Control).get_global_rect()
				var board := w.grid.get_global_rect()
				var row := w.controls.get_global_rect()
				t.check(frame.encloses(side) and frame.encloses(board) and frame.encloses(row), "%s %s：右栏、棋盘、按键行在窗口里" % [tag, key])
				t.check(not side.intersects(board) and not side.intersects(row) and not board.intersects(row), "%s %s：右栏、棋盘、按键行互不重叠" % [tag, key])
				t.check(side.encloses(w._badge.get_global_rect()) and not w._hint.get_global_rect().intersects(side) and not w._hint.get_global_rect().intersects(board),
					"%s %s：「只试摆」在右栏顶上，左上的提示不压右栏和棋盘" % [tag, key])
				t.check(scroll.end.y <= side.end.y + 0.5 and scroll.size.y >= 240.0, "%s %s：说明区在右栏里、高 %.0f（至少 240）" % [tag, key, scroll.size.y])
				var wide: Array = []
				for c in chips:
					if (c as Control).get_global_rect().end.x > side.end.x + 0.5:
						wide.append((c as Button).text)
				t.eq(wide, [], "%s %s：牌键不伸出右栏" % [tag, key])
				_close(w)
				_drop_page(page)
	_mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	TOOL.dispose(samples)
