## CODEX-01 走查：百科里没遇到过、遇到过两种样子。复制到 tools/_walkc.gd 再跑：
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . -s res://tools/_walkc.gd -- <输出目录> [en] [large]
extends SceneTree

const PAGES := [["search_spots", false], ["search_spots", true], ["stacking", true], ["strapping", true], ["star_lines", true], ["ways_out", true], ["odd_shops", true], ["odd_chests", true]]
var _game: Node
var _f := 0
var _i := -1
var _args := OS.get_cmdline_user_args()


func _initialize() -> void:
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var dir := "user://codex01/"
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	_game.save_path = dir + "run.json"
	_game.meta_path = dir + "meta.json"
	_game.settings_path = dir + "settings.json"
	root.add_child(_game)
	current_scene = _game


func _process(_d: float) -> bool:
	_f += 1
	if _f < 30 or _f % 12 != 0:
		return false
	var flow: GameFlow = _game.flow
	if _i == -1:
		UiText.lang = "en" if _args.has("en") else "zh"
		flow.settings.language = UiText.lang
		if _args.has("large"):
			flow.settings.set("text_size", "large")
		var nav := root.get_node_or_null("DevNav")
		if nav != null:
			nav.set("visible", false)
		flow.meta.set_flag(GameFlow.TUTORIAL_ASKED)
	else:
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [_args[0], "_".join(_args.slice(1)) if _args.size() > 1 else "zh", _i])
	_i += 1
	if _i >= PAGES.size():
		quit()
		return true
	flow.meta.set_flag(StringName("met:" + String(PAGES[_i][0])), 1 if PAGES[_i][1] else 0)
	for id in CodexMet.TECHS:
		flow.meta.tech_levels[String(CodexMet.TECHS[id])] = 1
	if _i == 0:
		flow.show_encyclopedia(PAGES[0][0])
	else:
		_game.base().open_page(PAGES[_i][0])
	return false
