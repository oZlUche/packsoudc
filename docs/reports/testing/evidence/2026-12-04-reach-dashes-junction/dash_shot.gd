extends SceneTree
## 作者 12-04：可走的虚线要和地图上画出来的线重合 —— 路口里的边拐过中心小点。挑一个隔壁边在路口里的出生点来拍。参数 <outdir>
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://docs/reports/testing/evidence/2026-12-04-reach-dashes-junction/dash_shot.gd -- <outdir>
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "dashshot"
var out := ""
var _game: Node
var _map
var _f := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)


func _setup() -> void:
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	_game = load("res://ui/game/game.tscn").instantiate()
	_game.save_path = p["run"]
	_game.meta_path = p["meta"]
	_game.settings_path = p["settings"]
	root.add_child(_game)
	var flow: GameFlow = _game.flow
	flow.settings.ui_fades = false
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, kit, 7, [] as Array[int], null)
	_map = _game.base()
	var run: RunState = flow.run
	var keys: Dictionary = (_map._view as MapView)._junctions()["edge_keys"]
	var pick: int = run.map.entry_ids[0]
	for e in run.map.entry_ids:
		for n in MapNavigator.available_moves(run.map, e):
			if keys.has(MapJunctions.edge_key(e, n)):
				pick = e
	_map.pick_spawn(pick)


func _process(_d: float) -> bool:
	_f += 1
	if _f == 1:
		_setup()
	if _f == 8:
		for o in root.get_children():
			_hide_overlays(o)
		var view: MapView = _map._view
		view.focus(_game.flow.run.travel.current_id)
	if _f == 60:
		var img := root.get_texture().get_image()
		img.save_png(out + "/reach_dashes.png")
		var view: MapView = _map._view
		var c := view.to_screen(view._layout.positions(view.graph, view.canvas_rect())[view.current_id])
		var k := float(img.get_width()) / 1920.0
		var r := Rect2i(Vector2i((c * k - Vector2(320, 260)).floor()), Vector2i(640, 520))
		img.get_region(r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_png(out + "/reach_dashes_crop.png")
		Support.cleanup(PREFIX)
		return true
	return false


func _hide_overlays(n: Node) -> void:
	if n.name.begins_with("LevelPick") or n is CoachOverlay:
		(n as CanvasItem).visible = false
	for c in n.get_children():
		_hide_overlays(c)
