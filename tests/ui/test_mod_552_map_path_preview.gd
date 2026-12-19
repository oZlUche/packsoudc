extends RefCounted
## MOD-552：地图预览与点击用的那条路，对照只穿走过的点的全部简单路径。
## 小图：原地图界面脚本（不进场景树、无弹窗）只读调 preview_path / walk_path；实图：真实游戏场景，悬停与点击都走原入口。

const K := preload("res://core/run/mod_552/mod552_keys.gd")
const P := preload("res://core/run/mod_552/mod552_paths.gd")
const SCREEN := "res://ui/game/map_screen.gd"
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod552"


## 小图：nodes = {id: visited}，edges = [a, b, 路费, 单向?]；人站在 at
static func hand(nodes: Dictionary, edges: Array, at: int, mult := 1, free_every := 0) -> RunState:
	var g := MapGraph.new()
	for id in nodes:
		var n := MapNode.new()
		n.id = int(id)
		n.type = &"event"
		n.state = MapNode.State.VISITED if bool(nodes[id]) else MapNode.State.UNVISITED
		g.add_node(n)
	for e in edges:
		var me := g.connect_nodes(int(e[0]), int(e[1]), &"", int(e[2]))
		if e.size() > 3 and bool(e[3]):
			me.directed = true
	var s := RunState.new()
	s.map = g
	s.travel = MapTravel.new(g, ActionClock.new(), at)
	s.travel.history = [at] as Array[int]
	s.travel.arrivals = {at: true}
	s.travel.action_cost_mult = mult
	s.travel.free_step_every = free_every
	s.phase = RunState.Phase.ON_MAP
	return s


static func cases() -> Dictionary:
	return {
		"pricey_neighbor": [{1: true, 2: false, 3: true}, [[1, 2, 3], [1, 3, 1], [3, 2, 1]], 1, 2],
		"zero_cost": [{1: true, 3: true, 4: true, 5: false, 6: true}, [[1, 3, 0], [3, 4, 0], [4, 5, 0], [1, 6, 1], [6, 5, 1]], 1, 5],
		"same_price": [{1: true, 3: true, 4: true, 5: false}, [[1, 4, 1], [1, 3, 1], [3, 5, 1], [4, 5, 1]], 1, 5],
		"oneway_back": [{1: true, 2: true, 3: true}, [[1, 2, 1, true], [2, 3, 1], [3, 1, 1]], 2, 1],
		"unvisited_mid": [{1: true, 3: false, 5: false}, [[1, 3, 1], [3, 5, 1]], 1, 5],
		"unreachable": [{1: true, 2: true, 9: false}, [[1, 2, 1]], 1, 9],
		"here": [{1: true, 2: true}, [[1, 2, 1]], 1, 1],
		"heavy_free": [{1: true, 2: true, 3: true, 4: false}, [[1, 2, 1], [2, 4, 1], [1, 3, 1], [3, 4, 2]], 1, 4, 2, 1],
	}


## 一个小图情形：原界面算路 + 独立枚举 + 副本实走；返回对照与「预览不扣费」
static func probe(name: String, raw: Variant = {}) -> Dictionary:
	var c: Array = cases()[name]
	var s := hand(c[0], c[1], c[2], c[4] if c.size() > 4 else 1, c[5] if c.size() > 5 else 0)
	var screen: Control = load(SCREEN).new()
	screen._run = s
	var before := var_to_str(s.travel.to_dict())
	var preview: Array = Array(screen.preview_path(int(c[3])))
	var walk: Array = Array(screen.walk_path(int(c[3])))
	var untouched := var_to_str(s.travel.to_dict()) == before
	screen.free()
	var cmp := P.compare(s.map, P.params(s.travel), int(c[3]), preview, raw)
	cmp.walk_path = walk
	cmp.untouched = untouched
	if cmp.own == "on" and not preview.is_empty():
		cmp.real = P.walk_copy(s.map, s.travel, preview)
		var best: Array = cmp.actual_best
		cmp.real_best = P.walk_copy(s.map, s.travel, best[0]) if not best.is_empty() else {}
	cmp.after_copy = var_to_str(s.travel.to_dict()) == before
	return cmp


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var off := probe("pricey_neighbor", {K.KEY: false})
	t.eq([off.own, off.untouched], ["off", true], "关：不出明细，原界面照常、不动账")


