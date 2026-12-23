## P07-L2-11 the gardener's gather-and-keep practice window ([P07GardenerSeedWindow]), zh and en, pressed through its keys:
## marked as practice; the pouch: two natural points, a bean refused raw, the only honeydew eaten (kept, experience),
## a bean cooked, the scallion sold, the yam put down and picked up; the soup previewed (nothing changed), then
## cooked and fought; a soup cancelled; save, a second fight, read back as saved, undo. The keep cards: borrowed
## soil on a bought bean, the old target shown lapsing before a second one, confirm; a graft on a fresh find;
## transplanting from an ordinary point; the four-kind cap; handing the honeydew on to chapter 2; entrusting it.
## A sixth card refused. The fight half: the mix after the salve, a heal at full Health first, the soup below half /
## exactly half / lethal, the eight ids; start over; back; the uid counter, the global random stream and user://
## untouched.
## Fit: zh / en x small / medium / large in six states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line reachable.
extends RefCounted

const W := preload("res://ui/game/p07_gardener_seed_window.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")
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


## Press a piece in hand so that it is the selected one (pressing the selected piece again lets go of it)
static func _sel(w: P07GardenerSeedWindow, uid: int) -> bool:
	if int(w.pouch_st["sel"]) == uid:
		return true
	return _press(w.piece_keys, uid)


static func _uid(w: P07GardenerSeedWindow, id: String, nth: int = 0) -> int:
	var found: Array = []
	for q in w.practice.held_pieces():
		if String(q["id"]) == id:
			found.append(int(q["uid"]))
	return int(found[nth]) if nth < found.size() else 0


