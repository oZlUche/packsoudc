## P07-L2-19 the Marcus' Guard practice window ([P07MarcusGuardWindow]), zh and en, pressed through its keys: marked
## as practice; eight routes, the first pressed; the next step's key is the primary one and takes keyboard focus, focus
## stays on a step key after the copy changes; the 8x6 board copy is drawn with the main shield and the other shields
## told apart; adding round shields one by one shows 7, 9, 11 with the old and new value, another character gets 5 with
## the usual rule named; an independent source above the group explains why one more shield gave nothing; a refused
## step names its reason in the history and leaves the copy as it was; failing and aegis lines say they are deduced;
## a free key works without moving the route on; cancel and reopen give the copy as opened; start over goes back to the
## first step; the pad's back closes; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in seven states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line inside
## its scrolled content; every key of every route's every step no wider than the left column.
extends RefCounted

const W := preload("res://ui/game/p07_marcus_guard_window.gd")
const B := preload("res://core/run/faith/p07_marcus_guard_board.gd")
const PR := preload("res://core/run/faith/p07_marcus_guard_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _mute(root: Node, quiet: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


static func _on(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	return b != null and is_instance_valid(b) and not b.disabled


static func _press(keys: Dictionary, k: Variant) -> bool:
	if not _on(keys, k):
		return false
	(keys[k] as Button).pressed.emit()
	return true


static func _steps(w: P07MarcusGuardWindow, n: int) -> bool:
	for _i in n:
		if not _press(w.act_keys, w.practice.next_id()):
			return false
	return true


static func _win(w: P07MarcusGuardWindow) -> String:
	return P07MarcusGuard.shown(int(B.look(w.practice.state, w.practice.db)["guard"]["win"]))


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func frame_marcus_guard_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-19 · 马库斯协防演练窗（中、英，按键操作）：标明演练；八条路线；下一步是主键、能拿焦点、换步不丢；画出 8×6 棋盘副本并分出主副盾；一面一面加圆盾 7、9、11 并写旧值新值；换人 5 并写原规则；独立来源更高时说明加盾不涨；被拒写原因、副本不变；失效与庇护标推演；空闲键不推进路线；取消与重开回到打开时；重新开始；手柄返回关窗；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7219)
		var r0 := randi()
		seed(7219)
		var tag: String = lang
		var w: P07MarcusGuardWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		var lg := W.lang()
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.eq(w.route_keys.keys(), PR.ROUTE_ORDER, "%s：八条路线" % tag)
		t.check((w.route_keys["add_up"] as Button).button_pressed, "%s：第一条路线按下" % tag)
		var nid := w.practice.next_id()
		(w.act_keys[nid] as Button).grab_focus()
		t.check(w.gui_get_focus_owner() == w.act_keys[nid], "%s：下一步键能拿到焦点" % tag)
		t.check(w.grid != null and w.grid.get_child_count() == 8 * 6, "%s：画出马库斯 8×6 棋盘副本" % tag)
		var wins: Array = []
		for _i in 3:
			t.check(_steps(w, 1), "%s：移入下一面圆盾" % tag)
			wins.append(_win(w))
		t.eq(wins, ["7", "9", "11"], "%s：5 → 7 → 9 → 11" % tag)
		t.check(w.act_keys.values().has(w.gui_get_focus_owner()), "%s：换步后焦点还在步骤键上" % tag)
		var rt := w.report_text()
		t.check(rt.contains(PR.tx("change", lg) % [String(w.practice.last["names"][lg]), w.practice.result_text(w.practice.last["before"]["guard"], lg),
			w.practice.result_text(w.practice.last["after"]["guard"], lg)]), "%s：写旧值与新值" % tag)
		var main_cells := 0
		var second_cells := 0
		for c in w.grid.get_children():
			var col := (c as ColorRect).color
			main_cells += 1 if col == W.ROLE_TINT["main"] else 0
			second_cells += 1 if col == W.ROLE_TINT["second"] else 0
		t.eq([main_cells, second_cells], [4, 12], "%s：主盾 4 格、副盾 12 格颜色分开" % tag)
		t.check(_steps(w, 1), "%s：换给安德烈乌斯" % tag)
		t.check(_win(w) == "5" and w.report_text().contains(PR.tx("rule_other", lg)), "%s：同一套装备换人是 5，写明原规则" % tag)
		t.check(_steps(w, 2), "%s：换回马库斯、移出一面" % tag)
		t.eq(_win(w), "9", "%s：移出后回到 9" % tag)
		# 独立来源压过盾组：加盾不涨
		t.check(_press(w.route_keys, "other_wins") and _steps(w, 1), "%s：天生 14 时再加一面圆盾" % tag)
		rt = w.report_text()
		t.check(_win(w) == "14" and rt.contains(PR.tx("flat_other", lg)) and rt.contains(PR.tx("beaten", lg).split("%")[0]), "%s：说明加盾没涨的原因" % tag)
		# 被拒：原因进历史，副本不变
		t.check(_press(w.route_keys, "fail_restore") and _steps(w, 1), "%s：主盾失效" % tag)
		t.check(_win(w) == "7" and w.report_text().contains(PR.tx("fail_note", lg)), "%s：副盾接替，标推演" % tag)
		t.check(_steps(w, 4), "%s：恢复、另一面失效、换人、换回" % tag)
		var s0: Dictionary = w.practice.state.duplicate(true)
		t.check(_steps(w, 1) and not bool(w.practice.last["ok"]), "%s：恢复没失效的盾被拒" % tag)
		t.eq(B.diff(w.practice.state, s0), [], "%s：被拒不改副本" % tag)
		t.check(String(w.hist_lines().back()).contains(PR.why_text(B.WHY_NOT_FAILED, lg)), "%s：历史写原因" % tag)
		# 庇护：标推演
		t.check(_press(w.route_keys, "aegis") and _steps(w, 2), "%s：庇护 8、12" % tag)
		t.check(w.report_text().contains(PR.tx("aegis_line", lg).split("%")[0]), "%s：庇护行标推演" % tag)
		# 空闲键：不推进路线
		var at0 := w.practice.at
		t.check(_press(w.act_keys, "ch:brutus"), "%s：空闲键换给布鲁图斯" % tag)
		t.eq([_win(w), w.practice.at], ["5", at0], "%s：值变成 5，路线没往前走" % tag)
		t.check(not _on(w.act_keys, "ch:brutus") and w.list_text().contains(PR.why_text(B.WHY_SAME, lg)), "%s：同一个人的键灭、写原因" % tag)
		# 取消与重开
		t.check(_press(w.route_keys, "cancel_reopen") and _steps(w, 3), "%s：移入、加临时、取消" % tag)
		t.check(w.report_text().contains(PR.tx("opened", lg)), "%s：取消后与打开时相同" % tag)
		t.check(_steps(w, 2) and w.report_text().contains(PR.tx("opened", lg)), "%s：重开后与打开时相同" % tag)
		t.eq(w.practice.next_id(), "", "%s：路线走完" % tag)
		t.check(w.list_text().contains(PR.tx("end", lg)), "%s：写明路线走完" % tag)
		w.restart_key.pressed.emit()
		t.eq([w.practice.at, w.hist_lines().size(), _win(w)], [0, 0, "5"], "%s：重新开始" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		var ev := InputEventAction.new()
		ev.action = "ui_cancel"
		ev.pressed = true
		w._input(ev)
		t.check(w.is_closed(), "%s：手柄返回关窗" % tag)
		_close(w)
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


## Drive the window to [param step]
static func _state(w: P07MarcusGuardWindow, step: String) -> void:
	var walk := {"start": ["add_up", 0], "four": ["add_up", 3], "beaten": ["other_wins", 1], "failed": ["fail_restore", 3],
		"aegis": ["aegis", 2], "apart": ["scatter", 1], "reopen": ["cancel_reopen", 5]}
	var spec: Array = walk[step]
	w.pick_route(String(spec[0]))
	for _i in int(spec[1]):
		w.act(w.practice.next_id())
	w._refresh()


static func frame_marcus_guard_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-19 · 协防演练窗中英 × 小中大：开始、四盾方阵、独立来源压过、失效、庇护推演、散放换人、重开七个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行在可滚动的内容里；八条路线每一步的键都不宽过左栏")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07MarcusGuardWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "four", "beaten", "failed", "aegis", "apart", "reopen"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.keys().values()
				t.check(list_keys.size() > 0, "%s %s：左栏有键" % [tag, step])
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠" % [tag, step])
				var one_line := w._badge.get_theme_font("font").get_string_size(w._badge.text, HORIZONTAL_ALIGNMENT_LEFT, -1, w._badge.get_theme_font_size("font_size")).x
				t.check(one_line <= w._badge.size.x + 0.5, "%s %s：标题一行放得下（%.0f ≤ %.0f）" % [tag, step, one_line, w._badge.size.x])
				var wide: Array = []
				for k in list_keys:
					var kr := (k as Control).get_global_rect()
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					if cr.end.x > (list.end.x if w._list.is_ancestor_of(c) else right.end.x) + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：每行不伸出栏外" % [tag, step])
				var last := w._right.get_child(w._right.get_child_count() - 1) as Control
				var bottom := last.position.y + last.size.y
				var full := w._right.get_combined_minimum_size().y
				t.check(bottom <= w._right.size.y + 0.5 and w._right.size.y + 0.5 >= full and w._right.get_parent() is ScrollContainer,
					"%s %s：右栏最后一行在可滚动的内容里（%.0f ≤ %.0f）" % [tag, step, bottom, w._right.size.y])
			var too_wide: Array = []
			for id in PR.ROUTE_ORDER:
				w.pick_route(id)
				while true:
					for k in w.act_keys.values():
						if (k as Button).get_combined_minimum_size().x > W.LIST_RECT.size.x - W.KEY_SPARE + 0.5:
							too_wide.append("%s %d %s" % [id, w.practice.at, (k as Button).text])
					if w.practice.next_id() == "":
						break
					w.act(w.practice.next_id())
			t.eq(too_wide, [], "%s：八条路线每一步的键都不宽过左栏" % tag)
			w._process(0.0)
			t.eq((w._list.get_parent() as ScrollContainer).scroll_horizontal, 0, "%s：左栏不横着滚" % tag)
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
