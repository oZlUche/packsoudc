## P07-L2-16 the Vanish in the Fuss practice window ([P07EscapeOddsWindow]), zh and en, pressed through its keys:
## marked as practice; E1 faced, nothing stolen yet so the key is off with the reason; without the card the group is
## gone; a steal shows an estimate while picking and the key waits; tidied: 75%, then two singles 60%; load off and no
## valid capacity both read as the strain row (50%); no Wits left still allows the try; a blocked fight shows the
## caller's reason and the try is refused, not rolled; unblocked it gets away at 60% (the enemy stays, both items kept);
## the same request gives the first result; E1 again is a new encounter (nothing stolen yet); a shortsword, heavier, the
## sword dropped (its cells still count) and the try fails at 50% into the fight, no second try; the lost fight opens the
## ransom scale: a 40 item leaves 60 to pay, Negotiation counts it 60, Haggle saves 40 and pays the rest for one Wits;
## load goes back before anything; a probe is paid once; one cell, light, probe: 85%; caught stealing: no try; the lost
## fight clears the probe; a 70 item with Negotiation counts 105 (nothing to pay, no change, Haggle not needed); the
## pad's back closes; the uid counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in seven states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line inside its
## scrolled content.
extends RefCounted

const W := preload("res://ui/game/p07_escape_odds_window.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const M := preload("res://core/run/faith/p07_escape_odds_ransom.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const K13 := "s1:R1:m1:E1:loot#13"
const K14 := "s1:R1:m1:E1:loot#14"
const K11 := "s1:R1:m1:E1:loot#11"


static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func _mute(root: Node, quiet: bool) -> void:
	var audio := root.get_tree().root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


static func _press(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	if b == null or not is_instance_valid(b) or b.disabled:
		return false
	b.pressed.emit()
	return true


static func _on(keys: Dictionary, k: Variant) -> bool:
	var b: Button = keys.get(k, null)
	return b != null and is_instance_valid(b) and not b.disabled


static func _pad_back(w: P07EscapeOddsWindow) -> void:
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


## The rate line on the page now
static func _line(w: P07EscapeOddsWindow) -> String:
	return O.line(w.practice.odds_now(), w.practice.rules(), W.lang())


static func _pct(w: P07EscapeOddsWindow) -> int:
	return int(w.practice.odds_now()["pct"])


static func frame_escape_odds_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-16 · 趁乱脱身演练窗（中、英，按键操作）：标明演练；面对 E1 还没偷到时键灭并写原因；不带牌整组不出现；偷到候选时只给预计、键等整理；整理后 75%、两件单格 60%；不算负重和上限无效都按吃力行 50%；次数为零仍可试；开战受阻写调用方原因、拒绝且不取样；解除后 60% 脱身、敌人仍在、两件都留着；同一请求回原结果；再挑战是新遭遇；短剑加重丢掉后格数照算、50% 没脱身立刻开战、不能再试；打输开价 100：40 的东西要补 60、谈判抵 60、讨个价省 40 用 1 次；读档回到未动手；探头只付一次；一格轻装带探头 85%；失手不能试；打输清探头；70 的东西带谈判抵 105、不找零、不用讨价；手柄返回关窗；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7216)
		var r0 := randi()
		seed(7216)
		var tag: String = lang
		var w: P07EscapeOddsWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		var lg := W.lang()
		var p := w.practice
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.check(_press(w.enc_keys, "face") and w.list_text().contains(T.text(T.X_NONE, lg)) and not _on(w.chaos_keys, "chaos"), "%s：面对 E1，还没偷到，键灭并写原因" % tag)
		t.check(_press(w.card_keys, "card") and not w.list_text().contains(T.text(T.X_NONE, lg)) and w.chaos_keys.is_empty(), "%s：不带牌，整组不出现" % tag)
		t.check(_press(w.card_keys, "card") and w.list_text().contains(T.text(T.X_NONE, lg)) and w.chaos_keys.has("chaos"), "%s：带回来" % tag)
		t.check(_press(w.check_keys, "save"), "%s：未动手时存档" % tag)
		t.check(_press(w.steal_keys, K13) and bool(p.odds_now()["estimate"]) and w.list_text().contains(_line(w)) and not _on(w.chaos_keys, "chaos"), "%s：偷到伤药，选物时只给预计，键等整理" % tag)
		t.check(_press(w.steal_keys, "take") and _pct(w) == 75 and w.list_text().contains(_line(w)) and _on(w.chaos_keys, "chaos"), "%s：整理后 75%%，键亮" % tag)
		t.check(_press(w.steal_keys, K14) and _press(w.steal_keys, "take") and _pct(w) == 60 and w.report_text().contains(W.tx("cells_now") % 2), "%s：两件单格 = 2 格，60%%" % tag)
		t.check(_press(w.card_keys, "load") and _pct(w) == 50 and w.list_text().contains(_line(w)) and _press(w.card_keys, "load"), "%s：不算负重按吃力行 50%%" % tag)
		t.check(_press(w.card_keys, "cap") and _pct(w) == 50 and w.list_text().contains(_line(w)) and _press(w.card_keys, "cap") and _pct(w) == 60, "%s：上限无效按吃力行 50%%，恢复 60%%" % tag)
		t.check(_press(w.check_keys, "zero") and p.left == 0 and _on(w.chaos_keys, "chaos") and not _on(w.steal_keys, K11), "%s：次数为零，偷不了，但仍可试趁乱脱身" % tag)
		var block := T.text(T.X_BLOCK, lg) % W.tx("block_reason")
		t.check(_press(w.card_keys, "block") and w.list_text().contains(block) and not _on(w.chaos_keys, "chaos"), "%s：开战受阻，写调用方原因，键灭" % tag)
		w.chaos()
		t.check(w.message == W.tx("m_no") % block and (p.try_state["tries"] as Dictionary).is_empty(), "%s：受阻时直接发也被拒，不取样" % tag)
		t.check(_press(w.card_keys, "block") and _press(w.chaos_keys, "chaos") and p.stage == "escaped" and p.bag.size() == 2 and p.left == 0, "%s：60%% 脱身，两件都留着，不耗次数" % tag)
		t.check(w.report_text().contains(T.text(T.GO_STAY, lg)) and w.list_text().contains(W.tx("k_again")), "%s：敌人仍在，可再挑战" % tag)
		t.check(_press(w.check_keys, "same") and w.message == W.tx("m_replay") and (p.try_state["tries"] as Dictionary).size() == 1, "%s：同一请求再发，回原结果" % tag)
		t.check(_press(w.enc_keys, "face") and p.enc_no == 2 and w.list_text().contains(T.text(T.X_NONE, lg)) and p.weight() == 42, "%s：再挑战是新遭遇，旧的两件照样压负重" % tag)
		t.check(_press(w.check_keys, "refill") and _press(w.steal_keys, K11) and _press(w.steal_keys, "take") and _pct(w) == 60, "%s：补满，偷短剑 3 格 60%%" % tag)
		t.check(_press(w.card_keys, "heavier") and _pct(w) == 50 and _press(w.steal_keys, "drop:" + K11) and _pct(w) == 50 and p.cells_now() == 3, "%s：加重到吃力 50%%，丢掉短剑格数照算" % tag)
		t.check(_press(w.chaos_keys, "chaos") and p.stage == "fight" and w.chaos_keys.is_empty() and _on(w.enc_keys, "lose"), "%s：50%% 没脱身，立刻开战，不能再试" % tag)
		t.check(_press(w.check_keys, "same") and w.message == W.tx("m_replay") and p.stage == "fight", "%s：同一请求再发，还是没脱身" % tag)
		t.check(_press(w.enc_keys, "lose") and w.report_text().contains(M.text("price", lg) % 100), "%s：打输，开价 100" % tag)
		t.check(_press(w.ransom_keys, "t40") and w.list_text().contains(M.text("pay", lg) % 60) and not _on(w.ransom_keys, "haggle"), "%s：放上 40 的铜锭，要补 60" % tag)
		t.check(_press(w.ransom_keys, "neg") and w.report_text().contains(M.text("neg", lg) % [W.key_name("t40"), 20]) and int(p.plan_now()["coins"]) == 40, "%s：谈判，铜锭多抵 20，要补 40" % tag)
		t.check(_press(w.ransom_keys, "haggle_card") and w.list_text().contains(M.text("save", lg) % 40) and _on(w.ransom_keys, "haggle"), "%s：讨个价写明省 40" % tag)
		t.check(_press(w.ransom_keys, "haggle") and (w.ransom_keys["haggle"] as Button).text == W.tx("k_haggle_off") and w.list_text().contains(M.text("pay", lg) % 0), "%s：讨价后不用补钱，键变成取消" % tag)
		t.check(_press(w.ransom_keys, "deal") and p.stage == "paid" and p.coins == 30 and p.left == 1 and w.message == W.tx("dealt") % [0, 1], "%s：成交，0 金，用 1 次" % tag)
		t.check(_press(w.check_keys, "load") and p.enc_no == 1 and p.taken.is_empty() and (p.try_state["tries"] as Dictionary).is_empty() and p.left == 3, "%s：读档回到未动手" % tag)
		t.check(_press(w.card_keys, "probe2") and p.probe == 2 and not _on(w.card_keys, "probe3"), "%s：付探头 2 点，不能再付" % tag)
		t.check(_press(w.steal_keys, K13) and _press(w.steal_keys, "take") and _pct(w) == 85 and w.list_text().contains(_line(w)), "%s：一格轻装带探头 85%%" % tag)
		t.check(_press(w.steal_keys, "miss") and w.list_text().contains(T.text(T.X_FORCED, lg)) and not _on(w.chaos_keys, "chaos") and p.left == 1, "%s：失手，只能开战" % tag)
		t.check(_press(w.enc_keys, "lose") and p.probe == 0 and _press(w.ransom_keys, "t70") and _press(w.ransom_keys, "neg") and int(p.plan_now()["credit"]) == 105, "%s：打输后探头清掉；70 的望远镜带谈判抵 105" % tag)
		t.check(w.report_text().contains(M.text("waste", lg) % 5) and w.list_text().contains(M.text("pay", lg) % 0), "%s：不用补钱，多抵的 5 不找零" % tag)
		t.check(_press(w.ransom_keys, "haggle_card") and w.list_text().contains(M.text(M.H_COVERED, lg)) and not _on(w.ransom_keys, "haggle"), "%s：讨个价：已抵足，键灭" % tag)
		t.check(_press(w.ransom_keys, "deal") and p.coins == 30 and p.left == 1 and w.message == W.tx("dealt") % [0, 0], "%s：成交，不付金、不用次数" % tag)
		t.check(w.report_text().contains(W.tx("g_hist")) and w.report_text().contains(W.tx("g_bag")), "%s：偷来的和操作历史" % tag)
		_pad_back(w)
		t.check(w.is_closed(), "%s：手柄返回关窗" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		_close(w)
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


## Drive a fresh window to [param step]
static func _state(w: P07EscapeOddsWindow, step: String) -> void:
	w.restart()
	match step:
		"page":
			w.face()
			w.steal(K13)
			w.take()
		"picking":
			w.face()
			w.steal(K11)
		"blocked":
			w.face()
			w.steal(K13)
			w.take()
			w.steal(K14)
			w.take()
			w.toggle("block")
			w.toggle("load")
		"forced":
			w.face()
			w.miss()
		"ransom":
			w.face()
			w.miss()
			w.lose()
			w.put("t40")
			w.put("t70")
			w.toggle("neg")
			w.toggle("haggle")
		"long":
			w.face()
			w.steal(K13)
			w.take()
			w.steal(K14)
			w.take()
			w.chaos()
			w.face()
			w.refill()
			w.steal(K11)
			w.take()
			w.toggle("heavier")
			w.drop(K11)
			w.chaos()
			w.lose()
			w.put("t40")
			w.toggle("neg")
			w.toggle("haggle")
			w.haggle_on()
			w.deal()
			w.save_now()
			w.load_now()


static func frame_escape_odds_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-16 · 趁乱脱身演练窗中英 × 小中大：开始、整理后、选物中、受阻、失手、求饶天平、长历史七个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行在可滚动的内容里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07EscapeOddsWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "page", "picking", "blocked", "forced", "ransom", "long"]:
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
					"%s %s：标题、两栏、按键行互不重叠" % [tag, step])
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
				# the scroll bar's range follows on the next idle frame (frame tests don't process frames), so check what it
				# will scroll over: the column's content is laid out to its full height and the last line sits inside it
				var last := w._right.get_child(w._right.get_child_count() - 1) as Control
				var bottom := last.position.y + last.size.y
				var full := w._right.get_combined_minimum_size().y
				t.check(bottom <= w._right.size.y + 0.5 and w._right.size.y + 0.5 >= full and w._right.get_parent() is ScrollContainer,
					"%s %s：右栏最后一行在可滚动的内容里（%.0f ≤ %.0f）" % [tag, step, bottom, w._right.size.y])
			_close(w)
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
	UiText.lang = keep_lang
	_mute(root, false)
