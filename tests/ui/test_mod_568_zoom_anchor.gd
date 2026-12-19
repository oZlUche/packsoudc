## MOD-568：地图缩放锚点、边界和屏外回中（真实入口 = 地图视图的 _gui_input：滚轮、左键拖、点屏外小棋子；
## 视图尺寸、开关动画是测试布置）。预测用 [Mod568ZoomCheck] 的独立算式，界面只读
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Q := preload("res://core/run/mod_568/mod568_zoom_check.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_568"
const TOL := 0.05
const SIZES := {"宽屏": Vector2(1600, 900), "窄屏": Vector2(800, 1200), "大屏": Vector2(2560, 1440)}


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	Support.depart(setup)
	var map = game.base()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	return [game, flow, map]


static func _btn(view, at: Vector2, idx: MouseButton, pressed: bool = true) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = idx
	e.pressed = pressed
	e.position = at
	view._gui_input(e)


static func _move(view, at: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.relative = rel
	view._gui_input(e)


## 真滚轮一下，先预测再比
static func wheel(view, at: Vector2, up: bool, tag: String) -> Dictionary:
	var paper: Rect2 = view.paper()
	var safe: Rect2 = view.safe_rect()
	var want := Q.wheel(view.zoom, view.pan, at, 1.15 if up else 1.0 / 1.15, paper, safe, view.ZOOM_MIN, view.ZOOM_MAX)
	var node0: int = view.node_at(view.to_canvas(at))
	var z0: float = view.zoom
	_btn(view, at, MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN)
	var err_pan := (view.pan as Vector2).distance_to(want["pan"])
	var err_anchor := Q.anchor_error(want["anchor"], view.zoom, view.pan, at)
	var node1: int = view.node_at(view.to_canvas(at))
	var hits: Array = want["hits"]
	var diffs: Array[String] = []
	if absf(view.zoom - float(want["zoom"])) > 1e-4:
		diffs.append("缩放 %.4f，预测 %.4f" % [view.zoom, want["zoom"]])
	if err_pan > TOL:
		diffs.append("平移差 %.3f" % err_pan)
	if err_anchor > TOL and hits.is_empty():
		diffs.append("没碰边却丢了锚点 %.3f" % err_anchor)
	if node1 != node0 and hits.is_empty() and err_anchor > TOL:
		diffs.append("指针下的点 %d→%d（误选）" % [node0, node1])
	return {"tag": tag, "at": at, "z0": z0, "z1": view.zoom, "pan": view.pan, "ideal": want["ideal"], "err_pan": err_pan,
		"err_anchor": err_anchor, "hits": hits, "node0": node0, "node1": node1,
		"cause": "限位" if not hits.is_empty() and err_anchor > TOL else ("—" if err_anchor <= TOL else "误差"), "diffs": diffs}


## 不变量：缩放不低于纸的下限、平移已在中心线限位里
static func settled(view, tag: String) -> Dictionary:
	var zmin := Q.zoom_min(view.paper(), view.safe_rect(), view.ZOOM_MIN, view.ZOOM_MAX)
	var cl := Q.clamp_pan(view.pan, view.paper(), view.safe_rect(), view.zoom)
	var diffs: Array[String] = []
	if view.zoom < zmin - 1e-4:
		diffs.append("缩放 %.4f 低于下限 %.4f" % [view.zoom, zmin])
	if not (cl[1] as Array).is_empty():
		diffs.append("平移越过中心线：%s" % [cl[1]])
	return {"tag": tag, "z1": view.zoom, "zmin": zmin, "pan": view.pan, "size": view.size, "diffs": diffs}


## 把人拖出屏：沿人到中心的反向拖，碰边就换方向；返回是否拖出去了
static func drag_off(view, player: Vector2) -> bool:
	var dirs: Array[Vector2] = []
	var c: Vector2 = view.safe_rect().get_center()
	var away: Vector2 = view.to_screen(player) - c
	dirs.append(away.normalized() if away.length() > 1.0 else Vector2.RIGHT)
	dirs.append_array([Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP])
	for d in dirs:
		var from := c + Vector2(13, 17)
		_btn(view, from, MOUSE_BUTTON_LEFT, true)
		var to := from + d * (view.size as Vector2).length()
		_move(view, to, to - from)
		_btn(view, to, MOUSE_BUTTON_LEFT, false)
		if (view.offscreen_rect() as Rect2).has_area():
			return true
	return false


## 一种视图尺寸下的全套
static func by_size(view, name: String, s: Vector2) -> Dictionary:
	view.animate_moves = false
	view.size = s
	var out := {"name": name, "rows": [] as Array[Dictionary], "checks": [] as Array[Dictionary]}
	var rows: Array[Dictionary] = out["rows"]
	var checks: Array[Dictionary] = out["checks"]
	checks.append(settled(view, "%s 改尺寸后" % name))
	var safe: Rect2 = view.safe_rect()
	var corners := {"左上": safe.position + Vector2(4, 4), "右上": Vector2(safe.end.x - 4, safe.position.y + 4),
		"左下": Vector2(safe.position.x + 4, safe.end.y - 4), "右下": safe.end - Vector2(4, 4), "中心": safe.get_center()}
	for k in corners:
		rows.append(wheel(view, corners[k], true, "%s·%s 放大" % [name, k]))
		rows.append(wheel(view, corners[k], false, "%s·%s 缩小" % [name, k]))
	# 指针压在人身上缩放：指针下的点前后都是人
	var me: Vector2 = view.to_screen(view.positions()[view.current_id])
	if safe.has_point(me):
		rows.append(wheel(view, me, true, "%s·指着人放大" % name))
		me = view.to_screen(view.positions()[view.current_id])
		rows.append(wheel(view, me, false, "%s·指着人缩小" % name))
	# 限位：先把纸拖到右 / 下的中心线，再在远端缩小（理想平移会让纸边越过中心线 → 被夹住、锚点偏）
	for d in [Vector2.RIGHT, Vector2.DOWN]:
		var from := safe.get_center() + Vector2(13, 17)
		_btn(view, from, MOUSE_BUTTON_LEFT, true)
		var to: Vector2 = from + d * 5000.0
		_move(view, to, to - from)
		_btn(view, to, MOUSE_BUTTON_LEFT, false)
		var far := Vector2(safe.end.x - 4, safe.get_center().y) if d == Vector2.RIGHT else Vector2(safe.get_center().x, safe.end.y - 4)
		rows.append(wheel(view, far, false, "%s·%s 拖到限位后远端缩小" % [name, "右" if d == Vector2.RIGHT else "下"]))
	# 缩放极限：一直缩到底再放到顶
	var c: Vector2 = corners["右下"]
	for i in 25:
		var r := wheel(view, c, false, "%s·缩到底 %d" % [name, i])
		if i >= 22:
			rows.append(r)
	out["zmin_hit"] = view.zoom
	for i in 25:
		var r := wheel(view, corners["左上"], true, "%s·放到顶 %d" % [name, i])
		if i >= 22:
			rows.append(r)
	out["zmax_hit"] = view.zoom
	# 屏外棋子：拖出屏 → 点小棋子 → 回中
	var player: Vector2 = view.positions()[view.current_id]
	out["dragged_off"] = drag_off(view, player)
	if out["dragged_off"]:
		var want := Q.offscreen_point(view.to_screen(player), view.visible_rect(), view.safe_rect(), view.OFFSCREEN_INSET)
		var got: Vector2 = (view.offscreen_rect() as Rect2).get_center()
		out["off_err"] = got.distance_to(want)
		var land := Q.recenter(player, view.zoom, view.paper(), view.safe_rect())
		_btn(view, got, MOUSE_BUTTON_LEFT, true)
		out["recenter_err"] = (view.pan as Vector2).distance_to(land)
		out["recenter_at"] = view.to_screen(player)
		out["off_after"] = (view.offscreen_rect() as Rect2).has_area()
		# 用户中断回中：开动画、再拖出屏、点小棋子、马上滚轮
		view.animate_moves = true
		if drag_off(view, player):
			_btn(view, (view.offscreen_rect() as Rect2).get_center(), MOUSE_BUTTON_LEFT, true)
			out["tween_started"] = view.following()
			var w := wheel(view, safe.get_center(), true, "%s·回中途中滚轮" % name)
			out["interrupt_following"] = view.following()
			rows.append(w)
		view.animate_moves = false
	# 缩放中改尺寸：放大在角上再换一个尺寸
	rows.append(wheel(view, corners["右上"], true, "%s·改尺寸前放大" % name))
	view.size = s * Vector2(0.75, 1.1)
	checks.append(settled(view, "%s 缩放中改尺寸" % name))
	view.size = s
	checks.append(settled(view, "%s 改回尺寸" % name))
	return out


static func collect(root: Window) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var out := {"ok": flow.run != null and map != null and map.get("_view") != null, "sizes": []}
	if not out["ok"]:
		game.queue_free()
		return out
	var view = map._view
	var run: RunState = flow.run
	var pressed := [0]
	view.node_pressed.connect(func(_id: int, _b: int, _s: bool) -> void: pressed[0] += 1)
	var s0 := {"at": run.travel.current_id, "clock": run.travel.clock.total, "paid": run.travel.paid_steps}
	out["paper"] = view.paper()
	for name in SIZES:
		(out["sizes"] as Array).append(by_size(view, name, SIZES[name]))
	out["pressed"] = pressed[0]
	out["before"] = s0
	out["after"] = {"at": run.travel.current_id, "clock": run.travel.clock.total, "paid": run.travel.paid_steps}
	game.queue_free()
	Support.cleanup(PREFIX)
	return out


static func frame_zoom_anchor(t: TestCase, root: Window) -> void:
	t.begin("MOD-568 · 滚轮锚点、中心线限位、缩放极限、改尺寸、屏外小棋子回中与中断；人和行动点不动、不误发点击")
	var r := collect(root)
	t.check(bool(r["ok"]), "进了地图")
	if not bool(r["ok"]):
		return
	t.check((r["paper"] as Rect2).has_area(), "这张图有纸（限位才有意义）")
	for sz in r["sizes"]:
		for row in sz["rows"]:
			t.check((row["diffs"] as Array).is_empty(), "%s：%s" % [row["tag"], "；".join(row["diffs"])])
		for ck in sz["checks"]:
			t.check((ck["diffs"] as Array).is_empty(), "%s：%s" % [ck["tag"], "；".join(ck["diffs"])])
		var zmin := Q.zoom_min(r["paper"], Rect2(Vector2.ZERO, SIZES[sz["name"]]), 0.3, 3.0)
		t.check(float(sz["zmin_hit"]) >= 0.3 - 1e-4 and float(sz["zmin_hit"]) <= zmin + 1e-3, "%s：缩到底停在纸的下限（%.3f）" % [sz["name"], sz["zmin_hit"]])
		t.check(absf(float(sz["zmax_hit"]) - 3.0) < 1e-4, "%s：放到顶停在 3.0" % sz["name"])
		if bool(sz["dragged_off"]):
			t.check(float(sz["off_err"]) <= TOL, "%s：屏外小棋子位置对上（差 %.3f）" % [sz["name"], sz["off_err"]])
			t.check(float(sz["recenter_err"]) <= TOL, "%s：点小棋子回中落点对上（差 %.3f）" % [sz["name"], sz["recenter_err"]])
			t.check(not bool(sz["off_after"]), "%s：回中后小棋子收起" % sz["name"])
			if sz.has("tween_started"):
				t.check(bool(sz["tween_started"]), "%s：开动画时点小棋子开始平移" % sz["name"])
				t.check(not bool(sz["interrupt_following"]), "%s：途中滚轮，回中作罢" % sz["name"])
		else:
			t.uncovered("%s：限位挡住，人拖不出屏" % sz["name"])
	t.eq(int(r["pressed"]), 0, "整套操作没发出点击节点的信号")
	t.eq(r["after"], r["before"], "人的位置、时钟、已付步数都没变")


static func run_math(t: TestCase) -> void:
	t.begin("MOD-568 · 算式本身")
	var paper := Rect2(0, 0, 1000, 600)
	var safe := Rect2(0, 0, 800, 600)
	t.eq(Q.zoom_min(paper, safe, 0.3, 3.0), 0.8, "纸装进安全区：0.8")
	var w := Q.wheel(1.0, Vector2(-100, 0), Vector2(400, 300), 1.15, paper, safe, 0.3, 3.0)
	t.check(Q.anchor_error(w["anchor"], w["zoom"], w["ideal"], Vector2(400, 300)) < 1e-4, "理想平移锚点不动")
	var cl := Q.clamp_pan(Vector2(1000, 0), paper, safe, 1.0)
	t.eq([cl[0], cl[1]], [Vector2(400, 0), ["x-"]], "往右拖过头：纸左边夹在中心线")
	t.eq(Q.offscreen_point(Vector2(400, 300), Rect2(0, 0, 800, 600), safe, 24.0), Vector2.INF, "人在屏上：不指")
	t.eq(Q.offscreen_point(Vector2(2000, 300), Rect2(0, 0, 800, 600), safe, 24.0), Vector2(776, 300), "人在右边屏外：贴内缩右边")
