## GUILD-01（北境猎盟）：委托自己在地图上标的点 —— 只挑本来就有的普通点，写在 [member marks] 里，不改点的类型。三种：
## - 足迹（[constant TRACK]）：走到就算，不要求战斗。多标一个，给玩家挑路的余地；
## - 歇脚处（[constant CAMP]）：同时标出几处，只有一处合适（`params.spots` 里写 `right` 的），旁边另标几处线索（[constant CLUE]，`params.found`）；走错了说一句、划掉，再去别处；
## - 带崽的母兽（[constant DEN]）：走到时弹一个事件，放走或打猎（[method CommissionModule._act]）。
##
## 只标从脚下走得到的点；走过了头、一个都到不了时另标一批（单向图也做得完）。随机数自己一条，不动这一局别的随机。
## 跟着委托模块存（`tracks`），没有要标的就不写
class_name CommissionTracks
extends RefCounted

const TRACK := &"track"
const CAMP := &"camp"
const DEN := &"den"
## ENVOY-01：遗骸（取实物或拓印）、证词里说的地方。各标一处，办完才收；走开了还能回来
const RELIC := &"relic"
const SITE := &"site"
## 和歇脚处一起标出来的线索（看不看随玩家）
const CLUE := &"clue"
## 要标点的目标 → 标哪一种
const GOALS := {&"visit_tracks": TRACK, &"pick_camp": CAMP, &"wild_family": DEN, &"testify": RELIC, &"verify": SITE}
const DEN_EVENT := &"hunters_den"
## 足迹比要做的多标几个
const SPARE := 1
## 从最近的这么多个点里挑
const NEAREST := 9
## 哪些点能标：先挑前一组，不够再挑后一组
const QUIET: Array = [&"search", &"event", &"random"]
const ANY: Array = [&"search", &"event", &"random", &"battle"]

## [{"node": 点号, "kind": 哪一种, "i": 第几处歇脚处（别的种类 0）}]
var marks: Array[Dictionary] = []
## 这一局标过几处线索（只标一回）
var clues := 0
## 标过几批（随机数的盐：重标不会又落在同样的点上）
var batch := 0
var _mod: WeakRef = null


func _init(mod: CommissionModule) -> void:
	_mod = weakref(mod)


func _module() -> CommissionModule:
	return _mod.get_ref() as CommissionModule


## 这个点标着的那一种（没标 = 空）
func at(node_id: int) -> Dictionary:
	for m in marks:
		if int(m["node"]) == node_id:
			return m
	return {}


func remove(node_id: int) -> void:
	marks = marks.filter(func(m: Dictionary) -> bool: return int(m["node"]) != node_id)


## 按带着的委托现在停在哪一步，把该标的补齐、用不着的收掉。返回动没动
func refresh() -> bool:
	var mod := _module()
	var run := mod.current_run() if mod != null else null
	if run == null or run.map == null or run.travel == null or not run.map.has_node(run.travel.current_id):
		return false
	var before := marks.duplicate(true)
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for goal: StringName in GOALS:
		_fill(run, GOALS[goal], mod.open_cases(goal), dist)
	return before != marks


func _fill(run: RunState, kind: StringName, wanted: Array, dist: Dictionary) -> void:
	var here := run.travel.current_id
	var live := marks.filter(func(m: Dictionary) -> bool:
		var at_ := int(m["node"])
		return (m["kind"] == String(kind) or (kind == CAMP and m["kind"] == String(CLUE))) and dist.has(at_) and (kind in [RELIC, SITE] or at_ != here if kind != DEN else not run.map.get_node(at_).is_visited()))     # 站在母兽跟前、还没选的先留着
	var rest := marks.filter(func(m: Dictionary) -> bool: return m["kind"] != String(kind) and not (kind == CAMP and m["kind"] == String(CLUE)))
	if wanted.is_empty():
		marks.assign(rest)
		return
	var mod := _module()
	var d := wanted[0][0] as CommissionDef
	var stage := d.stages[int(wanted[0][1])]
	match kind:
		TRACK:
			var need := 0
			for pair in wanted:
				var def := pair[0] as CommissionDef
				need = maxi(need, maxi(1, def.stages[int(pair[1])].count) - mod.progress(def.id, int(pair[1])))
			if live.size() < need:
				live.append_array(_place(run, kind, need + SPARE - live.size(), dist, rest + live))
		CAMP:
			var spots: Array = stage.params.get("spots", [])
			if not live.any(func(m: Dictionary) -> bool: return m["kind"] == String(CAMP) and is_right(spots, int(m["i"]))):
				live = _place(run, kind, spots.size(), dist, rest)
				if live.size() < spots.size():
					live = []     # 标不齐就先不标：少一处就没得挑了
				elif clues == 0:
					var found: Array = stage.params.get("found", [])
					live.append_array(_place(run, CLUE, found.size(), dist, rest + live))
					clues = found.size()
		DEN:
			if live.is_empty() and prey(run) != null:
				live = _place(run, kind, 1, dist, rest)
		RELIC, SITE:
			if live.is_empty():
				live = _place(run, kind, 1, dist, rest)
	marks.assign(rest + live)


