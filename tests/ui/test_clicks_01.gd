## CLICKS-01：一趟少点几下 —— 快捷键走的是原来那几步，结果逐字相同；该问的还问
extends RefCounted

const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "clicks_01"
const Screen_ := GameFlow.Screen


static func _enter(root: Window, spec: Dictionary) -> Node:
	var game := T180._game(root, PREFIX)
	S.pass_tutorials(game.flow)
	NodeTrial.enter(game.flow, spec)
	return game


static func _done(game: Node) -> void:
	NodeTrial.leave(game.flow)
	game.free()
	S.cleanup(PREFIX)


static func _over(game: Node) -> GameScreen:
	return game._overlay


static func _key(game: Node, name_: String) -> Button:
	return _over(game).find_child(name_, true, false) as Button if _over(game) != null else null


static func _state(f: GameFlow) -> Dictionary:
	var d := f.run.to_dict()
	return {"clock": f.run.travel.clock.total, "money": f.run.wallet.balance, "vitality": f.run.vitality.current, "at": f.run.travel.current_id,
		"board": f.run.board.items().map(func(i: ItemInstance) -> Array: return [i.uid, i.def.id, i.origin]),
		"ground": f.run.storage.items().map(func(i: ItemInstance) -> Array: return [i.uid, i.def.id]), "events": JSON.stringify(d.get("events", {}))}


## 点得多的老走法
static func _slow(game: Node, again: bool) -> int:
	var f: GameFlow = game.flow
	var n := 0
	var box := _over(game)
	if box._container.item_count() > 0:
		box.take_all()
		n += 1
	box.close_search()
	n += 1
	if f.run.events.pending_event() != null:
		_over(game).choose(0 if again or f.run.events.pending_event().options.size() == 1 else 1)
		n += 1
	return n


static func frame_search_same(t: TestCase, root: Window) -> void:
	t.begin("CLICKS-01 · 搜索：一颗键顶三下，同一个种子每一步的结果都和一下一下点的一样")
	for seed_ in [3, 8]:
		var ends: Array = [[], []]
		var clicks := [0, 0]
		for quick in 2:
			var game := _enter(root, {"kind": "search", "seed": seed_})
			var f: GameFlow = game.flow
			f.meta.set_flag(&"brief_search_done")
			f.meta.set_flag(&"brief_search_destroyed")
			t.check(f.screen == Screen_.EVENT, "先问搜不搜")
			_over(game).choose(0)
			for guard in 6:
				if f.screen != Screen_.SEARCH:
					break
				var more := f.run.events.current_search.searches_done < 2
				if quick == 1:
					var key := _key(game, "QuickAgain" if more and _key(game, "QuickAgain") != null else "QuickLeave")
					t.check(key != null and (key as IconButton).art_label != "", "有键")
					key.pressed.emit()
					clicks[1] += 1
				else:
					clicks[0] += _slow(game, more and not f.run.events.current_search.is_exhausted())
				(ends[quick] as Array).append([f.screen, _state(f)])
			_done(game)
		t.eq(ends[1], ends[0], "种子 %d：每一步都一样" % seed_)
		t.check(clicks[1] > 0 and clicks[1] * 2 <= clicks[0], "种子 %d：%d 下变 %d 下" % [seed_, clicks[0], clicks[1]])


static func frame_brief(t: TestCase, root: Window) -> void:
	t.begin("CLICKS-01 · 只有【离开】的那一屏：头一次照旧弹，以后说一句就回地图")
	for seen in [false, true]:
		var game := _enter(root, {"kind": "search", "seed": 3, "finds": "salve/salve/salve/salve/salve"})
		var f: GameFlow = game.flow
		if seen:
			f.meta.set_flag(&"brief_search_done")
		_over(game).choose(0)
		var last := 0
		while f.screen == Screen_.SEARCH and not f.run.events.current_search.is_exhausted() and last < 9:
			last += 1
			_key(game, "QuickAgain").pressed.emit()
		if f.screen != Screen_.SEARCH:
			t.check(f.run.events.pending_event() != null, "被人撞见了，换别的种子")
			_done(game)
			continue
		t.check(_key(game, "QuickAgain") == null and _key(game, "QuickLeave") != null, "搜满了只剩【离开】")
		NoticeLayer._history.clear()
		_over(game).take_all()
		t.eq((_key(game, "QuickLeave") as IconButton).art_label, UiText.t("loot.quick_leave"), "只写【离开】")
		_over(game).close_search()
		if seen:
			t.eq(f.screen, Screen_.MAP, "直接回地图")
			t.check(NoticeLayer.history().any(func(r: Dictionary) -> bool: return String(r["text"]).contains("翻遍了")), "说了一句")
			t.check(f.run.events.pending_event() == null and f.run.events.current_search == null, "这个点了结了")
		else:
			t.eq(f.screen, Screen_.EVENT, "头一次照旧弹")
			t.eq(f.meta.flag(&"brief_search_done"), 1, "记下见过了")
			_over(game).choose(0)
			t.eq(f.screen, Screen_.MAP, "点了离开才走")
		_done(game)


