## TERRAIN-01：给整张主图掷地形。规则在 [Terrain]，这里只管哪些点有（战斗那边不认识一局，所以分开放）
class_name TerrainRoll
extends RefCounted


## 给整张主图抽。教学、固定地图、不在表里的章没有；首领、猎手、事件里的战斗不是这两种点，也没有
static func roll_map(run: RunState) -> void:
	if run.map == null or run.chapter == null or run.chapter.profile != &"" or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return
	var kinds: Array = Terrain.OF_MAP.get(run.chapter.id, [])
	if kinds.is_empty():
		return
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not node.type in [&"battle", &"elite"] or not EnemyKit.has_enemy(node.content):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("terrain:%d:%d" % [run.run_seed, id])
		if rng.randi_range(1, 100) <= Terrain.CHANCE:
			node.content[Terrain.KEY] = Terrain.make(kinds[rng.randi_range(0, kinds.size() - 1)], rng.randi_range(0, 0xffffff))
