## P07-L2-15 the theft pool practice window ([P07TheftPoolWindow]), zh and en, pressed through its keys: marked as
## practice; E1 faced, the page's rate line at 100%; the mark's hint; Eye for Loot on, the first steal shows two
## (the first is the hinted one); the same request again (nothing paid); save while picking, take B, load, the same
## two again, take B again; the other one refused; the second steal (70%) shows the one not taken again; drop (not back
## in the pool); slip away for 1; E1 again at its third steal; no Wits refused; refilled; the third steal caught (only
## the fight); win: what is left is the loot; E3: nothing to steal, nothing paid, the hint shows nothing; the pad's
## back closes (before a request E3 looks like any enemy; after it, the page says it is empty); the uid counter, the global random stream and user:// untouched.
## Fit: zh / en x small / medium / large in seven states: keys not cut and inside their column, title, columns and key
## row not on top of each other, the badge on one line, every line inside its column, the report's last line inside its
## scrolled content.
extends RefCounted

const W := preload("res://ui/game/p07_theft_pool_window.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")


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


static func _pad_back(w: P07TheftPoolWindow) -> void:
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


## The open steal's offer, in order
static func _offer(w: P07TheftPoolWindow) -> Array:
	var s := w.practice.cur()
	return H.hand_rec(s, H.open_hand(s)).get("offer", []) if H.open_hand(s) > 0 else []


static func frame_theft_pool_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-15 · 偷取原池演练窗（中、英，按键操作）：标明演练；面对 E1，偷取 100%；看暗记；带眼力第一手给两件、第一件就是预告的那件；同一请求再发不扣；选物中存档、拿 B、读档仍是那两件、再拿 B；改选另一件被拒；第二手 70% 未选的那件再出现；丢掉不回池；溜走付 1；再面对 E1 是第三手；次数为零被拒；补满；第三手失手只能开战；打赢剩下的归你；E3 没东西可偷、不扣、暗记看不出；手柄返回关窗；编号、随机流、存档目录不动")
	var keep_lang := UiText.lang
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	_mute(root, true)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		seed(7215)
		var r0 := randi()
		seed(7215)
		var tag: String = lang
		var w: P07TheftPoolWindow = W.open(root)
		if w == null:
			t.check(false, "%s：开出演练窗" % tag)
			continue
		var p := w.practice
		t.eq([w._badge.text, w.title], [W.tx("badge"), W.tx("title")], "%s：标明仅演练" % tag)
		t.check(_press(w.enc_keys, "E1") and w.list_text().contains(H.rate_text(p.cur(), 0, false, W.lang())) and _on(w.enc_keys, "leave"), "%s：面对 E1，偷取 100%%，可免费离开" % tag)
		t.check(not _on(w.steal_keys, "mark") and _press(w.card_keys, "marks") and _press(w.steal_keys, "mark"), "%s：带上暗记才能看" % tag)
		var first := String(P.draw(p.cur(), 1, 1)[0])
		t.eq(w.message, W.tx("m_mark") % P.text(String(P.entry(p.cur(), first)["tier"]), W.lang()), "%s：暗记预告第一件的大小" % tag)
		t.check(_press(w.card_keys, "eye") and _press(w.steal_keys, "steal"), "%s：带眼力偷取" % tag)
		var offer := _offer(w)
		t.eq([offer.size(), offer[0] if not offer.is_empty() else "", p.left, w.offer_keys.size()], [2, first, 2, 2], "%s：偷到，给两件，第一件就是预告的那件，付 1" % tag)
		t.check(_press(w.check_keys, "same") and w.message == W.tx("m_replay") and p.left == 2, "%s：同一请求再发，结果不变、不扣" % tag)
		t.check(not _on(w.enc_keys, "leave") and not _on(w.enc_keys, "win"), "%s：选物时不能离开或开战" % tag)
		t.check(_press(w.check_keys, "save"), "%s：选物中存档" % tag)
		var a := String(offer[0])
		var b := String(offer[1])
		t.check(_press(w.offer_keys, b) and P.remaining(w.practice.cur()).map(func(e): return e["key"]).has(a), "%s：拿 B，A 留池" % tag)
		t.check(_press(w.check_keys, "load") and _offer(w) == offer and w.offer_keys.size() == 2, "%s：读档，还是那两件" % tag)
		p = w.practice
		t.check(_press(w.offer_keys, b) and _press(w.check_keys, "pick_other") and w.message == W.tx("m_no") % H.text(H.X_PICKED, W.lang()), "%s：再拿 B；改选另一件被拒" % tag)
		t.check(_press(w.steal_keys, "steal") and _offer(w).has(a) and p.left == 1, "%s：第二手 70%% 偷到，没选的 A 又出现" % tag)
		t.check(_press(w.offer_keys, a) and _press(w.offer_keys, "drop") and not P.remaining(p.cur()).map(func(e): return e["key"]).has(a), "%s：拿 A 再丢掉，不回池" % tag)
		t.check(w.report_text().contains(W.tx("cells_enc") % P.taken_cells(p.cur(), 1)), "%s：本场原始格数照算丢掉的" % tag)
		t.check(_press(w.enc_keys, "leave") and p.left == 0 and p.stage() == "done", "%s：溜走付 1" % tag)
		t.check(_press(w.enc_keys, "E1") and H.next_hand(p.cur()) == 3 and w.list_text().contains(H.rate_text(p.cur(), 0, false, W.lang())), "%s：再面对 E1 是第三手 40%%" % tag)
		t.check(_press(w.steal_keys, "steal") and w.message == W.tx("m_no") % H.text(H.X_LEFT, W.lang()) and p.left == 0, "%s：次数为零被拒，不扣" % tag)
		t.check(_press(w.check_keys, "refill") and p.left == 9, "%s：补满（样本）" % tag)
		t.check(_press(w.steal_keys, "steal") and p.stage() == "forced" and w.list_text().contains(W.tx("forced")) and not w.steal_keys.has("steal"), "%s：第三手失手，只能开战" % tag)
		t.check(_press(w.enc_keys, "win") and p.won_loot.size() == 2 and w.report_text().contains(W.tx("g_won")), "%s：打赢，原物去掉已拿走的两件（短剑 #12 和不进池的小背包 #14）" % tag)
		t.check(not _on(w.enc_keys, "E1") and _press(w.enc_keys, "E3"), "%s：E1 已打败，面对 E3" % tag)
		t.check(_on(w.steal_keys, "steal") and not w.list_text().contains(H.text(H.X_EMPTY, W.lang())), "%s：还没偷过时，没货和有货看起来一样" % tag)
		var before := p.left
		t.check(_press(w.steal_keys, "steal") and w.message == W.tx("m_no") % H.text(H.X_EMPTY, W.lang()) and p.left == before, "%s：E3 没东西可偷，不扣" % tag)
		t.check(w.list_text().contains(H.text(H.X_EMPTY, W.lang())) and P.known_empty(p.cur()), "%s：查空之后才说明没货" % tag)
		t.check(_press(w.steal_keys, "mark") and w.message == W.tx("m_no") % P.text(P.X_UNSEEN, W.lang()), "%s：空池的暗记看不出" % tag)
		t.check(w.report_text().contains(W.tx("g_out")) and w.report_text().contains(P.text(P.OUT_BAG, W.lang())), "%s：不进池的写明原因" % tag)
		t.check(w.report_text().contains(W.tx("g_hist")), "%s：操作历史" % tag)
		_pad_back(w)
		t.check(w.is_closed(), "%s：手柄返回关窗" % tag)
		t.eq(randi(), r0, "%s：全局随机流没被取" % tag)
		_close(w)
	UiText.lang = keep_lang
	_mute(root, false)
	t.eq(ItemInstance._next_uid, uid0, "物品编号没动")
	t.eq(_user_files(), files0, "user:// 没写")


