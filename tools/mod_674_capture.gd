extends RefCounted

const Rig := preload("res://tests/ui/test_slice_v614.gd")
const Aim := preload("res://core/run/mod_674/fuse_aim.gd")


static func capture(db: ItemDatabase, kind: String, grab: int) -> Dictionary:
	var board := GridInventory.new(Vector2i(6, 5), 1, false)
	var source := Vector2i(0, 4)
	var bolt := Rig.F279._put(board, db, &"linen_bolt", source)
	var vertical := kind == "edge"
	var origin := Vector2i(5, 2) if vertical else Vector2i(1, 0)
	var gauze := Rig.F279._put(board, db, &"bandage", origin)
	var partners := {gauze.uid:true}
	if kind in ["mix", "double", "edge", "multi"]:
		var other := &"bandage" if kind == "double" else &"smoked_fish"
		var pos := origin + (Vector2i.DOWN if vertical else Vector2i.RIGHT)
		var item := Rig.F279._put(board, db, other, pos)
		if kind == "multi":
			board.remove(item.uid)
			board.place(item, pos, 1)
		if other == &"bandage":
			partners[item.uid] = true
	var cells := []
	var owners := {}
	for item in board.items():
		if item != bolt:
			for cell in item.def.cells_rotated(item.rotation):
				owners[item.origin + cell] = item.uid
	for cell in bolt.def.cells_rotated(1 if vertical else 0):
		cells.append(origin + cell)
	var cursor := origin + Vector2i(grab, 0)
	var expected := Aim.decide(cells, owners, cursor, partners, kind not in ["no_query","neither"], kind not in ["no_drop","neither"])
	var rig := Rig._drag_rig(board)
	var drag: DragLayer = rig.drag
	var view: InventoryView = rig.view
	if kind in ["no_query","neither"]:
		drag.fuse_partner = Callable()
	if kind in ["no_drop","neither"]:
		drag.fuse_drop = Callable()
	var before := board.to_dict()
	view.grab_requested.emit(view, bolt.uid, Rig._cell(source + Vector2i(grab, 0)))
	if vertical:
		drag.rotate_dragged()
	var mouse := Rig._cell(cursor)
	drag.update_preview(mouse)
	var hint := drag.drop_hint
	var green := view.preview_ok()
	var dropped := drag.drop_at(mouse)
	var held := drag._inst.uid if drag._inst != null else 0
	var said: Array = rig.said
	var asked: Array = rig.asked
	var blocked: bool = expected.hint != ""
	var confirm: bool = expected.target != 0
	var expected_hint := UiText.t(expected.hint) if blocked else ""
	var ok := green == (not blocked) and hint == expected_hint and dropped == (not blocked and not confirm)
	ok = ok and said == ([expected_hint] if blocked else []) and asked == ([[bolt.uid, expected.target]] if confirm else [])
	if blocked or confirm:
		ok = ok and held == 0 and board.to_dict() == before and drag.stash.item_count() == 0
	else:
		ok = ok and board.has_item(bolt.uid) and bolt.origin == origin
		var single := board.item_count() == 1 and kind in ["no_query","no_drop","neither"]
		for uid in owners.values():
			ok = ok and not board.has_item(uid) and (held == uid if single else drag.stash.has_item(uid))
		ok = ok and (drag.stash.item_count() == 0 if single else held == 0)
	var result := {"case":kind, "grab":grab, "ok":ok, "green":green, "drop":dropped,
		"expected":expected, "asked":asked, "hint":hint, "said":said, "board":board.item_count(), "stash":drag.stash.item_count(), "held":held}
	view.free()
	drag.free()
	return result
