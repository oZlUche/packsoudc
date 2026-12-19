extends RefCounted
## MOD-553：连走被打断之后剩余路段与旧计时器回调。真实游戏场景（自由模式、标准行装、种子 7），
## 取一条 4 步的最短通路、只把路上的点标成走过 —— 连走只有这一条路。这里用「手动触发」代替计时器到期（直接调原回调 _walk_next）；
## 真实计时（等旧计时器到期再核）在工具 tools/mod_553_walk_interruption.gd 里跑。

const K := preload("res://core/run/mod_553/mod553_keys.gd")
const L := preload("res://core/run/mod_553/mod553_log.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"


## 开一局，返回 {game, flow, map, run, start, chain}；chain = 4 步最短通路（不含脚下）
static func setup(root: Window, prefix: String, animate: bool) -> Dictionary:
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
	return {"game": game, "flow": flow, "map": map, "run": run, "start": start, "chain": chain, "prefix": prefix, "keep_fades": keep_fades}


static func teardown(env: Dictionary, l: Mod553Log) -> void:
	l.unbind()
	GameDirector.fades_allowed = env.keep_fades
	env.game.queue_free()
	Support.cleanup(env.prefix)


static func _q(env: Dictionary) -> Array:
	return Array(env.map._walk)


static func _mark(env: Dictionary, l: Mod553Log, label: String) -> Dictionary:
	return l.mark(label, _q(env), env.map.walking())


static func frame_keys(t: TestCase, root: Window) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 3}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var env := setup(root, "mod553k", false)
	var n0: int = env.run.travel.moved.get_connections().size()
	var l := L.watch(env.run.travel, {K.KEY: false})
	t.eq(env.run.travel.moved.get_connections().size(), n0, "关：不接信号")
	env.map.walk_to(env.chain[-1])
	t.eq([env.run.travel.current_id, l.rows], [env.chain[-1], []], "关：照常走到，不出明细")
	teardown(env, l)


