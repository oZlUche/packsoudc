## P07-L2-14 the shared chances practice window ([P07ActionLedgerWindow]), zh and en, pressed through its keys: marked as
## practice; the first upgrade before any spend shows the six and no keep one back; skip; an ambush chosen then
## withdrawn by the pad's back (nothing paid); a steal confirmed, the same confirm again, taken, tidied; slip away for 1;
## save, challenge again (free escape back), read back; keep one back offered with its preview, taken, the same pick
## again, twice more to 4/6; a rest to 5/6, the same rest again; the history; a new run 3/3; an old save 1/3; back;
## the uid counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in seven states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line reachable.
extends RefCounted

const W := preload("res://ui/game/p07_action_ledger_window.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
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


static func _pad_back(w: P07ActionLedgerWindow) -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	w._input(ev)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _lr(w: P07ActionLedgerWindow) -> Array:
	return [int(w.practice.s["left"]), int(w.practice.s["cap"])]


static func frame_action_ledger_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-14 · 随机应变演练窗（中、英，按键操作）：标明演练；首次升级未付次时只有六张、无留一手；跳过；选偷袭后手柄返回撤回、不扣；偷取确认、同一确认再发不变、拿走、整理；溜走耗 1；存档、再次挑战（免费逃跑回来）、读档；留一手出现并带预览、选取、同一选择再发不变、再选两次到 4/6；休息到 5/6、同一休息不再补；操作历史；新一趟 3/3；旧档 1/3；返回；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7214)
		var r0 := randi()
		seed(7214)
		var tag: String = lang
		var w: P07ActionLedgerWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.check(w.report_text().contains(L.text("chances", W.lang()) % [3, 3]), "%s：新趟 3/3" % tag)
		t.check(_press(w.up_keys, "up"), "%s：升一级" % tag)
		t.check(_on(w.up_keys, C.C_LIGHT) and _on(w.up_keys, C.C_CASE) and not w.up_keys.has(C.C_KEEP) and _on(w.up_keys, "card_hp_flat"), "%s：没付过次数，六张角色牌和普通牌，没有留一手" % tag)
		t.check(_press(w.up_keys, "skip"), "%s：跳过" % tag)
		t.check(_press(w.enc_keys, "E1"), "%s：面对 E1" % tag)
		t.check(_press(w.act_keys, L.A_AMBUSH) and w.list_text().contains(W.tx("cf_cost") % [W.tx("cost") % 1, 3, 2]), "%s：偷袭的确认栏写明 3 → 2" % tag)
		_pad_back(w)
		t.check(String(L.enc(w.practice.s)["sel"]) == "" and _lr(w) == [3, 3] and not w.is_closed(), "%s：手柄返回撤回，不扣" % tag)
		t.check(_press(w.act_keys, L.A_STEAL) and _press(w.confirm_keys, "yes"), "%s：偷取并确认" % tag)
		t.eq([_lr(w), L.stage(w.practice.s)], [[2, 3], L.ST_PICK], "%s：付 1，选物" % tag)
		t.check(_press(w.check_keys, "same") and w.message.begins_with(W.tx("m_replay").split("%")[0]) and _lr(w) == [2, 3], "%s：同一确认再发，结果不变" % tag)
		t.check(_press(w.stage_keys, "take") and _press(w.stage_keys, "tidy"), "%s：拿走、整理完" % tag)
		t.check(_on(w.act_keys, L.A_SLIP) and not _on(w.act_keys, L.A_FREE) and not _on(w.act_keys, L.A_AMBUSH), "%s：回原页：溜走可按，免费逃跑与偷袭灰着" % tag)
		t.check(_press(w.act_keys, L.A_SLIP) and _press(w.confirm_keys, "yes") and _lr(w) == [1, 3], "%s：溜走 2 → 1" % tag)
		t.check(_press(w.tool_keys, "save"), "%s：存档" % tag)
		t.check(_press(w.enc_keys, "again") and _on(w.act_keys, L.A_FREE), "%s：再次挑战，免费逃跑回来" % tag)
		t.check(_press(w.act_keys, L.A_FREE) and _press(w.confirm_keys, "yes") and _lr(w) == [1, 3], "%s：免费逃跑，不扣" % tag)
		t.check(_press(w.tool_keys, "load") and int(L.enc(w.practice.s)["no"]) == 1, "%s：读档回到存档时的那次接敌" % tag)
		t.check(_press(w.up_keys, "up") and _on(w.up_keys, C.C_KEEP) and w.list_text().contains(C.preview_text(w.practice.s, C.C_KEEP, W.lang())), "%s：付过次数之后的升级有留一手，带预览" % tag)
		t.check(_press(w.up_keys, C.C_KEEP) and _lr(w) == [2, 4], "%s：留一手 1/3 → 2/4" % tag)
		t.check(_press(w.up_keys, "again") and w.message.begins_with(W.tx("m_replay").split("%")[0]) and _lr(w) == [2, 4], "%s：同一选择再发不变" % tag)
		for i in 2:
			_press(w.up_keys, "up")
			_press(w.up_keys, C.C_KEEP)
		t.eq(_lr(w), [4, 6], "%s：再选两次到 4/6" % tag)
		t.check(_press(w.rest_keys, "rest") and _lr(w) == [5, 6], "%s：休息到 5/6" % tag)
		t.check(_press(w.rest_keys, "again") and _lr(w) == [5, 6] and w.message == W.tx("m_no") % L.text(L.X_REST_SEEN, W.lang()), "%s：同一休息不再补" % tag)
		var rep := w.report_text()
		t.check(rep.contains(W.tx("g_hist")) and rep.contains(W.tx("h_rest") % [w.practice.last_rest, 1, 5, 6]) and rep.contains(W.tx("up_change") % [3, 5, 4, 6]), "%s：操作历史与升级记录写出前后值" % tag)
		t.check(_press(w.tool_keys, "new") and _lr(w) == [3, 3] and C.copies(w.practice.s, C.C_KEEP) == 0, "%s：新一趟 3/3、留一手清零" % tag)
		t.check(_press(w.tool_keys, "old") and _lr(w) == [1, 3], "%s：旧档剩 1 次，不补满" % tag)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		_close(w)
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


