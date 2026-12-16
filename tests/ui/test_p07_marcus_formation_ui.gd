## P07-L2-09 Marcus formation practice window ([P07MarcusFormationWindow], [P07MarcusFormationBoard]), zh and en:
## marked as practice; the board as it lies with the four touching cells; a change of layout compared at fight 1 and
## fight 5; where each hit comes from; the opening shield and hold the line on a hit taken; a pick closed when not
## touching; pairs and changes with what was due and what came; stamina short shows the missed fires; an extra action and
## a counter marked and counted for nothing; a stopped hit; a gear change closing three cards; pressing a pick twice; a
## sixth card refused; clearing a pick; start over; back; the uid counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in three states: keys not cut and inside their column, the board inside the
## left column, title, columns and key row not on top of each other, the report's last line reachable.
extends RefCounted

const W := preload("res://ui/game/p07_marcus_formation_window.gd")
const F := preload("res://core/run/faith/p07_marcus_formation.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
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
	if b == null or b.disabled:
		return false
	b.pressed.emit()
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


static func frame_marcus_formation_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-09 · 马库斯布阵演练窗（中、英）：标明演练；棋盘与四邻；换位在首战、第五战对照；每击来源；开场盾与守住阵线；没贴着就关；成对与换阵的应返实返；缺耐显示没出手；追加与反击标明且不计；被挡收回；换装关三张；同一选项按两次；第六张不收；清掉选择；重新开始；返回；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7209)
		var r0 := randi()
		seed(7209)
		var w: P07MarcusFormationWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.check(is_instance_valid(w.board_view) and w.board_view.built.has("board"), "%s：左栏画出背包棋盘" % lang)
		t.check(w.list_text().contains(w.touch_line()) and w.touch_line().contains(w.item_label("sword")), "%s：写出贴着军功牌的四件（左边是短剑）" % lang)
		_press(w.layout_keys, "corner")
		t.eq([String(w.state["layout"]), String(w.state["before"])], ["corner", "line"], "%s：换成转角，和横排对照" % lang)
		var cmp := w.compare_lines()
		t.check(cmp.size() == 2 and cmp[0].contains(W.tx("fight_1")) and cmp[1].contains(W.tx("fight_5")) and w.report_text().contains(cmp[1]), "%s：首战、第五战两行换位前后" % lang)
		_press(w.scene_keys, "a1_all")
		t.check(w.report_text().contains(W.tx("tk_shield") % "12") and w.report_text().contains(W.tx("tk_hold") % "5"), "%s：四张同持，首击开场盾 12、守住阵线 5" % lang)
		t.check(w.report_text().contains(W.tx("src_step") % "5") and w.report_text().contains(W.tx("src_cover") % "0.6"), "%s：每击来源列出齐步 +5、交叉掩护 +0.6" % lang)
		_press(w.scene_keys, "a1_off")
		t.check(w.report_text().contains(W.tx("l_closed") % [W.card_name(F.S1), W.why_text("not_next")]), "%s：只碰角，齐步本场不生效，写明没贴着军功牌" % lang)
		_press(w.scene_keys, "a2_pair")
		t.check(w.report_text().contains(W.tx("back_sum") % ["12", "12"]), "%s：成对四次，合计应返 12、实返 12" % lang)
		_press(w.scene_keys, "a2_pair_full")
		t.check(w.report_text().contains(W.tx("back_sum") % ["12", "1.6"]), "%s：满耐只回来 1.6" % lang)
		_press(w.scene_keys, "a2_short")
		t.check(w.report_text().contains(W.tx("missed") % ["4.00", w.item_label("sword")]), "%s：缺耐，4.00 秒短剑没出手" % lang)
		_press(w.scene_keys, "a2_extra")
		t.check(w.report_text().contains(w.item_label("sword") + W.tx("kind_extra")), "%s：追加的一击标出来" % lang)
		t.eq(int(P.line(w.out, E.A_RELAY).get("t", 0)), StatMath.from_float(1.0), "%s：追加不算接力的第一击" % lang)
		_press(w.scene_keys, "a2_counter")
		t.check(w.report_text().contains(w.item_label("axe") + W.tx("kind_chain")), "%s：反击的一击标出来" % lang)
		_press(w.scene_keys, "a2_cancel")
		t.check(w.report_text().contains(W.tx("src_stopped")), "%s：被挡下的一击加成收回" % lang)
		_press(w.scene_keys, "a2_gear")
		t.check(w.report_text().contains(W.tx("l_dropped") % w.item_label("axe")) and P.lines(w.out, E.A_CLOSED).size() == 3, "%s：选好后取下手斧，三张不生效" % lang)
		_press(w.scene_keys, "a2_relay")
		var before := w.report_text()
		_press(w.pick_keys, "s4:axe>sword")
		_press(w.pick_keys, "s4:axe>sword")
		t.eq(w.report_text(), before, "%s：同一个次序按两次，结果不变" % lang)
		_press(w.pick_keys, "s4:sword>axe")
		t.check(not P.line(w.out, E.A_RELAY_MISS).is_empty() and (w.pick_keys["s4:sword>axe"] as Button).button_pressed, "%s：换成短剑在先：落空" % lang)
		_press(w.pick_keys, "s4:-")
		t.check(not w.state.has("s4") and P.line(w.out, E.A_RELAY_MISS).is_empty() and P.line(w.out, E.A_RELAY).is_empty(), "%s：不指定：接力本场不生效" % lang)
		_press(w.scene_keys, "a2_twin")
		for c in ["02P2", "02P4", "02S1"]:
			_press(w.card_keys, c)
		t.eq([(w.state["held"] as Array).size(), w.message], [5, W.tx("m_full")], "%s：第六张不收" % lang)
		_press(w.card_keys, "02P2")
		t.check(not (w.state["held"] as Array).has("02P2"), "%s：再按一次放下" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：文字里没有占位符或重括号" % lang)
		_press(w.fight_keys, 5)
		w.restart_key.pressed.emit()
		t.eq([String(w.state["scene"]), int(w.state["fight"])], ["a1_line", 1], "%s：重新开始回到开窗的场景和首战" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "道具编号计数不动")
	t.eq(_user_files(), files0, "存档目录不动")
	UiText.lang = keep_lang
	_mute(root, false)


static func frame_marcus_formation_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-09 · 马库斯布阵演练窗中英 × 小中大：开场、缺耐、换装三个状态下，键都不截字、都在所在栏里；棋盘在左栏里；标题、两栏、按键行互不重叠；右栏最后一行能滚到")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07MarcusFormationWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "a2_short", "a2_gear"]:
				if step != "start":
					_press(w.scene_keys, step)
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
				var bv := w.board_view.get_global_rect()
				t.check(bv.position.x >= list.position.x - 0.5 and bv.end.x <= list.end.x + 0.5, "%s %s：棋盘在左栏里" % [tag, step])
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
