## P07-L2-17 the three-trip practice window ([P07AndreusCombosWindow]), zh and en, pressed through its keys:
## marked as practice; trip 1 picks its four cards; walking far away is greyed with the reason; two Marks and peek 3
## (insight 5); a second peek is gone; the ambush with Rush: 140 left, 3.2 s against 0.9 s, every attack listed; a lost
## fight opens the ransom: two items cover 110, nothing to pay; the same request gives the first result; the map
## comparison shows; trip 2: steal with Eye (two offered), pick, Vanish gets away (the foe stays), walk to B for the second
## Mark, back at E as a second encounter, feint uses two sure dodges; trip 3: Hide 21%, lost after a feint, a 70 item counts
## 105 and haggle is off, swapped for a 40 item, haggle on, paid for one Wits; the ID list shows none missing; the Back key takes
## focus and keeps it through a step; the pad's back closes; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut and inside their column, title, columns and key row
## not on top of each other, the badge on one line, every line inside its column, the report's last line inside its
## scrolled content.
extends RefCounted

const W := preload("res://ui/game/p07_andreus_combos_window.gd")
const SC := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const TR := preload("res://core/run/faith/p07_andreus_combos_trip.gd")
const PR := preload("res://core/run/faith/p07_andreus_combos_practice.gd")
const AC := preload("res://core/run/faith/p07_action_choice.gd")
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


