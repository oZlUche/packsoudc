## HANDS-01：常见的背包碰上四则动手的事件，当场摆不摆得成。
##
##     godot --headless --path . --script res://tools/hands_check.gd              （每只包 40 个种子）
##     godot --headless --path . --script res://tools/hands_check.gd -- --seeds=200
##
## 背包 = 各套行装，刚出发和路上又搜到六件各算一次。每一则写三样：摆得成的份额、平均放上去没了多少钱的东西、平均得到多少钱的东西。
## 窗按堵上一个就算，一桌按管到两个人算。有哪只包哪一则一次都摆不成，退出码 1
extends CliTool

const KITS: Array[StringName] = [&"standard", &"brawler", &"scavenger", &"preset_standard", &"preset_offense", &"preset_defense", &"preset_ranger", &"preset_spear", &"preset_twin"]
const FOUND := 6
const TRIES := 600     # 一次最多放这么多回，再多就当摆不成


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var rows := survey(int(opts.get("seeds", 40)))
	var bad := 0
	for row: Dictionary in rows:
		print("%-16s %-5s %-20s 摆得成 %3d%%  没了 %3d 金  得到 %3d 金" % [row["kit"], "路上" if row["found"] else "出发", row["event"], roundi(row["rate"] * 100.0), row["lost"], row["got"]])
		if row["found"] and row["rate"] <= 0.0:
			bad += 1
	for id in HandsTable.EVENTS:
		for found in [false, true]:
			var some := rows.filter(func(r: Dictionary) -> bool: return r["event"] == String(id) and r["found"] == found)
			print("合计 %-5s %-20s 摆得成 %3d%%" % ["路上" if found else "出发", id, roundi(100.0 * some.reduce(func(sum: float, r: Dictionary) -> float: return sum + r["rate"], 0.0) / some.size())])
	finish(1 if bad > 0 else 0)


## 每只包 × 出发 / 路上 × 每一则一行：{kit, found, event, rate, lost, got}
static func survey(seeds: int, when: Array = [false, true], which: Array[StringName] = KITS) -> Array:
	var items := ItemDatabase.new()
	items.load_dir()
	var rules := load("res://data/node_rules/standard.tres") as NodeRules
	var kits := {}
	for k in GameFlow.load_loadouts():
		kits[(k as LoadoutDef).id] = k
	var out: Array = []
	for kit in which:
		for found: bool in when:
			for id in HandsTable.EVENTS:
				var row := {"kit": String(kit), "found": found, "event": String(id), "rate": 0.0, "lost": 0, "got": 0}
				var lost := 0.0
				var got := 0.0
				var wins := 0
				for s in seeds:
					var node := MapNode.new()
					node.content_seed = hash("hands_check:%d" % s)
					node.content["event"] = String(id)
					var bag: Array = (kits[kit] as LoadoutDef).items.duplicate()
					if found:
						bag.append_array(_finds(rules, items, s))
					var table := HandsTable.bare(node)
					if not solve(table, _made(items, bag)):
						continue
					wins += 1
					for inst: ItemInstance in table.judge()["doomed"]:
						lost += ItemValue.of_instance(inst)
					got += _worth(table, items, rules)
				row["rate"] = wins / float(seeds)
				row["lost"] = roundi(lost / maxi(1, wins))
				row["got"] = roundi(got / maxi(1, wins))
				out.append(row)
	return out


static func _finds(rules: NodeRules, items: ItemDatabase, s: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hands_check_finds:%d" % s)
	var out: Array = []
	while out.size() < FOUND:
		out.append_array(SearchSession.draw_items(rules.search, items, 0.4, 0, rng))
	return out.slice(0, FOUND)


static func _made(items: ItemDatabase, ids: Array) -> Array:
	var out: Array = []
	for i in ids.size():
		var def := items.get_def(StringName(String(ids[i])))
		if def != null and not def.is_bag:
			out.append(ItemInstance.create_preview(def, 0, i + 1))
	return out


## 得到的东西折多少钱：桥按箱子里最贵的那件，别的按那一档道具的平均价
static func _worth(table: HandsTable, items: ItemDatabase, rules: NodeRules) -> float:
	var got := table.judge()
	match table.kind:
		HandsTable.BRIDGE:
			var doomed: Array = got["doomed"]
			var box := table.box(null if doomed.is_empty() else doomed[0], rules.search, items, 0.4)
			var best := 0
			for id: StringName in box["items"]:
				best = maxi(best, ItemValue.of(items.get_def(id)))
			return maxi(best, box["coins"])
		HandsTable.SCALE:
			return HandsTable.SCALE_COINS + (_mean(items, 2) if int(got["off"]) == 0 else 0.0)
		HandsTable.WINDOW:
			return HandsTable.HOLE_COINS * (got["filled"] as Array).count(true)
	var pool: RewardPool = RewardPool.load_all()[HandsTable.MATERIALS]
	var sum := 0.0
	var weight := 0.0
	for e: RewardPoolEntry in pool.entries:
		sum += e.weight * ItemValue.of(items.get_def(e.item))
		weight += e.weight
	return HandsTable.servings((got["fed"] as Array).count(true)) * sum / weight


static var _means := {}


static func _mean(items: ItemDatabase, rarity: int) -> float:
	if _means.has(rarity):
		return _means[rarity]
	var some := items.ids().map(func(id: StringName) -> ItemDef: return items.get_def(id)).filter(func(d: ItemDef) -> bool: return d.rarity == rarity)
	_means[rarity] = some.reduce(func(sum: float, d: ItemDef) -> float: return sum + ItemValue.of(d), 0.0) / maxi(1, some.size())
	return _means[rarity]


#region 摆
## 从 [param insts] 里挑几件摆到 [param table] 上，摆成了留在上面，返回成没成
static func solve(table: HandsTable, insts: Array) -> bool:
	var usable := insts.filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and (not table.consumes() or table.can_lose(i)))
	var budget := [TRIES]
	match table.kind:
		HandsTable.BRIDGE:
			usable = usable.filter(func(i: ItemInstance) -> bool: return ItemWeight.of(i.def) >= HandsTable.BRIDGE_MIN_WEIGHT)
			usable.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.cell_count() > b.def.cell_count())
			return _bridge(table, usable, budget)
		HandsTable.SCALE:
			usable.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return ItemWeight.of(a.def) > ItemWeight.of(b.def))
			for off in [0, -1, 1]:     # 先求正好
				budget[0] = TRIES
				if _scale(table, usable, 0, HandsTable.target(table.node) + off, [], budget):
					return true
			return false
		HandsTable.WINDOW:
			usable.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return ItemValue.of_instance(a) < ItemValue.of_instance(b))     # 舍不得好东西
			for inst: ItemInstance in usable:
				_plug(table, inst)
			return bool(table.judge()["ok"])
		HandsTable.PICNIC:
			usable = usable.filter(func(i: ItemInstance) -> bool: return FoodModule.is_edible(i.def))
			for want in [4, 3, 2]:
				budget[0] = TRIES
				if _picnic(table, usable, 0, want, budget):
					return true
	return false


