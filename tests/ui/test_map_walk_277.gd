## 277 第 3 条（作者选 B）：点不相邻的点 = 沿走过的点连走过去，终点可以是新点；每步照常走，弹出事就停
extends RefCounted

const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "walk277"


static func frame_walk_through_visited(t: TestCase, root: Window) -> void:
	t.begin("277 · 连走：中间只穿走过的点，终点可以是新点；隔壁照常一步；走完扣步数")
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, kit, 7, [] as Array[int], null)
	var map = game.base()
	var run: RunState = flow.run
	map.pick_spawn(run.map.entry_ids[0])
	var start: int = run.travel.current_id
	# 找一条 start → a → b（b 不挨着 start）的路
	var a := -1
	var b := -1
	for n1 in MapNavigator.available_moves(run.map, start):
		for n2 in MapNavigator.available_moves(run.map, n1):
			if n2 != start and not MapNavigator.available_moves(run.map, start).has(n2):
				a = n1
				b = n2
				break
		if b >= 0:
			break
	t.check(b >= 0, "找到两步远的点")
	if b < 0:
		game.queue_free()
		Support.cleanup(PREFIX)
		return
	t.eq(map.walk_path(a), [] as Array[int], "隔壁：不连走（照常一步）")
	t.eq(map.walk_path(b), [] as Array[int], "中间那点没走过：不连走")
	run.map.get_node(a).state = MapNode.State.VISITED
	var path: Array[int] = map.walk_path(b)
	t.eq(path, [a, b] as Array[int], "中间走过了：两步，终点是新点")
	# 作者 11-30：悬停这样的点 = 整条连走路线加粗描边；隔壁不画
	var view: MapView = map._view
	t.eq(map.hover_trail(a), [] as Array[int], "悬停隔壁：不画连走路线")
	view._hover_id = b
	map._on_node_hovered(b)
	t.eq(view.hover_trail, [start, a, b] as Array[int], "悬停两步远的点：路线是 脚下 → 中间 → 终点")
	t.check(view.trail_shown(), "这一帧画出来")
	view.queue_redraw()
	view._hover_id = a
	t.check(not view.trail_shown(), "鼠标移开（悬停的不是终点）就不画")
	view._hover_id = b
	map._on_node_hovered(-1)
	t.eq(view.hover_trail, [] as Array[int], "离开点：路线清掉")
	# 作者 12-03：加粗路线沿地图上真正画出来的线走 —— 路口里的边拐过中心小点，不是两点直线
	var rect := view.canvas_rect()
	var pos := view._layout.positions(run.map, rect)
	var junctions: Dictionary = view._junctions()
	var bent := 0
	var straight_ok := true
	for clique in (junctions["quads"] as Array) + (junctions["tris"] as Array):
		var center := Vector2.ZERO
		for id in clique:
			center += pos[int(id)]
		center /= float((clique as Array).size())
		for i in (clique as Array).size():
			for k in range(i + 1, (clique as Array).size()):
				var u := int(clique[i])
				var w := int(clique[k])
				if MapNavigator.edge_for_step(run.map, u, w) == null:
					continue
				var pts := view.trail_step_points(u, w, pos, rect)
				if pts.size() == 3 and pts[1].is_equal_approx(center):
					bent += 1
				else:
					straight_ok = false
	for e in run.map.edges:
		if e.is_portal() or (junctions["edge_keys"] as Dictionary).has(MapJunctions.edge_key(e.from_id, e.to_id)):
			continue
		if MapNavigator.edge_for_step(run.map, e.from_id, e.to_id) != e:
			continue
		var want := view._layout.edge_points(run.map, e, pos[e.from_id], pos[e.to_id], rect)
		if view.trail_step_points(e.from_id, e.to_id, pos, rect) != want:
			straight_ok = false
	t.check(not (junctions["tris"] as Array).is_empty() or not (junctions["quads"] as Array).is_empty(), "这张图有路口（不然下面一条测不到）")
	t.check(bent > 0 and straight_ok, "路线每一步和地图上画的线同形：路口里的边拐过中心小点（%d 条），其余和布局的连线一致" % bent)
	# 作者 12-05：走一步的棋子也沿这条线走 —— 路口里的边走到一半处正好路过中心小点
	var bend_hit := false
	for clique in (junctions["quads"] as Array) + (junctions["tris"] as Array):
		if bend_hit:
			break
		var u := int(clique[0])
		var w := int(clique[1])
		if MapNavigator.edge_for_step(run.map, u, w) == null:
			continue
		var vp := view.positions()
		var route := view.trail_step_points(u, w, vp, rect)
		if route.size() != 3:
			continue
		var keep := view.current_id
		var keep_anim := view.animate_moves
		view.animate_moves = true
		view.current_id = w
		view.hop_from(u)
		var l1 := route[0].distance_to(route[1])
		view._hop["t"] = view._hop_total() * l1 / (l1 + route[1].distance_to(route[2]))
		t.check(view._hop_canvas().distance_to(route[1]) < 0.5, "走路口里的边：棋子路过中心小点（不是两点直线）")
		view._hop = {}
		view.current_id = keep
		view.animate_moves = keep_anim
		bend_hit = true
	t.check(bend_hit, "测到了一条路口里的边")
	var clock := run.travel.clock.total
	t.check(map.walk_to(b), "动身了")
	t.check(run.travel.current_id == b or flow.screen != GameFlow.Screen.MAP, "走到了，或路上弹出事停下")
	t.check(run.travel.clock.total > clock, "步数照扣")
	t.check(not map.walking(), "走完不再连走")
	game.queue_free()
	Support.cleanup(PREFIX)


