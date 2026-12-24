## HIDDEN-07 晃货舱：搁浅船骸的隐藏区（设计稿 docs/plans/2026-12-23-hulk-extras.md 第一节）。
##
## 没有投放：玩家站在最底层的低舷上，等船从歪变平，脚下那个点就露出门，每局一次（[HullModule] 每走一下行动钟来问）。
## 里面一块 [constant SIZE] 的地板，五只箱子、三根柱子，四面各一扇舱口、只开一扇。花一步行动钟往一边压，
## 所有箱子一起滑，碰到墙、柱子或别的箱子才停；整只对着开着的舱口就滑出去，归玩家。
## 状态是 [member RunState.rolling_hold] 这个字典，每一下都落盘，读档不能反悔；箱子里是什么、摆在哪由种子定
class_name RollingHold
extends RefCounted

const SIZE := Vector2i(6, 5)
const HATCH := 2
const PILLARS := 3
const PUSHES := 6
const PUSH_COST := 1
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
## 五只箱子多大（长的那两只横竖都有）
const BOXES: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 2), Vector2i(2, 2)]
const COINS := 40
## 武器、盾、背包、护甲最低几档
const FLOOR := 1
## 稀有度每高一档，出现的机会变成几分之一
const STEEP := 8.0
## 最好走法至少拿得到几只；五只全拿得到的，这么多里只留一间
const LEAST := 2
const RARE_FULL := 4
const REASON := &"rolling_hold"
## 提示：没到时候 / 等着说 / 说过了
enum { QUIET, DUE, TOLD }


#region 找到门
static func is_low(run: RunState, node: MapNode, low: int) -> bool:
	return low != BoardSlide.FLAT and node != null and int(node.layout.get("row", -1)) == int(run.map.layout_meta.get("rows", 0)) - 1 \
		and signi(int(node.layout.get("side", 0))) == low


static func _state(run: RunState) -> Dictionary:
	if run.rolling_hold.is_empty():
		run.rolling_hold = {"hint": QUIET, "door": QUIET}
	return run.rolling_hold


static func found(run: RunState) -> bool:
	return run != null and run.rolling_hold.has("node")


## 待在一个点上、行动钟从 [param from] 走到 [param to]：中间有一下是从歪变平，门就开在这里
static func ticked(run: RunState, hull: HullModule, from: int, to: int) -> void:
	if found(run) or run.is_over() or not Pace.on(run, "hidden_places"):
		return
	var n := run.current_node()
	if n == null or n.type == &"core" or n.id in run.map.goal_ids:
		return
	for at in range(from + 1, to + 1):
		if hull.low_at(at) == BoardSlide.FLAT and is_low(run, n, hull.low_at(at - 1)):
			_state(run).door = DUE
			run.rolling_hold.merge(_make(run, n.id))
			return


## 在最底层歪着的时候开始搜索：欠一句提示，每局一次
static func searched(run: RunState, node: MapNode, low: int) -> void:
	if found(run) or not Pace.on(run, "hidden_places") or low == BoardSlide.FLAT or node == null or int(node.layout.get("row", -1)) != int(run.map.layout_meta.get("rows", 0)) - 1:
		return
	if run.rolling_hold.is_empty():
		_state(run).hint = DUE


## 地图空下来时问一次有没有话要说：open 门露出来了 / hint 提示 / 空。说过就记下
static func news(run: RunState) -> StringName:
	if run == null or run.rolling_hold.is_empty():
		return &""
	for key: String in ["door", "hint"]:
		if run.rolling_hold[key] == DUE:
			run.rolling_hold[key] = TOLD
			if key == "door":
				run.rolling_hold.hint = TOLD
			return &"open" if key == "door" else &"hint"
	return &""
#endregion