## Drive a fresh window to [param step]
static func _state(w: P07TheftPoolWindow, step: String) -> void:
	w.restart()
	match step:
		"page":
			w.face("E1")
		"offer":
			w.face("E1")
			w.toggle("eye")
			w.toggle("case")
			w.toggle("insight")
			w.steal_now()
		"forced":
			w.face("E1")
			w.refill()
			for i in 2:
				w.steal_now()
				w.pick(String(H.hand_rec(w.practice.cur(), int(w.practice.cur()["hand"]))["offer"][0]))
			w.steal_now()
		"won":
			w.face("E1")
			w.steal_now()
			w.pick(String(H.hand_rec(w.practice.cur(), 1)["offer"][0]))
			w.win_now()
		"long":
			w.refill()
			w.face("E2")
			w.toggle("case")
			w.toggle("case")
			w.toggle("case")
			w.toggle("insight")
			for i in 5:
				w.steal_now()
				w.pick(String(H.hand_rec(w.practice.cur(), int(w.practice.cur()["hand"]))["offer"][0]))
			w.steal_now()
			w.save_now()
			w.load_now()
		"out":
			w.face("E3")
			w.toggle("marks")
			w.mark_now()
			w.steal_now()


static func frame_theft_pool_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-L2-15 · 偷取原池演练窗中英 × 小中大：开始、战前、两件候选、失手、打赢、五手长历史、只有禁物七个状态下，键都不截字、都在所在栏里；标题一行；标题、两栏、按键行互不重叠；每行不伸出栏外；右栏最后一行在可滚动的内容里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	_mute(root, true)
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()
			var tag := "%s %s" % [lang, tier]
			var w: P07TheftPoolWindow = W.open(root)
			if w == null:
				t.check(false, "%s：开出演练窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for step in ["start", "page", "offer", "forced", "won", "long", "out"]:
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
