## BAG-EVEN-01 背包普查，打仗的那一半：十二套构筑各配几样杂物（药、晶石、口粮、兽材），棋盘上铺一只要量的包，其余地方铺普通包，
## 找一个最好的摆法，看比同样大小的普通包能多打过几成生命的对手（对数每 0.1 约 4 个百分点胜率）。
##
## 平时不直接跑它，跑 `python3 tools/sim/bag_even.py`（分几个进程一起跑，再汇总成表）。
##     godot --headless --path . --script res://tools/sim/bag_even.gd -- --shard=0/4 --bags=a,b [--builds=弓,弩] [--tries=30] [--steps=40] [--seeds=3] [--tight=4]
## `--tight=4`：棋盘缩到刚好装下，最多空 4 格（镜面、裂隙这类「替人挨着」的包，地方挤才看得出用处）
##
## 每行：ROW 包 构筑 强多少 普通包底子。金币类的包按身上 [constant COINS] 金币算
extends "res://tools/sim/gear_sweep.gd"

const FIELD_WIDE := Vector2i(12, 9)
const SUNDRY := ["salve", "bandage", "fire_crystal_low", "ration", "beast_fang"]
const COINS := 150
## 效果跟着「放在哪几格」走的包
const PLACED: Array[String] = [PackRules.MIRROR, PackRules.RIFT, PackRules.SHUTTLE, OddBags.TIDE, OddBags.NESTING]
## 每只包最多试打几种位置
const LOOKS := 48

var rng := RandomNumberGenerator.new()
var near := {}
var field := FIELD_WIDE
var tight := -1     # 最多空几格；−1 = 宽松的棋盘
var spent := [0, 0, 0, 0]     # 试了几种摆法；编、试打、细量各用了多少毫秒


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var part := String(opts.get("shard", "0/1")).split("/")
	var seeds := int(opts.get("seeds", 3))
	var tries := int(opts.get("tries", 30))
	var steps := int(opts.get("steps", 40))
	tight = int(opts.get("tight", -1))
	var only := String(opts.get("builds", "")).split(",", false)
	items = ItemDatabase.new()
	items.load_dir()
	enemies = EnemyDatabase.new()
	enemies.load_all()
	pool = ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	for tier in FOES:
		for id: String in FOES[tier]:
			for s in seeds:
				foes[[tier, id, s]] = _foe(id, 300 + s)
	print("LOAD\t%d" % Time.get_ticks_msec())
	var bags := String(opts.get("bags", "")).split(",", false)
	var names: Array = BUILDS.keys()
	for b in names.size():
		if b % int(part[1]) != int(part[0]) or (not only.is_empty() and not only.has(names[b])):
			continue
		var build: String = names[b]
		rng.seed = hash(build)
		var kit := _kit(build)
		if tight >= 0:
			_shrink(kit)
		var pool_of := _base(build, kit, tries, steps)
		var ground := -INF
		for row: Array in pool_of.slice(0, 3):
			_lay(null, [], row[1], kit)
			var plain := _measure(_board_now)
			if plain > ground:
				ground = plain
				best_plain = row[1]
		print("BASE\t%s\t%.3f" % [build, ground])
		for id in bags:
			var def := items.get_def(StringName(id))
			if def == null:
				print("MISS\t%s" % id)
				continue
			rng.seed = hash([build, String(def.pack.get("kind", id))])
			var best := _with_bag(def, kit, pool_of, steps)
			print("ROW\t%s\t%s\t%.4f\t%s" % [id, build, best["power"] - maxf(ground, best["plain"]), best["note"]])
	print("TIME\t%s\t%d" % [spent, Time.get_ticks_msec()])
	finish(0)


#region 摆
var _board_now: GridInventory
var best_plain: Array = []


