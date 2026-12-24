## 头几场碰不到三档敌人（FIRST-FIGHTS-01，设计稿 docs/plans/2026-12-24-sweep-rulings-2.md）：
## 主图里离出生点最近的三个战斗点（一样近的都算），普通和精英最高二档。
##
## 玩家挑定出生点、还没看到敌情时换好，之后不再动。只重造换掉的那几个点，用点自己的种子，别的点逐种子不变。
## 按步数算「最近」：按「最少打几场」算的话，绕开战斗几乎走得到全图，深处的三档也会一起没了
class_name FirstFights
extends RefCounted

const FIGHTS := 3
const TOP := 2


## 换掉附近的三档，返回换了哪几个点
static func settle(run: RunState, from: int) -> Array[int]:
	var out: Array[int] = []
	if not _applies(run):
		return out
	var gear := run.difficulty if run.chapter.profile == &"" else null
	for id in near(run.map, from):
		var node := run.map.get_node(id)
		if int(node.content.get("strength", 0)) <= TOP or node.content.has(AdvancedPool.KEY) or node.content.has(DifficultyMap.GUARD_KEY):
			continue     # 契约难度换上来的、守着首领的照旧
		var rng := RandomNumberGenerator.new()
		rng.seed = node.content_seed
		var def := _who(run, node, rng)
		if def == null:
			continue
		var before := node.content.duplicate(true)
		node.content["strength"] = TOP
		if not Weather.put_foe(run, node, def, rng, gear):
			node.content = before
			continue
		var origin := EliteOrigin.of(node.content)
		if origin != &"" and not EliteOrigin.allowed(EnemyKit.spec_of(node.content, run.enemies, run.pool, run.items, true)).has(origin):
			node.content.erase(EliteOrigin.KEY)     # 换了配装以后，这种来头和它自己的本事重了
		out.append(id)
	return out


## 离 [param from] 最近的 [constant FIGHTS] 个普通或精英战斗点；和第三个一样近的都算
static func near(graph: MapGraph, from: int) -> Array[int]:
	var dist := MapNavigator.distance_map(graph, from)
	var fights: Array[int] = []
	for id: int in dist:
		var node := graph.get_node(id)
		if node.type in [&"battle", &"elite"] and EnemyKit.has_enemy(node.content):
			fights.append(id)
	fights.sort_custom(func(a: int, b: int) -> bool: return a < b if int(dist[a]) == int(dist[b]) else int(dist[a]) < int(dist[b]))
	if fights.size() <= FIGHTS:
		return fights
	var edge := int(dist[fights[FIGHTS - 1]])
	return fights.filter(func(id: int) -> bool: return int(dist[id]) <= edge)


## 只管随机生成的主图；接着走的第二张图不管
static func _applies(run: RunState) -> bool:
	return run != null and run.map != null and run.pool != null and run.chapter != null and run.chapter.main_role != &"" \
		and run.chapter.map_source.mode != MapSource.Mode.PRESET and run.link.is_empty()


## 本来那名敌人有二档就还是它；没有就在同一个池子里重抽一名
static func _who(run: RunState, node: MapNode, rng: RandomNumberGenerator) -> EnemyDef:
	var own := run.enemies.enemy(StringName(String(node.content["enemy"])))
	if own != null and own.strength <= TOP:
		return own
	var fits: Array[EnemyPoolEntry] = []
	var weights: Array[float] = []
	for e in run.pool.entries:
		if e == null or e.weight <= 0.0 or e.share > 0.0 or not e.fits(node):
			continue
		var def := run.enemies.enemy(e.enemy)
		if def != null and def.strength <= TOP:
			fits.append(e)
			weights.append(e.weight)
	return run.enemies.enemy(fits[MapRng.pick_index(weights, rng)].enemy) if not fits.is_empty() else null
