## P07-1K · 在免费试摆中再借一面盾：万神院单盾试摆窗加「再借一面盾」，另开只有免费试摆的双盾窗（借用、免费、无奖励）。
## 从万神院页的真实按键进：开关关着没入口；单盾改摆、关一张牌；切双盾（单盾窗藏起、不再是模态）；对角无效 → 共边有效；
## 同一布局切规则，来源少几、目标多几、盾自身格挡不变；双盾的撤销只动双盾；返回 / 退出键回单盾，棋盘、牌开关、撤销记录、焦点照旧；
## 再进是新的一份；拖动中先放掉拖动；返回按两次只回一次；双盾窗自己的关窗键两窗一起关。缺盾的定义时不给入口、不开空窗。
## 前后比对存档、真实编号、全局随机流和 user:// 下的文件，没有发现。中英 × 小中大：按键不截字、都在窗口里、互不压。
extends RefCounted

const TOOL := preload("res://tools/p07/earth_paired_trial.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _at(w: Window, c: Vector2i) -> Vector2:
	var g: InventoryView = w.get("grid")
	return g.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * g.cell_px


static func _drag(w: Window, uid: int, to: Vector2i, drop: bool) -> void:
	w.call("_begin", uid, Vector2i.ZERO, [] as Array[int])
	w.call("_hover", _at(w, to))
	if drop:
		w.call("_drop", _at(w, to))


static func _esc(w: Window) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	w.call("_handle", ev)


static func _single_state(s: EarthTrialWindow) -> String:
	return JSON.stringify([s.earth().board.to_dict(), s.earth()._history.size(), s.earth().has_card(EarthHeavenPerk.PILLAR),
		s.earth().has_card(EarthHeavenPerk.ROCK), s.earth().has_card(EarthHeavenPerk.SKY)])


static func _blocks(w: P07EarthDemoWindow) -> Dictionary:
	var bd := w.current()
	return P07EarthDemo.blocks(bd.board, P07EarthDemo.guard_uid(bd), w.core.shared)


## Pair windows of [param panel] still on show
static func _shown_pairs(panel: Node) -> int:
	var n := 0
	for c in panel.get_children():
		if c is P07EarthDemoWindow and not (c as Node).is_queued_for_deletion() and (c as Window).visible:
			n += 1
	return n


static func _mute(root: Window, on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func frame_paired_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1K · 万神院：开关关着没入口；单盾改摆关牌 → 再借一面盾 → 对角无效改共边 → 切规则 → 撤销只动双盾 → 返回单盾原样、焦点在键上 → 单盾撤销 → 再进是新的 → 拖动中按退出 → 退出回单盾 → 拖动中按键 → 返回两次 → 关窗两窗一起关；存档、编号、随机流、文件都不动（中、英）")
	var keep_lang := UiText.lang
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var files0 := TOOL.user_files()
		var f: GameFlow = TOOL.make_flow()
		var p: Control = TOOL.make_panel(f, root)
		var meta0 := JSON.stringify(f.meta.to_dict())
		var uid0 := ItemInstance._next_uid
		seed(4242)
		var r0 := randi()
		seed(4242)
		f.settings.earth_trial = false
		p.refresh()
		t.check(p.find_child("EarthTrial", true, false) == null, "%s：开关关着，万神院没有试摆入口" % lang)
		f.settings.earth_trial = true
		p.refresh()
		var entry := p.find_child("EarthTrial", true, false) as Button
		t.check(entry != null, "%s：开关开着有入口" % lang)
		if entry == null:
			continue
		entry.pressed.emit()
		var s := TOOL.single_of(p)
		t.check(s != null and s.visible and s.exclusive, "%s：按入口开出单盾试摆窗（模态）" % lang)
		if s == null:
			continue
		t.eq([s.pair_key.text, s.pair_note.text], [EarthTrialWindow.pair_tx("key"), EarthTrialWindow.pair_tx("note")], "%s：「再借一面盾」和注明（另开、免费、无奖励）" % lang)
		var shield := s.earth().shield_uid()
		# 单盾：改摆、关一张牌
		_drag(s, shield, Vector2i(1, 1), true)
		(s.card_keys[EarthHeavenPerk.PILLAR] as Button).pressed.emit()
		t.eq([s.earth().board.get_item(shield).origin, s.earth().can_undo(), s.earth().has_card(EarthHeavenPerk.PILLAR)], [Vector2i(1, 1), true, false], "%s：单盾移到 (1,1)、记一步，支柱牌关掉" % lang)
		var single0 := _single_state(s)
		s.pair_key.grab_focus()
		# 切双盾
		s.pair_key.pressed.emit()
		var w := s.pair_window
		t.check(w != null and w.visible and w.exclusive, "%s：双盾窗开出、是模态" % lang)
		if w == null:
			continue
		t.check(not s.visible and not s.exclusive and not s.pair_key.has_focus(), "%s：单盾窗藏起、不是模态、键上没焦点（同时只有一个能操作）" % lang)
		t.eq([w.free_only, w.route, w._routes.visible, w._sim_row.visible, w._free_row.visible, w.title], [true, P07EarthDemoWindow.FREE, false, false, true, P07EarthDemoWindow.tx("title_pair")], "%s：只有免费试摆：没有路线页签、没有模拟远征的键" % lang)
		t.check(TOOL.has_text(w, "lead_pair") and TOOL.has_text(w, "rule_orig"), "%s：写明另开、借用、免费、无奖励，原规则" % lang)
		w.show_route(P07EarthDemoWindow.SIM)
		t.eq([w.route, w._sim_row.visible, w.trial == w.core.free], [P07EarthDemoWindow.FREE, false, true], "%s：要模拟远征也不切" % lang)
		var bd := w.current()
		var a := P07EarthDemo.guard_uid(bd)
		var b := P07EarthDemo.other_uid(bd)
		t.eq([bd.board.get_item(a).origin, bd.board.get_item(b).origin, w.grid.badges.get(a, ""), w.grid.badges.get(b, "")], [Vector2i(0, 0), Vector2i(0, 4), P07EarthDemoWindow.tx("badge_free"), P07EarthDemoWindow.tx("badge_free")], "%s：两面借来的盾在 (0,0)、(0,4)，都标「借」" % lang)
		# 对角无效 → 共边有效
		_drag(w, a, Vector2i(1, 1), true)
		_drag(w, b, Vector2i(3, 3), true)
		w.select_source(a)
		w.hint_keys["gap"].pressed.emit()
		t.check(String(P07EarthDemo.share(bd.board, a, false)["reason"]) != P07EarthShare.REASON_SHARED and w.benefit_uid == GridInventory.EMPTY_UID and TOOL.has_text(w, "hg_diagonal"), "%s：A (1,1)、B (3,3) 只是对角：不传，提示写要共边" % lang)
		_drag(w, a, Vector2i(1, 2), true)
		var orig := _blocks(w)
		t.eq([orig[a]["extra"], orig[b]["extra"], w.benefit_uid], [1, 1, b], "%s：A 移到 (1,2) 与 B 共边：原规则 A +1、B +1，B 受益" % lang)
		w.rule_key.pressed.emit()
		var now := _blocks(w)
		t.eq([int(orig[a]["extra"]) - int(now[a]["extra"]), int(now[b]["extra"]) - int(orig[b]["extra"])], [1, 1], "%s：同一布局切试用：来源少 1、目标多 1" % lang)
		t.eq([now[a]["body"], now[b]["body"], int(now[a]["total"]) + int(now[b]["total"])], [orig[a]["body"], orig[b]["body"], int(orig[a]["total"]) + int(orig[b]["total"])], "%s：盾自身格挡不变，合计不变" % lang)
		t.check(TOOL.has_text(w, "compare") and TOOL.has_text(w, "rule_trial"), "%s：右栏写原规则对照试用" % lang)
		w._undo()
		t.eq([bd.board.get_item(a).origin, _single_state(s)], [Vector2i(1, 1), single0], "%s：双盾撤销只动双盾，单盾不变" % lang)
		w.reset_key.pressed.emit()
		t.eq([bd.board.get_item(a).origin, bd.board.get_item(b).origin, _single_state(s)], [Vector2i(0, 0), Vector2i(0, 4), single0], "%s：双盾重置只动双盾" % lang)
		t.check(not w.core.discovered() and w.core.events.size() == 1, "%s：没有发现，没有新的模拟事件（只有开窗那一条）" % lang)
		# 返回
		var back := TOOL.back_key(w)
		back.pressed.emit()
		t.check((w.is_queued_for_deletion() or not w.visible) and s.pair_window == null and _shown_pairs(p) == 0, "%s：返回关掉双盾窗" % lang)
		t.check(s.visible and s.exclusive, "%s：单盾窗回来、是模态" % lang)
		t.eq([_single_state(s), (s.card_keys[EarthHeavenPerk.PILLAR] as Button).button_pressed, s.pair_key.has_focus()], [single0, false, true], "%s：棋盘、牌开关、撤销记录照旧，焦点回到「再借一面盾」" % lang)
		s._undo()
		t.eq(s.earth().board.get_item(shield).origin, Vector2i(0, 1), "%s：单盾撤销回 (0,1)" % lang)
		# 再进：新的一份
		s.pair_key.pressed.emit()
		var w2 := s.pair_window
		t.check(w2 != null and w2 != w, "%s：再进开新的双盾窗" % lang)
		if w2 == null:
			continue
		var bd2 := w2.current()
		var a2 := P07EarthDemo.guard_uid(bd2)
		t.eq([bd2.board.get_item(a2).origin, bd2._history.size(), w2.core.shared, w2.hint_uid], [Vector2i(0, 0), 0, false, GridInventory.EMPTY_UID], "%s：新的一份：A 在 (0,0)、没有撤销记录、原规则、没有提示" % lang)
		_drag(w2, a2, Vector2i(2, 2), false)
		_esc(w2)
		t.eq([w2._uid, bd2.board.get_item(a2).origin, w2.visible, s.visible], [0, Vector2i(0, 0), true, false], "%s：拖动中按退出：只放掉拖动，还在双盾" % lang)
		_esc(w2)
		t.check(s.pair_window == null and s.visible and s.exclusive and _shown_pairs(p) == 0 and s.pair_key.has_focus(), "%s：再按退出回单盾，焦点在键上" % lang)
		# 拖动中按键：先放掉拖动
		_drag(s, shield, Vector2i(2, 2), false)
		t.check(s._uid != 0, "%s：单盾正在拖" % lang)
		s.pair_key.pressed.emit()
		var w3 := s.pair_window
		t.check(s._uid == 0 and s.earth().board.get_item(shield).origin == Vector2i(0, 1) and w3 != null and w3.visible and not s.visible, "%s：拖动中按「再借一面盾」：拖动先放掉（盾不动），再开双盾" % lang)
		if w3 == null:
			continue
		var k3 := TOOL.back_key(w3)
		k3.pressed.emit()
		k3.pressed.emit()
		w3._close()
		t.check(s.visible and s.exclusive and s.pair_window == null and _shown_pairs(p) == 0, "%s：返回按两次、再关一次：只回一次单盾" % lang)
		s.pair_key.pressed.emit()
		t.check(s.pair_window != null and s.pair_window.visible, "%s：连续切换后还能再进" % lang)
		s.pair_key.pressed.emit()
		t.eq(_shown_pairs(p), 1, "%s：开着时再按（单盾窗已藏）不会多开" % lang)
		# 双盾窗自己的关窗键：两窗一起关
		var w4 := s.pair_window
		w4.close_requested.emit()
		t.check(w4.is_queued_for_deletion() and s.is_queued_for_deletion() and TOOL.single_of(p) == null and _shown_pairs(p) == 0, "%s：双盾窗的关窗键：两窗一起关" % lang)
		t.check(p.is_inside_tree() and p.find_child("EarthTrial", true, false) != null, "%s：万神院页和入口还在" % lang)
		t.eq([JSON.stringify(f.meta.to_dict()) == meta0, ItemInstance._next_uid, randi() == r0, TOOL.user_files() == files0], [true, uid0, true, true], "%s：存档、真实编号、全局随机流、user:// 下的文件都不动" % lang)
		p.queue_free()
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_paired_missing(t: TestCase, root: Window) -> void:
	t.begin("P07-1K · 缺双盾的定义：内容里没有借用盾就不给「再借一面盾」、按了也不开空窗；单盾照常能摆、能重置")
	t.check(not EarthTrialWindow.pair_available(null), "没有物品表：不给")
	var items := ItemDatabase.new()
	items.load_dir()
	t.check(EarthTrialWindow.pair_available(items), "现有内容：给")
	var host := Control.new()
	root.add_child(host)
	var s := EarthTrialWindow.open(host, items)
	t.check(s != null and s.pair_key != null and s._pair_box.visible, "开出单盾窗，有「再借一面盾」")
	if s == null:
		host.queue_free()
		return
	var scroll := s._report.get_parent() as Control
	var top0 := scroll.position.y
	# 开窗之后内容里没了这面盾（单盾窗里那面已经借出来了）
	items._defs.erase(P07EarthDemo.SHIELD)
	t.check(not EarthTrialWindow.pair_available(items), "内容里没有借用盾：不给")
	var got := s.open_pair()
	t.check(got == null and s.pair_window == null and _shown_pairs(host) == 0, "按了不开窗")
	t.check(s.visible and s.exclusive and not s._pair_box.visible, "单盾窗还在、还是模态；键和注明收起，不留按了没反应的键")
	t.eq([scroll.position.y, scroll.size.y], [72.0, 520.0], "右栏回到原来的位置和高度（之前从 %.0f 起）" % top0)
	var shield := s.earth().shield_uid()
	_drag(s, shield, Vector2i(1, 1), true)
	t.eq(s.earth().board.get_item(shield).origin, Vector2i(1, 1), "单盾照常能摆")
	s.reset()
	t.eq(s.earth().board.get_item(shield).origin, Vector2i(0, 1), "单盾照常能重置")
	s._close()
	host.queue_free()


static func frame_paired_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1K · 中英 × 小中大：单盾窗的「再借一面盾」和注明、双盾窗（只有免费试摆）的按键都不截字、都在窗口里；右栏不压键和注明")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var f: GameFlow = TOOL.make_flow()
			f.settings.earth_trial = true
			var p: Control = TOOL.make_panel(f, root)
			var s: EarthTrialWindow = p.open_trial()
			if s == null:
				t.check(false, "%s：开出单盾窗" % tag)
				p.queue_free()
				continue
			var stone := s.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone)
			var keys: Array = [s.pair_key]
			for c in s.controls.get_children():
				keys.append(c)
			T0._fit(t, keys, tag + " single")
			var frame := stone.get_global_rect()
			var scroll := (s._report.get_parent() as Control).get_global_rect()
			var box := s._pair_box.get_global_rect()
			var note := s.pair_note.get_global_rect()
			t.check(frame.encloses(s.pair_key.get_global_rect()) and frame.encloses(note) and frame.encloses(scroll), "%s：键、注明、右栏都在单盾窗里" % tag)
			t.check(note.end.x <= frame.end.x and s.pair_note.get_minimum_size().x <= 475.0, "%s：注明一行放得下（%.0f）" % [tag, s.pair_note.get_minimum_size().x])
			t.check(not scroll.intersects(box) and not scroll.intersects(s.pair_key.get_global_rect()) and not scroll.intersects(note), "%s：右栏不压键和注明" % tag)
			for k in s.card_keys.values():
				t.check(not scroll.intersects((k as Control).get_global_rect()), "%s：右栏不压示例牌开关" % tag)
			var w := s.open_pair()
			if w == null:
				t.check(false, "%s：开出双盾窗" % tag)
				s._close()
				p.queue_free()
				continue
			var stone2 := w.get_child(0) as Control
			for _i in 6:
				T0._lay_out(stone2)
				w._place_rows()
			var keys2: Array = []
			for c in w.controls.get_children():
				keys2.append(c)
			for row in [w._free_row, w._hint_row]:
				for c in (row as Control).get_children():
					keys2.append(c)
			T0._fit(t, keys2, tag + " pair")
			var frame2 := stone2.get_global_rect()
			var scroll2 := (w._report.get_parent() as Control).get_global_rect()
			for k in keys2:
				t.check(frame2.encloses((k as Control).get_global_rect()), "%s：双盾「%s」在窗口里" % [tag, (k as Button).text])
			t.check(frame2.encloses(scroll2) and not scroll2.intersects(w._free_row.get_global_rect()) and not scroll2.intersects(w._hint_row.get_global_rect()), "%s：双盾右栏在窗口里、不压按键行" % tag)
			t.eq((w._report.get_parent() as Control).position.y, P07EarthDemoWindow.REPORT_TOP_FREE, "%s：没有页签，右栏从顶上开始" % tag)
			s._close()
			p.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
