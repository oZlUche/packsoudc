## LINE-01 流水线收益抽样：随身带着同一深度搜来的几件东西，用满三次、每次挑最赚的一件，平均多出多少价值；和同一深度搜一次比。
## 染色、冲孔、轻三成、词条线索不算钱，只算价值
##   godot --headless --path . --script res://tools/line_01_bench.gd -- [份数]
extends SceneTree

const N := 100
const MINE := ["mineral", "bullion"]
const GROVE := ["plant", "beast_part"]
var _items := ItemDatabase.new()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_items.load_dir()
	var a := OS.get_cmdline_user_args()
	var n := int(a[0]) if not a.is_empty() else N
	var sr: SearchRules = (load("res://data/node_rules/standard.tres") as NodeRules).search
	for cfg in [["浅", 0.2, 0], ["中", 0.5, 0], ["深", 0.9, 1]]:
		_rng.seed = 7
		var node := MapNode.new()
		node.danger = cfg[2]
		var floors := sr.floor_row(0)
		var search := 0.0
		var line := 0.0
		var hit := {}
		for i in n:
			search += _sum(SearchSession.draw_items(sr, _items, cfg[1], node.danger, _rng, -1, floors))
			var carry: Array[ItemInstance] = []
			for tags in [[], [], [], [], MINE, MINE, MINE, GROVE, GROVE, GROVE]:     # 走到这儿：四次普通搜索，矿脉、林地各搜了一处
				for id in SearchSession.draw_items(sr, _items, cfg[1], node.danger, _rng, -1, floors, {}, tags, 0.25):
					carry.append(ItemInstance.create_preview(_items.get_def(id), 0, carry.size() + 1))
			line += _best_three(LineBoard.build(i), carry, hit)
		print("%s：搜一次 %.0f｜流水线用满三次多出 %.0f（%.0f%%）｜压单件、成对压各几次 %s" % [cfg[0], search / n, line / n, 100.0 * line / search, hit])
	quit()


func _sum(ids: Array[StringName]) -> float:
	return ids.reduce(func(s: float, id: StringName) -> float: return s + ItemValue.of(_items.get_def(id)), 0.0)


## 每次最多赚多少：压一件，或者先打包再压（两件一样的一起进）
func _best_three(b: LineBoard, carry: Array[ItemInstance], hit: Dictionary) -> float:
	var ways := _ways(b)
	var gains := {}     # 哪种料 → [压一件多出多少, 身上有几件]
	for u in carry:
		var to := _items.get_def(LineBoard.PRESSED.get(u.def.id, &""))
		if to != null:
			gains[u.def.id] = [maxi(0, ItemValue.of(to) - ItemValue.of(u.def)), int(gains.get(u.def.id, [0, 0])[1]) + 1]
	var sum := 0.0
	for k in LineTable.USES:
		var best := 0.0
		var take: StringName = &""
		var n := 0
		for id in gains:
			var many := mini(int(gains[id][1]), 2 if ways["pair"] else 1)
			if ways["press"] and many * int(gains[id][0]) > best:
				best = many * int(gains[id][0])
				take = id
				n = many
		if take == &"":
			break
		gains[take][1] -= n
		sum += best
		hit["pair" if n == 2 else "press"] = int(hit.get("pair" if n == 2 else "press", 0)) + 1
	return sum


## 这块板子上，一条路走不走得过压机；走不走得过压机和打包机两台
func _ways(b: LineBoard) -> Dictionary:
	var out := {"press": false, "pair": false}
	var only := LineBoard.from_dict(b.to_dict())
	for want in [1, 2, 3]:
		only.laid = only.solve(want)
		if only.laid.is_empty():
			continue
		var met := (only.roll(LineBoard.Load.new(), null)["passed"] as Array).map(func(p: Dictionary) -> String: return p["kind"])
		out["press"] = out["press"] or met.has(LineBoard.PRESS)
		out["pair"] = out["pair"] or (met.has(LineBoard.PRESS) and met.has(LineBoard.PACK) and not met.has(LineBoard.SORT))
	return out
