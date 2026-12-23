## P07-T06 "what do you want to try?" picker (program-driven, zh and en):
## real: the two-shield free trial through [P07TrialPickerEntries] (open, Esc back, open again, try, Back, title-bar close
## ends the group; fresh start each time, focus, scroll, resources released, nothing real changed);
## mock (only here, never counted as another god): duplicate ids, availability on listing and on "try it", a selected
## row that goes away moves next to it, nothing left keeps Back, open returning null, late callbacks of an older window,
## unconfirmed Back opens nothing, keyboard and mouse keys; fit: zh/en x small/medium/large x wide/narrow.
extends RefCounted

const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")


## A page with one key that had the focus before the picker opened
static func _host(root: Window) -> Control:
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var key := Button.new()
	key.name = "Caller"
	key.text = "caller"
	host.add_child(key)
	key.grab_focus()
	return host


## Key sounds draw from the global random stream: muted while that stream is checked
static func _mute(root: Window, on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


static func _lay(w: P07TrialPickerWindow) -> void:
	w.fit()
	for _i in 6:
		T0._lay_out(w.get_child(0))
	w.settle()
	T0._lay_out(w.get_child(0))


static func _esc(target: Object, method: String) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	target.call(method, ev)


static func frame_picker_real(t: TestCase, root: Window) -> void:
	t.begin("P07-T06 · 真实双盾入口（中、英）：选中只展开；去试试才开；Esc 取消回原行；再开是新草稿；返回回选单；标题栏关闭结束整组不重开；焦点、资源、正式状态不动")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var f := W178._flow()
		var host := _host(root)
		var caller := host.get_node("Caller") as Button
		var meta0 := JSON.stringify(f.meta.to_dict())
		var uid0 := ItemInstance._next_uid
		_mute(root, true)
		seed(20261217)
		var rand0 := randi()
		seed(20261217)
		var ended := []
		var p := P07TrialPickerWindow.open(host, P07TrialPickerEntries.all(f.items))
		p.on_end = func(how: String) -> void: ended.append(how)
		_lay(p)
		var id := P07TrialPickerEntries.EARTH_ID
		t.eq([p.listed, p.selected, p.child == null, p.visible], [[id], "", true, true], "%s：列出双盾一行，没有选中，没开任何窗" % lang)
		t.check((p.row_keys[id] as Button).text == P07TrialPickerEntries.tx("earth_title") and (p.row_keys[id] as Button).has_focus(), "%s：标题是目标短句，焦点在这一行" % lang)
		t.check(not (p.row_more[id] as Control).visible, "%s：没选中时说明收着" % lang)
		(p.row_keys[id] as Button).pressed.emit()
		t.check(p.selected == id and (p.row_more[id] as Control).visible and p.child == null, "%s：选中只展开说明，不开演练" % lang)
		var shown := ""
		for c in (p.row_more[id] as Control).get_children():
			if c is Label:
				shown += (c as Label).text + "\n"
		t.check(shown.contains(P07TrialPickerEntries.tx("earth_t2")) and shown.contains(P07TrialPickerEntries.tx("earth_about")), "%s：展开写已知条件和说明" % lang)
		# first time: open, then Esc (cancel) back
		(p.go_keys[id] as Button).pressed.emit()
		var w1 := p.child as P07EarthDemoWindow
		t.check(w1 != null and w1.free_only and w1.visible and not p.visible, "%s：去试试才打开免费双盾（只免费试摆），选单让开" % lang)
		if w1 == null:
			p.close_back()
			host.queue_free()
			continue
		t.check(P07EarthDemo.at_start(w1.current()) and not w1.goal_open and not w1.core.shared and w1.goal_key.visible, "%s：开头摆法、原规则、题目收着，「试一试」在" % lang)
		t.check(p.go_to(id) == w1, "%s：再按一次去试试，还是这一份" % lang)
		_esc(w1, "_handle")
		t.check(p.visible and p.child == null and p.selected == id and w1.core.is_closed(), "%s：Esc 取消：回选单原行，那份演练已释放" % lang)
		_lay(p)
		t.check((p.go_keys[id] as Button).has_focus(), "%s：焦点回到这一行的「去试试」" % lang)
		# second time: a fresh trial, try, then Back
		(p.go_keys[id] as Button).pressed.emit()
		var w2 := p.child as P07EarthDemoWindow
		t.check(w2 != null and w2 != w1 and P07EarthDemo.at_start(w2.current()) and not w2.goal_open, "%s：第二次是新草稿，不沿用上次" % lang)
		var a := P07EarthDemo.guard_uid(w2.current())
		w2._begin(a, Vector2i.ZERO, [] as Array[int])
		var cell := w2.grid.global_position + (Vector2(1, 2) + Vector2(0.5, 0.5)) * w2.grid.cell_px
		w2._hover(cell)
		w2._drop(cell)
		w2.goal_key.pressed.emit()
		t.check(w2.goal_open and not P07EarthDemo.at_start(w2.current()), "%s：在第二份里摆了一步、展开题目" % lang)
		var back := w2.controls.get_child(w2.controls.get_child_count() - 1) as Button
		for c in w2.controls.get_children():
			if c is Button and (c as Button).text == UiText.t("earth_trial.back"):
				back = c
		back.pressed.emit()
		t.check(p.visible and p.child == null and p.selected == id and w2.core.is_closed() and ended.is_empty(), "%s：返回回选单原行，演练释放，选单没结束" % lang)
		# old windows calling late do nothing
		w1.on_end.call(false)
		p._close_all(1)
		t.check(p.visible and not p.is_queued_for_deletion() and ended.is_empty(), "%s：旧窗口迟到的回调不起作用" % lang)
		# third time: the title-bar close of the trial ends the group
		(p.go_keys[id] as Button).pressed.emit()
		var w3 := p.child as P07EarthDemoWindow
		t.check(w3 != null and not w3.goal_open and P07EarthDemo.at_start(w3.current()), "%s：第三次也从头开" % lang)
		w3.close_requested.emit()
		t.eq(ended, [P07TrialPickerWindow.END_ALL], "%s：标题栏关闭：整组结束一次" % lang)
		t.check(p.is_queued_for_deletion() and not p.visible and w3.core.is_closed(), "%s：选单不重开，演练释放" % lang)
		t.check(caller.has_focus(), "%s：焦点回到打开选单前的键" % lang)
		t.eq([JSON.stringify(f.meta.to_dict()) == meta0, ItemInstance._next_uid, randi()], [true, uid0, rand0], "%s：存档、编号、随机流都没动" % lang)
		_mute(root, false)
		host.queue_free()
		W178._cleanup()
	UiText.lang = keep_lang


## Mock entries: [param state] holds availability by id, the open count, and the callbacks each opening got
static func _mock(state: Dictionary, n: int) -> Array:
	var out := []
	for i in n:
		var id := "m%02d" % i
		state["on"][id] = true
		out.append({"id": id, "title": "Mock goal %d (test only)" % i, "terms": ["term %d" % i], "about": "about %d" % i,
			"available": func() -> bool: return bool(state["on"][id]),
			"open": func(host: Node, back: Callable, close_all: Callable) -> Window:
				state["opens"] += 1
				if state.get("null", "") == id:
					return null
				var w := Window.new()
				w.title = id
				host.add_child(w)
				state["calls"].append([w, back, close_all])
				return w})
	return out


static func frame_picker_mock(t: TestCase, root: Window) -> void:
	t.begin("P07-T06 · 模拟入口（只在测试里）：重复 ID 只列一次；不可用不列；中间行返回时没了移到相邻行；全空保留返回；确认时再查；打开失败留在选单；旧回调不抢焦点；未确认返回不启动；键盘鼠标都能用")
	var keep_lang := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var host := _host(root)
		var state := {"on": {}, "opens": 0, "calls": []}
		var list := _mock(state, 12)
		list.append(list[4].duplicate())           # same id again
		list.append({"id": "bad", "title": ""})    # no title, no open
		state["on"]["m03"] = false
		var ended := []
		var p := P07TrialPickerWindow.open(host, list, Vector2(0, 420))
		p.on_end = func(how: String) -> void: ended.append(how)
		_lay(p)
		t.eq(p.dropped, ["m04", "bad"], "%s：重复 ID 与缺标题的条目不列" % lang)
		t.eq(p.listed.size(), 11, "%s：11 行（m03 现在打不开，不列、不写占位）" % lang)
		t.check(not p.listed.has("m03") and p.find_child("Row_m03", true, false) == null, "%s：不可用的不出现" % lang)
		for id in p.listed:
			t.check((p.row_keys[id] as Button).focus_mode == Control.FOCUS_ALL and (p.go_keys[id] as Button).focus_mode == Control.FOCUS_ALL, "%s：%s 行键与去试试能拿键盘焦点" % [lang, id])
		# select a middle row, scroll down, open it
		(p.row_keys["m06"] as Button).pressed.emit()
		_lay(p)
		var at := p.scroll.scroll_vertical
		t.check(at > 0 and p.child == null and state["opens"] == 0, "%s：选中中间行（滚到 %d），还没打开" % [lang, at])
		(p.go_keys["m06"] as Button).pressed.emit()
		t.check(p.child != null and not p.visible and state["opens"] == 1, "%s：去试试打开一份" % lang)
		var first: Array = state["calls"][0]
		(first[1] as Callable).call()
		_lay(p)
		t.eq([p.visible, p.selected, p.scroll.scroll_vertical, p.snapshot()["note"]], [true, "m06", at, ""], "%s：返回停在原行原滚动" % lang)
		# the row goes away while the trial is open
		(p.go_keys["m06"] as Button).pressed.emit()
		var second: Array = state["calls"][1]
		state["on"]["m06"] = false
		(second[1] as Callable).call()
		_lay(p)
		t.check(p.selected == "m07" and not p.listed.has("m06") and p.snapshot()["note"] == P07TrialPickerWindow.tx("moved") % "Mock goal 6 (test only)", "%s：返回时 m06 没了，停到相邻的 m07 并说明" % lang)
		t.check((p.go_keys["m07"] as Button).has_focus() and p.scroll.get_global_rect().encloses((p.row_keys["m07"] as Control).get_global_rect()), "%s：焦点在 m07 的去试试，m07 在可见范围" % lang)
		# late calls from the older windows: nothing
		(first[1] as Callable).call()
		(second[2] as Callable).call()
		t.check(p.visible and not p.is_queued_for_deletion() and ended.is_empty(), "%s：旧窗口迟到的返回、关闭都不起作用" % lang)
		(p.go_keys["m07"] as Button).pressed.emit()
		var third: Array = state["calls"][2]
		(second[1] as Callable).call()
		(first[2] as Callable).call()
		t.check(p.child == third[0] and not p.visible and ended.is_empty(), "%s：新窗口开着时旧回调不抢焦点、不关整组" % lang)
		t.check(p.go_to("m07") == third[0] and state["opens"] == 3, "%s：反复确认只开一份" % lang)
		(third[1] as Callable).call()
		# availability asked again on "try it"
		state["on"]["m08"] = false
		p.pick("m08")
		t.check(p.go_to("m08") == null and state["opens"] == 3 and p.selected == "m09" and p.visible, "%s：确认时 m08 已打不开：不开，停到 m09" % lang)
		# open returns null
		state["null"] = "m09"
		t.check(p.go_to("m09") == null and state["opens"] == 4 and p.visible and p.child == null, "%s：打开返回空：选单还在" % lang)
		t.eq(p.snapshot()["note"], P07TrialPickerWindow.tx("failed") % "Mock goal 9 (test only)", "%s：写没能打开、可以换一项或返回" % lang)
		# everything goes: Back stays
		for id in state["on"]:
			state["on"][id] = false
		t.check(p.go_to("m09") == null and p.listed.is_empty() and p.selected == "" and p._empty.visible and p.back_key.is_visible_in_tree(), "%s：全空：写现在没有能打开的，返回还在" % lang)
		_lay(p)
		t.check(p.back_key.has_focus(), "%s：全空时焦点在返回" % lang)
		_esc(p, "_handle")
		t.eq([ended, state["opens"]], [[P07TrialPickerWindow.END_BACK], 4], "%s：Esc 返回，结束一次" % lang)
		t.check((host.get_node("Caller") as Button).has_focus(), "%s：焦点回到调用方" % lang)
		# unconfirmed back opens nothing
		var state2 := {"on": {}, "opens": 0, "calls": []}
		var ended2 := []
		var q := P07TrialPickerWindow.open(host, _mock(state2, 3))
		q.on_end = func(how: String) -> void: ended2.append(how)
		(q.row_keys["m01"] as Button).pressed.emit()
		q.back_key.pressed.emit()
		t.eq([state2["opens"], ended2, q.is_queued_for_deletion()], [0, [P07TrialPickerWindow.END_BACK], true], "%s：选了没确认就返回：什么都不启动" % lang)
		var r := P07TrialPickerWindow.open(host, _mock({"on": {}, "opens": 0, "calls": []}, 2))
		r.close_requested.emit()
		t.check(r.is_queued_for_deletion(), "%s：选单自己的关闭键也关掉" % lang)
		host.queue_free()
	UiText.lang = keep_lang


static func frame_picker_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-T06 · 选单中英 × 小中大 × 宽/窄：行键、去试试、返回不截字，都在窗口里，不横向溢出")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var db := ItemDatabase.new()
	db.load_dir()
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			for room in [Vector2.ZERO, Vector2(460, 0)]:
				UiText.lang = lang
				UiTheme.set_text_size(tier)
				UiTheme.refresh()
				var tag := "%s %s %s" % [lang, tier, "narrow" if room.x > 0.0 else "wide"]
				var host := _host(root)
				var p := P07TrialPickerWindow.open(host, P07TrialPickerEntries.all(db), room)
				p.pick(P07TrialPickerEntries.EARTH_ID)
				_lay(p)
				var stone := p.get_child(0) as Control
				var frame := stone.get_global_rect()
				var keys: Array = [p.back_key, p.go_keys[P07TrialPickerEntries.EARTH_ID]]
				T0._fit(t, keys, tag)
				var row := p.row_keys[P07TrialPickerEntries.EARTH_ID] as Button
				keys.append(row)
				for k in keys:
					if p.scroll.is_ancestor_of(k):
						p.scroll.ensure_control_visible(k)     # a long unfolded row scrolls: each key can be brought into view
					T0._lay_out(stone)
					t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里（必要时滚到）" % [tag, (k as Button).text])
				t.check(p.scroll.get_global_rect().size.x <= frame.size.x + 0.5 and (p._list.size.x <= p.scroll.size.x + 0.5), "%s：列表不横向溢出" % tag)
				if room.x > 0.0:
					t.check(p.size.x <= 460, "%s：窄版宽 %d ≤ 460" % [tag, p.size.x])
				p.close_back()
				host.queue_free()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