#region 舱室
static func _make(run: RunState, node: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rolling_hold:%d" % run.run_seed)
	var room := _lay(rng)
	room.merge({"node": node, "inside": false, "entered": false, "done": false, "pushes": 0, "goods": _fill(run, rng)})
	return room


## 摆一间：最好走法拿得到 [constant LEAST] 只以上
static func _lay(rng: RandomNumberGenerator) -> Dictionary:
	var room := {}
	for attempt in 300:
		room = _scatter(rng)
		var n := best(room, PUSHES)
		if n >= LEAST and (n < BOXES.size() or rng.randi_range(1, RARE_FULL) == 1):
			break
	return room


static func _scatter(rng: RandomNumberGenerator) -> Dictionary:
	var taken := {}
	var boxes: Array[Dictionary] = []
	for i in range(BOXES.size() - 1, -1, -1):     # 大的先摆
		var s := BOXES[i]
		if s.x != s.y and rng.randi_range(0, 1) == 1:
			s = Vector2i(s.y, s.x)
		boxes.push_front(_spot(rng, taken, s))
	var pillars: Array[int] = []
	for i in PILLARS:
		var p := _spot(rng, taken, Vector2i.ONE)
		pillars.append(int(p.y) * SIZE.x + int(p.x))
	var hatches: Array[int] = []
	for d in DIRS:
		hatches.append(rng.randi_range(0, (SIZE.x if d.x == 0 else SIZE.y) - HATCH))
	return {"boxes": boxes, "pillars": pillars, "hatches": hatches, "side": rng.randi_range(0, DIRS.size() - 1)}


static func _spot(rng: RandomNumberGenerator, taken: Dictionary, s: Vector2i) -> Dictionary:
	var spots: Array[Vector2i] = []
	for y in SIZE.y - s.y + 1:
		for x in SIZE.x - s.x + 1:
			if _cells(Vector2i(x, y), s).all(func(c: Vector2i) -> bool: return not taken.has(c)):
				spots.append(Vector2i(x, y))
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	for c in _cells(at, s):
		taken[c] = true
	return {"x": at.x, "y": at.y, "w": s.x, "h": s.y, "got": false}


static func _cells(at: Vector2i, s: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in s.y:
		for x in s.x:
			out.append(at + Vector2i(x, y))
	return out


static func rect_of(box: Dictionary) -> Rect2i:
	return Rect2i(box.x, box.y, box.w, box.h)


## 往 [param dir]（[constant DIRS] 的下标）压一下，每只箱子会停在哪：和 boxes 一一对应，滑出舱口的 got = true。不改 [param room]
static func slide(room: Dictionary, dir: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var full := {}
	for i: int in room.pillars:
		@warning_ignore("integer_division")
		full[Vector2i(i % SIZE.x, i / SIZE.x)] = true
	var order: Array[int] = []
	for i in room.boxes.size():
		out.append((room.boxes[i] as Dictionary).duplicate())
		if not out[i].got:
			order.append(i)
	var d := DIRS[dir]
	# 离那面墙近的先走：前面的停稳或滑出去了，后面的才知道能走多远
	order.sort_custom(func(a: int, b: int) -> bool: return _gap(out[a], d) < _gap(out[b], d))
	for i in order:
		var r := rect_of(out[i])
		while true:
			var next := Rect2i(r.position + d, r.size)
			if not Rect2i(Vector2i.ZERO, SIZE).encloses(next):
				if dir == int(room.side) and _in_hatch(r, d, room.hatches[dir]):
					out[i].got = true
				break
			if _cells(next.position, next.size).any(func(c: Vector2i) -> bool: return full.has(c)):
				break
			r = next
		out[i].x = r.position.x
		out[i].y = r.position.y
		if not out[i].got:
			for c in _cells(r.position, r.size):
				full[c] = true
	return out


## 朝 [param d] 那一头离墙还有几格
static func _gap(box: Dictionary, d: Vector2i) -> int:
	var r := rect_of(box)
	match d:
		Vector2i.UP:
			return r.position.y
		Vector2i.DOWN:
			return SIZE.y - r.end.y
		Vector2i.LEFT:
			return r.position.x
	return SIZE.x - r.end.x


static func _in_hatch(r: Rect2i, d: Vector2i, at: int) -> bool:
	var from := r.position.x if d.x == 0 else r.position.y
	var to := r.end.x if d.x == 0 else r.end.y
	return from >= at and to <= at + HATCH


## [param pushes] 次以内拿得到的每一种组合（箱子下标的位掩码）
static func reachable(room: Dictionary, pushes: int) -> Dictionary:
	var masks := {}
	var seen := {}
	var edge: Array = [room.boxes]
	for step in pushes + 1:
		var next: Array = []
		for boxes: Array in edge:
			var mask := 0
			for i in boxes.size():
				if boxes[i].got:
					mask |= 1 << i
			masks[mask] = true
			if step == pushes:
				continue
			var here := {"boxes": boxes, "pillars": room.pillars, "hatches": room.hatches, "side": room.side}
			for dir in DIRS.size():
				var after := slide(here, dir)
				var key := _key(after)
				if not seen.has(key):
					seen[key] = true
					next.append(after)
		edge = next
	return masks


static func _key(boxes: Array[Dictionary]) -> PackedByteArray:
	var out := PackedByteArray()
	for b in boxes:
		out.append(255 if b.got else int(b.y) * SIZE.x + int(b.x))
	return out


static func best(room: Dictionary, pushes: int) -> int:
	var most := 0
	for mask: int in reachable(room, pushes):
		var n := 0
		for i in BOXES.size():
			n += (mask >> i) & 1
		most = maxi(most, n)
	return most
#endregion


#region 箱子里
## 和 [constant BOXES] 一一对应
static func _fill(run: RunState, rng: RandomNumberGenerator) -> Array[Dictionary]:
	return [{"id": "ship_nail", "n": 2}, {"id": "tarred_rope", "n": 2}, {"id": _draw(run, rng, pool(run, true)), "n": 1},
		{"id": "", "n": COINS}, {"id": _draw(run, rng, pool(run, false)), "n": 1}]


static func _draw(run: RunState, rng: RandomNumberGenerator, ids: Array[String]) -> String:
	var weights: Array[float] = []
	for id in ids:
		weights.append(pow(STEEP, -run.items.get_def(StringName(id)).rarity))
	return ids[MapRng.pick_index(weights, rng)] if not ids.is_empty() else ""


## 长箱里的武器 / 大箱里的盾、背包和护甲：都从随机来源里挑
static func pool(run: RunState, weapon: bool) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in run.items.ids():
		var d := run.items.get_def(id)
		if d == null or d.is_commission() or d.rarity < FLOOR:
			continue
		var guard := d.is_bag or d.has_tag(&"shield") or d.has_tag(&"armor")
		if (d.has_tag(&"weapon") and not guard) if weapon else guard:
			out.append(String(id))
	out.sort()
	return out


static func value_of(run: RunState, one: Dictionary) -> int:
	return int(one.n) if String(one.id) == "" else ItemValue.of(run.items.get_def(StringName(String(one.id)))) * int(one.n)
#endregion


#region 进出
static func inside(run: RunState) -> bool:
	return run != null and bool(run.rolling_hold.get("inside", false))


static func _quiet(run: RunState) -> bool:
	return found(run) and StillLoft.settled(run) and run.current_node() != null and run.current_node().id == run.rolling_hold.node


static func can_enter(run: RunState) -> bool:
	return _quiet(run) and not run.rolling_hold.done and not inside(run)


static func enter(run: RunState) -> bool:
	if not can_enter(run):
		return false
	run.rolling_hold.inside = true
	run.rolling_hold.entered = true
	return true


## 走了门就关上，剩下的拿不到了
static func leave(run: RunState) -> bool:
	if not inside(run) or not _quiet(run):
		return false
	run.rolling_hold.inside = false
	run.rolling_hold.done = true
	if run.rolling_hold.pushes > 0:
		SidePick.offer(run, &"rolling_hold")
	return true


static func pushes_left(run: RunState) -> int:
	return maxi(0, PUSHES - int(run.rolling_hold.pushes))


static func got_count(run: RunState) -> int:
	return (run.rolling_hold.get("boxes", []) as Array).filter(func(b: Dictionary) -> bool: return b.got).size()


## 能不能往这边压：还有次数，而且至少有一只会动
static func can_push(run: RunState, dir: int) -> bool:
	return inside(run) and _quiet(run) and pushes_left(run) > 0 and dir >= 0 and dir < DIRS.size() \
		and _key(slide(run.rolling_hold, dir)) != _key(_typed(run.rolling_hold.boxes))


static func _typed(boxes: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(boxes)
	return out


## 压一下：箱子滑过去，滑出舱口的当场打开、东西掉到地上（钱进钱包），再走一步行动钟（时间用完就是行动失败）。返回掉下来的东西
static func push(run: RunState, dir: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not can_push(run, dir):
		return out
	var was: Array = run.rolling_hold.boxes
	var now := slide(run.rolling_hold, dir)
	run.rolling_hold.boxes = now
	run.rolling_hold.pushes += 1
	for i in now.size():
		if not now[i].got or was[i].got:
			continue
		var good: Dictionary = run.rolling_hold.goods[i]
		if String(good.id) == "":
			run.wallet.earn(int(good.n), REASON)
			continue
		for k in int(good.n):
			out.append(_drop(run, StringName(String(good.id))))
	Feats.on_crates(run, got_count(run))
	run.travel.wait(PUSH_COST, REASON)
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.evaluate_status()
	return out


static func _drop(run: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	run.record_source(inst, "loot")
	run.note_found(inst)
	if not run.storage.insert(inst):
		run.leave_on_node(run.rolling_hold.node, [inst])     # 地上满了：压在这个点上，腾开了再捡
	return inst
#endregion


#region 存档
## 读回来的不合法就当这一局没找到过
static func read(run: RunState, raw: Variant) -> Dictionary:
	if not raw is Dictionary or run.map == null or run.travel == null or HullModule.of(run) == null:
		return {}
	var d := raw as Dictionary
	for key: String in ["hint", "door"]:
		if not _within(d.get(key), QUIET, TOLD):
			return {}
	var s := {"hint": int(d.hint), "door": int(d.door)}
	if not d.has("node"):
		return s if s.door == QUIET else {}
	for key: String in ["inside", "entered", "done"]:
		if not d.get(key) is bool:
			return {}
		s[key] = d[key]
	if s.door == QUIET or not _whole(d.get("node")) or not run.map.has_node(int(d.node)) or not _within(d.get("pushes"), 0, PUSHES) or not _within(d.get("side"), 0, DIRS.size() - 1):
		return {}
	s.merge({"node": int(d.node), "pushes": int(d.pushes), "side": int(d.side)})
	if (s.inside and (s.done or s.node != run.travel.current_id)) or ((s.inside or s.done or s.pushes > 0) and not s.entered):
		return {}
	for key: String in ["boxes", "goods", "pillars", "hatches"]:
		if not d.get(key) is Array:
			return {}
	if d.boxes.size() != BOXES.size() or d.goods.size() != BOXES.size() or d.pillars.size() != PILLARS or d.hatches.size() != DIRS.size():
		return {}
	var taken := {}
	var pillars: Array[int] = []
	for i in d.pillars:
		if not _within(i, 0, SIZE.x * SIZE.y - 1) or int(i) in pillars:
			return {}
		pillars.append(int(i))
		@warning_ignore("integer_division")
		taken[Vector2i(int(i) % SIZE.x, int(i) / SIZE.x)] = true
	var hatches: Array[int] = []
	for i in DIRS.size():
		if not _within(d.hatches[i], 0, (SIZE.x if DIRS[i].x == 0 else SIZE.y) - HATCH):
			return {}
		hatches.append(int(d.hatches[i]))
	var boxes: Array[Dictionary] = []
	for i in BOXES.size():
		var one: Variant = d.boxes[i]
		if not one is Dictionary or not one.get("got") is bool or not ["x", "y", "w", "h"].all(func(k: String) -> bool: return _whole(one.get(k))):
			return {}
		var box := {"x": int(one.x), "y": int(one.y), "w": int(one.w), "h": int(one.h), "got": one.got}
		if Vector2i(box.w, box.h) != BOXES[i] and Vector2i(box.h, box.w) != BOXES[i] or box.got and s.pushes == 0:
			return {}
		if not Rect2i(Vector2i.ZERO, SIZE).encloses(rect_of(box)):
			return {}
		if not box.got:
			for c in _cells(Vector2i(box.x, box.y), Vector2i(box.w, box.h)):
				if taken.has(c):
					return {}
				taken[c] = true
		boxes.append(box)
	var goods: Array[Dictionary] = []
	for one in d.goods:
		if not one is Dictionary or not one.get("id") is String or not _within(one.get("n"), 1, COINS) or (one.id != "" and run.items.get_def(StringName(one.id)) == null):
			return {}
		goods.append({"id": one.id, "n": int(one.n)})
	s.merge({"pillars": pillars, "hatches": hatches, "boxes": boxes, "goods": goods})
	return s


static func _whole(v: Variant) -> bool:
	return (v is int or v is float) and float(v) == floorf(float(v))


static func _within(v: Variant, low: int, high: int) -> bool:
	return _whole(v) and int(v) >= low and int(v) <= high
#endregion
