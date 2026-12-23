## P07-L2-03 Andreus's opener practice window ([P07AndreusOpenerWindow]), zh and en: marked as practice; three groups
## (detour or rush, room or full, marks on the map) and their samples; this fight's choice; Fight both shows the plain
## fight next to your choice (foe 200 → 140 / 120 / 140, the club's first fire 2.4 → 0.9; with the hide 40 and +3, full
## 29 and the first strike ended), then by time the fires, costs, hits, holds, releases, bonuses and failures (short of
## stamina in red); the map walk with marked sides, the expected cut and why a point is not marked; a change of choice
## clears the fight; start over; back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the
## side-by-side table's cells inside the right column and not on top of each other, the map's labels inside the map.
extends RefCounted

const W := preload("res://ui/game/p07_andreus_opener_window.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")
const P := preload("res://core/run/faith/p07_andreus_opener_practice.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


## Close and free at once (exclusive windows cannot stack)
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


## No doubled brackets and no literal doubled percent sign
static func _clean(text: String) -> bool:
	return not text.contains("【【") and not text.contains("】】") and not text.contains("%" + "%")


static func _mute(root: Node, on: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _sec(v: float) -> String:
	return W.tx("c_sec") % W.secs(_fp(v))


static func _row(w: P07AndreusOpenerWindow, key: String) -> Array:
	for row in w.table_rows():
		var name := W.tx(key) % W.num(_fp(W.DEALT_SEC)) if key == "row_dealt" else W.tx(key)
		if String(row[0]) == name:
			return [String(row[1]), String(row[2])]
	return []


static func _go(w: P07AndreusOpenerWindow, at: String) -> void:
	if not w.scene_keys.has(at):
		(w.group_keys[W.group_of(at)] as Button).pressed.emit()
	(w.scene_keys[at] as Button).pressed.emit()
	w.go_key.pressed.emit()


static func frame_andreus_opener_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-03 · 先手与假退演练窗（中、英）：标明演练；三组样本；这一战的做法；打一场对照并排列直接开战与你的选择（对手 200 → 140 / 120 / 140，棍棒首动 2.4 → 0.9；留空 40 与 +3，装满 29 且先手中断），按时间写出手、耗费、命中、扣住、放手、加伤、失败（耐力不够标红）；暗记路线写清记了哪向、预计削多少、为什么不标；改选清掉结果；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(5253)
		var r0 := randi()
		seed(5253)
		var w: P07AndreusOpenerWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.group, w.scene, w.want, w.result], [P.GROUP_A1, "a1_side", O.C_AMBUSH, {}], "%s：绕两侧样本、偷袭，还没打" % lang)
		t.eq([w.group_keys.size(), w.scene_keys.size(), w.want_keys.size()], [3, P.A1_SCENES.size(), 3], "%s：三组、五个样本、三种做法" % lang)
		t.check((w.group_keys[P.GROUP_A1] as Button).button_pressed and (w.scene_keys["a1_side"] as Button).button_pressed
			and (w.want_keys[O.C_AMBUSH] as Button).button_pressed, "%s：选中的键按下" % lang)
		var list := w.list_text()
		t.check(w.report_text().contains(W.tx("e_none")) and list.contains(W.tx("r_01P1")) and list.contains(W.tx("r_01P4"))
			and list.contains(W.tx("r_01S1")) and list.contains(W.tx("r_01S4")), "%s：右栏提示怎么打，左栏写四张牌" % lang)
		t.check(lang != "zh" or (W.tx("c_01S4") == "假退" and not list.contains(String.chr(0x4F6F))), "%s：01S4 写作假退" % lang)
		_go(w, "a1_direct")
		t.eq([_row(w, "row_foe"), _row(w, "row_use"), _row(w, "row_first")], [[W.num(_fp(200.0)), W.num(_fp(140.0))],
			[W.tx("c_times") % 0, W.tx("c_times") % 1], [_sec(2.4), _sec(2.4)]], "%s：直走偷袭：对手 200 → 140，用 1 次，首动不变" % lang)
		_go(w, "a1_side")
		t.eq(_row(w, "row_foe"), [W.num(_fp(200.0)), W.num(_fp(120.0))], "%s：绕两侧两记：200 → 120" % lang)
		t.check(w.report_text().contains(W.tx("v_plan") % (W.tx("v_ambush") % [40, 2])), "%s：写明削 40%%、两个暗记" % lang)
		_go(w, "a1_rush")
		t.eq([_row(w, "row_foe"), _row(w, "row_first")], [[W.num(_fp(200.0)), W.num(_fp(140.0))], [_sec(2.4), _sec(0.9)]],
			"%s：抢先两记：200 → 140，首动 2.4 → 0.9" % lang)
		t.check(w.report_text().contains(W.tx("l_rush") % [W.tx("l_start"), w.item_name("a"), W.secs(_fp(2.4)), W.secs(_fp(0.9))]), "%s：按时间写抢先" % lang)
		(w.want_keys[O.C_AMBUSH] as Button).pressed.emit()
		t.eq([w.want, w.result], [O.C_AMBUSH, {}], "%s：改选偷袭，结果清掉" % lang)
		w.go_key.pressed.emit()
		t.eq([_row(w, "row_foe")[1], _row(w, "row_first")[1], (w.want_keys[O.C_AMBUSH] as Button).button_pressed], [W.num(_fp(120.0)), _sec(2.4), true],
			"%s：同一样本只偷袭：120，首动 2.4" % lang)
		t.check(w.report_text().contains(W.tx("h_mine") % W.tx("k_ambush")), "%s：右栏标出你的选择" % lang)
		_go(w, "a1_rush_prep")
		t.eq(_row(w, "row_prep")[1], "+3", "%s：抢先 + 先手：0.9 秒那一下 +3" % lang)
		(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
		t.eq([w.group, w.scene, w.want, w.want_keys.size()], [P.GROUP_A2, "a2_hide", O.C_FEINT, 2], "%s：留空还是装满：藏身样本、假退、两种做法" % lang)
		t.check(w.list_text().contains(W.tx("f_hide") % W.num(_fp(P.HIDE_CAP))), "%s：写明藏身替身" % lang)
		w.go_key.pressed.emit()
		var text := w.report_text()
		t.eq([_row(w, "row_hit")[1], _row(w, "row_taken")[1], _row(w, "row_prep")[1]], [W.num(_fp(40.0)), W.tx("c_nolost") % W.num(_fp(15.0)), "+3"],
			"%s：留空：全挡 15，1.2 秒出手 17 + 20 + 3 = 40" % lang)
		t.check(text.contains(W.tx("l_go_safe") % [W.secs(_fp(1.2)), w.item_name("a")]) and text.contains(W.tx("l_feint_hit") % 20)
			and text.contains(W.tx("l_prep") % [1, 3]), "%s：按时间写放手、假退 +20、先手 +3" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有重复括号或双百分号" % lang)
		_go(w, "a2_full")
		text = w.report_text()
		t.eq([_row(w, "row_hit")[1], _row(w, "row_prep")[1]], [W.num(_fp(29.0)), W.tx("c_dash")], "%s：装满：挨下 15，1.2 秒出手 17 + 12 = 29，先手不加" % lang)
		t.check(text.contains(W.tx("l_go_hurt") % [W.secs(_fp(1.2)), w.item_name("a")]) and text.contains(W.tx("l_prep_end") % [W.secs(_fp(1.2)), W.tx("y_hit"), 3]),
			"%s：写明掉了生命、先手中断及原因" % lang)
		_go(w, "a2_edge_30")
		t.check(w.report_text().contains(W.tx("l_feint_late") % 12), "%s：恰好 3 秒：超时出手 +12" % lang)
		_go(w, "a2_dot")
		t.check(w.report_text().contains(W.tx("l_prep_end") % [W.secs(_fp(2.5)), W.tx("y_dot"), 2]), "%s：流血掉血：先手中断，写明持续伤害" % lang)
		_go(w, "a2_short")
		var red := false
		for row in w.time_rows():
			if String(row[0]) == W.tx("l_fail_short") % [W.secs(_fp(1.2)), W.tx("x_stamina")]:
				red = bool(row[1])
		t.check(red, "%s：耐力不够：照原样失败，标红" % lang)
		(w.group_keys[W.GROUP_MAP] as Button).pressed.emit()
		t.eq([w.group, w.scene, w.want, w.result, w.want_keys.size(), w.go_key.text], [W.GROUP_MAP, "r_direct", "", {}, 0, W.tx("k_walk")],
			"%s：暗记路线：直走，键换成走一遍" % lang)
		t.check(w.map_view != null and w.report_text().contains(W.tx("e_walk")), "%s：先画出地图，提示走一遍" % lang)
		(w.scene_keys["r_sides"] as Button).pressed.emit()
		w.go_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("w_view") % [W.point_name(P.B), 2, 40, 30]) and w.map_view.get_node_or_null("Cut%d" % P.B) != null,
			"%s：地图上写战点 B 两向、预计削 40%%（抢先 30%%），图上标出" % lang)
		t.check(text.contains(W.tx("w_added") % [W.point_name(P.L), W.point_name(P.B), W.point_name(P.L)]) and text.contains(W.tx("w_structure") % W.point_name(P.S))
			and text.contains(W.tx("w_skip_visited") % W.point_name(P.V)), "%s：一步步：记了哪向、结构点不标、打过的不标" % lang)
		t.check(text.contains(W.tx("w_fight") % [W.point_name(P.B), W.num(_fp(200.0)), W.num(_fp(120.0)), 40, 2]), "%s：终点偷袭 200 → 120" % lang)
		(w.scene_keys["r_reveal"] as Button).pressed.emit()
		t.check(w.result.is_empty() and w.report_text().contains(W.tx("e_walk")), "%s：换路线，结果清掉" % lang)
		w.go_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("w_skip_unknown") % W.point_name(P.U)), "%s：未揭示的战点不标" % lang)
		(w.scene_keys["r_search"] as Button).pressed.emit()
		w.go_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("w_no_marks") % W.point_name(P.K)), "%s：搜索遭遇不吃暗记" % lang)
		(w.scene_keys["r_chapter"] as Button).pressed.emit()
		w.go_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("w_view_none")) and w.report_text().contains(W.tx("w_chapter") % 2), "%s：换章清掉全部记号" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.scene, w.result], ["r_chapter", {}], "%s：重新开始：同一路线，还没走" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_andreus_opener_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-03 · 先手与假退演练窗中英 × 小中大：开场、抢先打完、留空打完、暗记路线走完四个状态下，键都不截字、都在窗口和所在栏里；对照表每格在右栏里、同一行的格互不重叠；地图的字在图里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07AndreusOpenerWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "rush", "hide", "map"]:
				match step:
					"rush":
						_go(w, "a1_rush_prep")
					"hide":
						_go(w, "a2_hide")
					"map":
						_go(w, "r_sides")
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.group_keys.values() + w.scene_keys.values() + w.want_keys.values()
				T0._fit(t, row_keys + list_keys, "%s %s" % [tag, step])
				var frame := stone.get_global_rect()
				var list := (w._list.get_parent() as Control).get_global_rect()
				var right := (w._right.get_parent() as Control).get_global_rect()
				var row := w.controls.get_global_rect()
				var badge := w._badge.get_global_rect()
				badge.size.y = maxf(badge.size.y, w._badge.get_minimum_size().y)
				t.check(frame.encloses(list) and frame.encloses(right) and frame.encloses(row) and frame.encloses(badge), "%s %s：标题、两栏、按键行在窗口里" % [tag, step])
				t.check(not list.intersects(right) and not list.intersects(row) and not right.intersects(row) and not badge.intersects(list) and not badge.intersects(right),
					"%s %s：标题、两栏、按键行互不重叠（标题 %s，左 %s，右 %s，按键行 %s）" % [tag, step, badge, list, right, row])
				var wide: Array = []
				for k in list_keys:
					var g := (k as Control).get_global_rect()
					if g.position.x < list.position.x - 0.5 or g.end.x > list.end.x + 0.5:
						wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：左栏的键不伸出栏外" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children():
					var g := (c as Control).get_global_rect()
					if g.end.x > right.end.x + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：右栏每行不伸出栏外" % [tag, step])
				if step in ["rush", "hide"]:
					t.check(w._grid != null and w._grid.get_child_count() == 24, "%s %s：对照表三列八行" % [tag, step])
					if w._grid == null:
						continue
					var bad: Array = []
					var cells := w._grid.get_children()
					for i in cells.size():
						var g := (cells[i] as Control).get_global_rect()
						if g.position.x < right.position.x - 0.5 or g.end.x > right.end.x + 0.5:
							bad.append((cells[i] as Label).text)
						if i % 3 > 0 and g.position.x < (cells[i - 1] as Control).get_global_rect().end.x - 0.5:
							bad.append("%s / %s" % [(cells[i - 1] as Label).text, (cells[i] as Label).text])
						var lb := cells[i] as Label
						if lb.get_line_count() > 0 and lb.get_minimum_size().y > g.size.y + 0.5:
							bad.append("cut: " + lb.text)
					t.eq(bad, [], "%s %s：对照表每格在右栏里、同一行互不重叠、不截字" % [tag, step])
				if step == "map":
					var mv := w.map_view.get_global_rect()
					var out: Array = []
					for c in w.map_view.get_children():
						var g := (c as Control).get_global_rect()
						g.size = g.size.max((c as Control).get_minimum_size())
						if not mv.grow(1.0).encloses(g):
							out.append("%s %s" % [(c as Label).text, g])
					t.eq(out, [], "%s map：地图上的点名与削减在图里（图 %s）" % [tag, mv])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
