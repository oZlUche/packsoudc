## GAMBLER-02 赌赶路（docs/plans/2026-12-15-gambler.md「勇气赌局」）：在限定步数里走到指定的点。
## 只管挑目标、数步数；押注与兑付在 [GamblerTable]（gambler_table.gd）。
extends RefCounted

## 远近三档：`[最近, 最远, 抽中的权重, 限步比最短多几步]`
const BANDS := [[2, 3, 40, 0], [4, 5, 40, 1], [6, 6, 20, 2]]
const FARTHEST := 6
## 最短几步以内算近处，猜中只赢一半
const NEAR := 3


## 从 [param from] 一步步走（不算传送、不穿过没打掉的核心）到各点：`{id: [最短步数, 照最短走的行动点]}`
static func walks(run: RunState, from: int) -> Dictionary:
	var out := {}
	if not run.map.has_node(from):
		return out
	out[from] = [0, 0]
	var ring: Array[int] = [from]
	var steps := 0
	while not ring.is_empty():
		steps += 1
		var next: Array[int] = []
		for at in ring:
			if at != from and _blocked(run.map.get_node(at)):
				continue
			for e in run.map.edges_of(at):
				if e.is_portal() or not e.passable_from(at):
					continue
				var to := e.other(at)
				var cost := int(out[at][1]) + e.action_cost * maxi(1, run.travel.action_cost_mult)
				if not out.has(to):
					out[to] = [steps, cost]
					next.append(to)
				elif int(out[to][0]) == steps and cost < int(out[to][1]):
					out[to][1] = cost
		ring = next
	return out


static func _blocked(node: MapNode) -> bool:
	return node.type == &"core" and not node.is_visited()


## 猜中净赚：近处只有一半（向下取整，押了就至少 1 金）
static func net_for(steps: int, net: int) -> int:
	@warning_ignore("integer_division")
	return maxi(mini(1, net), net / 2) if steps <= NEAR else net


## 剩下的倒计时够不够照最短的路走到
static func _in_time(run: RunState, actions: int) -> bool:
	var cd := CountdownModule.of(run)
	if cd == null or not cd.has_countdown():
		return true
	var total := run.travel.clock.total
	return cd.spent_delta(total, total + actions) < cd.left()


## 这一手的目的地：`{"id", "steps": 最短几步, "limit": 限几步}`；没有合适的 = 空。
## 记在 [param st] 里，开关窗口、存读都不换；人被挪走、那里去不了了才重挑。押过的点（`st.road_used`）不再当目的地
static func offer(run: RunState, st: Dictionary) -> Dictionary:
	var from := run.travel.current_id
	var seq := int(st.get("seq", 0))
	var now := run.travel.clock.total
	var kept: Dictionary = st.get("road", {})
	var same := not kept.is_empty() and int(kept.get("seq", -1)) == seq and int(kept.get("from", -1)) == from
	if same and int(kept.get("at", -1)) == now:
		return kept if int(kept["id"]) >= 0 else {}
	var by_id := walks(run, from)
	var used: Array = (st.get("road_used", []) as Array).map(func(x: Variant) -> int: return int(x))
	if same and int(kept["id"]) >= 0 and _fits(run, int(kept["id"]), by_id, used):
		kept["at"] = now
		return kept
	var bands: Array = BANDS.map(func(_b: Array) -> Array: return [])
	var ids := by_id.keys()
	ids.sort()
	for id: int in ids:
		if not _fits(run, id, by_id, used):
			continue
		for i in BANDS.size():
			if int(by_id[id][0]) >= int(BANDS[i][0]) and int(by_id[id][0]) <= int(BANDS[i][1]):
				(bands[i] as Array).append(id)
	var road := {"seq": seq, "from": from, "at": now, "id": -1}
	st["road"] = road
	var sum := 0
	for i in BANDS.size():
		sum += int(BANDS[i][2]) if not (bands[i] as Array).is_empty() else 0
	if sum == 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, "gambler_road", seq, from])
	var roll := rng.randi_range(1, sum)
	for i in BANDS.size():
		var list: Array = bands[i]
		if list.is_empty():
			continue
		roll -= int(BANDS[i][2])
		if roll <= 0:
			road["id"] = int(list[rng.randi_range(0, list.size() - 1)])
			road["steps"] = int(by_id[road["id"]][0])
			road["limit"] = int(road["steps"]) + int(BANDS[i][3])
			break
	return road


static func _fits(run: RunState, id: int, by_id: Dictionary, used: Array) -> bool:
	if not by_id.has(id) or id in used:
		return false
	var steps := int(by_id[id][0])
	return steps >= int(BANDS[0][0]) and steps <= FARTHEST and not MapNodeTypes.STRUCTURAL.has(run.map.get_node(id).type) \
		and _in_time(run, int(by_id[id][1]))


## 桌上那一手还剩几步（真实走过的路，免费的一步也算；原地等待不算）
static func left(run: RunState, h: Dictionary) -> int:
	return maxi(0, -over(run, h))


## 走超了几步；0 = 正好用完，负数 = 还剩
static func over(run: RunState, h: Dictionary) -> int:
	return run.travel.distance - int(h["start"]) - int(h["limit"])


## [param id] 就在脚下这个点隔壁，也还来得及走过去
static func one_off(run: RunState, id: int) -> bool:
	var row: Array = walks(run, run.travel.current_id).get(id, [])
	return not row.is_empty() and int(row[0]) == 1 and _in_time(run, int(row[1]))


## 走完一步怎么算：到了 = won，步数用完 = lost，路没了（不是自己走进死路）= tied；还没分出来 = 空。
## [param arrived] = false：这一步没进得去（被猎手赶了回来）。传送过去不算走到
static func judge(run: RunState, h: Dictionary, intent: MoveIntent, arrived: bool) -> String:
	var target := int(h["target"])
	if arrived and over(run, h) <= 0 and intent.to_id == target and intent.kind == MoveIntent.STEP:
		return "won"
	if left(run, h) <= 0:
		return "lost"
	if not walks(run, run.travel.current_id).has(target) and not walks(run, int(h["origin"])).has(target):
		return "tied"
	return ""
