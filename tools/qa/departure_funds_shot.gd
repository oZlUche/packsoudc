extends SceneTree
## QA-Departure-Funds: kit page of the setup screen (second page). Shot + geometry check that the carry-coins note
## (None / Half / All chips) does not sit under the Back / Continue keys, with and without funds in store.
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/qa/departure_funds_shot.gd -- <outdir> [zh|en]
## Then one real mouse click on "Half" (500 in store): carry becomes 250 and the page does not move on.
## Text size: PACKSDC_TEXT_SIZE=small|medium|large. Exit 0 = no overlap in both shots and the click worked, 1 = a problem (printed).
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "shotqafunds"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _bad := 0
var _game: Node
var _flow: GameFlow
var _screen: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func _check(tag: String) -> void:
	var p := "%s/qa_funds_%s_%s_%s.png" % [out, lang, tier, tag]
	root.get_texture().get_image().save_png(p)
	var note := _screen.find_child("CashNote", true, false) as Control
	var keys: Array[Control] = [_screen._back_btn, _screen._enter_btn]
	var rects := {"note": note.get_global_rect()}
	for i in _screen._cash_chips.size():
		rects["chip%d" % i] = (_screen._cash_chips[i] as Control).get_global_rect()
	for name_ in rects:
		for k in keys:
			var hit := (rects[name_] as Rect2).intersection(k.get_global_rect())
			if hit.size.x > 0.5 and hit.size.y > 0.5:
				_bad += 1
				print("OVERLAP %s %s %s with %s %s" % [tag, name_, str(rects[name_]), k.name, str(k.get_global_rect())])
	print("SHOT %s note=%s back=%s go=%s" % [p, str(rects["note"]), str(_screen._back_btn.get_global_rect()), str(_screen._enter_btn.get_global_rect())])


## press + release at the middle of [param c], in window coordinates (the viewport is stretched into the window)
func _click(c: Control) -> void:
	var at: Vector2 = root.get_final_transform() * c.get_global_rect().get_center()
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		Support.cleanup(PREFIX)
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths(PREFIX)["run"])
		_game.meta_path = String(Support.paths(PREFIX)["meta"])
		_game.settings_path = String(Support.paths(PREFIX)["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		for gch in _flow.chapters:
			if gch.grants_unlock != &"":
				_flow.meta.grant_unlock(gch.grants_unlock)
		_flow.show_meta()
	if _f == 12:
		_flow.new_run()
	if _f == 20:
		_screen = _game.base()
		for gi in _screen._chapters.size():
			if _screen._chapters[gi].id == &"free_mode":
				_screen.choose_chapter(gi)
		_screen.close_guide()
		_screen.next_page()
	if _f == 26:
		_screen.close_guide()
	if _f == 32:
		_check("empty_store")
		_flow.meta.funds = 500
		_screen._refresh_cash()
	if _f == 38:
		_check("with_funds")
		_click(_screen._cash_chips[1])     # real mouse click on "Half"
	if _f == 44:
		var page_ok: bool = _screen._page == 1
		var half_ok: bool = _screen.carry_funds == 250
		print("CLICK half -> carry %d, page %d" % [_screen.carry_funds, _screen._page])
		if not (page_ok and half_ok):
			_bad += 1
			print("BAD click on Half did not set 250 on the kit page")
		print("RESULT %s · %d problems" % ["OK" if _bad == 0 else "FAIL", _bad])
		_game.queue_free()
		Support.cleanup(PREFIX)
		quit(0 if _bad == 0 else 1)
		return true
	return false
