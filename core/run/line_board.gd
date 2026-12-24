## LINE-01 传送带那块 6×4 的板子：机器在哪、路怎么走、东西经过机器变成什么。这里只有板子和东西，不认识背包和这一局。
##
## 东西从左边写死的那一行进来，朝右走；带子照原来的方向送一格，转角换方向，机器照原来的方向穿过去，从右边任意一行出去都算到头。
## 分拣只接从左边来的：一对、一捆、一叠分成两半，一半往上一半往下；单独一件走上面。
## 走着的是一「份」（[Load]）。这里改的都是副本，由 [LineTable] 换回去
class_name LineBoard
extends RefCounted

const SIZE := Vector2i(6, 4)
const BELTS := 5
const TURNS := 2
const PRESS := "press"
const SORT := "sort"
const DYE := "dye"
const PUNCH := "punch"
const MELT := "melt"
const PACK := "pack"
const MACHINES: Array[String] = [PRESS, SORT, DYE, PUNCH, MELT, PACK]
const BELT := "belt"
const TURN := "turn"
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
## 每块板子至少有一条路让一件东西经过这么多台
const MUST_PASS := 2
const TRIES := 4000
## 压机：矿石变锭，木头变板，草变绳
const PRESSED := {
	&"copper_ore": &"copper_ingot", &"iron_ore": &"steel_ingot", &"silver_ore": &"silver_ingot",
	&"oak_log": &"hardwood_plank", &"wooden_stick": &"seasoned_timber", &"straight_ash_branch": &"hardwood_plank",
	&"ironwood_branch": &"hardwood_plank", &"dried_herbs": &"rope_coil",
}

const STOP_GAP := "gap"       # 前面没有带子
const STOP_SIDE := "side"     # 转角、分拣的这一边不通


## 走在带子上的一份东西
class Load extends RefCounted:
	var units: Array[ItemInstance] = []
	var packed := false
	## 回炉得到的词条线索
	var clues: Array[String] = []

	func copy() -> Load:
		var out := Load.new()
		for u in units:
			out.units.append(u.layout_copy())
		out.packed = packed
		out.clues = clues.duplicate()
		return out


var entry := 0
var hue := 0
var seed_value := 0
var machines := {}     # Vector2i → 哪种
var laid := {}         # Vector2i → [BELT] / [TURN, 朝向]


#region 造一块
static func build(p_seed: int) -> LineBoard:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("line_board:%d" % p_seed)
	var b := LineBoard.new()
	b.seed_value = p_seed
	var kinds: Array[String] = [PRESS]     # 只有压机让东西更值钱，每块都有一台
	var rest := MACHINES.duplicate()
	rest.erase(PRESS)
	for k in rng.randi_range(1, 2):
		kinds.append(rest.pop_at(rng.randi_range(0, rest.size() - 1)))     # 先定有哪几台，再找摆得下的位置：难摆的不会被挤掉
	for i in TRIES:
		b.machines.clear()
		b.entry = rng.randi_range(0, SIZE.y - 1)
		b.hue = rng.randi_range(0, LineMarks.HUES.size() - 1)
		for kind in kinds:
			var at := Vector2i(rng.randi_range(0, SIZE.x - 1), rng.randi_range(0, SIZE.y - 1))
			while b.machines.has(at):
				at = Vector2i(rng.randi_range(0, SIZE.x - 1), rng.randi_range(0, SIZE.y - 1))
			b.machines[at] = kind
		if b.sound() and not b.solve(MUST_PASS).is_empty():
			return b
	push_error("流水线：%d 摆不出走得通的板子" % p_seed)
	return b


## 分拣得两半都出得去：正对着进口、靠右两列，上下都在板子里（转角一边一块，带子够）
func sound() -> bool:
	return machines.keys().all(func(c: Vector2i) -> bool: return machines[c] != SORT or (c.y == entry and c.x >= SIZE.x - 2 and c.y > 0 and c.y < SIZE.y - 1))


## 一条能让一件东西经过压机、连它至少 [param want] 台的摆法（格子 → 部件）；没有返回空。只读，不动 [member laid]
func solve(want: int) -> Dictionary:
	return _search(Vector2i(0, entry), Vector2i.RIGHT, BELTS, TURNS, want, {}, {})


func _search(at: Vector2i, dir: Vector2i, belts: int, turns: int, want: int, put: Dictionary, seen: Dictionary) -> Dictionary:
	if at.x >= SIZE.x:
		return put.duplicate() if want <= 0 and not put.is_empty() and machines.keys().all(func(c: Vector2i) -> bool: return machines[c] != PRESS or seen.has(c)) else {}
	if not inside(at) or seen.has(at):
		return {}
	seen[at] = true
	var got := {}
	if machines.has(at):
		if machines[at] != SORT:
			got = _search(at + dir, dir, belts, turns, want - 1, put, seen)
		elif dir == Vector2i.RIGHT:
			got = _search(at + Vector2i.UP, Vector2i.UP, belts, turns, want - 1, put, seen)
	else:
		if belts > 0:
			put[at] = [BELT]
			got = _search(at + dir, dir, belts - 1, turns, want, put, seen)
		for side: Vector2i in [Vector2i(dir.y, dir.x), -Vector2i(dir.y, dir.x)]:
			if got.is_empty() and turns > 0:
				put[at] = [TURN, turn_of(dir, side)]
				got = _search(at + side, side, belts, turns - 1, want, put, seen)
		put.erase(at)
	seen.erase(at)
	return got
