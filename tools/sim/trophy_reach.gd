## TROPHY-01：打赢首领以后，从首领那儿走不走得到一个还开着的撤离点，要几步：
##   godot --headless --path . --script res://tools/sim/trophy_reach.gd -- <种子数> [章节]
## 每张图每档一行：走得到的种子数、只有付费点的种子数、步数中位数和最大，倒计时关掉的那个点不算
extends SceneTree



func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var c := TestSupport.load_content("free_mode", ["buffs", "difficulties"])
	for ch: ChapterDef in GameFlow.load_chapters():
		if ch.main_role == &"" or ch.profile != &"" or (args.size() > 1 and String(ch.id) != args[1]):
			continue
		for size: Dictionary in ch.map_source.scale_options():
			var ok := 0
			var paid := 0
			var far: Array[int] = []
			for i in int(args[0]):
				var r := RunState.start(ch, 1000 + i * 7919, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [], null, [], c.difficulties[0], {}, size["id"])
				for e in r.map.edges:
					e.directed = false     # 搬起来那一刻路都能往回走（[method TrophyModule.haul]）
				var core := r.map.node_ids().filter(func(id: int) -> bool: return r.map.get_node(id).type == &"core")
				var way := MapNavigator.distance_map(r.map, core[0])
				var free := -1
				var any := -1
				for id: int in way:
					var n := r.map.get_node(id)
					if n.type != &"extract" or PaidExtracts.closes_at(n) >= 0:
						continue
					any = way[id] if any < 0 else mini(any, way[id])
					if PaidExtracts.fee_of(n) <= 0:
						free = way[id] if free < 0 else mini(free, way[id])
				if any >= 0:
					ok += 1
					far.append(any)
					paid += int(free < 0)
				r.dispose()
			far.sort()
			print("REACH %s %s ok=%d paid_only=%d mid=%s max=%s" % [ch.id, size["id"], ok, paid, far[far.size() >> 1] if not far.is_empty() else -1, far.back() if not far.is_empty() else -1])
	quit()
