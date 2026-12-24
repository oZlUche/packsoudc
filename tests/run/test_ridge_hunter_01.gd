## RIDGE-HUNTER-01：单向山路上的猎手 —— 只在走得到玩家的点出生（同样远取低层），只往上走，不站首领、撤离点，
## 守路不守死唯一的上山路，玩家被击退后照样走得到撤离或首领；双向地图（废墟、沙漏）的猎手轨迹与改动前逐种子一致
extends RefCounted

const TWO_WAY := [&"slice_ruins", &"free_mode", &"clockwork_hourglass"]
## 改动前（main 8b8f28808）各图种子 1～12、small / medium，玩家按固定走法走 25 步时每一步全部猎手的位置的指纹
const TRACE_PRINTS := {&"slice_ruins": 704774043, &"free_mode": 3378181095, &"clockwork_hourglass": 4162825339}


static func _diff() -> DifficultyDef:
	return load("res://data/difficulties/ascension_10.tres") as DifficultyDef


static func _begin(chapter_id: StringName, run_seed: int, scale: StringName) -> RunState:
	var c := TestSupport.load_content(String(chapter_id), ["hunter_defs"])
	for who in ErrandHunter.WHO:     # HUNTER-04：库里没有他们，猎手就不会换人，比的还是原来的轨迹
		c.enemies._enemies.erase(who)
	var s := RunState.start(c.chapter, run_seed, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword"] as Array[StringName],
		{}, [] as Array[StringName], null, [], _diff(), c.hunter_defs, scale)
	if s != null:
		s.pick_spawn(s.map.entry_ids[0])
	return s


## 固定走法：没去过的邻点里 id 最小的，没有就 id 最小的邻点。只挪人、不进点，然后让猎手走一回合
static func _walk(s: RunState, steps: int) -> Array:
	var seen := {s.travel.current_id: true}
	var trace: Array = []
	for i in steps:
		var moves := s.map.neighbors(s.travel.current_id)
		if moves.is_empty():
			break
		var next: int = moves[0]
		for m in moves:
			if not seen.has(m):
				next = m
				break
		seen[next] = true
		s.travel.current_id = next
		s.travel.history.append(next)
		s.hunters.on_player_step()
		trace.append(s.hunters.hunters.map(func(h: Hunter) -> Array: return [h.node_id, h.alive, h.guarding]))
	return trace


static func trace_print(chapter_id: StringName) -> int:
	var parts: Array = []
	for run_seed in range(1, 13):
		for scale: StringName in [&"small", &"medium"]:
			var s := _begin(chapter_id, run_seed, scale)
			if s == null:
				parts.append("null")
				continue
			parts.append(JSON.stringify(_walk(s, 25)))
			s.dispose()
	return hash("|".join(parts))


static func run_two_way_same(t: TestCase) -> void:
	t.begin("RIDGE-HUNTER-01 双向地图的猎手轨迹与改动前逐种子一致")
	for id: StringName in TWO_WAY:
		var got := trace_print(id)
		t.eq(got, int(TRACE_PRINTS.get(id, -1)), "%s 不变" % id)


const RIDGE := &"thunder_ridge"
const SEEDS := 200


static func _row(s: RunState, id: int) -> int:
	return int(s.map.get_node(id).layout.get("row", -1))


static func _core(s: RunState) -> int:
	for id in s.map.node_ids():
		if s.map.get_node(id).type == &"core":
			return id
	return -1


## 玩家往山顶走，但每层先把同层没去过的点逛一遍（像在搜东西），逛完再挑离首领最近的邻点（同样近取 id 小的）
static func _toward_core(s: RunState, core: int, seen: Dictionary = {}) -> int:
	var here := _row(s, s.travel.current_id)
	for m in s.map.neighbors(s.travel.current_id):
		if not seen.has(m) and _row(s, m) == here and m != core:
			seen[m] = true
			return m
	var best := -1
	var best_d := 1 << 30
	for m in s.map.neighbors(s.travel.current_id):
		var d := int(MapNavigator.distance_map(s.map, m).get(core, 1 << 20))
		if d < best_d:
			best = m
			best_d = d
	return best