## Drive a fresh window to [param step]
static func _state(w: P07ActionLedgerWindow, step: String) -> void:
	w.restart()
	match step:
		"up_first":
			w.level_up()
		"confirm":
			w.face("E1")
			w.choose(L.A_STEAL)
		"pick":
			w.face("E1")
			w.choose(L.A_STEAL)
			w.confirm()
		"up_keep":
			w.face("E1")
			w.choose(L.A_AMBUSH)
			w.confirm()
			w.level_up()
		"ransom":
			w.face("E1")
			w.choose(L.A_FIGHT)
			w.confirm()
			w.lost_now()
		"long":
			for i in 3:
				w.face("E1")
				w.choose(L.A_STEAL)
				w.confirm()
				w.take_now()
				w.tidy_now()
				w.choose(L.A_SLIP)
				w.confirm()
				w.rest_now()
				w.level_up()
				w.pick(C.C_KEEP if i > 0 else C.C_SCURRY)
				w.off_now()
			w.face("E1")


static func frame_action_ledger_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-14 · 随机应变演练窗中英 × 小中大：初到、首次升级、确认栏、选物、留一手升级、落败求饶、长历史七个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行能滚到")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07ActionLedgerWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "up_first", "confirm", "pick", "up_keep", "ransom", "long"]:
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
				var sc := w._right.get_parent() as ScrollContainer
				var last := w._right.get_child(w._right.get_child_count() - 1) as Control
				var bottom := last.position.y + last.size.y
				var reach := maxf(sc.size.y, float(sc.get_v_scroll_bar().max_value))
				t.check(bottom <= reach + 0.5 and bottom <= w._right.size.y + 0.5, "%s %s：右栏最后一行能滚到（%.0f ≤ %.0f）" % [tag, step, bottom, reach])
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
