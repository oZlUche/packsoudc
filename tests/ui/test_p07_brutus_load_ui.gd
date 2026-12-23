## P07-L2-10 Brutus's load practice window ([P07BrutusLoadWindow], [P07BrutusLoadMap]), zh and en:
## marked as practice; the travel half: the map; all goods over the sample hard cap: every move refused with nothing
## charged; putting a good down and picking it up; 03S1 paid and taking off the extra time; 03S2 asked overweight:
## refused, nothing charged; save, a fight's opening shield, read back as it was, undo; a sample route; next chapter;
## the card's capacity; a sixth card refused. The keep half: ballast; a fight piece refused as a good; no pick; 03P3's
## layers chosen; the run of fights with 03S3 booked or not; the eight ids; start over; back; the uid counter, the
## global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in four states: keys not cut and inside their column, the map inside the left
## column, title, columns and key row not on top of each other, the badge on one line, the report's last line reachable.
extends RefCounted

const W := preload("res://ui/game/p07_brutus_load_window.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")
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


static func frame_brutus_load_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-10 · 布鲁图斯轻装与压仓演练窗（中、英）：标明演练；地图；超硬上限全拒不扣；放下与捡回；扛过去付金抵时；超重要疾走被拒不扣；存档、开战开场盾、读回一致、撤回；样本路线；下一章；卡面上限；第六张不收；压仓；参战件不算货；不指定；硬撑层数；一路几战预约与否；八张差集；重新开始；返回；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7210)
		var r0 := randi()
		seed(7210)
		var w: P07BrutusLoadWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.check(w.half == W.ROAD and is_instance_valid(w.map_view) and w.map_view.practice == w.practice, "%s：先是赶路，左栏画出样本地图" % lang)
		t.check(w.report_text().contains(W.tx("bill_no") % [1, W.node_name(w.practice, 1), W.why_text(R.W_OVER_HARD)]), "%s：167 超过样本硬上限 160，账单写走不了" % lang)
		_press(w.move_keys, 1)
		t.eq([w.practice.here(), w.practice.clock(), w.practice.gold()], [0, 0, 10], "%s：超硬上限去 1 被拒，不走时间不扣金" % lang)
		_press(w.good_keys, "keg")
		t.eq([w.practice.weight(), w.practice.ground_of(0)], [155, ["keg"]], "%s：放下铁钉桶，155，桶在 0 的地上" % lang)
		t.check(w.floor_keys.has("keg") and not w.good_keys.has("keg"), "%s：桶从背着移到脚下" % lang)
		_press(w.floor_keys, "keg")
		t.eq(w.practice.weight(), 167, "%s：捡回来又是 167" % lang)
		_press(w.good_keys, "keg")
		_press(w.act_keys, "s1")
		t.check(w.report_text().contains(W.tx("b_s1") % [W.card_name("03S1"), 1]), "%s：要了扛过去，账单写抵 1" % lang)
		_press(w.move_keys, 1)
		t.eq([w.practice.here(), w.practice.clock(), w.practice.gold()], [1, 1, 9], "%s：扛过去付 1 金，超重附加抵掉，用时 1" % lang)
		t.check(not bool(w.road["s1"]), "%s：走完这一步，扛过去不再勾着" % lang)
		_press(w.act_keys, "s2")
		_press(w.move_keys, 2)
		t.eq([w.practice.here(), w.practice.clock(), w.practice.gold()], [1, 1, 9], "%s：超重时要疾走被拒，不走时间不扣金" % lang)
		t.check(w.message.contains(W.why_text(R.W_NOT_LIGHT)), "%s：写明没低于半载" % lang)
		_press(w.act_keys, "s2")
		_press(w.act_keys, "save")
		_press(w.move_keys, 2)
		t.check(w.report_text().contains(W.tx("l_fight") % [2, 155, 24]), "%s：155 开战，以身护货给 24 开场盾" % lang)
		_press(w.act_keys, "load")
		t.eq([w.practice.here(), w.practice.clock(), w.practice.gold(), w.message], [1, 1, 9, W.tx("m_loaded")], "%s：读回到存档时，和存档一致" % lang)
		_press(w.act_keys, "undo")
		t.eq([w.practice.here(), w.practice.clock(), w.practice.gold(), w.practice.weight()], [0, 0, 10, 155], "%s：撤回一步回到 0" % lang)
		_press(w.route_keys, "light:use")
		var res := w.practice.result()
		t.eq([res["time"], res["fee"], res["peak"]], [12, 7, 155], "%s：先卸再回取、持牌使用：用时 12，花 7 金，最重 155" % lang)
		t.check((w.route_keys["light:use"] as Button).button_pressed, "%s：这条路线的键按下" % lang)
		t.eq(w.compare_lines().size(), 6, "%s：两条路线 × 三种持牌六行对照" % lang)
		_press(w.act_keys, "chapter")
		t.eq([w.practice.chapter(), w.practice.here()], [2, 0], "%s：下一章，新图从 0 开始" % lang)
		_press(w.cap_keys, M.CAP_CARD)
		t.eq([w.practice.cap(), w.practice.chapter()], [100, 2], "%s：卡面上限 100，同样的步子重走到第 2 章" % lang)
		_press(w.card_keys, "03P3")
		_press(w.card_keys, "03P4")
		t.eq([(w.road["cards"] as Array).size(), w.message], [5, W.tx("m_full")], "%s：第六张不收" % lang)
		_press(w.card_keys, "03P3")
		t.check(not (w.road["cards"] as Array).has("03P3"), "%s：再按一次放下" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：赶路这半文字里没有占位符或重括号" % lang)
		_press(w.half_keys, W.KEEP)
		t.check(w.half == W.KEEP and int(w.fight_out["plan"]["p4_block"]) == 3, "%s：留货，压仓三件，前 6 秒格挡 +3" % lang)
		t.check(not w.guard_lines().is_empty() and w.report_text().contains(w.guard_lines()[0]), "%s：格挡层的变化写出来" % lang)
		_press(w.scene_keys, "a2_unload_fight")
		t.check(w.report_text().contains(W.tx("plan_s4_no") % [W.card_name("03S4"), W.good_name("tower"), W.why_text(R.U_FIGHT)]), "%s：塔盾是参战件，不算货" % lang)
		_press(w.s4_keys, "-")
		t.eq([String(w.keep["s4"]), int(w.fight_out["plan"]["s4_block"])], ["", 0], "%s：不指定，卸货不加格挡" % lang)
		_press(w.scene_keys, "a2_endure_below")
		_press(w.layer_keys, 0)
		t.check((w.fight_out["endure"] as Dictionary).is_empty() and w.report_text().contains(W.tx("endure_none")), "%s：0 层，低于四成也不回复" % lang)
		_press(w.layer_keys, 2)
		t.eq(int(w.fight_out["endure"].get("got", 0)), StatMath.from_float(10.0), "%s：2 层，低于四成回复 10" % lang)
		_press(w.card_keys, "03S3")
		t.eq([int(w.trip_rows[1]["lost"]), int(w.trip_rows[1]["layers_out"])], [2, 2], "%s：（构造）精英原扣 3，预约喘息实扣 2，积 2 层" % lang)
		_press(w.trip_keys, "book")
		t.eq([int(w.trip_rows[1]["lost"]), int(w.trip_rows[1]["layers_out"])], [3, 3], "%s：不预约实扣 3，积 3 层" % lang)
		_press(w.trip_keys, "book")
		_press(w.trip_keys, F.TRIP_REAL)
		t.eq([int(w.trip_rows[0]["lost"]), int(w.trip_rows[1]["lost"])], [1, 1], "%s：真实精英 2 减到 1，普通 1 仍扣 1" % lang)
		t.check(w.report_text().contains(W.tx("eight_diff") % [8, W.tx("none")]), "%s：八张应测实测差集为空" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：留货这半文字里没有占位符或重括号" % lang)
		w.restart_key.pressed.emit()
		t.check(w.half == W.ROAD and (w.road["acts"] as Array).is_empty() and w.practice.weight() == 167, "%s：重新开始回到赶路，什么都没做" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "道具编号计数不动")
	t.eq(_user_files(), files0, "存档目录不动")
	UiText.lang = keep_lang
	_mute(root, false)


static func _state(w: P07BrutusLoadWindow, step: String) -> void:
	match step:
		"light":
			w.pick_route("light", "use")
		"both":
			w.pick_scene("a2_both")
		"trip":
			w.pick_scene("a2_endure_below")
			w.toggle_card("03S3")


static func frame_brutus_load_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-10 · 布鲁图斯轻装与压仓演练窗中英 × 小中大：开场、走完一条路线、压仓加卸货、一路几战四个状态下，键都不截字、都在所在栏里；地图在左栏里；标题一行；标题、两栏、按键行互不重叠；右栏最后一行能滚到")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07BrutusLoadWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "light", "both", "trip"]:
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
				if w.half == W.ROAD:
					var mv := w.map_view.get_global_rect()
					t.check(mv.position.x >= list.position.x - 0.5 and mv.end.x <= list.end.x + 0.5, "%s %s：地图在左栏里" % [tag, step])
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
