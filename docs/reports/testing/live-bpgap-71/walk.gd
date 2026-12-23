extends SceneTree

const B := preload("res://tests/run/test_blueprint.gd")
const OUT := "user://live-bpgap-71/"  # 复制到项目根目录后运行，见 README
var bag := BagWindow.new()
var s: RunState
var w: B.Planner


func _initialize() -> void:
	go.call_deferred()


func open() -> void:
	bag._open_trial(s)
	w = bag.get_child(-1)


func shot(label: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := w.get_texture().get_image()
	print(label, " ", w._rows, " png=", image.save_png(OUT + label + ".png"))


func go() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var c := B.Base._content()
	s = B.Preview._run(c, 5)
	s.pick_spawn(s.map.entry_ids[0])
	s.board.clear()
	B.Bags._put(s.board, c.items, &"bag_leather", Vector2i.ZERO)
	var old := B.Bags._put(s.board, c.items, &"salve", Vector2i.ZERO)
	var other := B.Bags._put(s.board, c.items, &"salve", Vector2i.RIGHT)
	var odd := B.Bags._put(s.board, c.items, &"antler", Vector2i.ONE, 1)
	bag.setup_bag(s, UiPalette.cjk_font(), func(): pass)
	root.add_child(bag)
	open()
	B._press(w, "记布局")
	w._close()
	var ground := LootPacker.board_of([] as Array[StringName], Vector2i(5,5), c.items)
	print("remove ", InventoryService.transfer_auto(s.board, old.uid, ground))
	open()
	B._press(w, "复原")
	await shot("missing")
	w._gap_list.item_selected.emit(w._gap_list.selected)
	w._close()
	var fresh := ItemInstance.create(old.def)
	fresh.set_quality(2)
	print("acquire ", s.storage.admit(fresh))
	open()
	w._gap_mode.button_pressed = true
	await shot("ready")
	var pos := w.grid.global_position + w.grid.cell_origin_px(Vector2i.ZERO) + Vector2.ONE * 10
	w._pick(fresh.uid)
	w._drop(pos)
	w._undo()
	print("undo ", w._rows)
	w._pick(fresh.uid)
	w._drop(pos)
	await shot("before")
	B._press(w, UiText.t("trial.apply"))
	open()
	await shot("after")
	var ok := s.board.get_item(fresh.uid) == fresh and fresh.quality() == 2 and not s.storage.has_item(fresh.uid) and s.board.has_item(other.uid) and s.board.has_item(odd.uid) and odd.rotation == 1 and ground.has_item(old.uid) and w._rows.all(func(row): return row.status == "placed")
	print("verified ", ok)
	w._close()
	bag.queue_free()
	s.dispose()
	await process_frame
	quit(0 if ok else 1)
