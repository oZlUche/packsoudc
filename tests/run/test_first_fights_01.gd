extends RefCounted
## FIRST-FIGHTS-01：七张主图，挑哪个出生点都一样：最近的三个战斗点（一样近的都算）普通和精英最高二档，
## 有二档的还是原来那名敌人；别的点一个字节不变；契约换上来的、第二张图、固定地图不管。

const MAPS := ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood", "stranded_hulk"]
## 平时每张图几个种子；交件时用环境变量 FIRST_FIGHTS_SEEDS=200 跑过一遍
const SEEDS := 5


static func _start(c: Dictionary, map: String, seed_: int, inputs := {}) -> RunState:
	return RunState.start(ContentPaths.load_asset("chapters", map) as ChapterDef, seed_, c["items"], c["enemies"], c["sets"], [] as Array[StringName],
		c["buffs"], [] as Array[StringName], ContentPaths.load_asset("characters", "andreus") as CharacterDef, [],
		ContentPaths.load_asset("difficulties", "normal") as DifficultyDef, c["hunters"], &"medium", inputs)


static func _foes(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		out[id] = var_to_str(g.get_node(id).content)
	return out


static func run_near(t: TestCase, c: Dictionary) -> void:
	var seeds := int(OS.get_environment("FIRST_FIGHTS_SEEDS")) if OS.has_environment("FIRST_FIGHTS_SEEDS") else SEEDS
	for map: String in MAPS:
		t.begin("FIRST-FIGHTS-01 %s：最近的三个战斗点没有三档，别的点不变（%d 个种子）" % [map, seeds])
		var high: Array = []
		var moved: Array = []
		var renamed: Array = []
		var swapped := 0
		for i in seeds:
			var s := _start(c, map, 500 + i)
			var entry: int = s.map.entry_ids[i % s.map.entry_ids.size()]
			var before := _foes(s.map)
			var names := {}
			for id in s.map.node_ids():
				names[id] = String(s.map.get_node(id).content.get("enemy", ""))
			var got := FirstFights.settle(s, entry)
			swapped += got.size()
			for id in FirstFights.near(s.map, entry):
				if int(s.map.get_node(id).content["strength"]) > FirstFights.TOP:
					high.append([i, id])
			for id in s.map.node_ids():
				if not got.has(id) and var_to_str(s.map.get_node(id).content) != before[id]:
					moved.append([i, id])
			for id in got:
				var was := c["enemies"].enemy(StringName(names[id])) as EnemyDef
				if was.strength <= FirstFights.TOP and String(s.map.get_node(id).content["enemy"]) != names[id]:
					renamed.append([i, id])
			t.eq(FirstFights.settle(s, entry).size(), 0, "%d：再来一次没东西可换" % i)
			s.dispose()
		t.eq(high, [], "附近没有三档")
		t.eq(moved, [], "没换的点一个字节不变")
		t.eq(renamed, [], "有二档的还是同一名敌人")
		print("    %s 换了 %d 处" % [map, swapped])


static func run_departure(t: TestCase, c: Dictionary) -> void:
	t.begin("FIRST-FIGHTS-01 站上出生点就换好；契约换上来的、第二张图不管")
	var s := _start(c, "tangled_wood", 501)
	var entry: int = s.map.entry_ids[0]
	var near := FirstFights.near(s.map, entry)
	t.check(not near.is_empty(), "附近有战斗点")
	var kept := s.map.get_node(near[0])
	kept.content["strength"] = 3
	kept.content[AdvancedPool.KEY] = true
	for id in near.slice(1):
		s.map.get_node(id).content["strength"] = 3
	s.pick_spawn(entry)
	t.eq(int(kept.content["strength"]), 3, "契约换上来的还是三档")
	for id in near.slice(1):
		t.eq(int(s.map.get_node(id).content["strength"]), 2, "点 %d 降到二档" % id)
	s.dispose()
	s = _start(c, "tangled_wood", 501)
	s.link = {"ring": 1}
	s.map.get_node(near[0]).content["strength"] = 3
	t.eq(FirstFights.settle(s, entry).size(), 0, "接着走的第二张图不换")
	s.dispose()


static func run(t: TestCase) -> void:
	var c := InsightBench.content()
	run_near(t, c)
	run_departure(t, c)
