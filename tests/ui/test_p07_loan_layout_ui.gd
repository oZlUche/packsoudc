## P07-L2-18 the per-trip loan bag practice window ([P07LoanLayoutWindow]), zh and en, pressed through its keys:
## marked as practice; five routes, the first pressed; a new save greys the old-expedition key with its reason; the
## next step's key is the primary one and takes keyboard focus, focus stays on a step key after the page changes; Marcus'
## first trip: opening and closing the page lends nothing, setting out writes one lending record, the phalera, a find, the
## next map, a save and a read back lend nothing more; extracting lists where everything went with empty differences and
## puts the items in the warehouse copy; settling again and reading the old save back are refused with the reason in the
## history and change nothing; the next trip lends a new set. Andreus' defeat: the lent bag can't be sold, dismantled or
## sent home, an item is sent home, the full bag can't be left, the empty one is left on the map; after the defeat the
## items are lost, the bag left on the map is not taken back, the differences are empty. A free key works (pack a sample
## item while preparing). Start over goes back to the first step; the pad's back closes; uid counter, global random stream
## and user:// untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut and inside their column, title, columns and key row
## not on top of each other, the badge on one line, every line inside its column, the report's last line inside its
## scrolled content.
extends RefCounted

const W := preload("res://ui/game/p07_loan_layout_window.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")
const PR := preload("res://core/run/faith/p07_loan_layout_practice.gd")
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


## Press the route's next step key [param n] times; false at the first key that isn't there
static func _steps(w: P07LoanLayoutWindow, n: int) -> bool:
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


static func _issues(w: P07LoanLayoutWindow) -> int:
	return (w.practice.acc["issues"] as Array).size()


