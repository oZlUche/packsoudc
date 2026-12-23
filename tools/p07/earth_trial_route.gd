extends SceneTree
## P07-1E 正式背包路线探查（隔离存档 `user://test_p07_1e_route_*`）：正式开局奉大地 → 打印 7×6 背包、包体覆盖、深度与分层；
## 再按种子扫出生点旁的普通搜索，记第一件进得了大地守护的盾是什么（只读探查，不改任何设置文件）。
##     godot --headless --path . --script res://tools/p07/earth_trial_route.gd -- [seed_from] [seed_to]
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_1e_route"
var _f := 0


func _process(_d: float) -> bool:
	_f += 1
	if _f != 3:
		return false
	var args := OS.get_cmdline_user_args()
	var a := int(args[0]) if args.size() > 0 else 1
	var b := int(args[1]) if args.size() > 1 else a
	for s in range(a, b + 1):
		var g := Formal.game(root, PREFIX)
		var flow: GameFlow = g.flow
		Formal.open_temple(flow, TempLayers.EARTH)
		var run := Formal.depart(g, s, &"", -1, TempLayers.EARTH)
		if run == null:
			print("SEED ", s, " depart failed")
			g.free()
			continue
		if s == a:
			_dump(run)
		var found := []
		for entry in run.map.entry_ids:
			for n in run.map.neighbors(entry):
				var node := run.map.get_node(n)
				if NodeEvents.effective_type(node) == &"search":
					found.append([entry, n])
		g.free()
		Support.cleanup(PREFIX)
		for pair in found:
			_scan(s, int(pair[0]), int(pair[1]))
	quit(0)
	return false


## 一条路线：出生点 → 旁边的普通搜索点，搜到不能搜为止，按顺序记翻出的清单内的盾
func _scan(s: int, entry: int, node: int) -> void:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	Formal.open_temple(flow, TempLayers.EARTH)
	var run := Formal.depart(g, s, &"", -1, TempLayers.EARTH)
	var got := []
	if run != null and flow.pick_spawn(entry) and flow.step_to(node) and flow.screen == GameFlow.Screen.EVENT and flow.choose_event(0):
		var session := run.events.current_search
		var k := 1
		while session != null and session.active and k <= 4:
			for raw in session.last_new:
				var i := raw as ItemInstance
				if i.def.tags.has(&"shield") and ItemAffixes.stat_of(i.def) == &"block":
					got.append("%d:%s%s" % [k, i.def.id, "+affix" if not ItemAffixes.of(i).is_empty() else ""])
			if not session.can_search():
				break
			session.search()
			k += 1
	print("SCAN seed ", s, " entry ", entry, " node ", node, " -> ", got)
	g.free()
	Support.cleanup(PREFIX)


func _dump(run: RunState) -> void:
	var deep := EarthHeaven.depths(run.board)
	var rows := []
	for y in run.board.size.y:
		var line := ""
		for x in run.board.size.x:
			var c := Vector2i(x, y)
			line += "#" if run.board.is_blocked(c) else str(deep.get(c, "?"))
		rows.append(line)
	print("DEPTH\n", "\n".join(rows))
	for raw in run.board.items():
		var i := raw as ItemInstance
		print("ITEM ", i.uid, " ", i.def.id, " at ", i.origin, " rot ", i.rotation, " bag ", run.board.acts_as_bag(i.def), " in ", run.board.bag_of(i.uid))
