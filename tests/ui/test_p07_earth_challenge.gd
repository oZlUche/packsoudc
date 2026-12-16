## P07-1O · 双盾免费试摆里的可选题目「试一试」：从万神院页的真实入口进；不点不出题、不计时、不限步、不锁东西；
## 点开从现在的摆法起、标 A / B、A 当提示来源；已达成就直接给答案；悬停不算；切回原规则就不算；撤销后不算、再摆回来又算；
## 打开题目前后同样操作得到同样的贡献；「再试一种摆法」回开头、题目和规则留着；收起题目回到普通试摆。
## 退出照 1K：拖动中先放掉拖动，再按回单盾；题目不加返回层、不跨窗口保留；标题栏关窗两窗一起关。
## 1C 两条路线的窗口：模拟远征那条没有题目。存档、编号、全局随机流、user:// 文件都不动，不算发现。
## 中英 × 小中大：题目键、「再试一种摆法」、提示键都不截字、在窗口里、右栏不压按键行；长内容放在可滚动的右栏里。
extends RefCounted

const TOOL := preload("res://tools/p07/earth_paired_trial.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const T1K := preload("res://tests/ui/test_p07_earth_paired_trial.gd")
const W := preload("res://ui/game/p07_earth_demo_window.gd")
const C := preload("res://core/run/faith/p07_earth_challenge.gd")


static func _open_pair(t: TestCase, root: Window, tag: String) -> Array:
	var f: GameFlow = TOOL.make_flow()
	var p: Control = TOOL.make_panel(f, root)
	f.settings.earth_trial = true
	p.refresh()
	var entry := p.find_child("EarthTrial", true, false) as Button
	if entry == null:
		t.check(false, "%s：万神院页有试摆入口" % tag)
		p.queue_free()
		return []
	entry.pressed.emit()
	var s := TOOL.single_of(p)
	if s == null:
		t.check(false, "%s：开出单盾窗" % tag)
		p.queue_free()
		return []
	s.pair_key.pressed.emit()
	var w := s.pair_window
	if w == null:
		t.check(false, "%s：开出双盾窗" % tag)
		s._close()
		p.queue_free()
		return []
	return [f, p, s, w]


static func _a(w: P07EarthDemoWindow) -> int:
	return P07EarthDemo.guard_uid(w.current())


static func _b(w: P07EarthDemoWindow) -> int:
	return P07EarthDemo.other_uid(w.current())


## Contribution of the committed free layout: 1A preview under the window's rule + both shields' block numbers
static func _contrib(w: P07EarthDemoWindow) -> String:
	var bd := w.current()
	var a := _a(w)
	return JSON.stringify([P07EarthDemo.share(bd.board, a, w.core.shared), P07EarthDemo.blocks(bd.board, a, w.core.shared)])


## The same moves, with or without the goal open: A (1,2), B (3,3), trial rule on
static func _solve(w: P07EarthDemoWindow) -> void:
	T1K._drag(w, _b(w), Vector2i(3, 3), true)
	T1K._drag(w, _a(w), Vector2i(1, 2), true)
	if not w.core.shared:
		w.rule_key.pressed.emit()


static func frame_goal_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1O · 万神院 → 单盾 → 双盾：不点「试一试」不出题；同样操作前后贡献一样；点开标 A / B、从现在的摆法起；已达成直接答；悬停、原规则、撤销都不算；再摆回又算；「再试一种摆法」；收起；拖动中先放拖动、再退回单盾原样；再进题目不在；关窗两窗一起关（中、英）")
	var keep_lang := UiText.lang
	T1K._mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var files0 := TOOL.user_files()
		seed(1015)
		var r0 := randi()
		seed(1015)
		var got := _open_pair(t, root, lang)
		if got.is_empty():
			continue
		var f: GameFlow = got[0]
		var p: Control = got[1]
		var s: EarthTrialWindow = got[2]
		var w: P07EarthDemoWindow = got[3]
		var meta0 := JSON.stringify(f.meta.to_dict())
		var uid0 := ItemInstance._next_uid
		var single0 := T1K._single_state(s)
		var a := _a(w)
		var b := _b(w)
		# 不点：没有题目
		t.check(w.goal_key != null and w.goal_key.get_parent() == w._free_row and w.goal_key.text == W.tx("k_goal") and not w.goal_open, "%s：免费试摆的按键行里有「试一试」，默认不开" % lang)
		t.check(w.again_key.get_parent() != w._free_row and not TOOL.has_text(w, "g_head") and w.hint_uid == GridInventory.EMPTY_UID, "%s：没点就不出题、不挑提示来源、「再试一种摆法」不在行里" % lang)
		t.check(w._names[a] != w._names[b] and w._names[a].ends_with(" A") and w._names[b].ends_with(" B"), "%s：两面同名盾分得开（%s / %s）" % [lang, w._names[a], w._names[b]])
		# 没开题目时的同样操作
		_solve(w)
		var plain := _contrib(w)
		var met_plain: Dictionary = w.goal()
		t.check(not TOOL.has_text(w, "g_head") and not TOOL.has_text(w, "g_met"), "%s：没开题目，摆成了也不出题目文字" % lang)
		w.reset_key.pressed.emit()
		if w.core.shared:
			w.rule_key.pressed.emit()
		t.check(P07EarthDemo.at_start(w.current()) and not w.core.shared, "%s：重置、切回原规则，回到开头" % lang)
		# 点开：从现在的摆法起
		T1K._drag(w, a, Vector2i(1, 1), true)
		var before_open := JSON.stringify(w.current().board.to_dict())
		var hist := w.current()._history.size()
		w.goal_key.pressed.emit()
		t.check(w.goal_open and w.goal_key.button_pressed and w.hint_uid == a, "%s：点「试一试」打开题目，A 当提示来源" % lang)
		t.eq([JSON.stringify(w.current().board.to_dict()), w.current()._history.size(), w.core.shared], [before_open, hist, false], "%s：从现在的摆法起，不重置、不记步、不改规则" % lang)
		t.check(TOOL.has_text(w, "g_head") and w._report.text.contains(W.tx("g_ab") % [w._names[a], w._names[b]]), "%s：题目在右栏最前，写明 A、B 是谁" % lang)
		t.check(w._report.text.begins_with(W.tx("g_head")), "%s：题目排在右栏最上面" % lang)
		t.check(w.again_key.get_parent() == w._free_row and w.again_key.disabled, "%s：「再试一种摆法」进按键行，没达成时按不了" % lang)
		t.check(w.example().is_empty() and not w.gap_open, "%s：例子和差距都要自己点才出" % lang)
		# 悬停不算
		T1K._drag(w, b, Vector2i(3, 3), true)
		w.rule_key.pressed.emit()
		T1K._drag(w, a, Vector2i(1, 2), false)
		t.check(w._uid == a and String(w.goal()["state"]) != C.MET and w.again_key.disabled and w._report.text.contains(W.tx("g_drop")) and not TOOL.has_text(w, "g_met"), "%s：拖着 A 悬在解上：不算达成，写「放下之后再判断」" % lang)
		T1K._esc(w)
		t.check(w._uid == 0 and w.visible and s.pair_window == w and w.current().board.get_item(a).origin == Vector2i(1, 1), "%s：拖动中按退出：只放掉拖动，A 回原处，还在双盾" % lang)
		# 放下：达成
		T1K._drag(w, a, Vector2i(1, 2), true)
		var g := w.goal()
		t.eq([g["state"], g["loss"], g["gain"], g["a_extra"], g["b_extra"]], [C.MET, 1, 1, [1, 0], [1, 2]], "%s：放下 + 试用：达成，A 少 1、B 多 1" % lang)
		t.check(TOOL.has_text(w, "g_met") and TOOL.has_text(w, "g_from") and not w.again_key.disabled, "%s：原地写答案（真实名字和数），「再试一种摆法」能按" % lang)
		t.eq(_contrib(w), plain, "%s：打开题目前后，同样的摆法和规则贡献一样" % lang)
		t.eq(met_plain["state"], C.MET, "%s：没开题目时那个摆法也读得出达成（题目只读不改）" % lang)
		# 切回原规则：反例
		w.rule_key.pressed.emit()
		t.check(String(w.goal()["state"]) == C.RULE_OFF and TOOL.has_text(w, "g_rule_off") and w.again_key.disabled, "%s：同一摆法原规则：不算，提示去开试用" % lang)
		w.rule_key.pressed.emit()
		# 撤销不算、再摆回又算
		(w.controls.get_child(0) as Button).pressed.emit()
		t.check(w.current().board.get_item(a).origin == Vector2i(1, 1) and String(w.goal()["state"]) == C.NOT_YET and w.again_key.disabled, "%s：撤销：A 回 (1,1)，又没达成" % lang)
		T1K._drag(w, a, Vector2i(1, 2), true)
		t.eq(w.goal()["state"], C.MET, "%s：再摆回去：又达成" % lang)
		# 收起再开：已达成直接给答案
		w.goal_key.pressed.emit()
		t.check(not w.goal_open and w.hint_uid == GridInventory.EMPTY_UID and not TOOL.has_text(w, "g_head") and w.again_key.get_parent() != w._free_row, "%s：收起：题目、A 的提示来源、「再试一种摆法」都收走" % lang)
		t.eq([w.current().board.get_item(a).origin, w.core.shared], [Vector2i(1, 2), true], "%s：收起不动摆法和规则" % lang)
		w.goal_key.pressed.emit()
		t.check(TOOL.has_text(w, "g_met") and not w.again_key.disabled, "%s：已经达成的摆法再打开：直接给答案" % lang)
		# 「再试一种摆法」
		w.again_key.pressed.emit()
		t.check(P07EarthDemo.at_start(w.current()) and w.goal_open and w.core.shared and String(w.goal()["state"]) == C.NOT_YET and w._hint.text == W.tx("g_reset"), "%s：「再试一种摆法」：回开头，题目和试用规则留着" % lang)
		T1K._drag(w, a, Vector2i(1, 1), true)
		w.again_key.pressed.emit()
		t.check(w.current().board.get_item(a).origin == Vector2i(1, 1) and w.goal_open and w.again_key.disabled, "%s：没达成时按「再试一种摆法」也不动" % lang)
		T1K._drag(w, b, Vector2i(3, 1), true)
		t.eq([w.goal()["state"], w.goal()["loss"], w.goal()["gain"]], [C.MET, 1, 1], "%s：第二种解 A (1,1)、B (3,1)：也达成" % lang)
		# 别的盾当提示来源：题目照样在，提示讲 B
		w.select_source(b)
		t.check(w.hint_uid == b and TOOL.has_text(w, "g_head") and w._report.text.contains(W.tx("h_head") % w._names[b]), "%s：改挑 B 当提示来源：题目还在，提示讲 B" % lang)
		w.select_source(a)
		w.hint_keys["fold"].pressed.emit()
		t.check(w.goal_open and w.hint_uid == GridInventory.EMPTY_UID, "%s：收起提示，题目还在" % lang)
		# 题目不加返回层：退出直接回单盾
		t.check(not w.core.discovered() and w.core.events.size() == 1, "%s：不算发现，没有新的模拟事件" % lang)
		T1K._esc(w)
		t.check(s.pair_window == null and s.visible and s.exclusive and T1K._shown_pairs(p) == 0, "%s：题目开着按退出：直接回单盾（不多一层）" % lang)
		t.eq([T1K._single_state(s), s.pair_key.has_focus()], [single0, true], "%s：单盾原样，焦点在「再借一面盾」" % lang)
		# 再进：题目不在
		s.pair_key.pressed.emit()
		var w2 := s.pair_window
		t.check(w2 != null and w2 != w and not w2.goal_open and not w2.goal_key.button_pressed and not w2.core.shared and P07EarthDemo.at_start(w2.current()) and not TOOL.has_text(w2, "g_head"), "%s：再进是新的一份，题目没带过来" % lang)
		if w2 == null:
			p.queue_free()
			continue
		w2.goal_key.pressed.emit()
		var back := TOOL.back_key(w2)
		back.pressed.emit()
		t.check(s.pair_window == null and s.visible and T1K._shown_pairs(p) == 0, "%s：题目开着按返回：回单盾" % lang)
		# 标题栏关窗：两窗一起关
		s.pair_key.pressed.emit()
		var w3 := s.pair_window
		if w3 == null:
			t.check(false, "%s：第三次进双盾" % lang)
			p.queue_free()
			continue
		w3.goal_key.pressed.emit()
		w3.close_requested.emit()
		t.check(w3.is_queued_for_deletion() and s.is_queued_for_deletion() and TOOL.single_of(p) == null and T1K._shown_pairs(p) == 0, "%s：题目开着按标题栏关窗：两窗一起关" % lang)
		t.eq([JSON.stringify(f.meta.to_dict()) == meta0, ItemInstance._next_uid, randi() == r0, TOOL.user_files() == files0], [true, uid0, true, true], "%s：存档、真实编号、全局随机流、user:// 下的文件都不动" % lang)
		p.queue_free()
	T1K._mute(root, false)
	UiText.lang = keep_lang


static func frame_goal_routes(t: TestCase, root: Window) -> void:
	t.begin("P07-1O · 1C 两条路线的演示窗：免费试摆有「试一试」，模拟远征那条没有题目、也开不了；切回免费题目照旧")
	var keep_lang := UiText.lang
	var db := ItemDatabase.new()
	db.load_dir()
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w: P07EarthDemoWindow = W.open(root, db)
		if w == null:
			t.check(false, "%s：开出 1C 演示窗" % lang)
			continue
		t.check(not w.free_only and w.route == W.FREE and w._free_row.visible and w.goal_key.get_parent() == w._free_row, "%s：1C 免费试摆有「试一试」" % lang)
		w.goal_key.pressed.emit()
		t.check(w.goal_open and TOOL.has_text(w, "g_head"), "%s：1C 免费试摆能打开题目" % lang)
		w.show_route(W.SIM)
		t.check(w.route == W.SIM and not w._free_row.visible and not TOOL.has_text(w, "g_head") and not w._goal_on(), "%s：模拟远征：没有题目文字、按键行藏起" % lang)
		w.goal_open = false
		w.open_goal()
		t.check(not w.goal_open, "%s：模拟远征里开不了题目" % lang)
		w.show_route(W.FREE)
		w.goal_key.pressed.emit()
		t.check(w.goal_open and TOOL.has_text(w, "g_head") and w.core.practice != null, "%s：切回免费：题目照旧，模拟远征那份还在" % lang)
		w._close()
	UiText.lang = keep_lang


static func frame_goal_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1O · 中英 × 小中大：题目开着、已达成时，「试一试」「再试一种摆法」和提示键都不截字、在窗口里；右栏不压按键行；长内容可以滚")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	T1K._mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var got := _open_pair(t, root, tag)
			if got.is_empty():
				continue
			var p: Control = got[1]
			var s: EarthTrialWindow = got[2]
			var w: P07EarthDemoWindow = got[3]
			w.goal_key.pressed.emit()
			_solve(w)
			w.hint_keys["gap"].pressed.emit()
			var stone := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
				w._place_rows()
			t.check(String(w.goal()["state"]) == C.MET and TOOL.has_text(w, "g_met") and not w.again_key.disabled, "%s：已达成，答案在右栏" % tag)
			var keys: Array = []
			for c in w.controls.get_children():
				keys.append(c)
			for row in [w._free_row, w._hint_row]:
				for c in (row as Control).get_children():
					keys.append(c)
			t.check(keys.has(w.goal_key) and keys.has(w.again_key), "%s：「试一试」和「再试一种摆法」都在按键行" % tag)
			T0._fit(t, keys, tag)
			var frame := stone.get_global_rect()
			for k in keys:
				t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
			var scroll_box := w._report.get_parent() as ScrollContainer
			var scroll := scroll_box.get_global_rect()
			t.check(frame.encloses(scroll) and not scroll.intersects(w._free_row.get_global_rect()) and not scroll.intersects(w._hint_row.get_global_rect()), "%s：右栏在窗口里、不压按键行" % tag)
			t.check(scroll_box != null and scroll_box.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "%s：右栏能竖着滚（长内容不挤按键）" % tag)
			var floor_y := w.controls.get_global_rect().end.y
			for k in keys:
				t.check((k as Control).get_global_rect().end.y <= floor_y + 1.0, "%s：「%s」不低于撤销、返回那一行" % [tag, (k as Button).text])
			s._close()
			p.queue_free()
	T1K._mute(root, false)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