## 铺包、摆东西。[param seats] = 这只包放哪儿（[位置, 转几下]，裂隙双袋两个）；[param layout] = [[第几件, 位置, 转几下], …]。摆不下 = false
func _lay(def: ItemDef, seats: Array, layout: Array, kit: Array[ItemDef]) -> bool:
	var g := GridInventory.new(field, RunState.BOARD_ID, true)
	_board_now = g
	for seat: Array in seats:
		if not g.place(ItemInstance.create(def), seat[0], seat[1]):
			return false
	for y in field.y:     # 空着的地方铺满：每次铺一整块，块多了算得慢
		for x in field.x:
			var at := Vector2i(x, y)
			if g.bag_at(at) != GridInventory.EMPTY_UID:
				continue
			var span := Vector2i.ONE
			while x + span.x < field.x and g.bag_at(at + Vector2i(span.x, 0)) == GridInventory.EMPTY_UID:
				span.x += 1
			while y + span.y < field.y and range(span.x).all(func(i: int) -> bool: return g.bag_at(at + Vector2i(i, span.y)) == GridInventory.EMPTY_UID):
				span.y += 1
			g.place(ItemInstance.create(_block(span)), at, 0)
	for row: Array in layout:
		if not g.place(ItemInstance.create(kit[row[0]]), row[1], row[2]):
			return false
	return true


var _blocks := {}


func _block(span: Vector2i) -> ItemDef:
	if not _blocks.has(span):
		var block := items.get_def(&"bag_leather").duplicate() as ItemDef
		var cells: Array[Vector2i] = []
		for y in span.y:
			for x in span.x:
				cells.append(Vector2i(x, y))
		block.shape = ItemShape.new()
		block.shape.cells = cells
		_blocks[span] = block
	return _blocks[span]


func _kit(build: String) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for row: String in String(BUILDS[build]).split(" "):
		out.append(items.get_def(StringName(row.get_slice("@", 0))))
	for id: String in SUNDRY:
		out.append(items.get_def(StringName(id)))
	return out


## 把 [param moved] 这几件随便找地方放下去
func _scatter(g: GridInventory, kit: Array[ItemDef], keep: Array, moved: Array, near_to: Array[Vector2i] = []) -> Array:
	if tight >= 0:
		return _squeeze(g, kit, keep, moved)
	var out: Array = keep.duplicate()
	for i: int in moved:
		var inst := ItemInstance.create(kit[i])
		var done := false
		for t in 60:
			var at := Vector2i(1 + rng.randi() % 9, 1 + rng.randi() % 7)
			if not near_to.is_empty() and t % 2 == 0:     # 一半往包里放
				at = near_to[rng.randi() % near_to.size()]
			var rot := rng.randi() % 4
			if g.can_place_item(inst, at, rot) and g.place(inst, at, rot):
				out.append([i, at, rot])
				done = true
				break
		if not done:
			return []
	return out


#region 挤的棋盘
## 棋盘缩成刚好装下这些东西的长方形，最多空 [member tight] 格，越方越好
func _shrink(kit: Array[ItemDef]) -> void:
	var need := 0
	for def in kit:
		need += def.shape.cells.size()
	field = Vector2i(need + tight, 1)
	for h in range(3, 10):
		var w := ceili(float(need) / h)
		if w >= h and w * h <= need + tight and w - h < field.x - field.y:
			field = Vector2i(w, h)


## 把 [param moved] 塞进剩下的空格：从左上第一个空格起，挑一件盖住它，或者把它空着
func _squeeze(g: GridInventory, kit: Array[ItemDef], keep: Array, moved: Array) -> Array:
	var taken := {}
	for row: Array in keep:
		for c in kit[row[0]].cells_rotated(row[2]):
			taken[c + row[1]] = true
	var free: Array[Vector2i] = []
	for y in field.y:
		for x in field.x:
			if not taken.has(Vector2i(x, y)):
				free.append(Vector2i(x, y))
	var spare := free.size()
	for i: int in moved:
		spare -= kit[i].shape.cells.size()
	for again in 12:
		var out: Array = []
		var left := [400]
		if _fill_in(kit, free, taken.duplicate(), _shuffled(moved), spare, out, left):
			var all: Array = keep.duplicate()
			for row: Array in out:
				if not g.place(ItemInstance.create(kit[row[0]]), row[1], row[2]):
					return []
				all.append(row)
			return all
	return []


