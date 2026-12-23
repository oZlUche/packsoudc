## P07-L2-08 scavenger practice window ([P07ScavengerReturnWindow]), zh and en: marked as practice; the three samples
## and where the pool comes from; the five slots, the offer and the class Picky needs; first visits are not looked
## over, a walk back is, the note says what was found and that it lies on the ground, the ground strip shows it and
## the bag stays empty; pick up and put down only where you stand; the empty pool; the crowded ground lets one wait and
## lands it when room frees up; Swap the Lot shows both sides before it lands; Look Again; Mark the Way; Turn Out
## Pockets refused when full; a multi-step walk stops where something lands and goes on with one key; reduced motion;
## Split One; a forced encounter shows the same items after it; Old Ground's shield; start over; back; the uid counter
## and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the map
## and the ground strip inside the right column, title, columns and key row not on top of each other.
extends RefCounted

const W := preload("res://ui/game/p07_scavenger_return_window.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const TRIP_A: Array[String] = ["07S2", "07S1", "07P2", "07P3", "07S4"]
const TRIP_B: Array[String] = ["07P1", "07P4", "07S3", "generic", "generic"]
const SEED_B := 663
const SEED_CROWDED := 34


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


static func _steps(w: P07ScavengerReturnWindow, ids: Array) -> bool:
	var ok := true
	for id in ids:
		ok = _press(w.step_keys, int(id)) and ok
	return ok


static func _take(w: P07ScavengerReturnWindow, cards: Array[String]) -> bool:
	var ok := true
	for c in cards:
		ok = _press(w.card_keys, c) and ok
	return ok


static func _on(w: P07ScavengerReturnWindow, id: int) -> int:
	return w.practice.ground_of(id).item_count() if w.practice.grounds.has(id) else 0


static func frame_scavenger_return_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-08 · 回头捡演练窗（中、英）：标明演练；三张样图与物品池来源；五个质变位、可拿的牌与挑拣的类；首访不找、回访才找，写明获得了什么、已落在地上，地上条里有、包里没有；只能在脚下捡放；空池；挤满时等位置、腾出就落；换一包落地前两边都看；再找一遍；记路；找满后不能翻口袋；连走落地就停、一键继续；减少动态；拆件；强制遭遇后同一批落地；旧地的盾；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7208)
		var r0 := randi()
		seed(7208)
		var w: P07ScavengerReturnWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.sample, w.practice.chapter(), w.practice.hits(), w.practice.here()], [M.LOOP, 1, 0, 0], "%s：回头捡样图、第 1 章、还没找到、站在起点" % lang)
		t.eq([w.sample_keys.size(), w.card_keys.size(), w.prefer_keys.size()], [3, 9, 4], "%s：三张样图；八张拾荒牌加通用；挑拣的四类" % lang)
		t.check(w.list_text().contains("standard.json") and w.list_text().contains("treasure"), "%s：写明物品池按 standard.json 去掉 treasure" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：两栏没有重叠括号、没有漏填的格式符" % lang)

		t.check(_steps(w, [1, 4]), "%s：走 1、4 号" % lang)
		t.eq([w.practice.record["judged"].size(), w.message], [0, W.tx("m_step") % [4, 1]], "%s：首访不找，只说走到哪" % lang)
		t.check(_steps(w, [1]), "%s：走回 1 号" % lang)
		var found: Array = (w.practice.batch(0)["uids"] as Array).duplicate()
		var names := PackedStringArray(found.map(func(x: int) -> String: return w._name_of_uid(x)))
		t.check(w.message.contains(W.tx("m_found") % W.tx("join").join(names)), "%s：写明获得了什么、已落在地上" % lang)
		t.eq([_on(w, 1), w.practice.bag.item_count(), w.pick_keys.size()], [found.size(), 0, found.size()], "%s：落在 1 号地上，包里没有，每件一个捡起键" % lang)
		t.check(w.ground_view != null and w.ground_view.plan.size() == found.size() and bool(w.ground_view.plan[int(found[0])]["fall"]), "%s：地上条里这几件从上方落下" % lang)
		var u := int(found[0])
		t.check(_press(w.pick_keys, u) and w.practice.bag.has_item(u) and w.put_keys.has(u), "%s：捡起一件，进包，有放下键" % lang)
		t.check(_steps(w, [0]) and w.pick_keys.is_empty(), "%s：走开后脚下没有东西，没有捡起键" % lang)
		t.check(_press(w.put_keys, u) and w.practice.ground_of(0).has_item(u), "%s：放下就放在脚下（0 号）" % lang)

		t.check(_press(w.sample_keys, M.EMPTY) and _steps(w, [1, 4, 1]), "%s：空池样图走回 1 号" % lang)
		t.eq([w.practice.hits(), w.message.contains(W.tx("m_empty") % 1)], [0, true], "%s：空池：找了也没有，不占次数" % lang)
		w.seed_base = SEED_CROWDED
		t.check(_press(w.sample_keys, M.CROWDED) and _steps(w, [4, 0, 4]), "%s：挤满样图走回 4 号" % lang)
		t.eq([_on(w, 4), w.report_text().contains(W.tx("ground_wait") % 1)], [2, true], "%s：两件落地，一件等位置" % lang)
		t.check(_press(w.pick_keys, int(w.pick_keys.keys()[0])) and _on(w, 4) == 2 and w.message.contains(W.tx("m_settle") % 1), "%s：捡走一件，等着的落下" % lang)

		w.seed_base = P.SEED
		_press(w.sample_keys, M.LOOP)
		w.restart_key.pressed.emit()
		t.check(_take(w, TRIP_A) and w.practice.held() == TRIP_A, "%s：五位拿再找一遍、换一包、记路、拆零、翻口袋" % lang)
		t.check(w.list_text().contains(W.tx("slots_full")) and w.card_keys.is_empty() and w.switch_keys.has("pocket"), "%s：五位都已选；有翻口袋开关" % lang)
		t.check(_steps(w, [1, 2, 5, 9, 8, 4, 5]), "%s：首访六处后走回 5 号" % lang)
		var offer := w.practice.swap_offer(0)
		t.check(w.choice_keys.has("keep") and w.choice_keys.has("swap") and w.report_text().contains(W.tx("swap_line") % W.item_name(offer)) and _on(w, 5) == 0,
			"%s：落地前两边都看得到：整批留下或换成%s" % [lang, offer])
		t.check(_press(w.choice_keys, "swap") and _on(w, 5) == 1 and String(w.practice.ground_of(5).items()[0].def.id) == offer, "%s：换成一件，落在 5 号" % lang)
		t.check(_press(w.pick_keys, int(w.pick_keys.keys()[0])) and w.practice.cuts().size() == 1, "%s：带上：拆零减重" % lang)
		t.check(_steps(w, [9]) and w.choice_keys.has("again") and w.choice_keys.has("pass"), "%s：9 号没找到：可再找一遍或算了" % lang)
		t.check(_press(w.choice_keys, "pass") and _steps(w, [5, 4]) and _press(w.choice_keys, "again"), "%s：算了；4 号没找到，再找一遍" % lang)
		t.eq([w.practice.hits(), w.choice_keys.has("keep")], [2, true], "%s：再找一遍找到了，落地前可选" % lang)
		_press(w.choice_keys, "keep")
		t.check(_steps(w, [5, 2]) and _press(w.choice_keys, "again") and w.message.contains(W.tx("m_again_nothing")) and int(w.practice.record["p2"]["stored"]) == 1,
			"%s：2 号两次都没找到：记路存一份" % lang)
		t.check(_steps(w, [1]) and _press(w.choice_keys, "keep") and w.practice.hits() == 3, "%s：走回 1 号：第三次找到" % lang)
		t.check(_press(w.switch_keys, "pocket") and w.message == W.tx("m_refuse") % W.why_text(P.X_FULL), "%s：找满三次：翻口袋打不开" % lang)
		t.check(w.chapter_key != null and _press({"k": w.chapter_key}, "k") and w.practice.chapter() == 2 and w.practice.hits() == 0, "%s：下一章，次数重新算" % lang)

		w.seed_base = SEED_B
		w.restart_key.pressed.emit()
		t.check(_press(w.prefer_keys, R.C_FOOD) and _take(w, TRIP_B), "%s：挑拣定食材，拿旧地、拆件和两个通用" % lang)
		t.eq([w.practice.held(), w.practice.prefer()], [[K.P1, K.P4, K.S3], R.C_FOOD], "%s：持有三张，挑拣偏食材" % lang)
		t.check(_press(w.switch_keys, "reduced") and w.practice.reduced, "%s：打开减少动态" % lang)
		t.check(_steps(w, [4, 5, 2, 1, 0]) and w.walk_keys.has(5), "%s：首访后可连走到 5 号" % lang)
		t.check(_press(w.walk_keys, 5), "%s：连走到 5 号" % lang)
		t.eq([w.practice.here(), w.practice.walking(), w.walk_keys.has("on"), w.practice.shield_now()], [4, true, true, 2], "%s：路过 4 号落了东西就停，5 号留着，一键继续；旧地 +2" % lang)
		t.check(not bool(w.ground_view.plan.values()[0]["fall"]) and is_zero_approx(float(w.ground_view.plan.values()[-1]["delay"])), "%s：减少动态：直接放下" % lang)
		t.check(_press(w.walk_keys, "on") and w.practice.here() == 5, "%s：继续连走到 5 号" % lang)
		var split_keys: Array = w.choice_keys.keys().filter(func(k: Variant) -> bool: return k is int)
		t.check(split_keys.size() > 0 and _press(w.choice_keys, split_keys[0]), "%s：拆开一件绿色" % lang)
		t.check(w.report_text().contains(W.tx("at_split")), "%s：逐件去向里写着拆掉" % lang)
		t.check(_press(w.switch_keys, "encounter") and _steps(w, [2]) and w.practice.travel().is_holding() and _on(w, 2) == 0 and w.choice_keys.has("end"),
			"%s：强制遭遇先发生：地上还没有" % lang)
		t.check(not w.message.contains(W.tx("m_found").split("%")[0]) and not w.report_text().contains(W.tx("g_batch")), "%s：遭遇中不提找到了什么" % lang)
		var held: Array = (w.practice.batch(2)["uids"] as Array).duplicate()
		t.check(_press(w.choice_keys, "end") and _on(w, 2) == held.size(), "%s：遭遇结束，同一批落在 2 号" % lang)
		t.check(_press(w.walk_keys, 8) and int(w.practice.record["battles"].back()["shield"]) == w.practice.shield_now() and w.practice.shield_now() >= 6,
			"%s：连走到 8 号开打：旧地给的盾" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：走完后两栏没有重叠括号、没有漏填的格式符" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.practice.picks.size(), w.practice.chapter()], [0, 1], "%s：重新开始：不带牌、第 1 章" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关掉演练窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_scavenger_return_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-08 · 回头捡演练窗中英 × 小中大：开场、换一包等选、连走停在落地处、遭遇结束四个状态下，键都不截字、都在窗口和所在栏里；地图和地上条在右栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07ScavengerReturnWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "swap", "walk", "encounter"]:
				match step:
					"swap":
						_take(w, TRIP_A)
						_steps(w, [1, 2, 5, 9, 8, 4, 5])
					"walk":
						w.seed_base = SEED_B
						w.restart_key.pressed.emit()
						_press(w.prefer_keys, R.C_FOOD)
						_take(w, TRIP_B)
						_steps(w, [4, 5, 2, 1, 0])
						_press(w.walk_keys, 5)
					"encounter":
						_press(w.walk_keys, "on")
						var split_keys: Array = w.choice_keys.keys().filter(func(k: Variant) -> bool: return k is int)
						if not split_keys.is_empty():
							_press(w.choice_keys, split_keys[0])
						_press(w.switch_keys, "encounter")
						_steps(w, [2])
						_press(w.choice_keys, "end")
				for _i in 6:
					T0._lay_out(stone)
				var row_keys: Array = w.controls.get_children()
				var list_keys: Array = []
				var right_keys: Array = []
				for k in w.chips().values():
					if (w._list as Node).is_ancestor_of(k):
						list_keys.append(k)
					else:
						right_keys.append(k)
				t.check(list_keys.size() > 0, "%s %s：左栏有键" % [tag, step])
				T0._fit(t, row_keys + list_keys + right_keys, "%s %s" % [tag, step])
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
				for pair in [[list_keys, list], [right_keys, right]]:
					for k in pair[0]:
						var kr := (k as Control).get_global_rect()
						var col: Rect2 = pair[1]
						if kr.position.x < col.position.x - 0.5 or kr.end.x > col.end.x + 0.5:
							wide.append((k as Button).text)
				t.eq(wide, [], "%s %s：键不伸出所在栏" % [tag, step])
				var labels_wide: Array = []
				for c in w._right.get_children() + w._list.get_children():
					var cr := (c as Control).get_global_rect()
					if cr.end.x > (list.end.x if w._list.is_ancestor_of(c) else right.end.x) + 0.5:
						labels_wide.append(c.name)
				t.eq(labels_wide, [], "%s %s：每行不伸出栏外" % [tag, step])
				var mg := w.map_view.get_global_rect()
				var g := w.practice.graph()
				var far_x := 0.0
				for id in g.node_ids():
					far_x = maxf(far_x, P07ScavengerReturnMap.at(g.get_node(id)).x + P07ScavengerReturnMap.STEP.x * 0.5)
				t.check(mg.position.x >= right.position.x - 0.5 and mg.position.x + far_x <= right.end.x + 0.5, "%s %s：地图（到最右一点的名字）在右栏里" % [tag, step])
				var gr := w.ground_view.get_global_rect()
				t.check(gr.position.x >= right.position.x - 0.5 and gr.end.x <= right.end.x + 0.5, "%s %s：地上条在右栏里" % [tag, step])
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
