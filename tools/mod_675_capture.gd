extends RefCounted

const Model := preload("res://core/run/mod_675/hints.gd")
const Rig := preload("res://tests/ui/test_report_428.gd")
const F := preload("res://tests/inventory/test_fusion_279.gd")

static func sample(t: TestCase, s, label: String, recipes: Array, trace: Array) -> void:
	var run: RunState = s.flow.run
	var before := run.rng.to_dict().duplicate(true)
	var board := []
	var loot := []
	if run.board != null:
		for b in run.board.items():
			board.append({"id": b.def.id, "fixed": b.is_pinned(), "bag": b.def.is_bag, "title": Names.of_item(b)})
	for a in s._container.items():
		loot.append({"id": a.def.id, "uid": a.uid, "visible": s._loot.is_revealed(a.uid), "locked": s._loot.is_locked(a.uid)})
	var expected := Model.predict(loot, board, recipes, UiText.lang)
	s._sync_pickup_fuse()
	var actual: Dictionary = s.pickup_fuse().duplicate()
	t.eq(actual, expected, label + " UID + name")
	var markup := RegEx.create_from_string("\\[[^\\]]+\\]")
	var row := [label, s._guide != null]
	for item in loot:
		var actions: Array = s._loot.actions_for.call(item.uid)
		var help := expected.has(item.uid) and HoverTip.open_codex.is_valid()
		t.eq(actions.size(), 2 if help else 1, label + " actions")
		t.eq(actions[0].id, &"quick", label + " quick")
		if actions.size() == 2:
			t.eq(actions[1].id, &"crafting_help", label + " help")
			actions[1].run.call()
		var note := String(actual.get(item.uid, ""))
		var tip := ItemTooltip.describe_full(s._container.get_item(item.uid), null, &"", "", note)
		var prefix := "拾取后可与" if UiText.lang == "zh" else "Pick it up to craft with"
		var visible := markup.sub(tip.text, "", true)
		t.eq(visible.contains(prefix), expected.has(item.uid), label + " tooltip")
		if expected.has(item.uid):
			t.check(visible.contains(expected[item.uid]), label + " full note")
		row.append([item.id, item.visible, item.locked, note, actions.size()])
	if expected.is_empty():
		t.is_null(s._guide, label + " close")
	t.eq(run.rng.to_dict(), before, label + " RNG")
	trace.append(row)

static func capture(t: TestCase, root: Window) -> Array:
	var old := HoverTip.open_codex
	var calls := []
	var callback := func(page): calls.append(page)
	HoverTip.open_codex = callback
	var trace := []
	var rig := Rig._container_rig(root, true)
	var s = rig.screen
	var run: RunState = rig.run
	var cm := CraftingModule.of(run)
	var recipes := cm.recipes
	var first: ItemInstance = run.board.items()[0]
	var stick := F._put(run.board, run.items, &"wooden_stick", Vector2i(1, 0))
	var spare := F._put(run.board, run.items, &"knife", Vector2i(2, 0))
	var bag := F._put(run.board, run.items, &"bag_small", Vector2i(3, 0))
	t.not_null(bag, "board bag")
	sample(t, s, "hidden", recipes, trace)
	s._drag._inst = first
	s.skip_reveal()
	t.check(s.pickup_fuse().has(rig.other.uid), "reveal signal before refresh")
	sample(t, s, "drag", recipes, trace)
	t.eq(run.meta.flag(&"guide_pickup_fuse"), 0, "drag suppresses guide")
	t.is_null(s._guide, "drag")
	s._drag._inst = null
	sample(t, s, "ready", recipes, trace)
	t.not_null(s._guide, "guide opens")
	t.eq(calls, ["crafting", "crafting"], "help callback")
	t.eq(run.meta.flag(s._inv.FLAG_FUSE_HINT), 0, "no teaching before pickup")
	first.set_pinned(true)
	sample(t, s, "pinned", recipes, trace)
	t.eq(s.pickup_fuse().get(rig.other.uid), UiText.t("fuse.pickup_hint") % Names.of_item(stick), "first eligible")
	run.board.remove(stick.uid)
	sample(t, s, "removed", recipes, trace)
	HoverTip.open_codex = Callable()
	sample(t, s, "no codex", recipes, trace)
	run._paused["crafting"] = 0
	sample(t, s, "paused + no codex", [], trace)
	HoverTip.open_codex = callback
	sample(t, s, "paused", [], trace)
	run._paused.erase("crafting")
	run.modules.erase(CraftingModule.ID)
	sample(t, s, "missing", [], trace)
	run.modules[CraftingModule.ID] = cm
	var board := run.board
	run.board = null
	sample(t, s, "no board", recipes, trace)
	run.board = board
	sample(t, s, "restored", recipes, trace)
	t.is_null(s._guide, "once only")
	run.board.remove(spare.uid)
	sample(t, s, "none", recipes, trace)
	first.set_pinned(false)
	var box: GridInventory = s._container
	var flow: GameFlow = s.flow
	s.free()
	s = Rig.ContainerPanel.new()
	s.flow = flow
	s.font = UiPalette.cjk_font()
	root.add_child(s)
	s.open({"container": box})
	s.skip_reveal()
	sample(t, s, "reopen", recipes, trace)
	t.is_null(s._guide, "no repeat on reopen")
	s.quick_take(rig.other.uid)
	t.check(not box.has_item(rig.other.uid) and run.board.has_item(rig.other.uid), "transfer")
	t.eq(s.pickup_fuse(), {}, "pickup clears")
	s.free()
	box = GridInventory.new(Vector2i(4, 4), 2, true)
	var cover := F._put(box, run.items, &"bag_small", Vector2i.ZERO)
	var inside := F._put(box, run.items, &"knife", Vector2i.ZERO)
	s = Rig.ContainerPanel.new()
	s.flow = flow
	s.font = UiPalette.cjk_font()
	root.add_child(s)
	s.open({"container": box})
	t.check(s._loot.is_revealed(cover.uid) and s._loot.is_locked(cover.uid), "revealed locked bag")
	sample(t, s, "locked bag", recipes, trace)
	s.skip_reveal()
	t.check(not s._loot.is_locked(cover.uid) and s.pickup_fuse().has(inside.uid), "unlocked contents")
	sample(t, s, "open bag", recipes, trace)
	s.free()
	run.dispose()
	HoverTip.open_codex = old
	return trace
