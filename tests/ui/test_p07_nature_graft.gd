## P07-L2-05 graft practice window ([P07NatureGraftWindow]), zh and en: marked as practice; two groups (one heal, edge
## cases) and their samples; in the one-heal group a potion / regeneration and no card / Sheltering Bark / Reaping; the
## real nature rule and boons by name; this fight's choice (keep, or give half); Fight both shows every heal kept and
## given side by side (restored 10: 10 → 5 kept and 5 turned to wither), the renewal and the foe's wither in all (wither
## it had anyway and wither given apart), the guard (10 into 5 armour → 5 into 2.5, 2.5 more Health lost) and the reaping
## (50 → 52, the foe taken at 10 s instead of 12 s), then by time what was given, landed or not and why, the next guard,
## the same heals and the finding; one stack, full Health, no foe and an immune foe said with their reasons; any change
## of choice clears the fight; start over; back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the
## per-heal table's cells inside the right column and not on top of each other.
extends RefCounted

const W := preload("res://ui/game/p07_nature_graft_window.gd")
const E := preload("res://core/run/faith/p07_nature_graft_effect.gd")
const P := preload("res://core/run/faith/p07_nature_graft_practice.gd")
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


static func _col(w: P07NatureGraftWindow, i: int) -> Array:
	return w.table_rows().map(func(r: Array) -> String: return String(r[i]))


static func _graft(t: String, heal: String, move: String, keep: String) -> String:
	return W.tx("l_graft") % [t, heal, move, W.renewal(), W.wither(), keep]


static func _found(t: String, heal: String, move: String, landed: String) -> String:
	return W.tx("v_found") % [t, heal, move, W.renewal(), W.wither(), landed]


