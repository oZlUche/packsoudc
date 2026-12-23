extends RefCounted
## MOD-561：停走再点的鼠标输入与落地时序。真实游戏场景（自由模式、标准行装、种子 7），开局选牌选掉、地图讲解记成看过，
## 取一条 4 步最短通路、只把路上的点标成走过。所有点击都由视口投递鼠标按下 / 松开（Window.push_input），
## 走原 MapView._gui_input → press → node_pressed / right_pressed → MapScreen。测试帧不等帧：动画开时只看「点下去那一刻」的状态，
## 不调 stop_walk / walk_to / 计时回调；真实计时、镜头跟随在工具 tools/mod_561_walk_pointer.gd 里跑。

const K := preload("res://core/run/mod_561/mod561_keys.gd")
const L := preload("res://core/run/mod_561/mod561_log.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const WIN := Vector2i(1600, 1000)


## 开一局，返回 {game, flow, map, view, run, start, chain, log}；chain = 4 步最短通路（不含脚下）
static func setup(root: Window, prefix: String, animate: bool, raw := {}) -> Dictionary:
	var keep_size := root.size
	root.size = WIN
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = animate
	var keep_fades := GameDirector.fades_allowed
	GameDirector.fades_allowed = animate
	Support.pass_tutorials(flow)
	flow.begin(c.chapter, kit, 7, [] as Array[int], null)
	var map = game.base()
	var run: RunState = flow.run
	map.pick_spawn(run.map.entry_ids[0])
	Support.skip_opening_pick(map, run)     # 开局质变选牌选掉
	var mc := String(run.chapter.coach_for(&"map"))
	if mc != "" and not flow.meta.coach_seen.has(mc):
		flow.meta.coach_seen.append(mc)     # 地图讲解记成看过（否则下一帧盖在地图上接住鼠标）
	flush(game)
	var start: int = run.travel.current_id
	var prev := {start: -1}
	var queue: Array = [start]
	var far := -1
	while not queue.is_empty() and far < 0:
		var at: int = queue.pop_front()
		for nb in MapNavigator.available_moves(run.map, at):
			if prev.has(nb):
				continue
			prev[nb] = at
			queue.append(nb)
			var d := 0
			var x: int = nb
			while x != start:
				x = int(prev[x])
				d += 1
			if d == 4:
				far = nb
				break
	var chain: Array = []
	var x2 := far
	while x2 != start and x2 >= 0:
		chain.push_front(x2)
		x2 = int(prev[x2])
	for id in chain:
		run.map.get_node(id).state = MapNode.State.VISITED
	var view = map._view
	# 镜头摆一下：起点与整条通路的中心放到安全区中间（顶栏底下点不着）
	var pos: Dictionary = view.positions()
	var mid := Vector2.ZERO
	for id in [start] + chain:
		mid += view.to_screen(pos[id])
	mid /= float(chain.size() + 1)
	view.stop_follow()
	view.pan += view.safe_rect().get_center() - mid
	view.zoom_at(view.safe_rect().get_center(), 0.7)     # 缩小一点：整条通路都落在镜头中间那块，走路时镜头不跟（跟随单独一例）
	var l := L.watch(run.travel, raw)
	if l.on:
		var lw: WeakRef = weakref(l)
		var tw: WeakRef = weakref(run.travel)
		view.settled.connect(func():
			var lr = lw.get_ref()
			var trv = tw.get_ref()
			if lr != null and trv != null:
				lr.settled(trv.current_id))
	return {"game": game, "flow": flow, "map": map, "view": view, "run": run, "start": start, "chain": chain,
		"prefix": prefix, "keep_fades": keep_fades, "keep_size": keep_size, "root": root, "log": l}


static func teardown(env: Dictionary) -> void:
	(env.log as Mod561Log).unbind()
	GameDirector.fades_allowed = env.keep_fades
	env.game.queue_free()
	(env.root as Window).size = env.keep_size
	Support.cleanup(env.prefix)


## 关掉的遮罩 queue_free 要到帧末才走；测试帧不等帧，先清掉（否则它还盖在地图上接住鼠标）
static func flush(game: Node) -> void:
	for n in game.find_children("*", "", true, false):
		if is_instance_valid(n) and n.is_queued_for_deletion() and n.get_parent() != null:
			n.get_parent().remove_child(n)
			n.free()


## 节点 [param id] 此刻在窗口里的位置（按当前镜头）
static func screen_of(env: Dictionary, id: int) -> Vector2:
	var v = env.view
	return v.get_global_transform_with_canvas() * v.to_screen(v.positions()[id])


static func _local(env: Dictionary, at: Vector2) -> Vector2:
	return (env.view as Control).get_global_transform_with_canvas().affine_inverse() * at


static func _send(env: Dictionary, ev: InputEvent) -> void:
	(env.root as Window).push_input(ev)


static func _button(at: Vector2, index: MouseButton, pressed: bool) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = index
	ev.pressed = pressed
	ev.position = at
	ev.global_position = at
	return ev


## 左键按下（窗口坐标）；记一行 in_left_down（hit = 这一刻指着的点）
static func left_down(env: Dictionary, at: Vector2) -> void:
	var v = env.view
	env.log.input("left_down", at, v.node_at(v.to_canvas(_local(env, at))), v.pan)
	_send(env, _button(at, MOUSE_BUTTON_LEFT, true))


## 左键松开；先记宿主将要用的点（按「按下时的位置」以此刻镜头复算）、是否拖过、是否已被右键取消
static func left_up(env: Dictionary, at: Vector2) -> void:
	var v = env.view
	var press_hit: int = v.node_at(v.to_canvas(v._left_from)) if v._left_down else -1
	env.log.input("left_up", at, v.node_at(v.to_canvas(_local(env, at))), v.pan,
		{"press_hit": press_hit, "dragged": v._dragging, "cancelled": not v._left_down})
	_send(env, _button(at, MOUSE_BUTTON_LEFT, false))


static func move(env: Dictionary, at: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = at
	ev.global_position = at
	_send(env, ev)


static func right(env: Dictionary, at: Vector2) -> void:
	var v = env.view
	env.log.input("right", at, v.node_at(v.to_canvas(_local(env, at))), v.pan)
	_send(env, _button(at, MOUSE_BUTTON_RIGHT, true))
	_send(env, _button(at, MOUSE_BUTTON_RIGHT, false))


## 点一下节点 [param id]（按下、松开同一处）
static func click(env: Dictionary, id: int) -> void:
	var at := screen_of(env, id)
	left_down(env, at)
	left_up(env, at)


static func snap(env: Dictionary, label: String) -> Dictionary:
	return env.log.mark(label, Array(env.map._walk), env.map.walking())


static func frame_keys(t: TestCase, root: Window) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var env := setup(root, "mod561k", false, {K.KEY: false})
	click(env, env.chain[-1])
	t.eq([env.run.travel.current_id, env.log.rows, env.log.summary()], [env.chain[-1], [], {"own": "off", "why": "set"}], "关：照常走到，不出明细")
	teardown(env)


static func frame_plain_no_anim(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod561a", false)
	var c0: int = env.run.travel.clock.total
	click(env, env.chain[-1])
	var s: Dictionary = env.log.summary()
	t.eq([env.run.travel.current_id, s.moves, s.dup], [env.chain[-1], 4, 0], "动画关：视口点一下，一口气走完 4 步")
	t.eq(s.gestures, [{"kind": "click", "aimed": env.chain[-1], "landed": env.chain[-1], "ms": s.gestures[0].ms}], "手势：一次命中的点击")
	t.eq(s.spent, env.run.travel.clock.total - c0, "逐步实扣合计 = 时钟差")
	t.eq([env.log.rows.filter(func(r): return r.ev == "settled").size(), s.early], [0, -1], "动画关：不发站定，早到不判（-1）")
	teardown(env)


static func frame_drag_and_hold_right(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod561b", false)
	var at := screen_of(env, env.chain[-1])
	var pan0: Vector2 = env.view.pan
	left_down(env, at)
	move(env, at + Vector2(40, 0))
	left_up(env, at + Vector2(40, 0))
	t.eq([env.run.travel.current_id, env.log.moves()], [env.start, 0], "拖动：不走")
	t.check((env.view.pan as Vector2).distance_to(pan0) > 30.0, "拖动：镜头跟着手挪了")
	at = screen_of(env, env.chain[-1])
	var pan1: Vector2 = env.view.pan
	left_down(env, at)
	move(env, at + Vector2(50, 0))
	right(env, at + Vector2(50, 0))
	t.eq(env.view.pan, pan1, "按住左键再点右键：拖着的视角弹回")
	left_up(env, at + Vector2(50, 0))
	t.eq([env.run.travel.current_id, env.log.moves()], [env.start, 0], "按住左键再点右键：这一下不算")
	var kinds: Array = env.log.gestures().map(func(g): return g.kind)
	t.eq(kinds, ["drag", "right_hold", "cancelled"], "手势分开记：拖动 / 按住时右键 / 取消的松开")
	teardown(env)


static func frame_right_stop_and_reclick(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod561c", true)
	var ch: Array = env.chain
	click(env, ch[-1])
	snap(env, "after_click")
	t.eq([env.run.travel.current_id, Array(env.map._walk)], [ch[0], ch.slice(1)], "动画开：第一步立即走，余下 3 段排着")
	t.check(env.view.settling(), "第一步还在跳（没站定）")
	right(env, screen_of(env, ch[-1]))
	t.eq([env.map.walking(), env.run.travel.current_id], [false, ch[0]], "右键：停在第一步，队列清空")
	click(env, ch[-1])
	t.eq([env.run.travel.current_id, Array(env.map._walk)], [ch[1], ch.slice(2)], "停后重点同一终点：马上又走一步（第一步还没站定）")
	var st: Array = env.log.steps()
	t.eq(st.map(func(s): return s.after_settle), [true, false], "第二步到达时第一步没站定")
	teardown(env)
	env = setup(root, "mod561d", true)
	ch = env.chain
	click(env, ch[-1])
	right(env, screen_of(env, ch[-1]))
	click(env, ch[1])
	t.eq([env.run.travel.current_id, env.map.walking()], [ch[1], false], "停后点另一个（更近的）终点：直接走一步到，不再排队")
	teardown(env)


static func frame_second_click_while_walking(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod561e", true)
	var ch: Array = env.chain
	click(env, ch[-1])
	click(env, ch[-1])
	t.eq([env.map.walking(), env.run.travel.current_id, env.log.moves()], [false, ch[0], 1], "连走途中再左键点：只停，这一下不另走")
	click(env, ch[-1])
	t.eq([env.map.walking(), env.run.travel.current_id], [true, ch[1]], "第三下才重新起步（站定前就推进）")
	var g: Array = env.log.gestures().map(func(x): return x.kind)
	t.eq(g, ["click", "click", "click"], "三下都是命中的点击")
	teardown(env)


## 按下后镜头挪了（这里用宿主 follow_current(false) 让镜头立刻跟到人身上；工具里是走路时的真实跟随补间）：
## 松开时宿主按「按下时的屏幕位置」以新镜头复算节点
static func frame_pan_between_press_and_release(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod561f", false)
	var v = env.view
	var ch: Array = env.chain
	var target: int = ch[-1]
	v.pan += v.safe_rect().get_center() - v.to_screen(v.positions()[target])
	v.zoom_at(v.to_screen(v.positions()[target]), 3.5)     # 终点摆在镜头正中放大：人落到镜头边上，follow_current 会把镜头拉回人身上
	var at := screen_of(env, target)
	left_down(env, at)
	var moved: bool = v.follow_current(false)
	left_up(env, at)
	var g: Dictionary = env.log.gestures()[0]
	t.check(moved, "镜头确实跟了")
	t.eq([g.kind, g.aimed], ["miss", target], "按下指着终点，松开时按新镜头复算没落在终点上（落在 %d）" % g.landed)
	t.eq(env.run.travel.current_id, env.start if g.landed < 0 else env.run.travel.current_id, "落空则不走")
	teardown(env)
