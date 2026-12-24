## WEATHER-02：每张图 200 个种子，带着自己那种天候开局，都走得到一个还开着的撤离点吗（只算走路，不停下来做事）。
##     godot --headless --path . --script res://tools/weather_02_check.gd -- [种子数] [章节 id …]
## 冰封渡口另外先随便走 30 步、把冰面走断，再从脚下找撤离点。退出码 1 = 有走不到的
extends CliTool

const T := preload("res://tests/run/test_weather_02.gd")
const WALK := 30


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 200
	var bad := 0
	for ch: StringName in Weather.OWN:
		if args.size() > 1 and not args.slice(1).has(String(ch)):
			continue
		var c := T._load(ch)
		var stuck := 0
		var most := 0
		var broke := 0
		for s in seeds:
			var r := T.start(c, Weather.OWN[ch], s)
			var spent := _cheapest(r)
			most = maxi(most, spent)
			stuck += int(spent < 0)
			if Weather.OWN[ch] == Weather.MILD:
				broke += _wander(r, s)
				stuck += int(not _reaches(r))
			r.dispose()
		bad += stuck
		print("%s · %s：%d 个种子，走不到的 %d；到最近的撤离点最多花 %d%s" % [ch, Weather.title(Weather.OWN[ch]), seeds, stuck, most, "；冰面断了 %d 条" % broke if broke > 0 else ""])
	finish(1 if bad > 0 else 0)


## 到最近的、那时还开着的撤离点花多少；都不行 -1
func _cheapest(r: RunState) -> int:
	var cd := CountdownModule.of(r)
	var cost := {r.travel.current_id: 0}
	var queue: Array[int] = [r.travel.current_id]
	while not queue.is_empty():
		var here: int = queue.pop_front()
		for to in r.map.neighbors(here):
			var n := int(cost[here]) + int(r.travel.quote(MapNavigator.resolve_step(r.map, here, to), 0).actions)
			if n < int(cost.get(to, 1 << 30)):
				cost[to] = n
				queue.append(to)
	var best := -1
	for id: int in cost:
		var at := r.map.get_node(id)
		if at.type == &"extract" and cd.limit() - int(cost[id]) > maxi(0, PaidExtracts.closes_at(at)) and (best < 0 or int(cost[id]) < best):
			best = int(cost[id])
	return best


func _wander(r: RunState, s: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var was := r.map.edges.size()
	for i in WALK:
		var moves := r.travel.available_moves()
		var intent := MapNavigator.resolve_step(r.map, r.travel.current_id, moves[rng.randi_range(0, moves.size() - 1)])
		Weather.melt(r, intent)
		r.travel.current_id = intent.to_id
	return was - r.map.edges.size()


## 每个撤离点从脚下都还走得到
func _reaches(r: RunState) -> bool:
	var far := r.map.spread({r.travel.current_id: 0}, [r.travel.current_id] as Array[int])
	return r.map.node_ids().all(func(id: int) -> bool: return r.map.get_node(id).type != &"extract" or far.has(id))
