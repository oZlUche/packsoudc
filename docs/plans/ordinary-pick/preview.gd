extends SceneTree
## 普通升级静态对照。参数为输出目录、level、zh。
## 存档写在自己的一份里

const PREFIX := "user://ordinary_preview"
const SIZE := Vector2i(1600, 900)
var out := ""
var game: Node = null
var flow: GameFlow = null


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	if args.size() > 2:
		UiText.lang = args[2]
	var text := OS.get_environment("PACKSDC_TEXT_SIZE")
	if text != "":
		UiTheme.pinned_text_size = StringName(text)
		UiTheme.set_text_size(StringName(text))
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	_go.call_deferred(args[1].split(","))


func _go(names: PackedStringArray) -> void:
	for n in names:
		await call("_" + n)
	quit()


func _wait(k: int) -> void:
	for i in k:
		await process_frame


func _shot(name: String, k := 20) -> void:
	await _wait(k)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.98)
	print("SHOT ", name)


## 开一次试用，人站在那个点上（教程都算看过）
func _enter(spec: Dictionary) -> void:
	if game != null:
		game.queue_free()
		await _wait(2)
	for path in ["_run.json", "_meta.json", "_settings.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PREFIX + path))
	game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = PREFIX + "_run.json"
	game.meta_path = PREFIX + "_meta.json"
	game.settings_path = PREFIX + "_settings.json"
	var lang := UiText.lang
	root.add_child(game)
	current_scene = game
	UiText.lang = lang
	root.size = SIZE
	await _wait(3)
	flow = game.flow
	flow.meta.pace = {}
	for d in DirAccess.get_files_at("res://data/authoring/coach"):
		flow.meta.coach_seen.append(d.get_basename())
	var why := NodeTrial.enter(flow, spec)
	if why != "":
		push_error(why)
	await _wait(20)


## 试用台固定三张候选，仅给窗口替换静态背景。
func _level() -> void:
	await _enter({"kind": "search", "faith": "sun"})
	flow.choose_event(1)
	await _wait(10)
	print("SCREEN ", flow.screen)
	var lv := LevelModule.of(flow.run)
	var map: Control = game.base()
	lv.gain(float(lv.rules().total_for(4)) + 1.0, &"shot")
	lv.offer_ids.clear()
	for k in ["card_carry", "card_regen", "card_rest"]:
		lv.offer_ids.append(k)
	map.show_level_pick()
	Input.warp_mouse(Vector2(50, 150))
	await _wait(24)
	var p = map.level_pick_panel()
	var back = map._level_pick.find_child("PickBackdrop", true, false)
	print(
		"INFO ",
		lv.offer(),
		p.stage_rects(),
		back.frame.get_global_rect(),
		p.get_global_rect(),
		p.steps.get_global_rect()
	)
	await _shot("main", 4)
	for kind in ["A", "B", "C", "CA"]:
		var art = load(get_script().resource_path.get_base_dir() + "/study.gd").new()
		back.frame.add_child(art)
		back.frame.move_child(art, 0)
		art.setup(back.frame, p, kind)
		await _shot(kind, 10)
		if kind == "CA":
			for style in ["leather", "plate", "silk", "woven"]:
				var tags = []
				for card in p._cards.get_children():
					var ribbon = card.get_node("Ribbon")
					ribbon.hide()
					var tag = load(get_script().resource_path.get_base_dir() + "/tag.gd").new()
					tag.position = Vector2(card.size.x / 2, -2 if style == "woven" else 4)
					tag.caption = ribbon.get_child(0).text
					tag.style = style
					card.add_child(tag)
					tags.append(tag)
				await _shot(style, 4)
				for tag in tags:
					tag.queue_free()
				await _wait(2)
		art.queue_free()
		await _wait(2)
