## P07-L2-13 the "escape at a fixed battle point, or what else" practice window ([P07ActionChoiceWindow]), zh and en,
## pressed through its keys: marked as practice; Andreus arriving (flee free, steal 100 %, ambush 140 left, Wits 3/3);
## the observation looked at for free, then paid; a steal confirmed (the panel first, nothing sent), the item taken,
## tidied, back on the page (stolen 1, Wits 2/3, steal 70 %, slip away 100 % for 1, fight, no free escape, ambush
## greyed); 踩点 3 with insight shows 95 from the snapshot; the same confirm again answers the same, one from an older
## page is refused; the second hand, a drop that gives nothing back; the narrow page's act menu and the pad's back
## (menu, then confirm panel, nothing paid); 01S5 gets away; save, walk to B, read back, challenge again (free escape
## back, third hand 40 %); another enemy; the caught route (fight or feint only); Marcus at 50 % both ways; a blocked
## fight; a hidden enemy's ambush; an empty enemy, undo; start over; back; the uid counter, the global random stream
## and user:// untouched.
## Fit: zh / en x small / medium / large in eight states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line reachable.
extends RefCounted

const W := preload("res://ui/game/p07_action_choice_window.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _clean(text: String) -> bool:
	return not text.contains("【【") and not text.contains("】】") and not text.contains("%" + "%") and not text.contains("%s") and not text.contains("%d")


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _press(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _on(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	return b != null and is_instance_valid(b) and not b.disabled


static func _pad_back(w: P07ActionChoiceWindow) -> void:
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


static func frame_action_choice_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-13 · 固定战点逃跑与行动选择演练窗（中、英，按键操作）：标明演练；初到免费逃跑、偷取 100%、偷袭剩 140、随机应变 3/3；观察先看不花再付；偷取先出确认栏不发、确认后选物、整理、回原页（已偷 1、2/3、再偷 70%、溜走 100% 耗 1、开战，免费逃跑消失、偷袭灰）；踩点 3 加洞察按快照 95；同一确认再发结果不变、旧页确认拒绝；第二手、丢掉不退；窄屏行动菜单与手柄返回（先关菜单再关确认栏，不扣）；趁乱脱身留点；存档、走到 B、读回、再次挑战（免费逃跑回来、第三手 40%）；换敌；失手路线只剩开战与假退；马库斯 50% 两种结果；不能开战；隐藏敌情的偷袭；空敌、撤回；重新开始；返回；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7213)
		var r0 := randi()
		seed(7213)
		var tag: String = lang
		var w: P07ActionChoiceWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.check(w.list_text().contains(W.tx("chances") % [3, 3, 0]) and _on(w.act_keys, R.A_FREE) and _on(w.act_keys, R.A_STEAL), "%s：初到，随机应变 3/3，免费逃跑与偷取可按" % tag)
		t.check(w.list_text().contains(R.text("cut", lang)) == false and int(w.practice.row(R.A_AMBUSH)["left_hp"]) == 140, "%s：偷袭剩 140" % tag)
		var early: Button = w.act_keys.get(R.A_CHAOS, null)
		t.check(early != null and early.disabled and not early.text.contains("%") and w.list_text().contains(R.text(R.X_NOT_STOLEN, lang)), "%s：趁乱脱身初到灰着，写还没偷到，不报成功率" % tag)
		t.check(_press(w.probe_keys, 2), "%s：看观察 2" % tag)
		t.check(w.list_text().contains(W.tx("probe_line") % [2, 9, 7, 1.2, 2.0, 6]) and int(w.practice.page()["countdown"]) == 9, "%s：看到 9 → 7、首击 1.2 → 2.0、出口 6，不扣" % tag)
		t.check(_press(w.probe_keys, "go"), "%s：付倒计时观察" % tag)
		t.eq([int(w.practice.page()["countdown"]), int(w.practice.snapshot()["insight"]), w.probe_keys.is_empty()], [7, 2, true], "%s：倒计时 7、洞察 2，观察组收起" % tag)
		t.check(_press(w.act_keys, R.A_STEAL), "%s：按偷取" % tag)
		t.check(w.list_text().contains(W.tx("cf_cost") % [W.tx("cost") % 1, 3, 2]) and int(w.practice.page()["left"]) == 3, "%s：确认栏写明耗 1（3 → 2），还没发出" % tag)
		t.check(_press(w.confirm_keys, "yes"), "%s：确认" % tag)
		var got := String(w.practice.page()["got"])
		t.check(w.practice.stage() == R.ST_PICK and w.list_text().contains(W.item_name(got)), "%s：偷到一件，写出名字" % tag)
		t.check(_press(w.pick_keys, "take"), "%s：拿走" % tag)
		t.check(_press(w.pick_keys, "back"), "%s：整理完回原页" % tag)
		t.check(w.list_text().contains(W.tx("chances") % [2, 3, 1]) and int(w.practice.row(R.A_STEAL)["pct"]) == 70 and _on(w.act_keys, R.A_SLIP) and _on(w.act_keys, R.A_FIGHT), "%s：已偷 1、2/3、再偷 70%%、溜走、开战" % tag)
		t.check(not w.act_keys.has(R.A_FREE) and not _on(w.act_keys, R.A_AMBUSH) and w.list_text().contains(R.text(R.X_STOLEN, lang)), "%s：免费逃跑消失，偷袭灰着写原因" % tag)
		t.check(w.list_text().contains(W.key_text(w.practice.row(R.A_SLIP))) and W.key_text(w.practice.row(R.A_SLIP)).contains("100"), "%s：溜走 100%%（耗 1 次）" % tag)
		t.check(_press(w.setup_keys, "tread:3"), "%s：踩点 3 份" % tag)
		t.eq(int(w.practice.row(R.A_STEAL)["pct"]), 95, "%s：有洞察，第二手 95" % tag)
		var left := int(w.practice.page()["left"])
		t.check(_press(w.check_keys, "same"), "%s：同一确认再发" % tag)
		t.check(w.message.begins_with(W.tx("m_replay").split("%")[0]) and int(w.practice.page()["left"]) == left, "%s：结果不变，不再扣" % tag)
		var before := w.practice.to_dict()
		t.check(_press(w.check_keys, "old"), "%s：旧页确认再发" % tag)
		t.check(w.message == W.tx("m_stale") and w.practice.to_dict() == before, "%s：旧页确认拒绝，什么都没变" % tag)
		_press(w.act_keys, R.A_STEAL)
		_press(w.confirm_keys, "yes")
		t.eq(w.practice.stage(), R.ST_PICK, "%s：第二手偷到" % tag)
		_press(w.pick_keys, "take")
		_press(w.pick_keys, "back")
		var cells := int(w.practice.page()["cells"])
		t.check(_press(w.drop_keys, got), "%s：丢掉第一件" % tag)
		t.check(not w.act_keys.has(R.A_FREE) and int(w.practice.page()["cells"]) == cells and not (w.practice.enemy()["pool"] as Array).has(got), "%s：丢了也不回来免费逃跑、不减格数、不回敌人身上" % tag)
		t.check(_press(w.setup_keys, "opt:narrow"), "%s：窄屏" % tag)
		t.check(_on(w.menu_keys, "menu") and not w.act_keys.has(R.A_STEAL), "%s：偷取收进行动菜单" % tag)
		t.check(_press(w.menu_keys, "menu") and w.act_keys.has(R.A_STEAL), "%s：展开行动菜单" % tag)
		_pad_back(w)
		t.check(not bool(w.st["menu"]) and not w.is_closed(), "%s：手柄返回先关菜单" % tag)
		t.check(_press(w.act_keys, R.A_SLIP) and w.list_text().contains(R.text("note_stay", lang)), "%s：溜走的确认栏带提示" % tag)
		_pad_back(w)
		t.check(String(w.st["sel"]) == "" and int(w.practice.page()["left"]) == 1 and w.message == W.tx("m_cancel"), "%s：手柄返回取消，不扣" % tag)
		t.check(_press(w.act_keys, R.A_CHAOS) and _press(w.confirm_keys, "yes"), "%s：趁乱脱身" % tag)
		t.check(bool(w.practice.page()["stay"]) and int(w.practice.page()["left"]) == 1 and w.list_text().contains(W.tx("stay_line")), "%s：已脱身、敌人仍在，不耗次数" % tag)
		t.check(_press(w.tool_keys, "save"), "%s：存档" % tag)
		var at_save := w.practice.to_dict()
		t.check(_press(w.map_keys, "B") and String(w.practice.page()["pos"]) == "B" and int(w.practice.page()["countdown"]) == 6, "%s：走到 B，倒计时 6" % tag)
		t.check(_press(w.tool_keys, "load") and w.practice.to_dict() == at_save, "%s：读回与存档一致" % tag)
		t.check(_press(w.map_keys, "again"), "%s：再次挑战" % tag)
		t.check(_on(w.act_keys, R.A_FREE) and int(w.practice.row(R.A_STEAL)["pct"]) == 40 and int(w.practice.page()["no"]) == 2, "%s：新的接敌，免费逃跑回来，第三手 40%%" % tag)
		t.check(_press(w.tool_keys, "swap") and int(w.practice.row(R.A_STEAL)["pct"]) == 100, "%s：换敌，第一手 100%%" % tag)
		t.check(_press(w.route_keys, "caught"), "%s：失手路线" % tag)
		t.check(w.practice.stage() == R.ST_FORCED and _on(w.act_keys, R.A_FIGHT) and _on(w.act_keys, R.A_FEINT) and not _on(w.act_keys, R.A_SLIP) and not _on(w.act_keys, R.A_STEAL), "%s：只剩开战与假退迎战" % tag)
		t.check(_press(w.route_keys, "marcus") and bool(w.practice.page()["stay"]) and w.message == W.tx("m_stay_roll") % [R.text(R.A_FLEE, lang), 50, 43], "%s：马库斯 50%% 取样 43 脱身" % tag)
		t.check(_press(w.route_keys, "marcus_fail") and w.message == W.tx("m_fail_roll") % [R.text(R.A_FLEE, lang), 50, 83], "%s：马库斯取样 83 开战" % tag)
		t.check(_press(w.setup_keys, "opt:blocked") and not _on(w.act_keys, R.A_FLEE) and w.list_text().contains(R.text(R.X_CANT_FIGHT, lang)), "%s：不能开战，概率逃跑灰" % tag)
		_press(w.setup_keys, "opt:blocked")
		t.check(_press(w.setup_keys, "role:andreus") and _press(w.setup_keys, "opt:hidden"), "%s：换回安德烈乌斯、隐藏敌情" % tag)
		t.check(_press(w.act_keys, R.A_AMBUSH) and w.list_text().contains(R.text("cut", lang)) and not w.list_text().contains(R.text("left_hp", lang) % 140), "%s：隐藏敌情的偷袭只写三成" % tag)
		t.check(_press(w.route_keys, "empty") and w.message == W.tx("m_empty") and int(w.practice.page()["left"]) == 3 and not _on(w.act_keys, R.A_STEAL), "%s：空敌，不扣，偷取灰" % tag)
		t.check(_press(w.tool_keys, "undo") and _on(w.act_keys, R.A_STEAL), "%s：撤回" % tag)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：没有漏填的占位符" % tag)
		t.check(restart_ok(w), "%s：重新开始" % tag)
		back_ok(t, w, tag)
		t.eq(randi(), r0, "%s：全局随机流不动" % tag)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号不动")
	t.eq(_user_files(), files0, "user:// 不动")
	UiText.lang = keep_lang
	_mute(root, false)


static func restart_ok(w: P07ActionChoiceWindow) -> bool:
	w.restart_key.pressed.emit()
	return int(w.practice.page()["left"]) == 3 and (w.st["acts"] as Array).is_empty()


static func back_ok(t: TestCase, w: P07ActionChoiceWindow, tag: String) -> void:
	w.back_key.pressed.emit()
	t.check(w.is_closed(), "%s：返回关窗" % tag)


static func _state(w: P07ActionChoiceWindow, step: String) -> void:
	match step:
		"pend":
			w.choose(R.A_STEAL)
		"look":
			w.cancel()
			w.look_probe(3)
		"pick":
			w.pick_route("first")
			w.st["acts"].pop_back()
			w.st["acts"].pop_back()
			w._replay()
		"back":
			w.pick_route("first")
		"narrow":
			w.toggle_opt("narrow")
			w.toggle_menu()
		"stay":
			w.toggle_opt("narrow")
			w.pick_route("stay")
		"caught":
			w.pick_route("caught")


static func frame_action_choice_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-13 · 固定战点逃跑与行动选择演练窗中英 × 小中大：初到、确认栏、观察预览、选物、回原页、窄屏菜单、留点、失手八个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行能滚到")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07ActionChoiceWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "pend", "look", "pick", "back", "narrow", "stay", "caught"]:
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
					"%s %s：标题、两栏、按键行互不重叠（标题 %s，左 %s，右 %s，按键行 %s）" % [tag, step, badge, list, right, row])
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