func _fill_in(kit: Array[ItemDef], free: Array[Vector2i], taken: Dictionary, todo: Array, spare: int, out: Array, left: Array) -> bool:
	if todo.is_empty():
		return true
	left[0] -= 1
	if left[0] < 0:
		return false
	var hole := Vector2i(-1, -1)
	for c in free:
		if not taken.has(c):
			hole = c
			break
	if hole.x < 0:
		return false
	for i: int in todo:
		for rot: int in _shuffled([0, 1, 2, 3]):
			var cells := kit[i].cells_rotated(rot)
			var first := cells[0]
			for c in cells:
				if c.y < first.y or c.y == first.y and c.x < first.x:
					first = c
			var at := hole - first
			if not cells.all(func(c: Vector2i) -> bool: return Rect2i(Vector2i.ZERO, field).has_point(c + at) and not taken.has(c + at)):
				continue
			for c in cells:
				taken[c + at] = true
			out.append([i, at, rot])
			if _fill_in(kit, free, taken, todo.filter(func(j: int) -> bool: return j != i), spare, out, left):
				return true
			out.pop_back()
			for c in cells:
				taken.erase(c + at)
			if left[0] < 0:
				return false
	if spare <= 0:
		return false
	taken[hole] = true
	if _fill_in(kit, free, taken, todo, spare - 1, out, left):
		return true
	taken.erase(hole)
	return false


## 挤的时候单独挪一件挪不动：连着挨在一起的三四件一起重摆
func _cluster(layout: Array, kit: Array[ItemDef]) -> Array:
	var mid: Array = layout[rng.randi() % layout.size()]
	var by := layout.duplicate()
	by.sort_custom(func(a: Array, b: Array) -> bool: return _gap(a, mid, kit) < _gap(b, mid, kit))
	return by.slice(0, 3 + rng.randi() % 3).map(func(r: Array) -> int: return r[0])


func _gap(a: Array, b: Array, kit: Array[ItemDef]) -> int:
	var best := 99
	for p in kit[a[0]].cells_rotated(a[2]):
		for q in kit[b[0]].cells_rotated(b[2]):
			var d := (p + (a[1] as Vector2i) - q - (b[1] as Vector2i)).abs()
			best = mini(best, d.x + d.y)
	return best
#endregion


static func _down(a: Array, b: Array) -> bool:
	return a[0] > b[0]


## 没有特别的包时的好摆法：撒一把，再从最好的八种各挪一两件试。返回 [[粗分, 摆法], …]，好的在前
func _base(build: String, kit: Array[ItemDef], tries: int, steps: int) -> Array:
	var own: Array = []
	var rows: PackedStringArray = String(BUILDS[build]).split(" ")
	for i in rows.size() if tight < 0 else 0:
		var at := rows[i].get_slice("@", 1).split(",")
		own.append([i, Vector2i(int(at[0]) + 1, int(at[1]) + 1), 0])
	var all := range(kit.size())
	var out: Array = []
	for t in tries:
		var mine: Array = own if t % 2 == 0 else []
		_lay(null, [], mine, kit)
		var l := _scatter(_board_now, kit, mine, _shuffled(all.slice(mine.size())))
		if not l.is_empty():
			out.append([_quick(_board_now), l])
	out.sort_custom(_down)
	out = out.slice(0, 8)
	for t in steps * 2:
		_nudge(null, [], out, t % out.size(), kit)
	out.sort_custom(_down)
	return out


