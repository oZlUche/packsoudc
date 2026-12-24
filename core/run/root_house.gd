## HIDDEN-06 根下人家：缠根林海的隐藏区（设计稿 docs/plans/2026-12-23-wood-hidden.md）。
##
## 没有投放：玩家自己拔起一片至少 [constant OPEN_OLD] 格老根，脚下才露出洞口，每局一次。
## 里面一块 [constant SIZE] 的地板全盖着根须，压着五件东西。花一步行动钟砍开 2×2，一件的格子全露出来就掉到地上归玩家。
## 状态是 [member RunState.root_house] 这个字典，每一下都落盘，读档不能反悔；五件是什么、压在哪由种子定
class_name RootHouse
extends RefCounted

const OPEN_OLD := 5
## 拔到几格老根给一句提示
const HINT_OLD := 3
const SIZE := Vector2i(6, 5)
const CUT := Vector2i(2, 2)
const CUTS := 5
const KNIFE_CUTS := 1
const CUT_COST := 1
## 各类最低几档：护甲、盾和包优良以上，武器、饰物和贵重品稀有以上
const FLOOR := {&"armor": 1, &"guard": 1, &"weapon": 2, &"trinket": 2}
const KNOTS := 2
## 稀有度每高一档，出现的机会变成几分之一
const STEEP := 8.0
const REASON := &"root_house"


#region 开洞
## 拔完一片之后问一次，[param old] = 这一片有几格老根。返回 open 露出洞口 / hint 只给一句提示 / 空
static func pulled(run: RunState, old: int) -> StringName:
	if run == null or run.is_over() or not run.root_house.is_empty() or old < HINT_OLD or not Pace.on(run, "hidden_places"):
		return &""
	var n := run.current_node()
	if old < OPEN_OLD or n == null or n.type == &"core" or NodeEvents.effective_type(n) == &"extract":
		return &"hint"
	run.root_house = _make(run, n.id)
	return &"open"