static func run_hand(t: TestCase) -> void:
	var r := probe("pricey_neighbor")
	t.eq([r.host, r.actual_best, r.extra_actual, r.direct_first], [[2], [[3, 2]], 1, true], "相邻贵边：预览走隔壁 3 点，绕行只要 2 点（直达优先）")
	t.eq(r.walk_path, [3, 2], "连走寻路本身会选便宜的绕行")
	t.eq([r.real.total, r.real.first.to], [3, 2], "副本实走：第一步就是隔壁，实扣 3")
	r = probe("zero_cost")
	t.eq([r.host, r.ui_best, r.actual_best, r.extra_actual], [[6, 5], [[6, 5]], [[3, 4, 5]], 2], "零费边：路费按至少 1 算，选了实扣 2 的路；全零费那条实扣 0")
	t.eq(r.real_best.total, 0, "副本实走全零费路线：0 点")
	r = probe("same_price")
	t.eq(r.ui_best, [[3, 5], [4, 5]], "同价异序：两条都最短，并列")
	t.check(r.host_in_ui_best, "原界面挑的是并列中的一条 %s" % str(r.host))
	r = probe("oneway_back")
	t.eq([r.host, r.rows.size()], [[3, 1], 1], "单向回程：2 → 1 不能逆走，只有经 3 的一条")
	r = probe("unvisited_mid")
	t.eq([r.host, r.why], [[], "none"], "未访中转：中间点没走过，不连走")
	r = probe("unreachable")
	t.eq([r.host, r.why], [[], "none"], "不可达")
	r = probe("here")
	t.eq([r.host, r.why], [[], "here"], "原地：不预览")
	r = probe("heavy_free")
	t.eq([r.rows.map(func(x): return [x.path, x.ui, x.actual])], [[[[2, 4], 2, 2], [[3, 4], 3, 2]]], "负重 2 倍 + 每付 1 步免 1 步：路费 2 对 3，实扣却都是 2（第二步免费）")
	t.eq([r.host, r.real.spent], [[2, 4], [2, 0]], "副本实走：第一步扣 2，第二步免费")
	for name in cases():
		var x := probe(name)
		t.check(x.untouched and x.after_copy, name + "：预览与副本实走都不动原旅程")


static func frame_real(t: TestCase, root: Window) -> void:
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
	var a: int = run.travel.available_moves()[0]
	var b := -1
	for n2 in MapNavigator.available_moves(run.map, a):
		if n2 != start and not run.travel.available_moves().has(n2):
			b = n2
			break
	run.map.get_node(a).state = MapNode.State.VISITED
	var before := var_to_str(run.travel.to_dict())
	map._on_node_hovered(b)
	map._on_node_hovered(a)
	t.eq(var_to_str(run.travel.to_dict()), before, "实图：悬停两种点都不扣费、不动账")
	var cmp := P.compare(run.map, P.params(run.travel), b, Array(map.preview_path(b)))
	t.eq([cmp.host, cmp.host_in_ui_best], [[a, b], true], "实图：两步远的点按走过的中间点连走，是路费最短之一")
	var bill: Dictionary = ActionPreview.of(run, map.preview_path(b))
	var c0 := run.travel.clock.total
	map._on_node_pressed(b, MOUSE_BUTTON_LEFT, false)
	t.check(run.travel.current_id != start, "点击后动身")
	t.check(run.travel.history.size() >= 2 and run.travel.history[1] == a, "点击后第一步 = 预览路径的第一个点 %d" % a)
	t.check(run.travel.clock.total - c0 >= 0 and not bill.is_empty(), "点击才扣费（预览账 %s，实扣 %d）" % [str(bill.get(ActionPreview.COUNTDOWN, "")), run.travel.clock.total - c0])
	game.queue_free()
	await root.get_tree().process_frame
	Support.cleanup(PREFIX)
