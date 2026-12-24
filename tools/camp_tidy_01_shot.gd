## CAMP-TIDY-01 截图：营地左列三个键、三处的图标排、食堂和苗圃两张最挤的页。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/camp_tidy_01_shot.gd -- <输出目录> <zh|en> <small|medium|large>
extends SceneTree

const Ui := preload("res://tests/ui/test_camp_tidy_01.gd")
const Tech := preload("res://tests/ui/test_tech_new_01_ui.gd")
const PAGES: Array[String] = ["expedition", "market", "vault", "gallery", "smithy", "alchemy", "nursery", "canteen", "bench", "puzzles", "pantheon"]
var _dir := "/tmp"
var _tag := ""
var _lang := "zh"
var _size: StringName = &"medium"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_size = StringName(a[2])
	_tag = "%s_%s" % [a[1], a[2]]
	_go(a.slice(3))


func _go(only: Array) -> void:
	await process_frame
	var game: Node = Tech.open_game(root, {})
	UiText.lang = _lang
	UiTheme.pinned_text_size = _size
	UiTheme.set_text_size(_size)
	var f: GameFlow = game.flow
	Ui.open_up(f)
	f.meta.funds = 3000
	f.meta.vault.add_closing("a", 100, 50)
	f.meta.vault.add_closing("b", 100, 50)
	for i in 6:
		f.meta.warehouse.admit(ItemInstance.create(f.items.get_def([&"shortsword", &"iron_ore", &"bandage"][i % 3]), 0))
	f.show_meta("expedition")
	for i in 20:
		await process_frame
	var s: Control = game.base()
	f.sow_crop(0, &"rope_hemp")
	for k in 3:
		Nursery.advance(f.meta, "x%d" % k)
	s._refresh()
	for page in PAGES:
		if not only.is_empty() and page not in only:
			continue
		s.show_tab(page)
		for i in 14:
			await process_frame
			for c in root.find_children("FirstUseGuide*", "", true, false):
				c.queue_free()
		root.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_dir, page, _tag], 0.9)
	quit()
