extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")


static func frame_card(t: TestCase, root: Window) -> void:
	t.begin("顺眼再捡回访")
	var prefix := "card_scavenger_again"
	S.cleanup(prefix)
	var game: Variant = Setup._game(root, prefix, false)
	if game == null:
		t.check(false, "无法建立测试局")
		S.cleanup(prefix)
		return
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	f.meta.funds = 300
	f.meta.grant_unlock(&"ascension_3")
	f.show_meta()
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	var ch := f.character_of(&"scavenger")
	if ch == null or ch not in s._characters:
		t.check(false, "斥候可选")
		game.free()
		S.cleanup(prefix)
		return
	var index: int = s._characters.find(ch)
	s.choose_character(index)
	s.choose_preset(-1)
	s.show_page(1)
	s.set_carry_funds(100)
	s.show_page(2)
	s.choose_scale(&"small")
	s.choose_difficulty(3)
	s.set_run_seed(2)
	s._sync_preview()
	if not s.pick_spawn(5) or not S.depart(s):
		t.check(false, "斥候出征")
		game.free()
		S.cleanup(prefix)
		return
	var r := f.run
	S.skip_opening_pick(game.base(), r)
	var lv := LevelModule.of(r)
	var nodes: Array = []
	for raw in r.map.nodes.values():
		var n := raw as MapNode
		if n != null and NodeEvents.effective_type(n) == &"search":
			nodes.append(n)
			if nodes.size() == 2:
				break
	if nodes.size() < 2:
		for raw in r.map.nodes.values():
			var n := raw as MapNode
			if n == null or n in nodes:
				continue
			r.events.retype(n, &"search")
			nodes.append(n)
			if nodes.size() == 2:
				break
	if nodes.size() < 2:
		t.check(false, "需要两个搜索点")
		game.free()
		S.cleanup(prefix)
		return
	var a: MapNode = nodes[0]
	var b: MapNode = nodes[1]
	_mark_searched(r, a.id)
	_mark_searched(r, b.id)
	var history: Variant = r.travel.history
	var base_len := int(history.size())
	lv.taken["card_scavenger_return"] = 0
	lv.taken["card_scavenger_again"] = 0
	_set_history(r, base_len + 1)
	var before := _uids(r)
	ScavengerRun.revisit(r, MoveIntent.step(b.id, a.id, 1))
	var fresh := _fresh(r, before)
	t.eq(fresh.size(), 0, "缺回头捡不触发")
	_remove(r, fresh)

	lv.taken["card_scavenger_return"] = 1
	_set_history(r, base_len + 2)
	before = _uids(r)
	ScavengerRun.revisit(r, MoveIntent.teleport(b.id, a.id, 1))
	fresh = _fresh(r, before)
	t.eq(fresh.size(), 0, "传送不触发")
	_remove(r, fresh)

	before = _uids(r)
	ScavengerRun.revisit(r, MoveIntent.step(a.id, a.id, 1))
	fresh = _fresh(r, before)
	t.eq(fresh.size(), 0, "原地不触发")
	_remove(r, fresh)

	before = _uids(r)
	ScavengerRun.revisit(r, MoveIntent.step(b.id, 999999, 1))
	fresh = _fresh(r, before)
	t.eq(fresh.size(), 0, "未探索不触发")
	_remove(r, fresh)

	_set_history(r, base_len + 3)
	before = _uids(r)
	ScavengerRun.revisit(r, MoveIntent.step(b.id, a.id, 1))
	fresh = _fresh(r, before)
	t.eq(fresh.size(), 1, "回头捡基础一件")
	if fresh.size() == 1:
		var d: ItemDef = fresh[0].def
		t.check(d.has_any_tag([&"material", &"component"]), "只出材料或零件")
	_remove(r, fresh)

	_set_history(r, base_len + 4)
	lv.taken["card_scavenger_again"] = 0
	before = _uids(r)
	ScavengerRun.revisit(r, MoveIntent.step(b.id, a.id, 1))
	var base_fresh := _fresh(r, before)
	var base_id: StringName = base_fresh[0].def.id if not base_fresh.is_empty() else &""
	t.eq(base_fresh.size(), 1, "基准首次掉落")
	_remove(r, base_fresh)

	lv.taken["card_scavenger_again"] = 3
	before = _uids(r)
	ScavengerRun.revisit(r, MoveIntent.step(b.id, a.id, 1))
	var again_fresh := _fresh(r, before)
	t.check(again_fresh.size() >= 1 and again_fresh.size() <= 2, "顺眼至多再加一件")
	if not again_fresh.is_empty():
		t.eq(again_fresh[0].def.id, base_id, "首次掉落种子不变")
	_remove(r, again_fresh)

	var extras1 := _round_trips(t, r, a, b, lv, base_len + 100, 32, 1, "顺眼一")
	t.check(extras1 > 0, "顺眼一可触发")
	var extras3 := _round_trips(t, r, a, b, lv, base_len + 300, 32, 3, "顺眼三")
	t.check(extras3 > extras1, "等级提高触发率")
	game.free()
	S.cleanup(prefix)


static func _round_trips(t: TestCase, r: RunState, a: MapNode, b: MapNode, lv: LevelModule, start: int, count: int, again_level: int, label: String) -> int:
	lv.taken["card_scavenger_again"] = again_level
	var extras := 0
	for i in count:
		_set_history(r, start + i)
		var to_node: MapNode = a if i % 2 == 0 else b
		var from_node: MapNode = b if i % 2 == 0 else a
		var before := _uids(r)
		ScavengerRun.revisit(r, MoveIntent.step(from_node.id, to_node.id, 1))
		var fresh := _fresh(r, before)
		if fresh.size() >= 1 and fresh.size() <= 2:
			extras += fresh.size() - 1
		else:
			t.check(false, "%s 每次应为一至二件，实为 %d" % [label, fresh.size()])
		_remove(r, fresh)
	return extras


static func _mark_searched(r: RunState, id: int) -> void:
	var searched: Variant = r.searched_nodes
	if searched is Dictionary:
		searched[id] = true
	elif not searched.has(id):
		searched.append(id)


static func _set_history(r: RunState, size: int) -> void:
	var history: Variant = r.travel.history
	history.resize(maxi(0, size))


static func _uids(r: RunState) -> Dictionary:
	var out := {}
	for raw in r.storage.items():
		var it := raw as ItemInstance
		if it != null:
			out[it.uid] = true
	return out


static func _fresh(r: RunState, before: Dictionary) -> Array:
	var out: Array = []
	for raw in r.storage.items():
		var it := raw as ItemInstance
		if it != null and not before.has(it.uid):
			out.append(it)
	return out


static func _remove(r: RunState, items: Array) -> void:
	for raw in items:
		var it := raw as ItemInstance
		if it != null:
			r.storage.remove(it.uid)