## 每次挨着已经摆上的接一件，直到够着右岸
static func _bridge(table: HandsTable, left: Array, budget: Array) -> bool:
	var bed := table.bed
	if bed.item_count() > 0 and bool(table.judge()["ok"]):
		return true
	var tried := {}
	for inst: ItemInstance in left:
		if tried.has(inst.def.id):
			continue
		tried[inst.def.id] = true
		for spot: Array in _spots(bed, inst.def):
			var cells := inst.def.cells_rotated(spot[1]).map(func(c: Vector2i) -> Vector2i: return c + spot[0])
			var joins := cells.any(func(c: Vector2i) -> bool: return c.x == 0) if bed.item_count() == 0 else cells.any(func(c: Vector2i) -> bool:
				return [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(func(d: Vector2i) -> bool: return bed.cell_uid(c + d) > 0))
			if not joins:
				continue
			if budget[0] <= 0:
				return false
			budget[0] -= 1
			bed.place(inst, spot[0], spot[1])
			if _bridge(table, left.filter(func(i: ItemInstance) -> bool: return i != inst), budget):
				return true
			bed.remove(inst.uid)
	return false


## 先凑重量，凑够了再试放不放得进
static func _scale(table: HandsTable, all: Array, from: int, weight: int, picked: Array, budget: Array) -> bool:
	if weight == 0:
		return _pack(table.bed, picked, 0, budget)
	var room := 9
	for inst: ItemInstance in picked:
		room -= inst.def.cell_count()
	for i in range(from, all.size()):
		var inst: ItemInstance = all[i]
		var w := ItemWeight.of(inst.def)
		if w <= 0 or w > weight or inst.def.cell_count() > room or budget[0] <= 0:
			continue
		if _scale(table, all, i + 1, weight - w, picked + [inst], budget):
			return true
	return false


static func _pack(bed: GridInventory, picked: Array, at: int, budget: Array) -> bool:
	if at == picked.size():
		return true
	var inst: ItemInstance = picked[at]
	for spot: Array in _spots(bed, inst.def):
		if budget[0] <= 0:
			return false
		budget[0] -= 1
		bed.place(inst, spot[0], spot[1])
		if _pack(bed, picked, at + 1, budget):
			return true
		bed.remove(inst.uid)
	return false


static func _plug(table: HandsTable, inst: ItemInstance) -> void:
	for spot: Array in _spots(table.bed, inst.def):
		var before := (table.judge()["filled"] as Array).count(true)
		table.bed.place(inst, spot[0], spot[1])
		if (table.judge()["filled"] as Array).count(true) > before:
			return
		table.bed.remove(inst.uid)


static func _picnic(table: HandsTable, all: Array, from: int, want: int, budget: Array) -> bool:
	if (table.judge()["fed"] as Array).count(true) >= want:
		return true
	for i in range(from, all.size()):
		var inst: ItemInstance = all[i]
		for spot: Array in _spots(table.bed, inst.def):
			if budget[0] <= 0:
				return false
			budget[0] -= 1
			table.bed.place(inst, spot[0], spot[1])
			if _picnic(table, all, i + 1, want, budget):
				return true
			table.bed.remove(inst.uid)
	return false


static func _spots(bed: GridInventory, def: ItemDef) -> Array:
	var out: Array = []
	var seen: Array = []
	for rot in 4:
		var cells := def.cells_rotated(rot)
		if seen.has(cells):
			continue     # 转过来一个样
		seen.append(cells)
		for y in bed.size.y:
			for x in bed.size.x:
				if bed.can_place_def(def, Vector2i(x, y), rot):
					out.append([Vector2i(x, y), rot])
	return out
#endregion