static func frame_loan_layout_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-18 · 每趟借包演练窗（中、英，按键操作）：标明演练；五条路线；新存档旧远征键灭写原因；下一步是主键、能拿焦点、换步不丢；马库斯首趟开关准备页不借、出发记一次、挪牌拾物跨图存读不增发；撤离列去向、差集全空、物品进仓库副本；再结算与读回旧档被拒写原因不改账；下一趟新借一套；安德烈乌斯借包拒卖拒拆拒托付、托付物品、满包不能丢、空包留图、战败物品遗失留图不收回差集全空；准备时带样例物品；重新开始；手柄返回关窗；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7218)
		var r0 := randi()
		seed(7218)
		var tag: String = lang
		var w: P07LoanLayoutWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		var lg := W.lang()
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.eq(w.route_keys.keys(), PR.ROUTE_ORDER, "%s：五条路线" % tag)
		t.check((w.route_keys["marcus_new"] as Button).button_pressed, "%s：第一条路线按下" % tag)
		t.check(_on(w.act_keys, "open") and not _on(w.act_keys, "legacy"), "%s：可以打开准备页，旧远征键灭" % tag)
		t.check(w.list_text().contains(PR.why_text(T.WHY_NOT_OLD, lg)), "%s：灭键写原因" % tag)
		# 键盘：下一步键能拿焦点，换步后焦点还在某个步骤键上
		(w.act_keys["open"] as Button).grab_focus()
		t.check(w.gui_get_focus_owner() == w.act_keys["open"], "%s：下一步键能拿到焦点" % tag)
		t.check(_steps(w, 1), "%s：打开准备页" % tag)
		t.check(w.act_keys.values().has(w.gui_get_focus_owner()), "%s：换步后焦点还在步骤键上" % tag)
		t.check(w.grid != null and w.grid.get_child_count() == 8 * 6, "%s：画出马库斯 8×6 棋盘副本" % tag)
		t.check(_steps(w, 4), "%s：关闭、再打开、带两件" % tag)
		t.eq(_issues(w), 0, "%s：开关准备页不借出" % tag)
		t.check(_steps(w, 1), "%s：出发" % tag)
		t.eq(_issues(w), 1, "%s：出发记一次" % tag)
		t.check(_steps(w, 5), "%s：挪军功牌、拾到铜锭、下一张图、存档、读回" % tag)
		t.eq([_issues(w), int(w.practice.acc["trip"]["map"])], [1, 2], "%s：跨图、读回不增发" % tag)
		t.check(_steps(w, 1), "%s：撤离" % tag)
		var rt := w.report_text()
		t.check(rt.contains(W.tx("g_settle")) and rt.contains(PR.tx("diff_ok", lg)), "%s：列出去向，差集全空" % tag)
		for line in w.practice.settle_lines(lg):
			t.check(rt.contains(String(line)), "%s：去向行「%s」" % [tag, line])
		var stored: Array = w.practice.acc["store"].map(func(e): return String(e["id"]))
		t.check(stored.has("shortsword") and stored.has("copper_ingot"), "%s：物品进仓库副本" % tag)
		t.check(w.grid == null, "%s：结算后不再画棋盘" % tag)
		var acc0: Dictionary = w.practice.acc.duplicate(true)
		t.check(_steps(w, 2), "%s：再结算、读回旧档" % tag)
		t.eq(w.practice.acc, acc0, "%s：被拒的两步不改账" % tag)
		var hl := w.hist_lines()
		t.check(hl.size() >= 2 and String(hl[-1]).contains(PR.why_text(T.WHY_SETTLED, lg)) and String(hl[-2]).contains(PR.why_text(T.WHY_SETTLED, lg)), "%s：历史写原因" % tag)
		t.check(_steps(w, 1), "%s：下一趟" % tag)
		var tags: Array = w.practice.acc["trip"]["lay"]["bags"].map(func(e): return String(e["loan"]))
		t.eq(tags, ["t2:A", "t2:B", "t2:C"], "%s：第二趟新借一套" % tag)
		t.eq(w.practice.next_id(), "", "%s：路线走完" % tag)
		t.check(rt != w.report_text() and w.report_text().contains(PR.tx("end", lg)), "%s：写明路线走完" % tag)
		# 安德烈乌斯：借包拒卖拒拆拒托付、托付物品、满包不能丢、空包留图、战败
		t.check(_press(w.route_keys, "andreus_defeat"), "%s：换路线" % tag)
		t.eq([w.practice.route, w.practice.at, T.phase(w.practice.acc)], ["andreus_defeat", 0, ""], "%s：从头开始" % tag)
		t.check(_steps(w, 5), "%s：打开、带三件、出发" % tag)
		t.check(not _on(w.act_keys, "try:sell:B") and w.list_text().contains(PR.why_text(T.WHY_LOAN, lg)), "%s：卖借包的空闲键灭、写原因" % tag)
		for i in 4:
			t.check(_steps(w, 1) and not bool(w.practice.last["ok"]) and String(w.practice.last["why"]) == T.WHY_LOAN, "%s：借包拒绝 %s" % [tag, w.practice.last["id"]])
		t.check(_steps(w, 3) and bool(w.practice.last["ok"]), "%s：物品可以照常处理、托付送回、保护" % tag)
		t.check(_steps(w, 1) and String(w.practice.last["why"]) == "not_empty", "%s：装着东西的 A 不能丢" % tag)
		t.check(_steps(w, 1) and bool(w.practice.last["ok"]), "%s：空的 C 留在地图上" % tag)
		t.check(w.report_text().contains(PR.tx("ground", lg) % "t1:C"), "%s：写明留在地图上的包" % tag)
		t.check(_steps(w, 1), "%s：战败" % tag)
		var to := {}
		for row in w.practice.settle_rows:
			to[String(row["src"]) if String(row["kind"]) == T.K_LOAN else String(row["id"])] = String(row["to"])
		t.eq([to.get("t1:A", ""), to.get("t1:B", ""), to.get("t1:C", ""), to.get("ration", ""), to.get("shortsword", "")],
			[T.TO_RECOVER, T.TO_RECOVER, T.TO_GROUND, T.TO_GUARD, T.TO_LOST], "%s：借包收回、留图的不收、受保护的回仓库、其余遗失" % tag)
		t.check(w.report_text().contains(PR.tx("diff_ok", lg)), "%s：战败差集全空" % tag)
		# 空闲键：准备时带一件样例物品
		t.check(_press(w.route_keys, "brutus_prep") and _steps(w, 1), "%s：布鲁图斯打开准备页" % tag)
		var store0 := w.practice._unpacked().size()
		var items0 := (w.practice.acc["trip"]["lay"]["items"] as Array).size()
		t.check(_press(w.act_keys, "carry:0"), "%s：空闲键带上一件" % tag)
		t.eq([w.practice._unpacked().size(), (w.practice.acc["trip"]["lay"]["items"] as Array).size(), w.practice.at], [store0 - 1, items0 + 1, 1],
			"%s：上了棋盘、仓库副本里待带的少一件，路线没往前走" % tag)
		t.check(_press(w.act_keys, "carry:0"), "%s：同一个键带下一件" % tag)
		# 自购同种包：B 换上，出发后可按原规则处理，撤离回包架
		t.check(_steps(w, 8) and _steps(w, 1), "%s：卸放恢复、放弃重开、B 换自购皮革包、出发" % tag)
		t.check(_steps(w, 1) and bool(w.practice.last["ok"]), "%s：自购包可以出售（模拟）" % tag)
		t.check(_steps(w, 1), "%s：撤离" % tag)
		var own := {}
		for row in w.practice.settle_rows:
			own[String(row["kind"]) + ":" + String(row["src"])] = String(row["to"])
		t.eq([own.get("own_bag:bought", ""), own.get("loan:t1:B", "")], [T.TO_RACK, T.TO_LEFT], "%s：自购包回包架，没带的借包当场归还" % tag)
		t.check(w.report_text().contains(PR.tx("diff_ok", lg)), "%s：差集全空" % tag)
		w.restart_key.pressed.emit()
		t.eq([w.practice.at, T.phase(w.practice.acc), w.hist_lines().size()], [0, "", 0], "%s：重新开始" % tag)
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
static func _state(w: P07LoanLayoutWindow, step: String) -> void:
	match step:
		"start":
			w.pick_route("marcus_new")
		"prep":
			w.pick_route("marcus_old")
			for id in ["open", "swap:A:rack0", "carry:0", "carry:1"]:
				w.act(id)
		"run":
			w.pick_route("marcus_new")
			for _i in 9:
				w.act(w.practice.next_id())
		"settled":
			w.pick_route("marcus_new")
			for _i in 14:
				w.act(w.practice.next_id())
		"defeat":
			w.pick_route("andreus_defeat")
			for _i in 16:
				w.act(w.practice.next_id())
		"brutus":
			w.pick_route("brutus_prep")
			for _i in 4:
				w.act(w.practice.next_id())
	w._refresh()


static func frame_loan_layout_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-18 · 借包演练窗中英 × 小中大：开始、准备、远征中、撤离结算、战败结算、布鲁图斯卸包六个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行在可滚动的内容里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07LoanLayoutWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "prep", "run", "settled", "defeat", "brutus"]:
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
			# every step of every route: each key no wider than the left column, the column never scrolled sideways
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
			t.eq(too_wide, [], "%s：五条路线每一步的键都不宽过左栏" % tag)
			w._process(0.0)
			t.eq((w._list.get_parent() as ScrollContainer).scroll_horizontal, 0, "%s：左栏不横着滚" % tag)
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