static func frame_loot(t: TestCase, root: Window) -> void:
	t.begin("CLICKS-01 · 战利品：【离开】一下收完；放不下的落在地上，走的时候照样问")
	var game := _enter(root, {"kind": "battle", "id": "raider", "seed": 3})
	var f: GameFlow = game.flow
	f.run.events.smite_pending_battle()
	f._flush()
	for guard in 4:
		if f.screen != Screen_.LOOT and f.screen != Screen_.MAP:
			f.resume()
	t.eq(f.screen, Screen_.LOOT, "到战利品")
	t.check(f.run.pending_loot.try_add(ItemInstance.create(f.items.get_def(&"tower_shield")), true), "再放一面大盾")
	var had: Array = f.run.pending_loot.items().map(func(i: ItemInstance) -> int: return i.uid)
	for id: StringName in [&"knife", &"linen_bolt", &"copper_ingot"]:     # 背包塞满
		for i in 80:
			if not f.run.board.try_add(ItemInstance.create(f.items.get_def(id)), true):
				break
	t.check(_key(game, "QuickAgain") == null, "没有「再搜」")
	t.check(not _over(game)._take_btn.visible, "有【离开】就不摆【全部拾取】")
	_key(game, "QuickLeave").pressed.emit()
	t.eq(f.screen, Screen_.MAP, "回地图")
	t.check(f.run.pending_loot == null, "没有没收的战利品")
	t.check(had.all(func(uid: int) -> bool: return f.run.board.has_item(uid) or f.run.storage.has_item(uid)), "一件不少")
	t.check(f.run.storage.item_count() > 0 and game.base().ground_warn_due(), "地上还有东西，走的时候照样问")
	_done(game)


static func frame_loot_in_search(t: TestCase, root: Window) -> void:
	t.begin("CLICKS-01 · 搜索时招来的那一场打赢了：战利品上就能【再搜】，和原来三下的结果一样")
	var ends := []
	for quick in 2:
		var game := _enter(root, {"kind": "search", "seed": 3})
		var f: GameFlow = game.flow
		for i in 20:
			if f.screen == Screen_.LOOT or f.screen == Screen_.MAP:
				break
			if f.screen == Screen_.PREBATTLE:
				f.run.events.current_search.searches_done = 1     # 还没搜满
				f.run.events.smite_pending_battle()
				f._flush()
			elif f.screen == Screen_.SEARCH:
				_slow(game, true)
			elif f.screen == Screen_.EVENT and f.run.events.pending_event() != null:
				_over(game).choose(0)
			else:
				f.resume()
		t.eq(f.screen, Screen_.LOOT, "招来了人，打赢了")
		if f.screen == Screen_.LOOT:
			var key := _key(game, "QuickAgain")
			t.check(key != null and _key(game, "QuickLeave") != null, "两颗都有")
			t.eq((key as IconButton).icon_id if key != null else "", "search_again", "花时间的那颗是沙漏")
			if quick == 1 and key != null:
				key.pressed.emit()
			else:
				_over(game).take_all()
				_over(game).to_map()
				t.check(f.screen == Screen_.EVENT and f.run.events.pending_event().id == &"search_again", "原来还要再点一下")
				_over(game).choose(0)
			ends.append([f.screen, _state(f)])
		_done(game)
	t.check(ends.size() == 2 and ends[0] == ends[1] and ends[0][0] != Screen_.MAP, "结果一样，接着搜上了")


static func frame_result(t: TestCase, root: Window) -> void:
	t.begin("CLICKS-01 · 事件结果页：【都拿，继续】都进包再走；没有收获就没有这颗键")
	var game := _enter(root, {"kind": "event", "id": "event_supply_bundle", "seed": 3})
	var f: GameFlow = game.flow
	_over(game).choose(0)
	var key: Button = null
	var words := _over(game).find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.contains(UiText.t("event.take_on")))
	t.eq(words.size(), 1, "有【都拿，继续】")
	var uids: Array = _over(game)._harvest_uids(_over(game)._payload["detail"])
	t.check(not uids.is_empty(), "有收获")
	if words.size() == 1:
		key = words[0]
		key.pressed.emit()
		t.eq(f.screen, Screen_.MAP, "回地图")
		t.check(uids.all(func(uid: int) -> bool: return f.run.board.has_item(uid) or f.run.storage.has_item(uid)), "进包，放不下的在地上")
		t.check(uids.any(func(uid: int) -> bool: return f.run.board.has_item(uid)), "进了包")
	_done(game)


static func frame_not_offered(t: TestCase, root: Window) -> void:
	t.begin("CLICKS-01 · 不给快捷键的：教程自己写的搜索；押注没押时停在那一屏")
	var game := _enter(root, {"kind": "search", "seed": 3})
	var f: GameFlow = game.flow
	var node := f.run.current_node()
	node.content["search_again_events"] = ["tut2_search_1_again"]
	_over(game).choose(0)
	if f.screen == Screen_.SEARCH:
		t.check(_key(game, "QuickLeave") == null and _key(game, "QuickAgain") == null, "自己写的那几次不给")
	_done(game)


static func frame_map_note(t: TestCase, root: Window) -> void:
	t.begin("地图上「第一次见到」的那句：开着别的界面时收起来，回到地图再说")
	var game := _enter(root, {"kind": "search", "seed": 3})
	var f: GameFlow = game.flow
	f.settings.first_hints = true
	f.meta.coach_seen.erase(FirstMetNote.SEEN + String(CodexMet.WEATHER))
	var note := FirstMetNote.offer(game._base, f, [[CodexMet.WEATHER, func() -> Rect2: return Rect2(100, 100, 50, 50)]])
	for i in FirstMetNote.PATIENCE + 5:
		note._process(0.1)
	t.check(not note.visible and note.id == &"" and not note.is_queued_for_deletion(), "盖着：不说，也不算说过")
	f.choose_event(1)
	t.eq(f.screen, Screen_.MAP, "回到地图")
	for i in 5:
		note._process(0.1)
	t.check(note.visible and note.id == CodexMet.WEATHER, "回到地图就说")
	_done(game)
