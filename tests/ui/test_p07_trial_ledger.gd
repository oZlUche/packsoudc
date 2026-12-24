## P07-T21 trial window ([P07TrialLedgerWindow]), zh and en, pressed through its keys: marked as practice; opens on the
## trial at 2/3 after the ambush, goal folded, focus on the first card; keep one back by the keyboard, the focus moves
## on; a cancelled rest gives nothing and stays open; no next hand before taking and tidying; the same confirm twice
## charges once; both things, the slip, 1/4 and met, with the comparison 0/3; two hint levels, none once met; the same
## foe again lets the free escape through; a new trip is 3/3; retry starts over; order swapped, a missed hand, an empty
## pool and a free first fight; back (key or pad) closes and gives the opener its focus back; opening twice starts
## fresh; L2-14's own window still opens; uid counter, global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in five states: keys not cut, everything inside the window and its column,
## title on one line, columns and key row apart, nothing scrolls sideways, a hint scrolls into view.
extends RefCounted

const W := preload("res://ui/game/p07_trial_ledger_window.gd")
const T := preload("res://core/run/faith/p07_trial_ledger.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const LW := preload("res://ui/game/p07_action_ledger_window.gd")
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


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _press(w: P07TrialLedgerWindow, nm: String) -> bool:
	var b := w.find_key(nm)
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


## QA-Trial-Viewport T21: under --headless the engine leaves a popup_centered sub-window at 1x1, so the
## window's scaled content transform is singular and push_input reports det == 0. Give the window the size
## open() asked for (same formula); a window that already has a real size (graphics run) is left alone.
static func _fit(w: Window) -> void:
	if _keys_ok(w):
		return
	var avail := Vector2(w.get_parent().get_viewport().get_visible_rect().size)
	var d := Vector2(W.DESIGN)
	w.size = Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * 0.94))
	w.position = Vector2i((avail - Vector2(w.size)) * 0.5)


## Keys only go in through an invertible window transform
static func _keys_ok(w: Window) -> bool:
	return w.size.x > 1 and w.size.y > 1 and w.get_final_transform().determinant() != 0.0


static func _key(w: Window, action: String) -> void:
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		w.push_input(ev)


static func _focus(w: P07TrialLedgerWindow) -> String:
	var f := w.gui_get_focus_owner()
	return String(f.get_meta("key", "")) if f != null and f.has_meta("key") else ""


static func _lr(w: P07TrialLedgerWindow) -> Array:
	var c := T.chances(w.state)
	return [c.x, c.y]


static func _hand(w: P07TrialLedgerWindow) -> bool:
	return _press(w, "steal") and _press(w, "take") and _press(w, "tidy")


static func _refused(w: P07TrialLedgerWindow, why: String) -> bool:
	return w.report_text().begins_with(W.tx("n_refused") % w.why_text(why))