## 从第 [param at] 种摆法挪一两件，好了就换掉它
func _nudge(def: ItemDef, seats: Array, rows: Array, at: int, kit: Array[ItemDef]) -> void:
	var moved := _shuffled(range(kit.size())).slice(0, 1 + rng.randi() % 2) if tight < 0 else _cluster(rows[at][1], kit)
	if not _lay(def, seats, (rows[at][1] as Array).filter(func(r: Array) -> bool: return not moved.has(r[0])), kit):
		return
	var spots: Array[Vector2i] = []
	for seat: Array in seats:
		for c in def.cells_rotated(seat[1]):
			spots.append(c + seat[0])
	var l := _scatter(_board_now, kit, (rows[at][1] as Array).filter(func(r: Array) -> bool: return not moved.has(r[0])), moved, spots)
	if l.is_empty():
		return
	var s := _quick(_board_now)
	if s > rows[at][0]:
		rows[at] = [s, l] + (rows[at] as Array).slice(2)


## 铺上这只包：好摆法不动，包挪到每个位置都看一眼，装进去的东西不一样的才试打；最好的三种再各挪几件
func _with_bag(def: ItemDef, kit: Array[ItemDef], pool_of: Array, steps: int) -> Dictionary:
	var seen := {}
	var rows: Array = []
	var fixed := not PLACED.has(PackRules.kind_of(def))     # 只看装着谁，不看放在哪几格
	var rift := PackRules.kind_of(def) == PackRules.RIFT
	var on_best: Array = []     # 普通包里最好的那种摆法，铺上这只包最好的一种
	var turned := {}
	for n in pool_of.size():
		var layout: Array = pool_of[n][1]
		var spots: Array = []
		if rift:
			for t in 25:
				spots.append([[_spot(), rng.randi() % 4], [_spot(), rng.randi() % 4]])
		else:
			for rot in 4:
				var cells := def.cells_rotated(rot)
				if fixed:     # 转过来一个样的不重复试
					if turned.get(cells, rot) != rot:
						continue
					turned[cells] = rot
				for y in field.y:
					for x in field.x:
						spots.append([[Vector2i(x, y), rot]])
		if not fixed:
			_mix(spots)
		var left := floori(float(LOOKS) / pool_of.size())
		for seats: Array in spots:
			if left <= 0:
				break
			var key := _inside(def, seats, layout, kit)
			if key.is_empty() or seen.has([n, key]):
				continue
			seen[[n, key]] = true
			if not _lay(def, seats, layout, kit):
				continue
			left -= 1
			rows.append([_quick(_board_now), layout, seats])
	rows.sort_custom(_down)
	for row: Array in rows:
		if is_same(row[1], best_plain) and on_best.is_empty():
			on_best = [row.duplicate()]
	rows = rows.slice(0, 3)
	if rows.is_empty():
		return {"power": NAN, "plain": -INF, "note": "放不进"}
	for t in steps:
		_nudge(def, rows[t % rows.size()][2], rows, t % rows.size(), kit)
	rows.sort_custom(_down)
	var best := {"power": -INF, "plain": -INF, "note": ""}
	for row: Array in rows.slice(0, 2) + on_best:     # 同一种摆法换回普通包也量一次，差的才算包的
		_lay(null, [], row[1], kit)
		var plain: float = maxf(best["plain"], _measure(_board_now))
		best["plain"] = plain
		_lay(def, row[2], row[1], kit)
		var p := _measure(_board_now)
		if p > best["power"]:
			var bag := _board_now.get_item(_board_now.bag_at(row[2][0][0] + def.cells_rotated(row[2][0][1])[0]))
			best = {"power": p, "plain": plain, "note": "+".join(_board_now.contents_of(bag.uid).map(func(u: int) -> String: return _board_now.get_item(u).def.display_name))}
	return best