static func frame_stop_drops_old_timer(t: TestCase, root: Window) -> void:
	t.begin("MOD-553 · 连走停下马上再走：上一次留下的计时不替新路线催步")
	var c := GF._content()
	var p := Support.paths(PREFIX + "b")
	Support.cleanup(PREFIX + "b")
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, GF._loadout(c, &"standard"), 7, [] as Array[int], null)
	var map = game.base()
	var run: RunState = flow.run
	map.pick_spawn(run.map.entry_ids[0])
	map._walk.assign([1, 2])     # 正走着：还剩两步，计时已经约好
	var old: int = map._walk_no
	t.check(map.stop_walk(), "停下")
	var far := -1
	for id in run.map.node_ids():
		run.map.get_node(id).state = MapNode.State.VISITED
	for id in run.map.node_ids():
		if map.walk_path(id).size() >= 3:
			far = id
			break
	var fades := GameDirector.fades_allowed     # 测试里平时关着；连走的计时只在开着动画时才有
	GameDirector.fades_allowed = true
	flow.settings.ui_fades = true
	t.check(far >= 0 and map.walk_to(far), "马上去别处")
	if map.walking():
		var at := run.travel.current_id
		map._walk_on(old)
		t.eq(run.travel.current_id, at, "旧计时到点：不多走一步")
		map._walk_on(map._walk_no)
		t.check(run.travel.current_id != at, "自己的计时照常走下一步")
	else:
		t.check(false, "动画开着，应当还在路上")
	GameDirector.fades_allowed = fades
	game.queue_free()
	Support.cleanup(PREFIX + "b")


static func frame_pick_before_event(t: TestCase, root: Window) -> void:
	t.begin("MOD-576 · 关掉动画，走到一个点同时升级：先选牌，这个点的界面等选完或收起")
	var c := GF._content()
	var p := Support.paths(PREFIX + "c")
	Support.cleanup(PREFIX + "c")
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, GF._loadout(c, &"standard"), 7, [] as Array[int], null)
	var map = game.base()
	map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	var lv := LevelModule.of(flow.run)
	map._arrive_pending = lv.pending()     # 这一步动身前
	lv.gain(float(lv.progress().y) / lv.mult() + 0.5, &"test")
	map._maybe_level_pick()     # 没有动画：走到的那一刻就弹
	t.check(map.level_pick_open(), "选牌弹出来")
	game._on_screen_changed(GameFlow.Screen.EVENT, {})
	t.eq(game.held_screen().size(), 2, "事件先等着，不盖在选牌上")
	game._held_screen = []     # 不真开这一屏
	map.close_level_pick()
	t.check(not map.arrival_busy(), "收起后不再拦")
	game.queue_free()
	Support.cleanup(PREFIX + "c")