static func frame_nature_graft_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-05 · 接枝演练窗（中、英）：标明演练；两组样本；同一笔治疗组可选药物或持续回复、无牌或更需要护佑或更适合收割；真实自然规则与恩赐名；保留或转一半；打一场对照逐笔并排（实回 10：10 → 留 5、转为枯萎 5），新生与对手枯萎共得（本来的与转来的分开），护佑 10 换 5 → 5 换 2.5、多失 2.5，收割 50 → 52、10 秒收下（原样 12 秒）；按时间写转出、落下或没落下及原因，下一次护佑，治疗一样、发现；只一层、已满、没有目标、免疫各写原因；改选清掉结果；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(5252)
		var r0 := randi()
		seed(5252)
		var w: P07NatureGraftWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.group, w.scene, w.source, w.situation, w.choice, w.result], [P.GROUP_A1, "a1_ten", P.SOURCE_POTION, P.SIT_NONE, W.GRAFT, {}],
			"%s：同一笔治疗组、实回 10、药物、无牌、转一半，还没打" % lang)
		t.eq([w.group_keys.size(), w.scene_keys.size(), w.source_keys.size(), w.situation_keys.size(), w.choice_keys.size()], [2, 5, 2, 3, 2],
			"%s：两组、五个样本、两种治疗、三种局面、两种做法" % lang)
		t.check((w.group_keys[P.GROUP_A1] as Button).button_pressed and (w.source_keys[P.SOURCE_POTION] as Button).button_pressed
			and (w.situation_keys[P.SIT_NONE] as Button).button_pressed and (w.choice_keys[W.GRAFT] as Button).button_pressed, "%s：选中的键按下" % lang)
		var list := w.list_text()
		var potion := Names.of(P.items().get_def(P.POTION))
		t.check(list.contains(W.tx("f_nature") % [W.renewal(), W.wither()]) and list.contains(W.tx("f_no_cards"))
			and list.contains(W.tx("f_potion") % ([potion, "1", "10"] if lang == "zh" else [potion, "10", "1"])), "%s：真实自然规则、没有恩赐、第 1 秒%s治疗 10" % [lang, potion])
		t.check(list.contains(W.tx("r_1") % ["2", W.renewal(), W.wither()]) and list.contains(W.tx("r_3") % [W.wither(), W.card("cycle")]) and w.report_text().contains(W.tx("e_none")),
			"%s：左栏三行规则，右栏提示怎么打" % lang)
		t.check((w.situation_keys[P.SIT_GUARD] as Button).text == W.tx("k_guard") % W.card("guard") and (w.situation_keys[P.SIT_HARVEST] as Button).text == W.tx("k_harvest") % W.card("reap"),
			"%s：局面键用真实恩赐名" % lang)
		w.fight_key.pressed.emit()
		t.check(w.result.has("base") and w.result.has("graft"), "%s：两场都打了" % lang)
		if not w.result.has("graft"):
			_close(w)
			continue
		var rows := w.table_rows()
		t.eq([String(rows[0][1]), String(rows[0][2])], ["10", W.tx("c_renewal") % [W.status(NatureCycle.RENEWAL), "10"]], "%s：1 秒实回 10，保留一栏得 10 层" % lang)
		t.check(String(rows[0][3]).begins_with(W.tx("c_renewal") % [W.status(NatureCycle.RENEWAL), "5"]) and String(rows[0][3]).contains("5") and String(rows[0][3]).contains("\n"),
			"%s：转出一栏留 5、另起一行写转为枯萎 5" % lang)
		t.eq([String(rows[1][2]), String(rows[1][3])], ["10", "5"], "%s：新生共得 10 对 5" % lang)
		t.eq(String(rows[2][3]), W.tx("c_wither_moved") % ["120", "5"], "%s：对手枯萎：本来的 120 与转来的 5 分开写" % lang)
		var text := w.report_text()
		t.check(text.contains(_graft("1.0", "10", "5", "5")) and text.contains(W.tx("l_landed") % ["1.0", "5", W.wither()]), "%s：按时间写实回 10、5 层新生转为枯萎、实际落下 5" % lang)
		t.check(text.contains(W.tx("n_no_guard") % [W.card("guard"), W.renewal()]), "%s：没有护佑写明" % lang)
		t.check(text.contains(W.tx("chk_ok") % W.wither()) and text.contains(_found("1.0", "10", "5", "5")), "%s：两场一样；满足发现条件" % lang)
		t.check(text.contains(W.tx("h_mine") % W.tx("h_graft")) and not text.contains(W.tx("h_mine") % W.tx("h_keep")), "%s：转出一栏标为你的选择" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有重复括号或双百分号" % lang)
		(w.situation_keys[P.SIT_GUARD] as Button).pressed.emit()
		t.eq([w.situation, w.result], [P.SIT_GUARD, {}], "%s：改更需要护佑，结果清掉" % lang)
		t.check(w.list_text().contains(W.tx("f_guard") % [W.card("guard"), "10", W.renewal(), "0.5"]), "%s：护佑每 10 秒、每层 0.5 护甲" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("c_guard") % ["10.0", "10", "5"]) and text.contains(W.tx("c_guard") % ["10.0", "5", "2.5"]), "%s：护佑：原样 10 层换 5、转出 5 层换 2.5" % lang)
		t.check(text.contains(W.tx("n_guard") % [W.card("guard"), "10.0", "5", W.renewal(), "2.5"]), "%s：接下来一次护佑少用 5 层、少换 2.5" % lang)
		t.eq(int(w.result["graft"]["lost"]) - int(w.result["base"]["lost"]), _fp(2.5), "%s：11 秒那一击多失 2.5" % lang)
		t.check(text.contains(W.tx("chk_split") % ["10.0", W.renewal()]), "%s：两场 10 秒前一样" % lang)
		(w.situation_keys[P.SIT_HARVEST] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("n_harvest") % [W.card("reap"), "10.0", "5", W.wither(), "50", "52"]) and text.contains(W.tx("l_reap") % ["10.0", W.card("reap")]),
			"%s：收割：多 5 层枯萎，收割量 50 → 52，10 秒收下" % lang)
		t.eq(_col(w, 2)[-1] + "|" + _col(w, 3)[-1], W.tx("c_foe_down") % "12.0" + "|" + W.tx("c_foe_down") % "10.0", "%s：结局原样 12 秒、转出 10 秒" % lang)
		(w.source_keys[P.SOURCE_REGEN] as Button).pressed.emit()
		t.eq([w.source, w.situation, w.result], [P.SOURCE_REGEN, P.SIT_HARVEST, {}], "%s：改持续回复，局面不变，结果清掉" % lang)
		(w.situation_keys[P.SIT_NONE] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		var g := w.graft_line()
		var hr := w.heal_rows()
		t.check(hr.size() >= 2 and hr.all(func(h: Dictionary) -> bool: return String(h["reason"]) == String(BattleEvent.REASON_REGEN)), "%s：持续回复按每次结算逐笔列出" % lang)
		t.check(int(g["n"]) >= 2 and int(hr[0]["moved"]) == int(g["move"]) and int(hr[0]["kept"]) == int(g["keep"]) and int(hr[0]["base"]) == int(g["n"]),
			"%s：第一笔够两层的拆开：原样 %d、留 %d、转 %d" % [lang, int(g["n"]), int(g["keep"]), int(g["move"])])
		t.check(hr.slice(1).all(func(h: Dictionary) -> bool: return int(h["base"]) == int(h["kept"]) and int(h["moved"]) == 0), "%s：之后各笔与原样相同" % lang)
		(w.scene_keys["a1_one"] as Button).pressed.emit()
		t.eq([w.scene, w.source, w.situation, w.choice, w.result], ["a1_one", P.SOURCE_POTION, P.SIT_NONE, W.GRAFT, {}], "%s：换样本：药物、无牌、转一半，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_one") % ["1.0", "1", "1", W.renewal()]) and text.contains(W.tx("v_one") % W.renewal()) and text.contains(W.tx("chk_same") % W.wither()),
			"%s：只缺 1：只得一层不转，两场一样" % lang)
		(w.scene_keys["a1_full"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("v_full") % W.renewal()) and w.heal_rows().is_empty(), "%s：生命已满，没有产生新生" % lang)
		(w.scene_keys["a1_five"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(_graft("1.0", "5", "2", "3")), "%s：实回 5：留 3、转 2" % lang)
		(w.scene_keys["a1_later"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_one") % ["1.0", "1", "1", W.renewal()]) and text.contains(_graft("3.0", "10", "5", "5")), "%s：一笔只一层不耗掉机会，3 秒那笔才转" % lang)
		(w.scene_keys["a1_ten"] as Button).pressed.emit()
		(w.choice_keys[W.KEEP] as Button).pressed.emit()
		t.eq([w.choice, w.result], [W.KEEP, {}], "%s：改成保留新生，结果清掉" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("v_keep")) and text.contains(W.tx("h_mine") % W.tx("h_keep")) and not text.contains(W.tx("h_mine") % W.tx("h_graft")),
			"%s：保留新生：说明这一战不转，保留一栏标为你的选择" % lang)
		(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
		t.eq([w.group, w.scene, w.scene_keys.size(), w.source_keys.size(), w.situation_keys.size(), w.choice], [P.GROUP_A2, "a2_twice", P.A2_SCENES.size(), 0, 0, W.GRAFT],
			"%s：边界组：六个样本，没有治疗与局面选项" % lang)
		t.check(w.list_text().contains(W.sample_name("a2_cycle")) and W.sample_name("a2_cycle").contains(W.card("cycle"))
			and W.sample_name("a2_immune").contains(W.wither()), "%s：样本用真实恩赐名与状态名" % lang)
		w.fight_key.pressed.emit()
		hr = w.heal_rows()
		t.check(hr.size() == 2 and int(hr[0]["moved"]) == 5 and int(hr[1]["moved"]) == 0 and int(hr[1]["kept"]) == 10, "%s：两笔只改第一笔" % lang)
		(w.scene_keys["a2_cycle"] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("f_cycle") % [W.card("cycle"), "5", W.renewal(), "1", W.wither()]), "%s：轮回每 5 层给 1 层" % lang)
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("chk_ok") % W.wither()) and P.lines(w.result["graft"], E.A_GRAFT).size() == 1, "%s：带轮回只转一次，其余一样" % lang)
		(w.scene_keys["a2_no_target"] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("f_drain") % "50"), "%s：吸血写明" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_no_target") % ["2.0", "10", "10", W.renewal()]) and text.contains(W.tx("v_no_target") % W.renewal()), "%s：对手已倒下：新生照常留下" % lang)
		(w.scene_keys["a2_end"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("c_guard_none")) and text.contains(W.tx("n_guard_late") % [W.card("guard"), W.renewal()]) and text.contains(_found("1.0", "10", "5", "5")),
			"%s：护佑前打完：没来得及，照样满足" % lang)
		(w.scene_keys["a2_immune"] as Button).pressed.emit()
		t.check(w.list_text().contains(W.tx("f_immune") % W.wither()), "%s：对手不吃枯萎写明" % lang)
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("l_immune") % ["1.0", "10", W.wither(), "10", W.renewal()]) and text.contains(W.tx("v_immune") % [W.wither(), W.renewal()])
			and P.lines(w.result["graft"], E.A_GRAFT).is_empty() and P.lines(w.result["graft"], E.A_FOUND).is_empty(),
			"%s：QA-Nature-Graft 免疫：一层不转，10 层新生照常留下，不满足" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.scene, w.choice, w.result], ["a2_immune", W.GRAFT, {}], "%s：重新开始：同一样本，做法回到转一半" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_nature_graft_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-05 · 接枝演练窗中英 × 小中大：开场、护佑打完、持续回复打完、边界护佑前打完四个状态下，键都不截字、都在窗口和所在栏里；逐笔表每格在右栏里、同一行的格互不重叠、不截字；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07NatureGraftWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "guard", "regen", "end"]:
				match step:
					"guard":
						(w.situation_keys[P.SIT_GUARD] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"regen":
						(w.source_keys[P.SOURCE_REGEN] as Button).pressed.emit()
						(w.situation_keys[P.SIT_HARVEST] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"end":
						(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
						(w.scene_keys["a2_end"] as Button).pressed.emit()
						w.fight_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.group_keys.values() + w.scene_keys.values() + w.source_keys.values() + w.situation_keys.values() + w.choice_keys.values()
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
				if step != "start":
					var want := 4 * (1 + w.table_rows().size())
					t.check(w._grid != null and w._grid.get_child_count() == want, "%s %s：逐笔表四列 %d 格" % [tag, step, want])
					if w._grid == null:
						continue
					var bad: Array = []
					var cells := w._grid.get_children()
					for i in cells.size():
						var g := (cells[i] as Control).get_global_rect()
						if g.position.x < right.position.x - 0.5 or g.end.x > right.end.x + 0.5:
							bad.append((cells[i] as Label).text)
						if i % 4 > 0 and g.position.x < (cells[i - 1] as Control).get_global_rect().end.x - 0.5:
							bad.append("%s / %s" % [(cells[i - 1] as Label).text, (cells[i] as Label).text])
						var lb := cells[i] as Label
						if lb.get_line_count() > 0 and lb.get_minimum_size().y > g.size.y + 0.5:
							bad.append("cut: " + lb.text)
					t.eq(bad, [], "%s %s：逐笔表每格在右栏里、同一行互不重叠、不截字" % [tag, step])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