static func is_right(spots: Array, i: int) -> bool:
	return i >= 0 and i < spots.size() and bool((spots[i] as Dictionary).get("right", false))


## 挑 [param n] 个点。近的优先，在最近的 [constant NEAREST] 个里随机
func _place(run: RunState, kind: StringName, n: int, dist: Dictionary, taken: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var used := {run.travel.current_id: true}
	for m in taken:
		used[int(m["node"])] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("commission_tracks:%d:%s:%d" % [run.run_seed, kind, batch])
	batch += 1
	for types: Array in ([[&"event"], [&"search"]] if kind == DEN else [QUIET, ANY]):
		var near := _candidates(run, types, dist, used)
		while out.size() < n and not near.is_empty():
			var at_ := rng.randi_range(0, mini(NEAREST, near.size()) - 1)
			out.append({"node": near[at_], "kind": String(kind), "i": out.size()})
			used[near[at_]] = true
			near.remove_at(at_)
	return out


## 能标的点，近的在前（同样近的点号小的在前）
static func _candidates(run: RunState, types: Array, dist: Dictionary, used: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id: int in dist:
		var node := run.map.get_node(id)
		if used.has(id) or node.is_visited() or not types.has(node.type) or run.map.entry_ids.has(id) or run.map.goal_ids.has(id):
			continue
		out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool: return int(dist[a]) < int(dist[b]) if int(dist[a]) != int(dist[b]) else a < b)
	return out


#region 带崽的母兽
## 这张图的普通战斗里会出的野兽（敌人池里 `battle` 点出得来的）
static func beasts_of(pool: EnemyPool, enemies: EnemyDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	for e in (pool.entries if pool != null and enemies != null else []):
		var def := enemies.enemy(e.enemy) if e != null and e.weight > 0.0 else null
		if def != null and def.species == &"beast" and not out.has(def.id) and (e.node_types.is_empty() or e.node_types.has(&"battle")):
			out.append(def.id)
	Ids.sort(out)
	return out


## 这张图上的母兽是哪一种：按这一局的种子从最弱的野兽里定一种，没有野兽的图 = null
static func prey(run: RunState) -> EnemyDef:
	var all := beasts_of(run.pool, run.enemies)
	if all.is_empty():
		return null
	var low := all.map(func(id: StringName) -> int: return run.enemies.enemy(id).strength).min() as int
	var weak := all.filter(func(id: StringName) -> bool: return run.enemies.enemy(id).strength == low)
	return run.enemies.enemy(weak[posmod(hash("commission_den:%d" % run.run_seed), weak.size())])


## 走上母兽那个点：把事件挂上去（要在这个点自己的事开始之前）
static func set_den(node: MapNode) -> void:
	node.content["event"] = String(DEN_EVENT)


## 选了打猎：这个点换成那头母兽，事件里的「开战」接着打它
static func arm(run: RunState, node: MapNode) -> bool:
	var def := prey(run)
	if def == null or node == null:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:den" % node.content_seed)
	var wanted := EnemyPlacer.wanted_strength(run.pool, node, run.events.depth_at(node), run.chapter.difficulty, run.scale_id(), {})
	var built := EnemyPlacer.build_for(def, &"battle", run.pool, run.items, wanted, rng, run.carry_rule, run.bag_pool, run.difficulty)
	for key in EnemyPlacer.CONTENT_KEYS:
		node.content.erase(key)
	node.content.merge(built.get("content", {}), true)
	return EnemyKit.has_enemy(node.content)
#endregion


func is_empty() -> bool:
	return marks.is_empty() and batch == 0


func to_dict() -> Dictionary:
	return {"marks": marks.duplicate(true), "batch": batch, "clues": clues}


func restore(d: Dictionary) -> void:
	batch = int(d.get("batch", 0))
	clues = int(d.get("clues", 0))
	marks.clear()
	for m in d.get("marks", []):
		if m is Dictionary:
			marks.append({"node": int(m.get("node", -1)), "kind": String(m.get("kind", "")), "i": int(m.get("i", 0))})
