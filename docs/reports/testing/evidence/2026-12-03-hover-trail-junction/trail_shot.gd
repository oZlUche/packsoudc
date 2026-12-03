extends SceneTree
## 作者 12-03：加粗路线要沿地图上真正画出来的线走 —— 挑一条穿过路口（中心小点）的连走路线来拍。参数 <outdir>
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://docs/reports/testing/evidence/2026-12-03-hover-trail-junction/trail_shot.gd -- <outdir>
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "trailshot2"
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
	_map.pick_spawn(flow.run.map.entry_ids[0])


func _process(_d: float) -> bool:
	_f += 1
	if _f == 1:
		_setup()
	if _f == 8:
		_stage()
	if _f == 40:
		root.get_texture().get_image().save_png(out + "/hover_trail.png")
		Support.cleanup(PREFIX)
		return true
	return false


## 从脚下往外找一条三步远的链（至少一步是路口里的边），前两点记成走过，悬停第三点
func _stage() -> void:
	for o in root.get_children():
		_hide_overlays(o)
	var run: RunState = _game.flow.run
	var start: int = run.travel.current_id
	var chain: Array[int] = []
	for n1 in MapNavigator.available_moves(run.map, start):
		for n2 in MapNavigator.available_moves(run.map, n1):
			if n2 == start:
				continue
			for n3 in MapNavigator.available_moves(run.map, n2):
				if n3 != n1 and n3 != start and not MapNavigator.available_moves(run.map, start).has(n3) and not MapNavigator.available_moves(run.map, n1).has(n3) and _bends([start, n1, n2, n3]):
					chain = [n1, n2, n3] as Array[int]
					break
			if not chain.is_empty():
				break
		if not chain.is_empty():
			break
	if chain.is_empty():
		return
	run.map.get_node(chain[0]).state = MapNode.State.VISITED
	run.map.get_node(chain[1]).state = MapNode.State.VISITED
	var view: MapView = _map._view
	view.focus(chain[1])
	view._hover_id = chain[2]
	_map._on_node_hovered(chain[2])
	if _map._tip != null:
		_map._tip.hide_tip()     # 浮窗会挡住路口中心，拍照时收起


func _bends(ids: Array) -> bool:
	var keys: Dictionary = (_map._view as MapView)._junctions()["edge_keys"]
	for i in range(1, ids.size()):
		if keys.has(MapJunctions.edge_key(int(ids[i - 1]), int(ids[i]))):
			return true
	return false


func _hide_overlays(n: Node) -> void:
	if n.name.begins_with("LevelPick") or n is CoachOverlay:
		(n as CanvasItem).visible = false
	for c in n.get_children():
		_hide_overlays(c)