static func frame_no_anim(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod553a", false)
	t.eq(env.chain.size(), 4, "找到 4 步通路")
	var l := L.watch(env.run.travel)
	var c0: int = env.run.travel.clock.total
	t.eq(Array(env.map.walk_path(env.chain[-1])), env.chain, "连走只有这一条路")
	t.check(env.map.walk_to(env.chain[-1]), "动身")
	var m := _mark(env, l, "after_walk_to")
	t.eq([m.at, m.queue, m.walking, m.moves], [env.chain[-1], [], false, 4], "无动画：一口气走完 4 步")
	t.eq(m.clock - c0, l.rows.filter(func(r): return r.ev == "moved").reduce(func(a, r): return a + int(r.cost), 0), "实扣 = 每步扣的和")
	teardown(env, l)


static func frame_stop_then_old_timer(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod553b", true)
	var l := L.watch(env.run.travel)
	var ch: Array = env.chain
	env.map.walk_to(ch[-1])
	var m1 := _mark(env, l, "after_walk_to")
	t.eq([m1.at, m1.queue, m1.walking], [ch[0], ch.slice(1), true], "有动画：先走第一步，其余排队等计时器")
	env.map._walk_next()
	var m2 := _mark(env, l, "manual_timer_1")
	t.eq([m2.at, m2.queue], [ch[1], ch.slice(2)], "手动触发一次回调：走第二步")
	t.check(env.map.stop_walk(), "主动停走")
	var m3 := _mark(env, l, "stopped")
	t.eq([m3.at, m3.queue, m3.walking], [ch[1], [], false], "停在已走到的点，队列清空")
	env.map._walk_next()
	var m4 := _mark(env, l, "old_timer_fires")
	t.eq([m4.at, m4.moves, m4.clock], [ch[1], 2, m3.clock], "旧回调到期：队列空，不再动、不扣费")
	teardown(env, l)


static func frame_stop_and_retarget(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod553c", true)
	var l := L.watch(env.run.travel)
	var ch: Array = env.chain
	env.map.walk_to(ch[-1])
	t.check(env.map.stop_walk(), "第一步后主动停走")
	t.check(env.map.walk_to(ch[-1]), "立刻再点同一终点")
	var m1 := _mark(env, l, "retarget")
	t.eq([m1.at, m1.queue], [ch[1], ch.slice(2)], "新的连走马上走一步（第二步），剩下的排新计时器")
	env.map._walk_next()
	var m2 := _mark(env, l, "old_timer_fires")
	t.eq([m2.at, m2.queue, m2.moves], [ch[2], ch.slice(3), 3], "旧计时器到期：照样推着新连走多走一步（第三步）")
	env.map._walk_next()
	var m3 := _mark(env, l, "new_timer_fires")
	t.eq([m3.at, m3.queue, m3.moves], [ch[3], [], 4], "新计时器到期：再走一步到终点 —— 两条回调链同时在推")
	teardown(env, l)


static func frame_overlays(t: TestCase, root: Window) -> void:
	for kind in ["pause", "bag", "click_other", "click_here"]:
		var env := setup(root, "mod553d" + kind, true)
		var l := L.watch(env.run.travel)
		var ch: Array = env.chain
		env.map.walk_to(ch[-1])
		match kind:
			"pause":
				env.map.toggle_pause()
			"bag":
				env.map.toggle_bag()
			"click_other":
				env.map._on_node_pressed(ch[-1], MOUSE_BUTTON_LEFT, false)
			"click_here":
				env.map._on_node_pressed(ch[0], MOUSE_BUTTON_LEFT, false)
		var m0 := _mark(env, l, kind)
		env.map._walk_next()
		var m1 := _mark(env, l, kind + "_timer")
		t.eq([m1.at, m1.queue, m1.walking, m1.moves], [ch[0], [], false, 1], kind + "：旧回调到期时不再走，队列清空（打开时队列 %s）" % str(m0.queue))
		match kind:
			"pause":
				env.map.toggle_pause()
			"bag":
				env.map.toggle_bag()
		env.map._walk_next()
		var m2 := _mark(env, l, kind + "_closed")
		t.eq([m2.at, m2.moves], [ch[0], 1], kind + "：关掉之后也不续走")
		teardown(env, l)


static func frame_refused(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod553e", true)
	var l := L.watch(env.run.travel)
	var ch: Array = env.chain
	env.map.walk_to(ch[-1])
	var e: MapEdge = env.run.map.edge_between(ch[1], ch[2])
	env.run.map.remove_edge(e)     # 注入：第三步的路断了
	env.map._walk_next()
	var m1 := _mark(env, l, "step2")
	t.eq([m1.at, m1.queue], [ch[1], ch.slice(2)], "第二步照走")
	env.map._walk_next()
	var m2 := _mark(env, l, "step3_refused")
	t.eq([m2.at, m2.queue, m2.walking, m2.clock], [ch[1], [], false, m1.clock], "第三步遭拒：停在原地、队列清空、不扣费")
	t.eq(l.rows.filter(func(r): return r.ev == "refused").map(func(r): return [r.to, r.code]), [[ch[2], "not_adjacent"]], "旅程发了一次拒绝")
	teardown(env, l)


static func frame_screen(t: TestCase, root: Window) -> void:
	var env := setup(root, "mod553f", true)
	var l := L.watch(env.run.travel)
	var ch: Array = env.chain
	env.map.walk_to(ch[-1])
	env.flow.show_settings()
	t.eq(env.flow.screen, GameFlow.Screen.SETTINGS, "切到设置屏")
	if is_instance_valid(env.map):
		env.map._walk_next()
	var m := _mark(env, l, "screen_timer") if is_instance_valid(env.map) else l.mark("screen_timer", [], false)
	t.eq([env.run.travel.current_id, m.moves], [ch[0], 1], "切屏后旧回调到期：不再走")
	teardown(env, l)
