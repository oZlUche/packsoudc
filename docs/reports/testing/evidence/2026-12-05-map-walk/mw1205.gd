extends SceneTree
## 作者 2026-12-05：地图棋子沿画出的路线走、放慢。统计各图一步的路长 / 时长，并在真游戏里截一步走到一半的几帧。参数 <outdir>
const Support := preload("res://tests/run/flow_support.gd")
const TAG := "MW1205"
var out := ""
var _game: Node
var _flow: GameFlow
var _f := 0
var _st := 0
var _view: MapView
var _from := -1
var _to := -1
var _pan0 := Vector2.ZERO


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = true
	_stats()
	var c := TestSupport.load_content("free_mode", ["loadouts"])
	var p := Support.paths("mw1205")
	Support.cleanup("mw1205")
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	_game.save_path = p["run"]
	_game.meta_path = p["meta"]
	_game.settings_path = p["settings"]
	root.add_child(_game)
	current_scene = _game
	_c = c


var _c: TestSupport.Content


func _begin() -> void:
	_flow = _game.flow
	_flow.settings.ui_fades = true
	Support.pass_tutorials(_flow)
	var kit: LoadoutDef = _c.loadouts[0]
	for l in _c.loadouts:
		if l.id == &"standard": kit = l
	_flow.begin(_c.chapter, kit, 7, [] as Array[int], null)


## 各章节、几个种子：每条可走的边沿画出的线有多长、走一步要几秒
func _stats() -> void:
	for ch in ["free_mode", "slice_ruins", "clockwork_hourglass"]:
		var c := TestSupport.load_content(ch, ["loadouts"])
		var lens: Array[float] = []
		var view := MapView.new()
		view.size = Vector2(1920, 1080)
		for seed_ in [3, 7, 11, 19]:
			var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets)
			if s == null: continue
			view.graph = s.map
			var pos := view.positions()
			var rect := view.canvas_rect()
			for e in s.map.edges:
				if e.is_portal() or not pos.has(e.from_id) or not pos.has(e.to_id): continue
				var pts := view.trail_step_points(e.from_id, e.to_id, pos, rect)
				var l := 0.0
				for i in range(1, pts.size()): l += pts[i - 1].distance_to(pts[i])
				lens.append(l)
		view.free()
		if lens.is_empty(): print("%s %s 没有边" % [TAG, ch]); continue
		lens.sort()
		var q := func(k: float) -> float: return lens[int(k * (lens.size() - 1))]
		print("%s %s 边 %d 条 · 路长 最短 %.0f / 四分之一 %.0f / 中位 %.0f / 四分之三 %.0f / 最长 %.0f 画布像素 · 时长 %.2f / %.2f / %.2f / %.2f / %.2f 秒" % [TAG, ch, lens.size(),
			q.call(0.0), q.call(0.25), q.call(0.5), q.call(0.75), q.call(1.0),
			MapView.walk_sec(q.call(0.0)), MapView.walk_sec(q.call(0.25)), MapView.walk_sec(q.call(0.5)), MapView.walk_sec(q.call(0.75)), MapView.walk_sec(q.call(1.0))])


func shot(n: String) -> void:
	var img := root.get_texture().get_image()
	if img != null and out != "": img.save_png("%s/%s_%s.png" % [out, TAG.to_lower(), n])


func _process(_d: float) -> bool:
	_f += 1
	match _st:
		0:
			if _f == 2: _begin()
			if _f < 30: return false
			var map = _game.base()
			_view = map._view
			var run: RunState = _flow.run
			map.pick_spawn(run.map.entry_ids[0])
			_st = 1
			_f = 0
		1:
			if _f < 30: return false
			var ms = _game.base()
			if ms.level_pick_open():
				ms.level_pick_panel().choose(0); _f = 0; return false
			if ms._coach != null:
				ms._coach.queue_free(); ms._coach = null; _f = 0; return false
			var run: RunState = _flow.run
			_from = run.travel.current_id
			# 挑一条最弯 / 最长的路走：路口里的边优先
			var pos := _view.positions()
			var best := -1
			var best_score := -1.0
			for n in run.travel.available_moves():
				var pts := _view.trail_step_points(_from, n, pos, _view.canvas_rect())
				var score := float(pts.size()) * 1000.0 + pts[0].distance_to(pts[pts.size() - 1])
				if score > best_score: best_score = score; best = n
			_to = best
			print("%s 从 %d 走到 %d，路线 %d 个折点" % [TAG, _from, _to, _view.trail_step_points(_from, _to, pos, _view.canvas_rect()).size()])
			shot("0_before")
			_pan0 = _view.pan
			_game.base().step(_to)
			_st = 2
			_f = 0
		2:
			# 冻住时钟、逐格摆在 1/4、1/2、3/4 处截
			if not _view.hopping():
				print("%s 没在走（动画关着？）" % TAG); quit(1); return true
			_view.stop_follow()     # 截图：镜头钉在出发时的位置，几帧好对齐比较（游戏里镜头会跟着人走）
			_view.pan = _pan0
			var total: float = _view._hop_total()
			print("%s 这一步 %.2f 秒" % [TAG, total])
			_st = 3
			_f = 0
		3, 4, 5, 6:
			var k: float = [0.25, 0.5, 0.75, 0.9][_st - 3]
			if _view.hopping(): _view._hop["t"] = _view._hop_total() * k
			_view.queue_redraw()
			_f += 0
			if _f < 3: return false
			shot("%d_%d" % [_st - 2, int(k * 100)])
			_st += 1
			_f = 0
			if _st == 7:
				quit(0)
				return true
	return false
