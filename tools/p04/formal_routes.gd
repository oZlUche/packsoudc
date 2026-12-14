extends SceneTree
## P04-5 返修：用正式开局（tests/run/p04_formal.gd：真游戏场景 + 出发页，默认角色、正式生命）扫种子，找出生点旁边普通搜索点里
## 不遇敌就翻出带词条清单盾的路线。test_p04_formal_loop 里的 ROOM_ROUTE / EARTH_ROUTE 就是这样找到的。
## godot --headless --path . --script res://tools/p04/formal_routes.gd -- [起始种子] [结束种子] [earth]
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
var _faith: StringName = &""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[0]) if a.size() > 0 else 1
	var to := int(a[1]) if a.size() > 1 else 40
	if a.size() > 2 and a[2] == "earth":
		_faith = TempLayers.EARTH
	_scan.call_deferred(from, to)


func _game() -> Node:
	var g := Formal.game(root, "p04routes")
	if _faith != &"":
		Formal.open_temple(g.flow, _faith)
	return g


func _scan(from: int, to: int) -> void:
	for s in range(from, to + 1):
		var g := _game()
		var run := Formal.depart(g, s, &"", -1, _faith)
		var pairs := []
		if run != null:
			for e in run.map.entry_ids:
				for nid in run.map.neighbors(e):
					var n := run.map.get_node(nid)
					if n.type == &"search" and not ResourceNodes.is_resource(n):
						pairs.append([e, nid])
		g.free()
		for pair in pairs:
			var g2 := _game()
			var r2 := Formal.depart(g2, s, &"", -1, _faith)
			var flow: GameFlow = g2.flow
			flow.pick_spawn(int(pair[0]))
			flow.step_to(int(pair[1]))
			if r2.events.pending_event() != null and flow.choose_event(0):
				var ses := r2.events.current_search
				var k := 1
				while ses != null and ses.active and k <= 6:
					for raw in ses.last_new:
						if Loop._listed_shield(raw) and ses.encounter.is_empty():
							print("ROUTE seed %d entry %d node %d search %d %s %s" % [s, pair[0], pair[1], k, raw.def.id, JSON.stringify(ItemAffixes.of(raw).get("rolls", []))])
					if not ses.can_search():
						break
					ses.search()
					k += 1
			g2.free()
	Support.cleanup("p04routes")
	quit()
