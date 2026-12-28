## ROLE-EVENT-01：占星师带几块星盘各有多强。同一身东西、同一批对手，只差带着哪几块盘；盘上的线是真往棋盘上摆出来再读的
## （随机摆 LAYOUTS 次，挑摆得下最多、再挑线最长的一次；走图用的五枚不算）。
##     godot --headless --path . --script res://tools/sim/star_plates.gd -- [每格种子数] [每身打几场] [第几份/共几份]
## 每份打一行 RAW，分开跑时按行相加
extends "res://tools/star_lines_01_check.gd"

const Bags := preload("res://tests/run/test_star_opening.gd")
const LAYOUTS := 300
## 棋盘 8×6：头两块在上面，第三块在左下，剩下的格子都是普通包
const TOP := [[&"star_ruler", Vector2i(0, 0)], [&"bag_star_ruler", Vector2i(4, 0)]]
const SETS := {"没有盘": [], "两块（现在）": TOP, "+经尺": TOP + [[&"bag_star_ruler", Vector2i(0, 2)]],
	"+十字盘": TOP + [[&"bag_star_cross", Vector2i(0, 2)]], "+三岔盘": TOP + [[&"bag_star_fork", Vector2i(0, 2)]]}


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 2
	var fights := int(args[1]) if args.size() > 1 else 10
	var part := args[2].split("/") if args.size() > 2 else PackedStringArray(["0", "1"])
	db.load_dir()
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var brackets := BalanceMatrix.brackets_of("ascension_3")
	var ch := (load("res://data/characters/astrologer.tres") as CharacterDef).duplicate() as CharacterDef
	var reader := Core.new()
	var rows := {}
	for name: String in SETS:
		rows[name] = {"won": 0, "lines": 0, "letters": 0, "by": [0, 0, 0, 0]}
	var n := 0
	var i := -1
	for a in ArchetypeBuilder.ARCHETYPES:
		for k in brackets.size():
			for s in seeds:
				i += 1
				if i % int(part[1]) != int(part[0]):
					continue
				var d := ArchetypeBuilder.one(a, k, 7000 + s, pool, db, ch, k >= 2)
				var foes := range(fights).map(func(f: int) -> Dictionary:
					return ArchetypeBuilder.one(ArchetypeBuilder.ARCHETYPES[f % ArchetypeBuilder.ARCHETYPES.size()], k, 507000 + s * 100 + f, pool, db, ch, k >= 2))
				n += 1
				for name: String in SETS:
					var hits := _lay(d, SETS[name], reader, i)
					rows[name]["lines"] += hits.size()
					rows[name]["letters"] += hits.reduce(func(sum: int, h: Dictionary) -> int: return sum + String(h["id"]).length(), 0)
					for f in fights:
						var won := int(_fight(d, foes[f], hits, f))
						rows[name]["won"] += won
						rows[name]["by"][mini(k, 3)] += won
	print("RAW ", JSON.stringify([n, fights, rows]))
	finish(0)


## 真往棋盘上摆，读出来的线
func _lay(d: Dictionary, plates: Array, reader: Core, salt: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([salt, "layout"])
	var defs: Array[ItemDef] = []
	for id: String in d["picked"] + SUPPLY:
		var def := db.get_def(StringName(id))
		if def != null and not def.is_bag:
			defs.append(def)
	var best := Vector2i(-1, -1)
	var out: Array = []
	for turn in LAYOUTS if not plates.is_empty() else 0:
		var g := GridInventory.new(Vector2i(8, 6), RunState.BOARD_ID, true)
		var set_up: Array = []
		var lanes: Array[Vector2i] = []
		var aim: int = turn % (plates.size() + 1)     # 轮着只顾一块盘，最后一轮几块都顾
		for row: Array in plates:
			var bag := ItemInstance.create(db.get_def(row[0]))
			g.place(bag, row[1], 0)
			set_up.append([bag.uid, Items.READERS[row[0]]])
			for lane: Array in Grid.lanes_of(Items.READERS[row[0]]):
				for c: Vector2i in lane if aim == plates.size() or plates[aim] == row else []:
					lanes.append(row[1] + c)
		for y in 6:
			for x in 8:
				if g.bag_at(Vector2i(x, y)) <= 0:
					g.place(Bags._bag(1, 1), Vector2i(x, y), 0)
		var order := range(defs.size())
		for j in range(order.size() - 1, 0, -1):
			var at := rng.randi_range(0, j)
			var tmp: int = order[j]
			order[j] = order[at]
			order[at] = tmp
		var placed := 0
		for j: int in order:
			var it := ItemInstance.create(defs[j])
			var on_line := Items.letter_of(defs[j]) != ""
			for _k in 24:
				var rot := rng.randi_range(0, 3)
				var cells := defs[j].cells_rotated(rot)
				var spot: Vector2i = (lanes[rng.randi_range(0, lanes.size() - 1)] - cells[rng.randi_range(0, cells.size() - 1)]) if on_line and _k < 16 else Vector2i(rng.randi_range(0, 7), rng.randi_range(0, 5))
				if g.can_place_item(it, spot, rot) and g.place(it, spot, rot):
					placed += 1
					break
		var hits: Array = []
		for row: Array in set_up:
			var read := Grid.read(g, row[0], row[1], Items.LISTED, {})
			hits.append_array(reader.name_lines(read, reader.plain_rows(), Core.Distance.new(), false, g).filter(func(h: Dictionary) -> bool:
				return not h.is_empty() and not Numbers.ROAD.has(h["id"])))
		var score := Vector2i(placed, hits.reduce(func(sum: int, h: Dictionary) -> int: return sum + String(h["id"]).length(), 0))
		if score.x > best.x or score.x == best.x and score.y > best.y:
			best = score
			out = hits
	return out


func _fight(mine: Dictionary, other: Dictionary, hits: Array, i: int) -> bool:
	var me := CalibrationRecorder.compile(mine, db)
	var kg := 0
	for it: ItemInstance in CalibrationRecorder.board_of(mine, db).items():
		kg += ItemWeight.of(it.def)
	me.baseline.ensure(BattleStats.MAX_ARMOR).base += StatMath.from_float(Armor.bonus(hits, kg, 48, 0.0))
	var lines := hits.filter(func(h: Dictionary) -> bool: return StarLines.IDS.has(h["id"]))
	if not lines.is_empty():
		me.stars = StarLines.new()
		for h: Dictionary in lines:
			me.stars.add(h["id"], h["extra"], [])
		me.stars.quicken(me)
		if me.stars.has("ADBD"):
			me.set_rules.append(P07AndreusTenDodge.rule_for({"start": 0, "star": true, "seed": i}))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([i, "star_lines"])
	return BattleSim.run(me, CalibrationRecorder.compile(other, db), rng).winner == 0