static func _last(w: P07GardenerSeedWindow, act: String) -> Dictionary:
	var rows: Array = w.practice.record["log"]
	for i in range(rows.size() - 1, -1, -1):
		if String(rows[i]["act"]) == act:
			return rows[i]
	return {}


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func frame_gardener_seed_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-11 · 花匠采集与留籽演练窗（中、英，按键操作）：标明演练；两个自然点；黑豆不能生吃；吃掉唯一的蜜瓜（留籽、尝鲜）；下锅；卖；放下与重拾；熬汤预览不改状态、确认后开战；取消；存档、再战、读回一致、撤回；借地与旧目标失效预览；接枝；移苗；四种上限；收种到下一章；托付；第六张不收；战斗半边：混种、先遇满血治疗、熬汤低于半血 / 恰好半血 / 致死、八张差集；重新开始；返回；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7211)
		var r0 := randi()
		seed(7211)
		var w: P07GardenerSeedWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.check(w.half == W.POUCH and w.practice.pieces().size() == 3 and w.practice.shield_now() == 0, "%s：先是采与留，开局三件都不计" % lang)
		_press(w.point_keys, "n2")
		t.eq([w.practice.shield_now(), int(w.practice.pouch()["kinds"])], [3, 1], "%s：搜自然点 n2 得三颗黑豆，一种，护盾 3" % lang)
		_press(w.point_keys, "n3")
		t.check(w.practice.shield_now() == 12 and w.report_text().contains(W.tx("mix_now") % [W.card_name("06P1"), 12]), "%s：再搜 n3 四种 12，混种额外 12 写出来" % lang)
		_sel(w, 4)
		_press(w.do_keys, "eat")
		t.check(w.message == W.why_text(R.X_NOT_EDIBLE) and bool(w.practice.piece(4)["held"]), "%s：黑豆不能生吃，拒绝，什么都不变" % lang)
		_sel(w, 9)
		_press(w.do_keys, "eat")
		var d := _last(w, "eat")
		t.check(bool(d.get("kept", false)) and int(d.get("xp", 0)) == 3 and w.practice.shield_now() == 12, "%s：吃掉唯一的蜜瓜：留籽保留、尝鲜 3 经验，护盾仍 12" % lang)
		_sel(w, 5)
		_press(w.do_keys, "cook")
		t.eq(R.kept(w.practice.record, 1), ["honeydew", "black_bean"], "%s：一颗黑豆下锅（样本），留下第二种" % lang)
		_sel(w, 8)
		_press(w.do_keys, "sold")
		t.eq([w.practice.shield_now(), w.practice.gold()], [9, PT.GOLD + PT.SELL], "%s：卖掉长葱，三种 9，进账 1 金" % lang)
		_sel(w, 7)
		_press(w.do_keys, "drop")
		t.check(w.practice.shield_now() == 6 and w.floor_keys.has(7) and not w.piece_keys.has(7), "%s：山薯放在脚下，6，从在手移到地上" % lang)
		_press(w.floor_keys, 7)
		t.check(w.practice.shield_now() == 9 and not w.floor_keys.has(7), "%s：捡回同一件，又是 9" % lang)
		_sel(w, 4)
		_press(w.do_keys, "soup")
		_sel(w, 7)
		_press(w.do_keys, "soup")
		var pv := w.preview()
		t.check(String(pv.get("why", "x")) == "" and pv["diff"]["lose"] == ["mountain_yam"] and int(pv["diff"]["shield_to"]) == 6, "%s：熬汤预览：黑豆 4 与山薯 7，山薯这种会没，9 → 6" % lang)
		t.check(w.practice.shield_now() == 9 and bool(w.practice.piece(7)["held"]) and w.confirm_keys.has("yes") and w.confirm_keys.has("no"), "%s：预览不改状态，给出确认与取消" % lang)
		_press(w.confirm_keys, "yes")
		var f0: Dictionary = w.practice.record["fights"][0] if not (w.practice.record["fights"] as Array).is_empty() else {}
		t.check(int(f0.get("kinds", -1)) == 2 and int(f0.get("shield", -1)) == 6 and int(f0.get("souped", 0)) == StatMath.from_float(24.0), "%s：确认后熬汤开战：两种、护盾 6、汤回 24" % lang)
		_sel(w, 6)
		_press(w.do_keys, "soup")
		var before := w.practice.to_dict()
		_press(w.confirm_keys, "no")
		t.check(w.practice.to_dict() == before and w.message == W.tx("m_cancel") and (w.pouch_st["pending"] as Dictionary).is_empty(), "%s：取消，什么都没变" % lang)
		_press(w.act_keys, "save")
		_press(w.act_keys, "fight")
		t.eq((w.practice.record["fights"] as Array).size(), 2, "%s：存档后再打一场" % lang)
		_press(w.act_keys, "load")
		t.check(w.message == W.tx("m_loaded") and (w.practice.record["fights"] as Array).size() == 1 and w.practice.shield_now() == 6, "%s：读回到存档时，一场、护盾 6" % lang)
		_press(w.act_keys, "undo")
		t.check(bool(w.practice.piece(4)["held"]) and bool(w.practice.piece(7)["held"]) and w.practice.shield_now() == 9, "%s：撤回熬汤那一战，黑豆与山薯回到手里，9" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：吃这一组文字里没有占位符或重括号" % lang)
		for c in ["06P1", "06P2", "06P4", "06S1"]:
			_press(w.card_keys, c)
		for c in ["06P3", "06S2", "06S3", "06S4"]:
			_press(w.card_keys, c)
		_press(w.act_keys, "undo")
		while not (w.pouch_st["acts"] as Array).is_empty():
			_press(w.act_keys, "undo")
		t.eq([w.practice.held(), w.practice.shield_now()], [["06P3", "06S2", "06S3", "06S4"], 0], "%s：换成留的四张，撤回到起点" % lang)
		_press(w.card_keys, "06P1")
		_press(w.card_keys, "06P2")
		t.eq([w.message, (w.pouch_st["cards"] as Array).size()], [W.tx("m_full"), 5], "%s：第六张不收" % lang)
		_press(w.card_keys, "06P1")
		_press(w.buy_keys, "m1:black_bean")
		var bean := _uid(w, "black_bean", 1)
		_press(w.event_keys, "soil:%d" % bean)
		t.check(w.preview()["diff"]["gain"] == ["black_bean"] and int(w.preview()["lapse"]) == 0 and w.practice.shield_now() == 0, "%s：借地预览：买的黑豆会计入，没有失效的旧目标，状态不变" % lang)
		_press(w.confirm_keys, "yes")
		t.eq(w.practice.shield_now(), 3, "%s：确认借地，3" % lang)
		_press(w.buy_keys, "m1:honey_pomelo")
		var pomelo := _uid(w, "honey_pomelo", 1)
		_press(w.event_keys, "soil:%d" % pomelo)
		t.check(int(w.preview()["lapse"]) == bean and w.report_text().contains(W.tx("pv_lapse") % [bean, W.item_name("black_bean")]), "%s：再借地前写明旧目标黑豆会失效" % lang)
		_press(w.confirm_keys, "yes")
		t.check(w.practice.shield_now() == 3 and R.kind_counts(w.practice.pouch(), "honey_pomelo") and not R.kind_counts(w.practice.pouch(), "black_bean"), "%s：只认最后一件：蜜柚计入、黑豆不再计" % lang)
		_press(w.point_keys, "n2")
		_sel(w, 3)
		var give := int(w.practice.event()["uids"][1])
		_press(w.event_keys, "graft:%d" % give)
		t.check(w.preview()["diff"]["gain"] == ["mountain_pear"] and int(w.preview()["diff"]["shield_to"]) == 9, "%s：接枝预览：放弃刚搜得的一颗黑豆，赠送的山梨计入，6 → 9" % lang)
		_press(w.confirm_keys, "yes")
		t.eq(w.practice.shield_now(), 9, "%s：确认接枝，9" % lang)
		_press(w.point_keys, "o2")
		t.check(w.practice.shield_now() == 12 and R.plain_first(w.practice.record, 1) == ["cabbage", "mint_bundle"] and not R.kind_counts(w.practice.pouch(), "rice_sack"), "%s：移苗：普通点 o2 的卷心菜与薄荷计入，糙米不是可种物，四种 12" % lang)
		_press(w.point_keys, "n3")
		t.check(w.practice.shield_now() == 12 and (w.practice.pouch()["over"] as Array).size() >= 3, "%s：再搜 n3，计入的超过四种，只留四种 12" % lang)
		var dew := _uid(w, "honeydew")
		_sel(w, dew)
		_press(w.do_keys, "hand")
		t.eq(int(w.preview()["next"]["shield"]), 3, "%s：收种预览：下一章只剩蜜瓜，3" % lang)
		_press(w.confirm_keys, "yes")
		t.eq([w.practice.chapter(), w.practice.shield_now()], [2, 3], "%s：章末移交蜜瓜，第 2 章 3" % lang)
		_sel(w, _uid(w, "honeydew"))
		_press(w.do_keys, "entrusted")
		t.eq(w.practice.shield_now(), 0, "%s：托付蜜瓜，0" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：留这一组文字里没有占位符或重括号" % lang)
		_press(w.half_keys, W.FIGHT)
		_press(w.scene_keys, "a1_mix")
		t.check(w.half == W.FIGHT and int(w.fight_out["mix"].get("got", 0)) == StatMath.from_float(12.0), "%s：战斗半边：伤药 45 后混种再回 12" % lang)
		_press(w.scene_keys, "a1_mix_full")
		t.check(w.report_text().contains(W.tx("fired_full") % "1.0") and int(w.fight_out["mix"].get("t", 0)) == StatMath.from_float(6.0), "%s：先遇满血治疗不算有效，混种等到 6 秒" % lang)
		_press(w.kind_keys, 2)
		t.eq(int(w.fight_out["mix"].get("got", 0)), StatMath.from_float(4.0), "%s：改成两种，混种只回 4" % lang)
		_press(w.scene_keys, "a1_soup")
		t.eq(int(w.fight_out["soup"].get("got", 0)), StatMath.from_float(24.0), "%s：熬汤：第一次低于半血回 24" % lang)
		_press(w.soup_keys, "soup")
		t.check((w.fight_out["soup"] as Dictionary).is_empty(), "%s：不战前熬汤，什么都没有" % lang)
		_press(w.scene_keys, "a1_soup_half")
		t.check((w.fight_out["soup"] as Dictionary).is_empty(), "%s：恰好半血不触发" % lang)
		_press(w.scene_keys, "a1_soup_lethal")
		t.eq(String(w.fight_out["soup"].get("act", "")), E.A_SOUP_DEAD, "%s：一击打到 0，熬汤作废" % lang)
		t.check(w.report_text().contains(W.tx("eight_diff") % [8, W.tx("none")]), "%s：八张应测实测差集为空" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：战斗这半文字里没有占位符或重括号" % lang)
		w.restart_key.pressed.emit()
		t.check(w.half == W.POUCH and (w.pouch_st["acts"] as Array).is_empty() and w.practice.shield_now() == 0, "%s：重新开始回到采与留，什么都没做" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不动" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "道具编号计数不动")
	t.eq(_user_files(), files0, "存档目录不动")
	UiText.lang = keep_lang
	_mute(root, false)


static func _state(w: P07GardenerSeedWindow, step: String) -> void:
	match step:
		"eat":
			w.search_at("n2")
			w.search_at("n3")
			w.select(7)
			w.toggle_soup()
			w.select(4)
			w.toggle_soup()
		"keep":
			w.fresh(["06P3", "06S2", "06S3", "06S4"])
			w.buy_one("m1", "black_bean")
			w.ask("soil", int(w.practice.held_pieces()[-1]["uid"]))
		"graft":
			w.search_at("n2")
			w.select(3)
			w.ask("graft", int(w.practice.event()["uids"][1]), 3)
		"route":
			w.pick_route("graft")
		"fight":
			w.pick_scene("a1_soup_mix")


static func frame_gardener_seed_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-11 · 花匠采集与留籽演练窗中英 × 小中大：开场、两点后熬汤预览、借地预览、接枝预览、样本路线、战斗对照六个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行能滚到")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07GardenerSeedWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "eat", "keep", "graft", "route", "fight"]:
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