static func frame_trial_ledger_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-T21 · 偷两件再溜走挑战窗（中、英，按键）：标明演练；开局 2/3、目标收起、焦点在第一张牌；键盘选留一手焦点跟到休息；取消休息不补；取物整理前不能下一手；同一确认两次只扣一次；两件后溜走 1/4 达标并对照 0/3；两级提示、达标后无提示；重入同敌可免费逃；新趟 3/3；重试；换顺序、失手、空池、首战不扣；返回与手柄返回交回焦点；两次打开都是新起点；L2-14 原窗照常打开")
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
		seed(7221)
		var r0 := randi()
		seed(7221)
		var tag: String = lang
		for n in 2:
			opener.grab_focus()
			var w: P07TrialLedgerWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			_fit(w)
			t.check(_keys_ok(w), "%s 第 %d 次打开：送键前窗口有实际尺寸、变换可逆（%s）" % [tag, n + 1, w.size])
			t.check(w.title == W.tx("title") and w._badge.text == W.tx("badge") and w.state == T.fresh() and not w.goal_open
				and w.refused == "" and w.verdict_line() == "", "%s 第 %d 次打开：标明演练，新起点，目标收起" % [tag, n + 1])
			t.eq([_lr(w), _focus(w)], [[2, 3], "keep"], "%s：偷袭后 2/3，焦点在留一手" % tag)
			if n == 1:
				_key(w, "ui_cancel")
				t.check(w.is_closed() and opener.has_focus(), "%s：手柄返回关窗，焦点交回" % tag)
				_close(w)
				continue
			w.toggle_goal()
			t.check(w.list_text().contains(T.text("goal", lang)) and w.verdict_line() == "", "%s：展开目标；到第二敌前不判" % tag)
			w.find_key("keep").grab_focus()
			_key(w, "ui_accept")
			t.eq([_lr(w), w.phase(), _focus(w)], [[3, 4], T.P_REST, "rest"], "%s：键盘选留一手 3/4，焦点到休息" % tag)
			_press(w, "rest_cancel")
			t.check(_refused(w, L.X_CANCELLED) and _lr(w) == [3, 4] and w.find_key("rest") != null, "%s：取消休息不补，休息仍可选" % tag)
			_press(w, "rest")
			t.eq([_lr(w), w.phase()], [[4, 4], T.P_ENEMY], "%s：休息 4/4，遇第二个敌人" % tag)
			_press(w, "steal")
			w.act(L.A_STEAL)
			t.check(_refused(w, L.X_BUSY) and _lr(w) == [3, 4], "%s：取物前不能下一手，没有扣" % tag)
			w.resend()
			t.check(_lr(w) == [3, 4] and w.report_text().contains(W.tx("replay")), "%s：同一确认再来一次只扣一次" % tag)
			_press(w, "take")
			_press(w, "tidy")
			_hand(w)
			t.eq([w.state["carried"], _lr(w), w.verdict_line()], [["silver_nugget", "gravestone_shard"], [2, 4], T.text("g_leave", lang)], "%s：两件到手 2/4，还没离开" % tag)
			w.hint()
			w.hint()
			t.eq(w.hint_lines(), [W.tx("h_n") % [1, 2] + T.hint(w.state, 1, lang), W.tx("h_n") % [2, 2] + T.hint(w.state, 2, lang)], "%s：两级提示" % tag)
			_press(w, "slip")
			t.check(_lr(w) == [1, 4] and w.verdict_line() == T.text("met", lang) and w.hint_lines().is_empty() and w.hint_key.disabled
				and w.report_text().contains(W.tx("cmp") % [W.tx("cmp_base"), "3/3", "1/3", "0/3"])
				and w.report_text().contains(W.tx("cmp") % [W.tx("cmp_mine"), "4/4", "2/4", "1/4"]), "%s：溜走 1/4 达标，对照其他牌加休息 0/3，无提示" % tag)
			_press(w, "again")
			t.check(not w.find_key("free").disabled and w.find_key("slip").disabled and T.pool(w.state).is_empty(), "%s：重入同敌可免费逃，已取的不还" % tag)
			_press(w, "free")
			_press(w, "trip")
			t.eq(_lr(w), [3, 3], "%s：新的一趟回到 3/3" % tag)
			w.reset()
			t.check(w.state == T.fresh() and w.refused == "" and w.hint_level == 0, "%s：重试从同一首战开始" % tag)
			w.pick_sample(T.S_ORDER)
			_press(w, "keep")
			_press(w, "rest")
			_hand(w)
			_hand(w)
			_press(w, "slip")
			t.check(w.state["carried"] == ["gravestone_shard", "silver_nugget"] and T.judge(w.state)["met"], "%s：换顺序也达标，手序跟着物品" % tag)
			w.pick_sample(T.S_MISS)
			_press(w, "keep")
			_press(w, "rest")
			_hand(w)
			_press(w, "steal")
			t.check(_lr(w) == [2, 4] and w.state["carried"] == ["silver_nugget"] and w.find_key("slip").disabled and not w.find_key("fight").disabled
				and w.verdict_line() == T.text("no_goal", lang), "%s：第二手失手照扣、首件保留、只能迎战" % tag)
			w.pick_sample(T.S_EMPTY)
			_press(w, "keep")
			_press(w, "rest")
			_hand(w)
			_press(w, "steal")
			t.check(_refused(w, L.X_EMPTY) and _lr(w) == [3, 4] and w.find_key("steal").disabled, "%s：空池不扣，之后偷取变灰" % tag)
			w.pick_sample(T.S_PLAIN)
			t.check(_lr(w) == [3, 3] and w.find_key("keep") == null, "%s：首战不扣，留一手不出现" % tag)
			_press(w, "light_step")
			_press(w, "rest")
			t.check(_lr(w) == [3, 3] and w.list_text().contains(W.tx("rest_done") % 0), "%s：满额休息不补不存" % tag)
			w.close_window()
			t.check(w.is_closed() and opener.has_focus(), "%s：返回关窗，焦点交回" % tag)
			_close(w)
		t.eq(randi(), r0, "%s：全局随机流未被消耗" % tag)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数未动")
	t.eq(_user_files(), files0, "user:// 未写")
	UiText.lang = "zh"
	var lw = LW.open(root)
	t.check(lw != null, "L2-14 原窗照常打开")
	_close(lw)
	root.remove_child(opener)
	opener.free()
	_mute(root, false)
	UiText.lang = keep_lang


