## STAR-LINES-02：搜索的三条星轨，每用一次平均多值多少。只搜普通搜索点，不走整局：
##
##   godot --headless --path . --script res://tools/star_lines_02_check.gd -- <几张图> [从第几张起]
##
## 每张图的每个普通搜索点搜一次，同一个点、同一份随机数，有没有这条线各搜一遍。值按道具的定价算。
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "star_lines_02_check"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var maps := int(args[0]) if not args.is_empty() else 20
	var from := int(args[1]) if args.size() > 1 else 0
	var c := TestSupport.load_content("free_mode", ["loadouts", "events", "characters"])
	var tries: Array[Dictionary] = [{"BACDB": {}}, {"BACDB": {"C": 1}}, {"BACDB": {"C": 2}}, {"BACDB": {"D": 1}}, {"BACDB": {"C": 1, "D": 1}},
		{"BDCAB": {}}, {"BDCAB": {"C": 1}}, {"BDCAB": {"C": 2}}, {"BDCAB": {"D": 1}}, {"BDCAB": {"C": 1, "D": 1}}, {"ACDBA": {}}]
	var sum := tries.map(func(_x: Dictionary) -> Array: return [0, 0, 0])     # 多值多少、换了几次、轻了多少
	var dug := 0
	var worth := 0
	for i in maps:
		var f := Support.flow(c, PREFIX)
		var run := f.begin(c.chapter, LoadoutDef.new(), 1000 + from + i)
		run.character = c.characters[0]
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if not StarRoad.plain(node):
				continue
			node.content["search_curve"] = [0.0]
			StarRoad.forced = {}
			var was := _dig(run, node)
			dug += 1
			worth += _value(c.items, was)
			for k in tries.size():
				run.map.layout_meta.erase(StarRoad.USED)
				StarRoad.forced = tries[k]
				var got := _dig(run, node)
				sum[k][0] += _value(c.items, got) - _value(c.items, was)
				sum[k][1] += int(got != was)
				sum[k][2] += _weight(c.items, was) - _weight(c.items, got)
		run.dispose()
		Support.cleanup(PREFIX)
	print("%d 张图，%d 个普通搜索点，搜一次平均值 %.0f" % [maps, dug, float(worth) / dug])
	for k in tries.size():
		print("| %s | %+.1f | %.0f%% | %+.2f |" % [tries[k], float(sum[k][0]) / dug, 100.0 * sum[k][1] / dug, float(sum[k][2]) / dug])
	quit(0)


func _dig(run: RunState, node: MapNode) -> Array[StringName]:
	var copy := MapNode.from_dict(node.to_dict().duplicate(true))
	var s := run.events._search_session(copy)
	StarRoad.open(run, s)
	var got: Array[StringName] = []
	got.assign(s.search()["found"])
	return got


func _value(items: ItemDatabase, ids: Array[StringName]) -> int:
	return ids.reduce(func(n: int, id: StringName) -> int: return n + ItemValue.of(items.get_def(id)), 0)


func _weight(items: ItemDatabase, ids: Array[StringName]) -> int:
	return ids.reduce(func(n: int, id: StringName) -> int: return n + ItemWeight.of(items.get_def(id)), 0)
