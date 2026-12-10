## 460 / 463：百科页实机截图（基础属性表上中下三段）。xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/codex_shots.gd
extends SceneTree
const PAGES := ["direct_damage_and_block", "stats:all", "stats:all"]
var _game: Node
var _flow: GameFlow
var _f := 0
var _i := -1
var _wait := 0
func _initialize() -> void:
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var dir := "user://codex456/"
	DirAccess.make_dir_recursive_absolute(dir)
	UiText.lang = "zh"
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	_game.save_path = dir + "run.json"
	_game.meta_path = dir + "meta.json"
	_game.settings_path = dir + "settings.json"
	root.add_child(_game)
	current_scene = _game
func _process(_d: float) -> bool:
	_f += 1
	if _wait > 0:
		_wait -= 1
		return false
	if _f < 30:
		return false
	if _i == -1:
		var nav := root.get_node_or_null("DevNav")
		if nav != null and "visible" in nav:
			nav.visible = false
		_flow = _game.flow
		_flow.meta.set_flag(GameFlow.TUTORIAL_ASKED)
		_flow.show_encyclopedia(PAGES[0])
		_i = 0
		_wait = 40
		return false
	if _i > 0 or true:
		var img := root.get_texture().get_image()
		img.save_png("/home/user/scratch/shots/%02d.png" % _i)
		print("SHOT ", _i)
	_i += 1
	if _i >= PAGES.size():
		quit()
		return true
	var scr = _find(root)
	if scr != null:
		scr.open_page(PAGES[_i], false)
		if _i >= 1:
			var ps: Node = scr._body
			while not (ps is ScrollContainer):
				ps = ps.get_parent()
			ps.scroll_vertical = 330 * _i
		var toc: Control = scr._toc
		for b in toc.get_children():
			if b is Button and (b as Button).text == "基础属性":
				var sc := toc.get_parent() as ScrollContainer
				sc.scroll_vertical = int(b.position.y) - 200
	_wait = 15
	return false
func _find(n: Node):
	if n.has_method("open_page") and n.has_method("go_previous"):
		return n
	for c in n.get_children():
		var r = _find(c)
		if r != null:
			return r
	return null