static func _state(w: P07TrialLedgerWindow, step: String) -> void:
	w.pick_sample(T.S_MISS if step == "miss" else T.S_BASE)
	w.reset()
	if w.goal_open != (step != "start"):
		w.toggle_goal()
	match step:
		"enemy":
			w.pick("keep")
			w.rest()
			_hand(w)
			w.act(L.A_STEAL)
			w.hint()
			w.hint()
		"met":
			w.pick("keep")
			w.rest()
			_hand(w)
			_hand(w)
			w.act(L.A_SLIP)
		"short":
			w.pick("light_step")
			w.skip_rest()
			_hand(w)
			_hand(w)
			w.hint()
			w.hint()
		"miss":
			w.pick("keep")
			w.rest()
			_hand(w)
			w.act(L.A_STEAL)


static func frame_trial_ledger_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T21 · 偷两件再溜走挑战窗中英 × 小中大：开局、偷取中加两级提示、达标、付不起溜走加提示、失手五个状态下，键都不截字；标题一行；标题、两栏、按键行在窗里互不重叠；每行在所在栏里；不横着滚；按提示后右栏滚到最后一条")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TrialLedgerWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出挑战窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "enemy", "met", "short", "miss"]:
				_state(w, step)
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.keys.values()
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := W.scroll_of(w._list).get_global_rect()
				var right := W.scroll_of(w._right).get_global_rect()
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
					if kr.position.x < list.position.x - 0.5 or kr.end.x > list.end.x - W.PAD + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出左栏" % [tag, step])
				var spill: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					var edge := (right if w._right.is_ancestor_of(c) else list).end.x - W.PAD
					if cr.end.x > edge + 0.5:
						spill.append(c.name)
				t.eq(spill, [], "%s %s：每行离滚动条留出空隙" % [tag, step])
				t.eq([W.scroll_of(w._list).scroll_horizontal, W.scroll_of(w._right).scroll_horizontal], [0, 0], "%s %s：两栏不横着滚" % [tag, step])
				if not w.hint_lines().is_empty():
					w._reveal = w._hint_tail
					w._follow = 6
					for _i in 6:
						w._process(0.0)
						T0._lay_out(stone)
					var tail := w._hint_tail.get_global_rect()
					t.check(right.grow(0.5).encloses(tail), "%s %s：按提示后右栏滚到最后一条提示（%s 在 %s 里）" % [tag, step, tail, right])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
