## P07-L2-07 star-change practice window ([P07StarRerollWindow]), zh and en: marked as practice; the four samples and
## where their weights come from; the five slots and the offer; only the nodes that may be changed are keys; looking
## spends nothing, a change spends one and says what it became; the battle-only map says why nothing may be changed;
## the constructed map that cannot build a battle spends nothing; Two Readings waits for a pick and has no keep key;
## Take Back offers take / keep; a step toward a marker costs one time less; Pathfinding and the first fight; Forbear
## strikes a type and shows the table before it; start over; back; the uid counter and the global random stream untouched.
## Fit: zh / en x small / medium / large in four states, keys not cut and inside the window and their column, the map
## inside the right column, title, columns and key row not on top of each other.
extends RefCounted

const W := preload("res://ui/game/p07_star_reroll_window.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const TRIP_A: Array[String] = ["04S2", "04S1", "04S3", "04P1", "04P2"]
const TRIP_B: Array[String] = ["04S4", "04P3", "04P4", "generic", "generic"]


## Close and free at once (exclusive windows cannot stack)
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


static func _type(w: P07StarRerollWindow, id: int) -> String:
	return String(NodeEvents.effective_type(w.practice.graph().get_node(id)))


static func _press(_w: P07StarRerollWindow, keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _take(w: P07StarRerollWindow, cards: Array[String]) -> bool:
	var ok := true
	for c in cards:
		ok = _press(w, w.card_keys, c) and ok
	return ok


static func frame_star_reroll_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-07 · 改星演练窗（中、英）：标明演练；四张样图与权重来源；五个质变位与可拿的牌；只有能改的点是键；看一处不扣、确认扣 1 次并写明改成什么；仅战斗图写明为什么不能改；构造图改不成不扣；双解等选、没有保留键；悔棋可采用或保留；朝路标走近少花 1 时间；择路与开战；避忌剔除一类并列出剔除前；重新开始；返回；编号、随机流不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7207)
		var r0 := randi()
		seed(7207)
		var w: P07StarRerollWindow = W.open(root)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title") and w._badge.text == W.tx("badge"), "%s：开出演练窗，标明仅演练" % lang)
		if w == null:
			continue
		t.eq([w.sample, w.practice.left(), w.practice.here(), w.practice.chapter()], [M.FULL, 2, 0, 1], "%s：全池样图、剩 2 次、站在出生点、第 1 章" % lang)
		t.eq([w.sample_keys.size(), w.card_keys.size()], [4, 9], "%s：四张样图；八张占星牌加通用" % lang)
		t.eq(w.target_keys.keys(), [1, 5, 6], "%s：只有 1、5、6 号是键" % lang)
		var list := w.list_text()
		t.check(list.contains("standard.json") and list.contains(W.tx("offer") % 6), "%s：写明权重来自 standard.json，6 级可拿" % lang)
		t.check(_clean(list) and _clean(w.report_text()), "%s：两栏没有重叠括号、没有漏填的格式符" % lang)

		t.check(_press(w, w.target_keys, 1), "%s：点 1 号" % lang)
		var report := w.report_text()
		t.check(report.contains(W.tx("look") % [1, W.type_name("battle"), 1]) and report.contains("2/7"), "%s：看 1 号：战斗、1 条边、按 7 分的表" % lang)
		t.eq(w.practice.left(), 2, "%s：看一处不扣" % lang)
		w.change_key.pressed.emit()
		t.eq([_type(w, 1), w.practice.left(), w.message], ["rest", 1, W.tx("m_applied") % [1, W.type_name("battle"), W.type_name("rest"), 1]],
			"%s：确认：1 号从战斗改成休息区，剩 1 次，消息写明" % lang)
		t.check(not w.target_keys.has(1) and R.changed_at(w.practice.record, 1), "%s：1 号本章锁住，不再是键" % lang)

		t.check(_press(w, w.sample_keys, M.BATTLE_ONLY), "%s：换到仅战斗样图" % lang)
		t.eq(w.target_keys.size(), 0, "%s：仅战斗：没有能改的点" % lang)
		t.check(w.list_text().contains(W.tx("skill_off") % W.why_text(R.W_NO_TARGET)) and w.list_text().contains("slice_ruins.json"),
			"%s：写明现在不能改星与原因、权重来自 slice_ruins.json" % lang)
		t.check(_press(w, w.sample_keys, M.SPECIAL_ONLY) and w.target_keys.is_empty(), "%s：全特殊：没有能改的点" % lang)
		t.check(_press(w, w.sample_keys, W.FAIL) and _press(w, w.use_keys, "far") and _press(w, w.target_keys, 10), "%s：构造图：带远引点 10 号" % lang)
		w.change_key.pressed.emit()
		t.eq([_type(w, 10), w.practice.left(), w.message], ["chest", 2, W.tx("m_fail") % 10], "%s：10 号抽到战斗却放不下敌人：没变、不扣" % lang)

		t.check(_press(w, w.sample_keys, M.FULL), "%s：回全池" % lang)
		w.restart_key.pressed.emit()
		t.check(_take(w, TRIP_A), "%s：五位依次拿远引、双解、悔棋、择路、移星" % lang)
		t.eq(w.practice.held(), TRIP_A, "%s：持有这五张" % lang)
		t.check(w.list_text().contains(W.tx("slots_full")) and w.card_keys.is_empty(), "%s：五位都已选，不再给牌" % lang)
		t.check(not w.target_keys.has(9) and _press(w, w.use_keys, "far") and w.target_keys.has(9), "%s：开远引后 9 号（3 条边）才是键" % lang)
		_press(w, w.use_keys, "far")
		t.check(_press(w, w.target_keys, 6) and _press(w, w.use_keys, "two"), "%s：6 号用双解" % lang)
		w.change_key.pressed.emit()
		t.eq([w.choice_keys.has(0), w.choice_keys.has(1), w.choice_keys.has("keep"), w.practice.left(), _type(w, 6)], [true, true, false, 1, "battle"],
			"%s：双解揭晓两种，等选；没有保留键；扣 1 次，6 号还没变" % lang)
		t.check(not w.change_key.visible or w.change_key.disabled, "%s：等选时不能再改" % lang)
		w.choice_keys[1].pressed.emit()
		t.eq([_type(w, 6), w.practice.markers().size()], ["shop", 1], "%s：选商店：6 号改成商店；2 条边外，得 1 枚路标" % lang)
		t.check(_press(w, w.target_keys, 5), "%s：5 号" % lang)
		w.change_key.pressed.emit()
		t.eq([w.choice_keys.has("adopt"), w.choice_keys.has("keep"), w.practice.left()], [true, true, 0], "%s：悔棋：单个结果揭晓，可采用或保留，扣 1 次" % lang)
		w.choice_keys["keep"].pressed.emit()
		t.eq([_type(w, 5), w.practice.left(), R.changed_at(w.practice.record, 5)], ["event", 0, true], "%s：保留事件，次数照扣，本章锁住" % lang)
		t.check(_press(w, w.step_keys, 3), "%s：走到 3 号" % lang)
		t.eq([w.practice.travel().clock.total, w.practice.markers().size()], [0, 0], "%s：朝路标走近：这一步不花时间，路标用掉" % lang)
		t.check(_press(w, w.step_keys, 6) and w.practice.p1_points() == 1, "%s：到 6 号：择路 1 层" % lang)
		t.check(_press(w, w.step_keys, 7) and w.message.contains(W.fight_text(0, 4)), "%s：7 号开打：首次自主命中 +4，没有盾" % lang)

		w.restart_key.pressed.emit()
		t.check(_take(w, TRIP_B), "%s：五位拿避忌、守成、观星和两个通用" % lang)
		t.check(_press(w, w.target_keys, 1) and _press(w, w.avoid_keys, "event"), "%s：1 号剔除事件" % lang)
		report = w.report_text()
		t.check(report.contains("2/5") and report.contains((W.tx("base_was") % "").strip_edges()) and report.contains("2/7"), "%s：剔除后按 5 分，剔除前的 7 分表也列出" % lang)
		w.change_key.pressed.emit()
		t.eq([_type(w, 1), w.practice.left()], ["search", 1], "%s：1 号改成搜索点（不会是事件），剩 1 次" % lang)
		t.check(_press(w, w.step_keys, 1) and w.practice.exp_of(1) == 4, "%s：到 1 号：观星 4 经验" % lang)
		_press(w, w.step_keys, 0)
		_press(w, w.step_keys, 3)
		t.check(_press(w, w.step_keys, 6) and w.message.contains(W.fight_text(8, 0)), "%s：本章首战剩 1 次：守成 8 盾" % lang)
		t.check(w.chapter_key != null and not w.chapter_key.disabled, "%s：可以过章" % lang)
		w.chapter_key.pressed.emit()
		t.eq([w.practice.chapter(), w.practice.left()], [2, 2], "%s：第 2 章，次数回到 2" % lang)
		t.check(_press(w, w.step_keys, 1) and w.message.contains(W.fight_text(16, 0)), "%s：第 2 章首战剩 2 次：16 盾" % lang)
		t.check(_clean(w.list_text()) and _clean(w.report_text()), "%s：走完后两栏没有重叠括号、没有漏填的格式符" % lang)
		w.restart_key.pressed.emit()
		t.eq([w.practice.picks.size(), w.practice.left(), w.practice.chapter()], [0, 2, 1], "%s：重新开始：不带牌、2 次、第 1 章" % lang)
		w.back_key.pressed.emit()
		t.check(w.is_closed(), "%s：返回关掉演练窗" % lang)
		t.eq(randi(), r0, "%s：全局随机流不变" % lang)
		_close(w)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	_mute(root, false)
	UiText.lang = keep_lang


static func frame_star_reroll_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-07 · 改星演练窗中英 × 小中大：开场、带五张牌双解等选、避忌剔除、过章开打四个状态下，键都不截字、都在窗口和所在栏里；地图在右栏里；标题、两栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07StarRerollWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "two", "avoid", "chapter"]:
				match step:
					"two":
						_take(w, TRIP_A)
						_press(w, w.target_keys, 6)
						_press(w, w.use_keys, "two")
						w.change_key.pressed.emit()
					"avoid":
						w.restart_key.pressed.emit()
						_take(w, TRIP_B)
						_press(w, w.target_keys, 1)
						_press(w, w.avoid_keys, "event")
					"chapter":
						w.change_key.pressed.emit()
						_press(w, w.step_keys, 1)
						w.chapter_key.pressed.emit()
						_press(w, w.step_keys, 1)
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
					far_x = maxf(far_x, P07StarRerollMap.at(g.get_node(id)).x + P07StarRerollMap.STEP.x * 0.5)
				t.check(mg.position.x >= right.position.x - 0.5 and mg.position.x + far_x <= right.end.x + 0.5, "%s %s：地图（到最右一点的名字）在右栏里" % [tag, step])
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