#endregion


#region 铺路
static func inside(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < SIZE.x and c.y < SIZE.y


## 朝 [param from] 走进来、朝 [param to] 出去的转角是第几个朝向：第 k 个朝向通 DIRS[k] 和 DIRS[k + 1] 两边
static func turn_of(from: Vector2i, to: Vector2i) -> int:
	for k in 4:
		if from != to and [DIRS[k], DIRS[(k + 1) % 4]].has(-from) and [DIRS[k], DIRS[(k + 1) % 4]].has(to):
			return k
	return 0


## 朝 [param dir] 进这个朝向的转角，从哪边出去；进不去返回零
static func through(rot: int, dir: Vector2i) -> Vector2i:
	var a := DIRS[posmod(rot, 4)]
	var b := DIRS[posmod(rot + 1, 4)]
	return b if a == -dir else a if b == -dir else Vector2i.ZERO


func left(kind: String) -> int:
	return (BELTS if kind == BELT else TURNS) - laid.values().filter(func(p: Array) -> bool: return p[0] == kind).size()


## 铺一块。转角自己挑一个接得上路的朝向，之后可以再转
func lay(at: Vector2i, kind: String) -> bool:
	if not inside(at) or machines.has(at) or kind not in [BELT, TURN] or (laid.has(at) and laid[at][0] == kind) or left(kind) <= 0:
		return false
	if kind == BELT:
		laid[at] = [BELT]
		return true
	var best := -1
	var pick := 0
	for k in [3, 0, 1, 2]:
		laid[at] = [TURN, k]
		var far := reach()
		if far > best:
			best = far
			pick = k
	laid[at] = [TURN, pick]
	return true


func turn(at: Vector2i) -> bool:
	if not laid.has(at) or laid[at][0] != TURN:
		return false
	laid[at] = [TURN, (int(laid[at][1]) + 1) % 4]
	return true


func lift(at: Vector2i) -> bool:
	return laid.erase(at)


## 单独一件东西现在走得过几格（到头再加一截）
func reach() -> int:
	var probe := Load.new()
	var r := roll(probe, null)
	return (r["tracks"][0]["cells"] as Array).size() + (100 if r["ok"] else 0)
#endregion


#region 走一遍
## 送一份进去，看它走到哪。返回 `ok` 全都到了头；`tracks` 每一段路 `[{"cells", "after": 走完第几段接着走, "why": 停下的原因}]`；
## `out` 出来的几份；`passed` 经过的机器 `[{"at", "kind", "loads": 经过以后的样子}]`。
## [param items] = null 时只看路，不变东西
func roll(from: Load, items: ItemDatabase) -> Dictionary:
	var out := {"ok": true, "tracks": [], "out": [], "passed": []}
	var todo := [[Vector2i(0, entry), Vector2i.RIGHT, from.copy(), -1]]
	while not todo.is_empty():
		var row: Array = todo.pop_front()
		var at: Vector2i = row[0]
		var dir: Vector2i = row[1]
		var load_: Load = row[2]
		var cells: Array[Vector2i] = []
		var track := {"cells": cells, "after": row[3], "why": ""}
		(out["tracks"] as Array).append(track)
		while track["why"] == "":
			if at.x >= SIZE.x:
				(out["out"] as Array).append(load_)
				break
			if machines.get(at, "") == SORT:
				if dir != Vector2i.RIGHT:
					track["why"] = STOP_SIDE
					break
				cells.append(at)
				var halves := _split(load_)
				(out["passed"] as Array).append({"at": at, "kind": SORT, "loads": halves})
				var from_track := (out["tracks"] as Array).size() - 1
				for i in halves.size():
					var way := Vector2i.UP if i == 0 else Vector2i.DOWN
					todo.append([at + way, way, halves[i], from_track])
				break
			if machines.has(at):
				cells.append(at)
				if items != null:
					_work(machines[at], load_, items)
				(out["passed"] as Array).append({"at": at, "kind": machines[at], "loads": [load_.copy()]})
			elif not laid.has(at):
				track["why"] = STOP_GAP
				break
			elif laid[at][0] == TURN:
				var next := through(int(laid[at][1]), dir)
				if next == Vector2i.ZERO:
					track["why"] = STOP_SIDE
					break
				cells.append(at)
				dir = next
			else:
				cells.append(at)
			at += dir
			if cells.size() > SIZE.x * SIZE.y:
				track["why"] = STOP_SIDE
		if track["why"] != "":
			out["ok"] = false
	return out


## 分两半：一捆、一对各一件，一叠对半（单数多的在上面）；分不开的一份走上面
static func _split(load_: Load) -> Array:
	if load_.units.size() > 1:
		var a := Load.new()
		var b := Load.new()
		a.units.append(load_.units[0])
		b.units.append_array(load_.units.slice(1))
		a.clues = load_.clues
		return [a, b]
	var one: ItemInstance = load_.units[0] if not load_.units.is_empty() else null
	if one == null or one.def == null or not one.def.stackable or one.stack_count() < 2:
		return [load_]
	@warning_ignore("integer_division")
	var low := one.stack_count() / 2
	var half := one.layout_copy()
	half.uid = ItemInstance.NONE     # 真的分开时才给编号
	one.set_stack(one.stack_count() - low)
	half.set_stack(low)
	var rest := Load.new()
	rest.units.append(half)
	return [load_, rest]


func _work(kind: String, load_: Load, items: ItemDatabase) -> void:
	match kind:
		PACK:
			if can_pair(load_.units):
				load_.packed = true
		_:
			for i in load_.units.size():
				var u := load_.units[i]
				match kind:
					PRESS:
						var to := items.get_def(PRESSED.get(u.def.id, &""))
						if to != null:
							u.def = to
							u.rotation = 0
					DYE:
						if LineMarks.is_gear(u.def):
							LineMarks.dye(u, hue)
					PUNCH:
						if LineMarks.can_punch(u):
							LineMarks.punch(u)
					MELT:
						_melt(load_, i, items)


## 两件挨着、能打成一捆
static func can_pair(units: Array) -> bool:
	return units.size() == 2 and (units as Array).all(func(u: ItemInstance) -> bool: return is_goods(u)) and FoldedGoods.same(units[0], units[1])


static func is_goods(u: ItemInstance) -> bool:
	return u != null and u.def != null and u.def.has_tag(&"material") and not u.def.stackable and not FoldedGoods.held(u)


## 装备变成料；身上有词条的留一条线索。没有合适的料就原样过去
func _melt(load_: Load, i: int, items: ItemDatabase) -> void:
	var u := load_.units[i]
	var into := melted(u, items)
	if into == null:
		return
	var rolls: Array = ItemAffixes.of(u).get("rolls", [])
	if not rolls.is_empty():
		var pick := posmod(hash("line_melt:%d:%s" % [seed_value, u.def.id]), rolls.size())
		load_.clues.append(String((rolls[pick] as Dictionary).get("id", "")))
	var made := u.layout_copy()
	made.def = into
	made.rotation = 0
	made.state = {}
	if u.state.has(ItemInstance.BASIS_KEY):
		made.state[ItemInstance.BASIS_KEY] = u.state[ItemInstance.BASIS_KEY]     # 买来的本金还是本金
	load_.units[i] = made


## 这件装备回炉得什么料：同材质、不比它稀有、不比它值钱里最值钱的一份（一样值钱的按编号）。没有 = null
static func melted(u: ItemInstance, items: ItemDatabase) -> ItemDef:
	if u == null or not LineMarks.is_gear(u.def) or u.def.material == &"":
		return null
	var most := ItemValue.of_instance(u)
	var best: ItemDef = null
	for id in items.ids():
		var def := items.get_def(id)
		if def.material != u.def.material or not def.has_tag(&"material") or def.has_tag(&"no_random_source") or def.has_tag(&"component") \
				or def.stackable or def.rarity > u.def.rarity or ItemValue.of(def) > most or not fits(def):
			continue
		if best == null or ItemValue.of(def) > ItemValue.of(best) or (ItemValue.of(def) == ItemValue.of(best) and String(def.id) < String(best.id)):
			best = def
	return best


## 带子上走得下：1×1 到 1×3
static func fits(def: ItemDef) -> bool:
	var s := def.shape.size_rotated(0)
	return mini(s.x, s.y) == 1 and maxi(s.x, s.y) <= 3
#endregion


#region 存
func to_dict() -> Dictionary:
	var ms := []
	for c: Vector2i in machines:
		ms.append([c.x, c.y, machines[c]])
	var ps := []
	for c: Vector2i in laid:
		ps.append([c.x, c.y] + laid[c])
	return {"entry": entry, "hue": hue, "seed": seed_value, "machines": ms, "laid": ps}


static func from_dict(d: Dictionary) -> LineBoard:
	var b := LineBoard.new()
	b.entry = int(d.get("entry", 0))
	b.hue = int(d.get("hue", 0))
	b.seed_value = int(d.get("seed", 0))
	for m: Array in d.get("machines", []):
		b.machines[Vector2i(int(m[0]), int(m[1]))] = String(m[2])
	for p: Array in d.get("laid", []):
		b.laid[Vector2i(int(p[0]), int(p[1]))] = [String(p[2])] if String(p[2]) == BELT else [String(p[2]), int(p[3])]
	return b
#endregion
