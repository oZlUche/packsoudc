## P07-L2-01 hunt split practice window ([P07HuntSplitWindow]), zh and en: marked as practice; eight foes; the original
## (the recommendation or a target picked by hand, Exposed only as the fallback) and the split (two different targets
## the foe has, first and then, Swap; picking the other side's target swaps them); a foe with one target says so and
## still practises the original; Fight both lists both fights by time with each target's before and after, the points
## and the hits not counted, the after-fight line with each target apart, the hint and the finding; any change of
## choice clears the fight; start over; back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column.
extends RefCounted

const W := preload("res://ui/game/p07_hunt_split_window.gd")
const H := preload("res://core/run/faith/p07_hunt_split.gd")
const P := preload("res://core/run/faith/p07_hunt_split_practice.gd")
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


static func _cut(base_fp: int, percent: int) -> int:
	return StatMath.mul(base_fp, StatMath.from_percent(percent))


static func _regen_loss(regen_fp: int, percent: int) -> int:
	return StatMath.from_float(maxi(1, ceili(StatMath.to_float(StatMath.mul(regen_fp, StatMath.from_percent(percent))))))


static func _sep() -> String:
	return "，" if UiText.lang == "zh" else ", "


static func frame_split_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-01 · 分标演练窗（中、英）：标明演练；八名对手；原版推荐或手选、暴露只作兜底；分标先拆再拆、交换、点对面的目标就对调；只有一个目标照原版；打一场对照按时间列两场、战后各项分开写、线索与发现；改选清掉结果；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var par := H.params()
	var w1 := int(par["weaken1"])
	var w2 := int(par["weaken2"])
	var hundred := StatMath.from_float(100.0)
	var ten := StatMath.from_float(10.0)
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(5151)
		var r0 := randi()
		seed(5151)
		var w: P07HuntSplitWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.scene, w.single, w.first, w.then, w.result], [P.SCENE_A1, &"", H.ARMOR, H.REGEN, {}], "%s：借物对照开场，原版推荐，分标先甲后恢复，还没打" % lang)
		t.eq(w.scene_keys.size(), P.ALL_SCENES.size(), "%s：八名对手" % lang)
		t.eq([w.single_keys.size(), w.first_keys.size(), w.then_keys.size()], [4, 3, 3], "%s：原版推荐 + 三项，分标各三项" % lang)
		t.check(not w.first_keys.has(H.EXPOSED) and not w.then_keys.has(H.EXPOSED) and not w.single_keys.has(H.EXPOSED), "%s：有可拆本领时没有暴露键" % lang)
		t.check((w.single_keys[&""] as Button).button_pressed and (w.first_keys[H.ARMOR] as Button).button_pressed and (w.then_keys[H.REGEN] as Button).button_pressed, "%s：选中的键按下" % lang)
		t.check(w.report_text().contains(W.tx("e_none")) and w.list_text().contains(W.tx("r_gone")), "%s：右栏提示怎么打，左栏列规则" % lang)
		w.fight_key.pressed.emit()
		var one: Dictionary = w.result.get("single", {})
		var two: Dictionary = w.result.get("split", {})
		t.check(not one.is_empty() and not two.is_empty(), "%s：两场都打了" % lang)
		var single_sum := W.tx("sum_line") % (W.tx("c_armor") % W.num(_cut(hundred, w2)))
		var split_sum := W.tx("sum_line") % _sep().join(PackedStringArray([W.tx("c_armor") % W.num(_cut(hundred, w1)), W.tx("c_regen") % W.num(_regen_loss(ten, w1))]))
		var text := w.report_text()
		t.check(text.contains(single_sum) and text.contains(split_sum), "%s：战后各项分开写：%s / %s" % [lang, single_sum, split_sum])
		t.check(text.contains(W.tx("c_next") % [W.tx("m_armor"), W.tx("m_regen")]), "%s：第一档后的线索指出另一个目标" % lang)
		t.check(text.contains(W.tx("v_found") % [int(par["stage2"]), W.tx("t_regen")]), "%s：分标真的削弱了恢复：发现" % lang)
		t.check(text.contains(W.tx("st_line") % [W.secs(StatMath.from_float(P.BORROWED_STEP * int(par["stage1"]))), int(par["stage1"]), W.tx("k_stage1"), W.tx("t_armor"),
			W.num(hundred), W.num(hundred - _cut(hundred, w1))]), "%s：按时间列第一档：点数、目标、前后值" % lang)
		t.check(_clean(text) and _clean(w.list_text()), "%s：没有重复括号或双百分号" % lang)
		w.swap_key.pressed.emit()
		t.eq([w.first, w.then, w.result], [H.REGEN, H.ARMOR, {}], "%s：交换先后，结果清掉" % lang)
		(w.then_keys[H.REGEN] as Button).pressed.emit()
		t.eq([w.first, w.then], [H.ARMOR, H.REGEN], "%s：再拆点了先拆的那项：两项对调" % lang)
		(w.first_keys[H.TEMPO] as Button).pressed.emit()
		t.eq([w.first, w.then], [H.TEMPO, H.REGEN], "%s：先拆改攻击节奏" % lang)
		(w.first_keys[H.REGEN] as Button).pressed.emit()
		t.eq([w.first, w.then], [H.REGEN, H.TEMPO], "%s：先拆点了再拆的那项：两项对调" % lang)
		(w.first_keys[H.TEMPO] as Button).pressed.emit()
		(w.single_keys[H.REGEN] as Button).pressed.emit()
		t.eq(w.single, H.REGEN, "%s：原版手选恢复" % lang)
		w.fight_key.pressed.emit()
		t.eq([w.result["single"]["plan"]["primary"], w.result["split"]["plan"]["primary"], w.result["split"]["plan"]["secondary"]], ["regen", "tempo", "regen"], "%s：两边按所选打" % lang)
		(w.scene_keys[P.SCENE_A1_BARE] as Button).pressed.emit()
		t.eq([w.scene, w.single, w.first, w.then, w.result], [P.SCENE_A1_BARE, &"", H.ARMOR, H.REGEN, {}], "%s：换对手：两边回到首选，结果清掉" % lang)
		w.swap_key.pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		t.check(text.contains(W.tx("v_empty") % W.tx("t_armor")) and text.contains(W.tx("st_armor_empty")) and not bool(w.result["split"]["discovered"]),
			"%s：甲已空、恢复→护甲：改拆了但没有可少的，不算发现" % lang)
		(w.scene_keys[P.SCENE_TEMPO] as Button).pressed.emit()
		t.check(w.first_keys.is_empty() and w.then_keys.is_empty() and w.swap_key == null and w.list_text().contains(W.tx("n_one")) and w.list_text().contains(W.tx("n_look")),
			"%s：只有一个目标：没有分标键，说明没有第二种本领" % lang)
		t.eq(w.single_keys.keys(), [&"", H.TEMPO], "%s：原版照样能练" % lang)
		w.fight_key.pressed.emit()
		t.check(not bool(w.result["split"]["plan"]["split"]) and (w.result["single"]["stages"] as Array).size() >= 1, "%s：原版打了，分标不成立" % lang)
		(w.scene_keys[P.SCENE_DUMMY] as Button).pressed.emit()
		t.check(w.single_keys.size() == 1 and w.list_text().contains(W.tx("n_exposed")) and w.list_text().contains(W.tx("k_rec") % W.tx("t_exposed")), "%s：什么都拆不了：只有暴露兜底" % lang)
		(w.scene_keys[P.SCENE_SHORT] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		t.check(w.report_text().contains(W.tx("v_short")) and w.result["single"]["sig"] == w.result["split"]["sig"], "%s：没到第二档就打完：两场一样" % lang)
		(w.scene_keys[P.SCENE_ARMORED] as Button).pressed.emit()
		w.fight_key.pressed.emit()
		text = w.report_text()
		var zero := (w.result["single"]["hits"] as Array).filter(func(h) -> bool: return h["why"] == H.H_ZERO).size()
		t.check(zero > 0 and text.contains(W.tx("p_not") % (W.tx("w_zero") % zero)),
			"%s：真实对战：被护甲吸收的命中列为不算点" % lang)
		t.check(text.contains(W.tx("o_time").split("%")[0]) or text.contains(W.tx("o_foe_down").split("%")[0]) or text.contains(W.tx("o_me_down").split("%")[0]), "%s：写出这一战怎么结束" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.scene, w.single, w.first, w.then, w.result], [P.SCENE_ARMORED, &"", H.ARMOR, H.REGEN, {}], "%s：重新开始：同一对手，选择回到首选" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_split_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-01 · 演练窗中英 × 小中大：开场、借物对照打完、真实对战打完、只有一个目标四个状态下，键都不截字、都在窗口和所在栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07HuntSplitWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "borrowed", "armored", "one_target"]:
				match step:
					"borrowed":
						w.fight_key.pressed.emit()
					"armored":
						(w.scene_keys[P.SCENE_ARMORED] as Button).pressed.emit()
						w.fight_key.pressed.emit()
					"one_target":
						(w.scene_keys[P.SCENE_TEMPO] as Button).pressed.emit()
						w.fight_key.pressed.emit()
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = w.scene_keys.values() + w.single_keys.values() + w.first_keys.values() + w.then_keys.values()
				if w.swap_key != null:
					list_keys.append(w.swap_key)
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
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	_mute(root, false)