static func _make(run: RunState, node: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("root_house:%d" % run.run_seed)
	return {"node": node, "inside": false, "entered": false, "done": false, "cuts": 0, "open": [] as Array[int], "items": _lay(run, rng)}


## 五件各选一件，大的先摆。摆不下、或者 [constant CUTS] 刀就能全拿的，整盘重来
static func _lay(run: RunState, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var picks: Array[Dictionary] = []
	for want: Array in [[&"armor", Vector2i(2, 3)], [&"guard", Vector2i(2, 2)], [&"weapon", Vector2i(1, 3)]]:
		_pick(run, rng, picks, pool(run, want[0]), want[1])
	var knot := RootModule.of(run).rule.knot_item if RootModule.of(run) != null else &""
	if run.items.get_def(knot) != null:
		picks.append({"id": String(knot), "n": KNOTS})
	_pick(run, rng, picks, pool(run, &"trinket"), Vector2i(1, 1))
	var out: Array[Dictionary] = []
	for attempt in 200:
		out = []
		var taken := {}
		for p in picks:
			var spots: Array[Dictionary] = []
			for rot in 4:
				for y in SIZE.y:
					for x in SIZE.x:
						var one := p.duplicate()
						one.merge({"x": x, "y": y, "rot": rot, "got": false})
						if cells_of(run, one).all(func(c: Vector2i) -> bool: return Rect2i(Vector2i.ZERO, SIZE).has_point(c) and not taken.has(c)):
							spots.append(one)
			if spots.is_empty():
				break
			out.append(spots[rng.randi_range(0, spots.size() - 1)])
			for c in cells_of(run, out[-1]):
				taken[c] = true
		if out.size() == picks.size() and not coverable(taken.keys(), CUTS):
			break
	return out


## [param n] 刀清不清得完这些格子
static func coverable(cells: Array, n: int) -> bool:
	if cells.is_empty():
		return true
	if n <= 0:
		return false
	var c: Vector2i = cells[0]
	for y in range(maxi(0, c.y - CUT.y + 1), mini(c.y, SIZE.y - CUT.y) + 1):
		for x in range(maxi(0, c.x - CUT.x + 1), mini(c.x, SIZE.x - CUT.x) + 1):
			var box := Rect2i(Vector2i(x, y), CUT)
			if coverable(cells.filter(func(p: Vector2i) -> bool: return not box.has_point(p)), n - 1):
				return true
	return false


static func _pick(run: RunState, rng: RandomNumberGenerator, picks: Array[Dictionary], ids: Array[String], want: Vector2i) -> void:
	var near := nearest(run, ids, want)
	if not near.is_empty():
		var weights: Array[float] = []
		for id in near:
			weights.append(pow(STEEP, -run.items.get_def(StringName(id)).rarity))
		picks.append({"id": near[MapRng.pick_index(weights, rng)], "n": 1})


## 这一类里会有的：都从随机来源里挑
static func pool(run: RunState, kind: StringName) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in run.items.ids():
		var d := run.items.get_def(id)
		if d == null or d.is_commission() or d.rarity < int(FLOOR[kind]):
			continue
		var fits := false
		match kind:
			&"armor":
				fits = d.has_tag(&"armor")
			&"guard":
				fits = d.is_bag or d.has_tag(&"shield")
			&"weapon":
				fits = d.has_tag(&"weapon") and not d.has_tag(&"shield")
			&"trinket":
				fits = d.has_tag(&"trinket") or d.has_tag(&"valuable")
		if fits:
			out.append(String(id))
	out.sort()
	return out


## 和 [param want] 形状最像的几件：正好一样的优先，没有就取差得最少的
static func nearest(run: RunState, ids: Array[String], want: Vector2i) -> Array[String]:
	var out: Array[String] = []
	var best := 1 << 30
	for id in ids:
		var shape := run.items.get_def(StringName(id)).shape
		var box := shape.size_rotated(0)
		var gap := mini(absi(box.x - want.x) + absi(box.y - want.y), absi(box.x - want.y) + absi(box.y - want.x)) + absi(shape.cells_rotated(0).size() - want.x * want.y)
		if gap < best:
			best = gap
			out.clear()
		if gap == best:
			out.append(id)
	return out


## 一件东西占地板上哪几格（两块根结挨着算一件）
static func cells_of(run: RunState, one: Dictionary) -> Array[Vector2i]:
	var at := Vector2i(one.x, one.y)
	var out: Array[Vector2i] = []
	if int(one.n) > 1:
		for i in int(one.n):
			out.append(at + (Vector2i(i, 0) if int(one.rot) % 2 == 0 else Vector2i(0, i)))
		return out
	for c: Vector2i in run.items.get_def(StringName(String(one.id))).shape.cells_rotated(one.rot):
		out.append(at + c)
	return out
#endregion


#region 进出
static func inside(run: RunState) -> bool:
	return run != null and bool(run.root_house.get("inside", false))


static func _quiet(run: RunState) -> bool:
	return run != null and not run.root_house.is_empty() and StillLoft.settled(run) and run.current_node() != null and run.current_node().id == run.root_house.node


static func can_enter(run: RunState) -> bool:
	return _quiet(run) and not run.root_house.done and not inside(run)


static func enter(run: RunState) -> bool:
	if not can_enter(run):
		return false
	run.root_house.inside = true
	run.root_house.entered = true
	return true


## 走了剩下的就没了，洞口合上
static func leave(run: RunState) -> bool:
	if not inside(run) or not _quiet(run):
		return false
	run.root_house.inside = false
	run.root_house.done = true
	if run.root_house.cuts > 0:
		SidePick.offer(run, &"root_house")
	return true
#endregion


#region 砍
static func cuts_left(run: RunState) -> int:
	var m := RootModule.of(run)
	return maxi(0, CUTS + (KNIFE_CUTS if m != null and m.has_knife() else 0) - int(run.root_house.cuts))


static func is_open(run: RunState, c: Vector2i) -> bool:
	return (run.root_house.open as Array).has(c.y * SIZE.x + c.x)


static func cut_cells(at: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in CUT.y:
		for x in CUT.x:
			out.append(at + Vector2i(x, y))
	return out


## 能不能在 [param at]（左上角）砍一刀：整块在地板里，而且底下还盖着东西没清
static func can_cut(run: RunState, at: Vector2i) -> bool:
	return inside(run) and _quiet(run) and cuts_left(run) > 0 and Rect2i(Vector2i.ZERO, SIZE).encloses(Rect2i(at, CUT)) \
		and cut_cells(at).any(func(c: Vector2i) -> bool: return not is_open(run, c))


## 这件露出了几格
static func shown(run: RunState, one: Dictionary) -> int:
	return cells_of(run, one).filter(func(c: Vector2i) -> bool: return is_open(run, c)).size()


## 砍一刀：清开 2×2，全露出来的当场掉到地上，再走一步行动钟（时间用完就是行动失败）。返回拿到的
static func cut(run: RunState, at: Vector2i) -> Array[ItemInstance]:
	var got: Array[ItemInstance] = []
	if not can_cut(run, at):
		return got
	for c in cut_cells(at):
		if not is_open(run, c):
			run.root_house.open.append(c.y * SIZE.x + c.x)
	run.root_house.cuts += 1
	for one: Dictionary in run.root_house.items:
		if one.got or shown(run, one) < cells_of(run, one).size():
			continue
		one.got = true
		for i in int(one.n):
			got.append(_drop(run, StringName(String(one.id))))
	run.travel.wait(CUT_COST, REASON)
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.evaluate_status()
	return got


static func _drop(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	run.record_source(inst, "loot")
	run.note_found(inst)
	if not run.storage.insert(inst):
		run.leave_on_node(run.root_house.node, [inst])     # 地上满了：压在这个点上，腾开了再捡
	return inst
#endregion


#region 存档
## 读回来的不合法就当这一局没开过洞口
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or run.map == null or run.travel == null or RootModule.of(run) == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["inside", "entered", "done"]:
		if not d.get(key) is bool:
			return {}
	if not _whole(d.get("node")) or not _whole(d.get("cuts")) or not d.get("open") is Array or not d.get("items") is Array:
		return {}
	var s := {"node": int(d.node), "inside": d.inside, "entered": d.entered, "done": d.done, "cuts": int(d.cuts), "open": [] as Array[int], "items": [] as Array[Dictionary]}
	if not run.map.has_node(s.node) or s.cuts < 0 or s.cuts > CUTS + KNIFE_CUTS:
		return {}
	if (s.inside and (s.done or s.node != run.travel.current_id)) or ((s.inside or s.done or s.cuts > 0) and not s.entered):
		return {}
	for i in d.open:
		if not _whole(i) or int(i) < 0 or int(i) >= SIZE.x * SIZE.y or int(i) in s.open:
			return {}
		s.open.append(int(i))
	if s.open.size() > s.cuts * CUT.x * CUT.y or (s.cuts > 0 and s.open.is_empty()):
		return {}
	var taken := {}
	for one in d.items:
		if not one is Dictionary or not one.get("id") is String or not one.get("got") is bool or run.items.get_def(StringName(one.id)) == null:
			return {}
		for key: String in ["n", "x", "y", "rot"]:
			if not _whole(one.get(key)):
				return {}
		var item := {"id": one.id, "n": int(one.n), "x": int(one.x), "y": int(one.y), "rot": int(one.rot), "got": one.got}
		if item.n < 1 or item.n > KNOTS or item.rot < 0 or item.rot > 3:
			return {}
		var bare := true
		for c in cells_of(run, item):
			if not Rect2i(Vector2i.ZERO, SIZE).has_point(c) or taken.has(c):
				return {}
			taken[c] = true
			bare = bare and (c.y * SIZE.x + c.x) in s.open
		if bare != item.got:
			return {}
		s.items.append(item)
	return s


static func _whole(v: Variant) -> bool:
	return (v is int or v is float) and float(v) == floorf(float(v))
#endregion
