## P07-L2-20 the phalera swap preview window ([P07MarcusHonorPreviewWindow]), zh and en, pressed through its keys:
## marked as practice; seven routes, the first pressed; points, stage and free bag cells shown first; the 8x6 board
## drawn as 48 cell keys; a mouse press on a cell tries it (17 -> 16 free cells, the trial column moves); the keyboard
## moves between cells (left, right, up, down neighbours) and accepts; the current and trial columns side by side;
## corners, off the board, overlap and the same spot: the refused ones keep the trial on the current spot and say why,
## also right after a legal trial; switching back and forth gives the same columns; undo, reset, close and reopen give
## the sample as opened; bronze says it is cells only; a win preview changes only the stage; the pad's back closes and
## gives focus back to the opener; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the two columns side by side
## inside the report, the report's last line inside its scrolled content; every key of every route's every step no
## wider than the left column.
extends RefCounted

const W := preload("res://ui/game/p07_marcus_honor_preview_window.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const PR := preload("res://core/run/faith/p07_marcus_honor_preview_practice.gd")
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


static func _steps(w: P07MarcusHonorPreviewWindow, n: int) -> bool:
	for _i in n:
		if not _press(w.act_keys, w.practice.next_id()):
			return false
	return true


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func frame_marcus_honor_preview_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-20 · 军功牌试摆窗（中、英，按键与格子）：标明演练；七条路线；先显示点数、阶位、空格；48 格可点；鼠标点格试摆 17→16；方向键在格间移动、确认试摆；当前与试摆两列；角落、出界、重叠、同位置，拒绝后试摆列回到当前并写原因；反复切换结果一致；撤销、重置、关闭重开回到初始；铜阶只示位置；预览胜场只改阶；返回关窗并交回焦点；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	var opener := Button.new()
	opener.text = "opener"
	opener.focus_mode = Control.FOCUS_ALL
	root.add_child(opener)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7220)
		var r0 := randi()
		seed(7220)
		var tag: String = lang
		opener.grab_focus()
		var w: P07MarcusHonorPreviewWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		var lg := W.lang()
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.eq(w.route_keys.keys(), PR.ROUTE_ORDER, "%s：七条路线" % tag)
		t.check((w.route_keys["into_bag"] as Button).button_pressed, "%s：第一条路线按下" % tag)
		var rt := w.report_text()
		t.check(rt.contains(w.practice.head_line(lg)) and rt.contains(PR.tx("spare", lg) % 17), "%s：先显示点数、阶位、空格 17" % tag)
		t.eq([w.cell_keys.size(), w.grid.columns], [48, 8], "%s：8×6 棋盘 48 个格键" % tag)
		var nid := w.practice.next_id()
		(w.act_keys[nid] as Button).grab_focus()
		t.check(w.gui_get_focus_owner() == w.act_keys[nid], "%s：下一步键能拿到焦点" % tag)
		# 鼠标：点 A 中心
		(w.cell_keys[Vector2i(1, 2)] as Button).pressed.emit()
		t.eq([w.practice.trial_at, w.practice.shown()["free"]], [Vector2i(1, 2), [17, 16]], "%s：点 A 中心试摆，空格 17 → 16" % tag)
		rt = w.report_text()
		t.check(rt.contains(PR.tx("col_now", lg)) and rt.contains(PR.tx("col_trial", lg)) and rt.contains(PR.tx("pos", lg) % PR.cell_text(Vector2i(1, 2), lg)),
			"%s：当前与试摆两列，试摆列写新位置" % tag)
		t.check(rt.contains(PR.tx("spare_delta", lg) % [17, 16]) and rt.contains(PR.tx("bronze_note", lg)), "%s：写空格变化、铜阶只示位置" % tag)
		t.eq((w.cell_keys[Vector2i(1, 2)] as Button).text, "m", "%s：试摆格标 m" % tag)
		# 键盘：格间移动与确认
		var k12 := w.cell_keys[Vector2i(1, 2)] as Button
		k12.grab_focus()
		t.check(k12.has_focus(), "%s：格键能拿到焦点" % tag)
		var right := k12.get_node_or_null(k12.get_focus_neighbor(SIDE_RIGHT))
		var down := k12.get_node_or_null(k12.get_focus_neighbor(SIDE_BOTTOM))
		t.eq([right, down], [w.cell_keys[Vector2i(2, 2)], w.cell_keys[Vector2i(1, 3)]], "%s：方向键右、下到相邻格" % tag)
		var corner := w.cell_keys[Vector2i(0, 0)] as Button
		t.eq(corner.get_node_or_null(corner.get_focus_neighbor(SIDE_LEFT)), corner, "%s：角上再往外留在原格" % tag)
		(w.cell_keys[Vector2i(5, 1)] as Button).grab_focus()
		(w.gui_get_focus_owner() as Button).pressed.emit()
		t.eq(w.practice.trial_at, Vector2i(5, 1), "%s：确认键试摆聚焦的格" % tag)
		t.check(w.gui_get_focus_owner() == w.cell_keys[Vector2i(5, 1)], "%s：重画后焦点还在这一格" % tag)
		# 撤销、重置
		t.check(_press(w.act_keys, "undo") and w.practice.trial_at == Vector2i(1, 2), "%s：撤销回到上一次试摆" % tag)
		t.check(_press(w.act_keys, "reset") and w.practice.trial_at == P.HERE and w.practice.stack.is_empty(), "%s：重置回到打开时" % tag)
		t.check(not _on(w.act_keys, "undo") and w.list_text().contains(PR.why_text(PR.WHY_NO_UNDO, lg)), "%s：没有可撤销时键灭、写原因" % tag)
		# 角落、出界、重叠、同位置
		t.check(_press(w.route_keys, "corners") and _steps(w, 2), "%s：左上角、右下角" % tag)
		t.eq([w.practice.trial_at, w.practice.shown()["clip"]], [Vector2i(7, 5), 5], "%s：右下角合法，五格裁切" % tag)
		t.check(_steps(w, 1) and not bool(w.practice.last["ok"]), "%s：出界被拒" % tag)
		t.check(w.practice.trial_at == P.HERE and w.report_text().contains(PR.tx("refused", lg) % [PR.cell_text(Vector2i(8, 2), lg), P.text(P.WHY_OUT, lg)]),
			"%s：试摆列回到当前，写出界原因" % tag)
		t.check(_steps(w, 2) and w.practice.trial_at == P.HERE, "%s：先合法再点占用格，试摆列回到当前，不沿用上次" % tag)
		t.check(w.report_text().contains(P.text(P.WHY_TAKEN, lg)) and String(w.hist_lines().back()).contains(P.text(P.WHY_TAKEN, lg)), "%s：写重叠原因并进历史" % tag)
		(w.cell_keys[Vector2i(3, 2)] as Button).pressed.emit()
		t.check(not bool(w.practice.last["ok"]) and String(w.practice.last["why"]) == P.WHY_SAME, "%s：点军功牌自己那一格：就是现在的位置" % tag)
		# 反复切换
		t.check(_press(w.route_keys, "gold_edge") and _steps(w, 1), "%s：金阶挪到左边" % tag)
		var first := w.practice.shown()
		var first_text := w.report_text()
		t.check(_steps(w, 2), "%s：换到右边再换回" % tag)
		t.eq([w.practice.shown(), w.report_text().split(W.tx("g_last"))[0]], [first, first_text.split(W.tx("g_last"))[0]], "%s：换回后两列与变化逐项相同" % tag)
		t.eq([(w.cell_keys[Vector2i(1, 2)] as Button).text, (w.cell_keys[Vector2i(3, 1)] as Button).text], ["4", "1"], "%s：格子上标出物品" % tag)
		t.eq([(w.cell_keys[Vector2i(1, 2)].get_parent() as ColorRect).color, (w.cell_keys[Vector2i(3, 1)].get_parent() as ColorRect).color],
			[W.ROLE_TINT["gained"], W.ROLE_TINT["lost"]], "%s：新增绿、失去红" % tag)
		# 铜阶与胜场
		t.check(_press(w.route_keys, "bronze_only") and _steps(w, 1), "%s：铜阶挪到左边" % tag)
		t.check(w.report_text().contains(PR.tx("bronze_note", lg)) and w.report_text().contains(PR.tx("position_only", lg)), "%s：铜阶明说只有位置" % tag)
		t.check(_steps(w, 1) and w.report_text().contains(PR.tx("stage_up", lg) % [w.practice.compare_now(lg)["before"]["name"], w.practice.compare_now(lg)["after"]["name"]]),
			"%s：预览胜一场核心：铜升银" % tag)
		t.check(w.report_text().contains(PR.tx("win_note", lg) % [PR.tx("core", lg), 5, 0, 5, w.practice.compare_now(lg)["after"]["name"]]),
			"%s：写明胜一场核心 +5、只预览、不发军功" % tag)
		# 关闭后重开
		t.check(_press(w.route_keys, "reopen") and _steps(w, 3), "%s：试摆、改点数、关闭后重开" % tag)
		t.eq([w.practice.points, w.practice.trial_at, w.practice.shown()["free"]], [0, P.HERE, [17, 17]], "%s：重开回到初始样例" % tag)
		t.check(w.list_text().contains(PR.tx("end", lg)), "%s：写明路线走完" % tag)
		w.restart_key.pressed.emit()
		t.eq([w.practice.at, w.hist_lines().size()], [0, 0], "%s：重新开始" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		var ev := InputEventAction.new()
		ev.action = "ui_cancel"
		ev.pressed = true
		w._input(ev)
		t.check(w.is_closed(), "%s：手柄返回关窗" % tag)
		t.check(opener.has_focus(), "%s：关窗后焦点回到打开它的键" % tag)
		_close(w)
		var again: P07MarcusHonorPreviewWindow = W.open(root)
		t.eq([again.practice.route, again.practice.points, again.practice.trial_at, again.hist_lines().size()], ["into_bag", 0, P.HERE, 0], "%s：再打开仍是初始样例" % tag)
		_close(again)
	root.remove_child(opener)
	opener.free()
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


## Drive the window to [param step]
static func _state(w: P07MarcusHonorPreviewWindow, step: String) -> void:
	var walk := {"start": ["into_bag", 0], "moved": ["gold_edge", 1], "refused": ["corners", 3], "win": ["thresholds", 9],
		"bronze": ["bronze_only", 2], "belt": ["belt", 1]}
	var spec: Array = walk[step]
	w.pick_route(String(spec[0]))
	for _i in int(spec[1]):
		w.act(w.practice.next_id())
	w._refresh()


static func frame_marcus_honor_preview_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-20 · 试摆窗中英 × 小中大：打开、挪到左边、出界被拒、胜精英升阶、铜阶胜核心、药水带拒收六个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；当前与试摆两列并排在右栏里；右栏最后一行在可滚动的内容里；七条路线每一步的键都不宽过左栏")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07MarcusHonorPreviewWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "moved", "refused", "win", "bronze", "belt"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.route_keys.values() + w.act_keys.values()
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
				var halves: Array = w.cols.get_children()
				var h0 := (halves[0] as Control).get_global_rect()
				var h1 := (halves[1] as Control).get_global_rect()
				t.check(halves.size() == 2 and not h0.intersects(h1) and h0.end.x <= h1.position.x and h1.end.x <= right.end.x + 0.5,
					"%s %s：当前与试摆两列并排、不重叠、在右栏里" % [tag, step])
				var spill: Array = []
				for half in halves:
					for lb in (half as Node).get_children():
						if (lb as Control).get_global_rect().end.x > (half as Control).get_global_rect().end.x + 0.5:
							spill.append((lb as Label).text)
				t.eq(spill, [], "%s %s：两列里的行不伸出本列" % [tag, step])
				var grid_r := w.grid.get_global_rect()
				t.check(grid_r.end.x <= right.end.x + 0.5, "%s %s：棋盘在右栏里" % [tag, step])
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
			t.eq(too_wide, [], "%s：七条路线每一步的键都不宽过左栏" % tag)
			w._process(0.0)
			t.eq((w._list.get_parent() as ScrollContainer).scroll_horizontal, 0, "%s：左栏不横着滚" % tag)
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
