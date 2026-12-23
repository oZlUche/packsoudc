## P07-L2-06 yield practice window ([P07SkillYieldWindow]), zh and en: marked as practice; two groups (one instant,
## edge cases) and their samples; in the first group the placing order, who gives way and one card that watches a broken
## combo; the weapons, stamina, foe and the real combo by name; Fight both shows every instant side by side (the
## original order, what each paid, the combo after each turn, who missed for stamina, who gave way, each next ready
## time, the stamina and the combo after the instant), the combo's account and what the cards did, then by time what the
## yield did or why not, whether the fights stayed the same and the finding; any change clears the fight; start over;
## back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the
## table's cells inside the right column and not on top of each other.
extends RefCounted

const W := preload("res://ui/game/p07_skill_yield_window.gd")
const C := preload("res://core/run/faith/p07_skill_yield.gd")
const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")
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


static func frame_skill_yield_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-06 · 让手演练窗（中、英）：标明演练；两组样本；同一刻组可换摆放、谁让给谁、看断连的牌；武器、耐力、对手与真实连击写明；打一场对照逐刻并排（原顺序、各付多少、每次之后的连击、缺耐错过、让出、下次就绪、这一刻之后的耐力与连击），连击账目与牌的作用；按时间写让了还是为什么不让，两场是否一样与发现；改选清掉结果；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(5262)
		var r0 := randi()
		seed(5262)
		var w: P07SkillYieldWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.group, w.scene, w.order, w.yielder, w.card, w.result], [P.GROUP_A1, "a1_five", P.ORDER_KNIFE, "knife", P.CARD_NONE, {}],
			"%s：同一刻组、耐力 5、匕首先放、匕首让短剑、无牌，还没打" % lang)
		t.eq([w.group_keys.size(), w.scene_keys.size(), w.order_keys.size(), w.pair_keys.size(), w.card_keys.size()], [2, 4, 2, 2, 5],
			"%s：两组、四个样本、两种摆放、两种让法、五种牌" % lang)
		t.check((w.group_keys[P.GROUP_A1] as Button).button_pressed and (w.order_keys[P.ORDER_KNIFE] as Button).button_pressed
			and (w.pair_keys["knife"] as Button).button_pressed and (w.card_keys[P.CARD_NONE] as Button).button_pressed, "%s：选中的键按下" % lang)
		var kn := W.weapon("knife")
		var sw := W.weapon("sword")
		var list := w.list_text()
		t.check(list.contains(W.tx("f_weapon") % [kn, "1", "2", "1.0", "4"]) and list.contains(W.tx("f_weapon") % [sw, "2", "5", "1.0", "8"])
			and list.contains(W.tx("f_stamina") % ["5", "0"]) and list.contains(W.tx("f_skill") % W.combo()) and list.contains(W.tx("f_no_cards")),
			"%s：两件武器（先放的第 1 件）、耐力 5、真实连击、没有恩赐" % lang)
		t.check(list.contains(W.tx("r_1")) and list.contains(W.tx("r_2") % [W.combo(), W.combo()]) and list.contains(W.tx("r_3")) and w.report_text().contains(W.tx("e_none")),
			"%s：左栏三行规则，右栏提示怎么打" % lang)
		t.check(_clean(list), "%s：左栏没有重叠括号" % lang)

		w.fight_key.pressed.emit()
		var rows: Array = w.table_rows()
		t.eq(String(rows[0][1]), "\n".join([W.tx("t_fired") % [kn, "2", W.combo(), "1", "2.0"], W.tx("t_skipped") % [sw, W.combo(), "0", "1.99"],
			W.tx("t_state") % ["3", W.combo(), "0"] + W.tx("t_break") % "1"]), "%s：照常 1 秒：匕首付 2 出手、连击 1；短剑缺耐错过、连击清零；剩 3" % lang)
		t.eq(String(rows[0][2]), "\n".join([W.tx("t_yield") % [kn, W.combo(), "0", "2.0"], W.tx("t_fired") % [sw, "5", W.combo(), "1", "2.0"],
			W.tx("t_state") % ["0", W.combo(), "1"]]), "%s：让手 1 秒：匕首让出、不付、下次 2 秒；短剑付 5 出手、连击 1；剩 0" % lang)
		var names: Array = rows.map(func(r: Array) -> String: return String(r[0]))
		t.eq(names, [W.tx("c_time") % "1.0", W.tx("row_dealt"), W.tx("row_combo") % W.combo(), W.tx("row_breaks"), W.tx("row_stamina"), W.tx("row_missed"), W.tx("row_yielded")],
			"%s：一刻一行，再是账目：伤害、连击、断连、耐力、错过、让出" % lang)
		t.eq([rows[1][1], rows[1][2], rows[2][1], rows[2][2], rows[3][1], rows[3][2]], ["4", "8", "0", "1", W.tx("c_breaks") % ["1", "1"], W.tx("c_no_break")],
			"%s：伤害 4 / 8，连击 0 / 1，断连 1 次清 1 层 / 没有" % lang)
		var report := w.report_text()
		t.check(report.contains(W.tx("l_yield") % ["1.0", kn, sw, "5", kn, "2", sw, "5", kn, "2.0"]) and report.contains(W.tx("l_found") % ["1.0", sw, "5", "0", W.combo()]),
			"%s：按时间：这一次匕首让给了短剑；短剑付 5、剩 0，连击接上" % lang)
		t.eq([w.check_line(), w.verdict_line()], [W.tx("chk_split") % "1.0", W.tx("v_found") % ["1.0", kn, sw, sw, "5"]], "%s：1 秒起分开；满足发现条件" % lang)
		t.check(_clean(report), "%s：右栏没有重叠括号" % lang)

		(w.card_keys["zanshin"] as Button).pressed.emit()
		t.eq(w.result, {}, "%s：改牌清掉结果" % lang)
		w.fight_key.pressed.emit()
		var zrows: Array = w.table_rows()
		var zan := zrows.filter(func(r: Array) -> bool: return String(r[0]) == W.tx("row_free") % W.card_label("zanshin"))
		t.eq(zan, [[W.tx("row_free") % W.card_label("zanshin"), W.tx("c_times") % "1", W.tx("c_times") % "0"]], "%s：残心：照常断连后额外出手 1 次，让手 0 次" % lang)
		(w.order_keys[P.ORDER_SWORD] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.eq(w.verdict_line(), W.tx("v_not") % (W.tx("w_order") % [sw, kn]), "%s：短剑先放、匕首让短剑：不让，说明先动的不是让手的那件" % lang)
		t.eq(w.check_line(), W.tx("chk_same"), "%s：两场一样" % lang)
		(w.pair_keys["sword"] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.eq(w.verdict_line(), W.tx("v_found") % ["1.0", sw, kn, kn, "2"], "%s：改成短剑让匕首：匕首付 2 出手，满足" % lang)

		(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
		t.eq([w.scene, w.scene_keys.size(), w.order_keys.size(), w.pair_keys.size(), w.card_keys.size()], ["a2_third", 9, 0, 0, 0], "%s：边界组九个样本，没有摆放、让法、牌" % lang)
		var whys := {}
		for s in P.A2_SCENES:
			(w.scene_keys[s] as Button).pressed.emit()
			w.fight_key.pressed.emit()
			whys[s] = w.verdict_line()
			t.check(_clean(w.report_text()) and w.verdict_line() != "", "%s %s：有结论、没有重叠括号" % [lang, s])
		t.eq([whys["a2_third"], whys["a2_step"], whys["a2_same"], whys["a2_swap"], whys["a2_zero"]],
			[W.tx("v_not") % W.tx("w_third"), W.tx("v_not") % W.tx("w_not_together"), W.tx("v_not") % W.tx("w_same_item"), W.tx("v_not") % W.tx("w_missing"),
			W.tx("v_not") % W.tx("w_zero_cost")], "%s：第三件、晚一步、同一件、换了装备、零消耗各写原因" % lang)
		for s in ["a2_second", "a2_steady", "a2_zanshin", "a2_preview"]:
			t.eq(whys[s], W.tx("v_found") % ["1.0", kn, sw, sw, "5"], "%s %s：1 秒让手，满足" % [lang, s])
		t.check(w.report_text().contains(W.tx("chk_preview")), "%s：先演练再照常：照常这一场不变" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.scene, w.result], ["a2_preview", {}], "%s：重新开始：同一样本，清掉结果" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关掉演练窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_skill_yield_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-06 · 让手演练窗中英 × 小中大：开场、耐力 5 打完、短剑先放带残心打完、边界第二次同时就绪打完四个状态下，键都不截字、都在窗口和所在栏里；对照表每格在右栏里、同一行的格互不重叠、不截字；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07SkillYieldWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "five", "zanshin", "second"]:
				match step:
					"five":
						w.fight_key.pressed.emit()
					"zanshin":
						(w.order_keys[P.ORDER_SWORD] as Button).pressed.emit()
						(w.pair_keys["sword"] as Button).pressed.emit()
						(w.card_keys["zanshin"] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"second":
						(w.group_keys[P.GROUP_A2] as Button).pressed.emit()
						(w.scene_keys["a2_second"] as Button).pressed.emit()
						w.fight_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.group_keys.values() + w.scene_keys.values() + w.order_keys.values() + w.pair_keys.values() + w.card_keys.values()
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
					var want := 3 * (1 + w.table_rows().size())
					t.check(w._grid != null and w._grid.get_child_count() == want, "%s %s：对照表三列 %d 格" % [tag, step, want])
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
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