func _mix(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var keep: Variant = a[i]
		a[i] = a[j]
		a[j] = keep


func _spot() -> Vector2i:
	return Vector2i(rng.randi() % field.x, rng.randi() % field.y)


## 哪几件整件在包里、压在包的哪几格（不看位置的包只记是哪几件）；一件都没有 = 空
func _inside(def: ItemDef, seats: Array, layout: Array, kit: Array[ItemDef]) -> String:
	var out: Array[String] = []
	for seat: Array in seats:
		var mine := {}
		for c in def.cells_rotated(seat[1]):
			mine[c + seat[0]] = true
			if not Rect2i(Vector2i.ZERO, field).has_point(c + seat[0]):
				return ""
		for row: Array in layout:
			if kit[row[0]].cells_rotated(row[2]).all(func(c: Vector2i) -> bool: return mine.has(c + row[1])):
				out.append("%d" % row[0] if not PLACED.has(PackRules.kind_of(def)) else "%d %s %d" % [row[0], row[1] - seat[0], seat[1]])
			elif PLACED.has(PackRules.kind_of(def)):
				for c in kit[row[0]].cells_rotated(row[2]):
					if mine.has(c + row[1]):
						out.append("%d~%s %d" % [row[0], c + row[1] - seat[0], seat[1]])
	return "|".join(out)


func _measure(g: GridInventory) -> float:
	var t := Time.get_ticks_msec()
	var p := _power(_spec(g))
	spent[3] += Time.get_ticks_msec() - t
	return p


func _shuffled(a: Array) -> Array:
	var out := a.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var keep: int = out[i]
		out[i] = out[j]
		out[j] = keep
	return out


func _quick(g: GridInventory) -> float:
	var t := Time.get_ticks_msec()
	var spec := _spec(g)
	spent[1] += Time.get_ticks_msec() - t
	t = Time.get_ticks_msec()
	var n := 0.0
	for key: Array in foes:     # 粗挑：每档只打一个对手
		if key[2] == 0 and key[1] == FOES[key[0]][0]:
			var ctx := _fight(spec, foes[key], LONG, LONG, 0, 8.0)
			n += _lost(ctx.sides[1], &"hp") + _lost(ctx.sides[1], &"armor") - _lost(ctx.sides[0], &"hp")
	n = n / FOES.size() + StatMath.to_float(spec.max_hp)
	spent[2] += Time.get_ticks_msec() - t
	spent[0] += 1
	return n


func _spec(g: GridInventory) -> CombatantSpec:
	var spec := BattleCompiler.compile_board(g)
	var more := PackRules.armor(g, COINS)
	if more > 0:
		var inp := CompileInput.of(null, [] as Array[StatModifier], [] as Array[AbilityRule])
		inp.faith = FaithState.board_tag(g)
		inp.baseline_mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.ADD, float(more)))
		spec = BattleCompiler.compile(g, inp)
	spec.max_hp += StatMath.from_float(HP - float(CombatantBaseline.default_baseline().base_stats["max_hp"]))
	return spec
#endregion


## 打得过多强的：每个对手把生命放大到刚好打不赢，倍数的对数取平均
func _power(spec: CombatantSpec) -> float:
	var sum := 0.0
	for key: Array in foes:
		var at: float = near.get(key, 0.0)
		var up := _beats(spec, key, at)
		var step := 0.12
		while absf(at) < 6.0 and _beats(spec, key, at + (step if up else -step)) == up:
			at += step if up else -step
			step *= 2.0
		var lo := at if up else at - step
		var hi := at + step if up else at
		while hi - lo > 0.03:
			var mid := (lo + hi) / 2.0
			if _beats(spec, key, mid):
				lo = mid
			else:
				hi = mid
		near[key] = (lo + hi) / 2.0
		sum += near[key]
	return sum / foes.size()


func _beats(spec: CombatantSpec, key: Array, at: float) -> bool:
	_fight(spec, foes[key], MINE[key[0]], exp(at), key[2], BattleSim.DEFAULT_TIME_LIMIT)
	return won