## 避开 [param blocked] 走不走得到 [param goals] 里任何一个
static func _reach_any(s: RunState, from: int, goals: Array, blocked: Dictionary) -> bool:
	var seen := {from: true}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if goals.has(at):
			return true
		for nb in s.map.neighbors(at):
			if not seen.has(nb) and not blocked.has(nb):
				seen[nb] = true
				queue.append(nb)
	return false


static func run_ridge_hunters(t: TestCase) -> void:
	t.begin("RIDGE-HUNTER-01 山径三档各 200 种子：出生走得到玩家、不站首领和撤离点、从不下山；至少一半局遇到；被击退守路后仍走得到撤离或首领；存读位置不变")
	for scale: StringName in [&"small", &"medium", &"large"]:
		var bad: Array = []
		var met := 0
		var runs := 0
		var saved_ok := true
		for run_seed in range(1, SEEDS + 1):
			var s := _begin(RIDGE, run_seed, scale)
			if s == null:
				bad.append([run_seed, "开局失败"])
				continue
			runs += 1
			var sys := s.hunters
			if run_seed == 1:
				t.check(sys.one_way, "山径认作单向图")
			var core := _core(s)
			var extracts: Array = s.map.node_ids().filter(func(id: int) -> bool: return s.map.get_node(id).type == &"extract")
			var last_rows := {}
			var engaged := false
			var seen := {s.travel.current_id: true}
			for i in 40:
				var next := _toward_core(s, core, seen)
				seen[next] = true
				if next < 0 or next == core:
					break
				s.travel.current_id = next
				s.travel.history.append(next)
				sys.on_player_step()
				for h: Hunter in sys.alive():
					if not last_rows.has(h.uid):
						if sys.metric.distance(h.node_id, s.travel.current_id) >= float(1 << 20):
							bad.append([run_seed, "猎手 %d 出生在走不到玩家的 %d" % [h.uid, h.node_id]])
					elif _row(s, h.node_id) < int(last_rows[h.uid]):
						bad.append([run_seed, "猎手 %d 下山到 %d" % [h.uid, h.node_id]])
					if s.map.get_node(h.node_id).type in [&"core", &"extract"]:
						bad.append([run_seed, "猎手 %d 站在 %s" % [h.uid, s.map.get_node(h.node_id).type]])
					last_rows[h.uid] = _row(s, h.node_id)
				var near := sys.alive().filter(func(h: Hunter) -> bool: return sys.distance_to_player(h) <= sys.def_of(h).engage_range)
				if not near.is_empty() and not engaged:
					engaged = true
					var h: Hunter = near[0]
					LossExpelAndGuard.new().apply(h, sys)
					var blocked := {}
					for g: Hunter in sys.alive():
						if g.guarding:
							blocked[g.node_id] = true
					if not _reach_any(s, s.travel.current_id, extracts + [core], blocked):
						bad.append([run_seed, "被赶回 %d 后被守死" % s.travel.current_id])
					if h.guarding and not _reach_any(s, s.travel.current_id, [core], blocked):
						bad.append([run_seed, "守路堵死了上山路"])
					s.events.pending.clear()
			if engaged:
				met += 1
			if run_seed <= 20:
				var before: Array = sys.hunters.map(func(h: Hunter) -> Array: return [h.uid, h.node_id, h.guarding])
				var back := RunState.from_dict(s.to_dict(), s.chapter, s.items, s.enemies, s.sets)
				if back != null:     # 同 GameFlow 读档：接回猎手定义与难度，再把机制装上
					back.hunter_defs = s.hunter_defs
					back.difficulty = back.resolve_difficulty(_diff())
					back.install_modules()
				if back == null or back.hunters == null:
					saved_ok = false
				else:
					var after: Array = back.hunters.hunters.map(func(h: Hunter) -> Array: return [h.uid, h.node_id, h.guarding])
					saved_ok = saved_ok and after == before
					back.dispose()
			s.dispose()
		t.eq(bad.slice(0, 3), [], "%s：出生、移动、驻守都合规" % scale)
		t.check(met * 2 >= runs, "%s：%d / %d 局玩家遇到猎手（至少一半）" % [scale, met, runs])
		t.check(saved_ok, "%s：存读后猎手位置不变（前 20 个种子）" % scale)