static func _press(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _on(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	return b != null and is_instance_valid(b) and not b.disabled


static func _pick(w: P07AndreusCombosWindow) -> bool:
	for k in w.act_keys:
		if String(k).begins_with("pick:"):
			return _press(w.act_keys, k)
	return false


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func frame_andreus_combos_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-17 · 十张专属牌三趟演练窗（中、英，按键操作）：标明演练；第一趟四张；走不到的点键灭写原因；两处暗记再探 3 洞察 5；不能补探；抢先偷袭余 140、3.2 秒对 0.9 秒、逐次列出；打输两件抵 110 不补金；同一请求回原结果；地图对照；第二趟眼力两件候选、趁乱脱身留点、到 B 拿第二枚暗记、回 E 是第二次遭遇、假退两次必闪；第三趟躲藏 21%、假退输后 70 抵 105 讨价关、换 40 开讨价用 1 次；牌号清单无差；返回键能拿焦点、换步不丢；手柄返回关窗；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7217)
		var r0 := randi()
		seed(7217)
		var tag: String = lang
		var w: P07AndreusCombosWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		var lg := W.lang()
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.eq((w.practice.state["cards"] as Array).size(), 4, "%s：第一趟四张" % tag)
		t.check(_on(w.trip_keys, "1") and (w.trip_keys["1"] as Button).button_pressed, "%s：第一趟键按下" % tag)
		# 起点只能走到 A
		t.eq(w.act_keys.keys().filter(func(k): return String(k).begins_with("walk:")), ["walk:A"], "%s：起点只列相邻点" % tag)
		for id in ["walk:A", "walk:C", "walk:B", "probe:3"]:
			t.check(_press(w.act_keys, id), "%s：按 %s" % [tag, id])
		t.eq([TR.insight(w.practice.state), int(w.practice.state["countdown"])], [5, 6], "%s：两处暗记再探 3：洞察 5、倒计时 6" % tag)
		t.check(not w.act_keys.has("probe:1") or not _on(w.act_keys, "probe:1"), "%s：不能补探" % tag)
		t.check(w.list_text().contains(SC.text(SC.X_PROBED, lg)), "%s：写明已经探过" % tag)
		# 键盘：底部两个石键能拿焦点（左栏小键只用指针，与其他演练窗一致）
		w.back_key.grab_focus()
		t.check(w.gui_get_focus_owner() == w.back_key, "%s：返回键能拿到焦点" % tag)
		t.check(_press(w.act_keys, "walk:E"), "%s：走到 E" % tag)
		t.check(w.gui_get_focus_owner() == w.back_key, "%s：换步后焦点还在返回键上" % tag)
		t.check(_press(w.act_keys, AC.A_AMBUSH), "%s：偷袭" % tag)
		var f: Dictionary = w.practice.state["fight"]
		t.eq([f["start_hp"], f["foe_first"], f["me_first"]], [140, 32, 9], "%s：抢先 + 两处暗记：余 140、3.2 秒对 0.9 秒" % tag)
		t.eq(w.event_lines().size(), (f["rows"] as Array).size(), "%s：逐次列出" % tag)
		t.check(w.report_text().contains(w.event_lines()[0]), "%s：右栏有逐次" % tag)
		t.check(_press(w.act_keys, TR.A_LOSE), "%s：打输" % tag)
		for id in ["tray:t70", "tray:t40", "pay"]:
			t.check(_press(w.act_keys, id), "%s：按 %s" % [tag, id])
		t.eq([w.practice.state["outcome"], w.practice.state["coins"], w.practice.state["left"]], [TR.O_PAID, 30, 2], "%s：两件抵 110、不补金不耗次" % tag)
		t.check(_press(w.check_keys, "same"), "%s：同一请求再发" % tag)
		t.eq(w.message, W.tx("m_replay"), "%s：回原结果" % tag)
		t.check(_press(w.check_keys, "map"), "%s：地图对照" % tag)
		t.check(w.report_text().contains(SC.text("second_past", lg)) and w.report_text().contains(SC.text("two_marks_probe3", lg)), "%s：地图对照显示" % tag)
		# 第二趟
		t.check(_press(w.trip_keys, "2"), "%s：第二趟" % tag)
		for id in ["walk:A", "probe:2", "walk:E", AC.A_STEAL]:
			t.check(_press(w.act_keys, id), "%s：按 %s" % [tag, id])
		t.eq(w.act_keys.keys().filter(func(k): return String(k).begins_with("pick:")).size(), 2, "%s：眼力两件候选" % tag)
		t.check(_pick(w), "%s：选一件" % tag)
		t.check(_press(w.act_keys, AC.A_CHAOS), "%s：趁乱脱身" % tag)
		t.eq([w.practice.state["outcome"], w.practice.state["left"]], [TR.O_STAY, 2], "%s：脱身留点、不耗次" % tag)
		t.check(_press(w.act_keys, "walk:B"), "%s：走到 B" % tag)
		t.eq((w.practice.state["scout"]["marks"] as Array).size(), 2, "%s：B 处第二枚暗记" % tag)
		t.check(_press(w.act_keys, "walk:E"), "%s：回 E" % tag)
		t.eq(int(w.practice.state["enc"]), 2, "%s：第二次遭遇" % tag)
		t.check(_press(w.act_keys, AC.A_FEINT), "%s：假退迎战" % tag)
		t.eq(int(w.practice.state["fight"]["sure"]), 2, "%s：两次必闪" % tag)
		# 第三趟
		t.check(_press(w.trip_keys, "3"), "%s：第三趟" % tag)
		for id in ["walk:A", "walk:E", AC.A_FEINT]:
			t.check(_press(w.act_keys, id), "%s：按 %s" % [tag, id])
		t.eq(int(w.practice.state["fight"]["hide"]["pct"]), 21, "%s：躲藏 21%%" % tag)
		t.check(_press(w.act_keys, TR.A_LOSE) and _press(w.act_keys, "tray:t70"), "%s：打输、放上 70" % tag)
		t.check(not _on(w.act_keys, TR.A_HAGGLE), "%s：抵足后讨价键灭" % tag)
		t.check(_press(w.act_keys, "tray:t70") and _press(w.act_keys, "tray:t40") and _press(w.act_keys, TR.A_HAGGLE), "%s：换 40、开讨价" % tag)
		t.check(_press(w.act_keys, TR.A_PAY), "%s：成交" % tag)
		t.eq([w.practice.state["coins"], w.practice.state["left"]], [50, 2], "%s：讨价用 1 次、不补金" % tag)
		t.check(_press(w.check_keys, "ids"), "%s：牌号清单" % tag)
		t.check(w.report_text().contains(W.tx("g_ids") % [10, W.tx("none")]), "%s：应测 10、无差" % tag)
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


## Drive a fresh window to [param step]
static func _state(w: P07AndreusCombosWindow, step: String) -> void:
	w.practice.reset(1, true)
	w.show_map = false
	w.show_ids = false
	match step:
		"page":
			for id in ["walk:A", "walk:E"]:
				w.act(id)
		"fight":
			for id in ["walk:A", "walk:C", "walk:B", "probe:3", "walk:E", "ambush"]:
				w.act(id)
		"ransom":
			w.pick_trip(3)
			for id in ["walk:A", "walk:E", "feint", "lose", "tray:t40", "haggle"]:
				w.act(id)
		"pick":
			w.pick_trip(2)
			for id in ["walk:A", "probe:2", "walk:E", "steal"]:
				w.act(id)
		"long":
			w.pick_trip(2)
			for id in ["walk:A", "probe:2", "probe:1", "walk:E", "steal", "pick:first", "chaos", "walk:B", "walk:E", "feint"]:
				w.act(id)
			w.toggle_map()
			w.toggle_ids()
	w._refresh()


static func frame_andreus_combos_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-17 · 三趟演练窗中英 × 小中大：开始、战前页、开战、选物、求饶、长报告六个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行在可滚动的内容里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07AndreusCombosWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "page", "fight", "pick", "ransom", "long"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = []
				for k in w.chips().values():
					list_keys.append(k)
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
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
