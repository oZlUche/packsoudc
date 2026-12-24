## SEARCH-01 收获抽样：普通搜索点、架子、枯井、兽窝各抽几百份，比平均价值；枯井按「再放一层划不划算」停手，数停在第几层
##   godot --headless --path . --script res://tools/search_01_bench.gd -- [份数]
extends SceneTree

const N := 300
var _items := ItemDatabase.new()
var _rng := RandomNumberGenerator.new()


func _value(id: StringName) -> float:
	return ItemValue.of(_items.get_def(id))


func _sum(ids: Array[StringName]) -> float:
	var out := 0.0
	for id in ids:
		out += _value(id)
	return out


## 桶里装得下的：贵的先放，放不下换下一件（人大致就是这么装）
func _pack(ids: Array[StringName]) -> Array[StringName]:
	var by := ids.duplicate()
	by.sort_custom(func(a: StringName, b: StringName) -> bool: return _value(a) > _value(b))
	var box := GridInventory.new(PuzzleSpot.BUCKET, 0, false)
	var out: Array[StringName] = []
	for id in by:
		if box.try_add(ItemInstance.create_preview(_items.get_def(id), 0, out.size() + 1)):
			out.append(id)
	return out


func _draw(sr: SearchRules, node: MapNode, depth: float, floors: Array[int]) -> Array[StringName]:
	return SearchSession.draw_items(sr, _items, depth, node.danger, _rng, -1, floors)


func _init() -> void:
	_items.load_dir()
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if not a.is_empty() else N
	var sr: SearchRules = (load("res://data/node_rules/standard.tres") as NodeRules).search
	for cfg in [["浅", 0.2, 0, 0], ["中", 0.5, 0, 0], ["深、高危", 0.9, 1, 1], ["中、A3", 0.5, 0, 3]]:
		_rng.seed = 7
		var node := MapNode.new()
		node.danger = cfg[2]
		var floors := sr.floor_row(cfg[3])
		var plain := 0.0
		var shelf := [0.0, 0.0]     # 随手拿三件、挑最值钱的三件
		var den := 0.0
		var layers: Array[Array] = []
		for i in n:
			for k in sr.max_searches:
				if _rng.randf() >= sr.encounter_chance(k):
					plain += _sum(_draw(sr, node, cfg[1], floors))
			var six := PuzzleSpot.items_of(PuzzleSpot.SHELF, sr, _items, cfg[1], node, floors, _rng)
			shelf[0] += _sum(six) * PuzzleSpot.SHELF_TAKES / PuzzleSpot.SHELF_SHOWN
			six.sort_custom(func(x: StringName, y: StringName) -> bool: return _value(x) > _value(y))
			shelf[1] += _sum(six.slice(0, PuzzleSpot.SHELF_TAKES))
			den += _sum(PuzzleSpot.items_of(PuzzleSpot.DEN, sr, _items, cfg[1], node, floors, _rng))
			var one := []
			for l in PuzzleSpot.LAYERS:
				one.append(_draw(PuzzleSpot.layer_rules(sr, l + 1), node, cfg[1], PuzzleSpot.layer_floors(floors, l + 1)))
			layers.append(one)
		# 每一层平均抽到多少，拿来估「再放一层」
		var next: Array[float] = []
		for l in PuzzleSpot.LAYERS:
			next.append(layers.reduce(func(s: float, one: Array) -> float: return s + _sum(_pack(one[l])), 0.0) / n)
		var stops := [0, 0, 0, 0]
		var well := 0.0
		var broke := 0
		for one: Array in layers:
			var held := _pack(one[0])
			var at := 0
			while at < PuzzleSpot.LAYERS - 1:
				var p: float = PuzzleSpot.ROPE[at + 1]
				if (1.0 - p) * maxf(next[at + 1], _sum(held) + next[at + 1] * 0.4) <= _sum(held):
					break
				at += 1
				if _rng.randf() < p:
					held.clear()
					broke += 1
					break
				held.append_array(one[at])
				held = _pack(held)
			stops[at] += 1
			well += _sum(held)
		print("%s：普通 %.0f｜架子 随手 %.0f 挑准 %.0f｜枯井 %.0f（停在各层 %s，断 %d）｜兽窝四件 %.0f" % [cfg[0], plain / n, shelf[0] / n, shelf[1] / n, well / n, stops, broke, den / n])
	quit()
