## MAP06-B：根须。章节写了 [member ChapterDef.root_rule] 才装（[method RunState.install_modules]），别的章节没有这个模块。
##
## - **长**：每走几步在背包的空格里长一格，先挨着旧的长；没有空格就不长，也不补长。
## - **拔**：上下左右连着的算一片，拔一片花行动钟（[method pull]），老根换成材料放在地上；站在休息点免费，也能一次拔光（[method pull_all]）。
## - **战斗**：挨着武器的根须拖慢它（[method compile_into]）。
## - **撤离**：剩下的自动拔掉，换来的放得下就带走（[method settle]）。
class_name RootModule
extends RunModule

const ID := &"roots"
const REASON := &"roots"
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

## 这一段路长出了 [param cells] 这几格
signal grown(cells: Array[Vector2i])
## MAP06-E 修枝刀：走着走着自动收了一片，[param items] 放在脚下的地上
signal gathered(items: Array[ItemInstance])

## MAP06-E：棋盘上带着它，拔根不花行动钟，够换一块的那一片自动收
const KNIFE := &"pruning_knife"

var rule: RootRule = null
## TROPHY-01：这张图本来不长根须，只有搬着的大件会让它长
var only_grown := false
## 离上次长攒了几步
var steps: int = 0
## 该长几次了（长不出来的也算），挑格子的种子用它
var turns: int = 0
## MAP06-E：点过【留着】的格子，它所在的那一片不自动收
var kept: Array[Vector2i] = []


static func make(p_rule: RootRule) -> RootModule:
	var m := RootModule.new()
	m.rule = p_rule
	return m


## 这一局的根须（这一章没有、停用了都返回 null）
static func of(run: RunState) -> RootModule:
	var m := run.module(ID) as RootModule if run != null else null
	return m if m != null and not m.paused else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if not run.walking.is_connected(_on_walking):
		run.walking.connect(_on_walking)
	if run.storage != null and not run.storage.changed.is_connected(_on_ground_changed):
		run.storage.changed.connect(_on_ground_changed)
	if run.hooks != null:
		run.hooks.register(&"root_cells", func() -> int: return 0 if paused else run.board.root_cells().size())


func to_dict() -> Dictionary:
	var out := {"steps": steps, "turns": turns}
	if not kept.is_empty():
		out["kept"] = kept.map(func(c: Vector2i) -> Array: return [c.x, c.y])
	return out


func restore(d: Dictionary) -> void:
	steps = clampi(int(d.get("steps", 0)), 0, maxi(0, rule.steps_per_root - 1))
	turns = maxi(0, int(d.get("turns", 0)))
	kept.clear()
	for v: Variant in d.get("kept", []):
		if v is Array and (v as Array).size() == 2:
			kept.append(Vector2i(int(v[0]), int(v[1])))


#region 长
func _on_walking(intent: MoveIntent) -> void:
	if paused or intent.kind != MoveIntent.STEP or _run.is_over():
		return
	var out: Array[Vector2i] = []
	var food := FoodModule.of(_run)     # DISH-01 莓子蜜：头几步不长
	var calm := food.road_left(DishRoad.ROOTS) if food != null else 0
	if calm > 0:
		food.use_road(DishRoad.ROOTS, intent.passes_through.size() + 1)
	for i in intent.passes_through.size() + 1:
		_run.board.age_roots(1)
		if i < calm or only_grown:
			continue
		steps += 1
		if steps < maxi(1, rule.steps_per_root):
			continue
		steps = 0
		if OldMapEvents.root_waits(_run, turns):     # EVENT-MORE-03：门修好了，隔一次长一次
			turns += 1
			continue
		var c := _grow()
		if c.x >= 0:
			out.append(c)
	if not out.is_empty():
		grown.emit(out)
	_gather()


## TROPHY-01：另外长一格。长出来了返回 true
func grow_one() -> bool:
	var c := _grow()
	if c.x >= 0:
		grown.emit([c] as Array[Vector2i])
	return c.x >= 0


## 长一格；没有空格返回 (−1, −1)，这一次就算过去了
func _grow() -> Vector2i:
	turns += 1
	var board := _run.board
	var near: Array[Vector2i] = []
	var free: Array[Vector2i] = []
	for y in board.size.y:
		for x in board.size.x:
			var c := Vector2i(x, y)
			if board.bag_at(c) == GridInventory.EMPTY_UID or board.cell_uid(c) != GridInventory.EMPTY_UID:
				continue
			free.append(c)
			if DIRS.any(func(d: Vector2i) -> bool: return board.root_age(c + d) >= 0):
				near.append(c)
	var pool := near if not near.is_empty() else free
	if pool.is_empty():
		return Vector2i(-1, -1)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:roots:%d" % [_run.run_seed, turns])
	var at := pool[rng.randi_range(0, pool.size() - 1)]
	board.add_root(at)
	return at


## EVENT-MORE-03：当场长 [param n] 格，返回真长了几格
func sprout(n: int) -> int:
	var out: Array[Vector2i] = []
	for i in n:
		var c := _grow()
		if c.x >= 0:
			out.append(c)
	if not out.is_empty():
		grown.emit(out)
	return out.size()


## EVENT-MORE-03：白收掉 [param n] 格，先收新长的（老的留着还能换材料）。返回真收了几格
func trim(n: int) -> int:
	var cells := _run.board.root_cells()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var x := _run.board.root_age(a)
		var y := _run.board.root_age(b)
		return x < y if x != y else (a.y < b.y or (a.y == b.y and a.x < b.x)))
	cells = cells.slice(0, n)
	_run.board.remove_roots(cells)
	return cells.size()


func _on_ground_changed() -> void:
	_run.board.forget_pulled()


func is_old(c: Vector2i) -> bool:
	return _run.board.root_age(c) >= rule.old_after
#endregion


#region 拔
## [param at] 所在的那一片（上下左右连着的）；没有根须是空的
func cluster(at: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _run.board.root_age(at) < 0:
		return out
	out.append(at)
	var i := 0
	while i < out.size():
		for d in DIRS:
			var n := out[i] + d
			if _run.board.root_age(n) >= 0 and not out.has(n):
				out.append(n)
		i += 1
	return out


## 背包里的每一片
func clusters() -> Array:
	var out: Array = []
	var seen := {}
	for c in _run.board.root_cells():
		if seen.has(c):
			continue
		var one := cluster(c)
		for p in one:
			seen[p] = true
		out.append(one)
	return out


## 这一片拔了换几块
func knots_of(cells: Array[Vector2i]) -> int:
	if _run.items == null or _run.items.get_def(rule.knot_item) == null:
		return 0
	@warning_ignore("integer_division")
	return cells.filter(is_old).size() / maxi(1, rule.cells_per_knot)


## 带着修枝刀（标了不参战的也算带着，押出去的不算）
func has_knife() -> bool:
	return _run.board.items().any(func(it: ItemInstance) -> bool: return it.def != null and it.def.id == KNIFE and not it.is_staked())


## 这一片点过【留着】
func is_kept(cells: Array[Vector2i]) -> bool:
	return cells.any(func(c: Vector2i) -> bool: return kept.has(c))


## 点一下【留着】，再点一下取消。长到一起的两片算一片，有一格留着就都留着
func toggle_kept(at: Vector2i) -> void:
	var cells := cluster(at)
	if cells.is_empty():
		return
	if is_kept(cells):
		kept = kept.filter(func(c: Vector2i) -> bool: return not cells.has(c))
	else:
		kept.append(at)
	_run.board.changed.emit()


## 修枝刀：够换一块的那几片收掉，换来的放在脚下。地上放不下就先不收
func _gather() -> void:
	kept = kept.filter(func(c: Vector2i) -> bool: return _run.board.root_age(c) >= 0)
	if not has_knife():
		return
	var ns := NodeStorageModule.of(_run)
	var got: Array[ItemInstance] = []
	for one: Array[Vector2i] in clusters():
		var n := knots_of(one)
		# 这个点上原来留着的东西还没回到地上，给它们留好位置
		var waiting := ns.stored_at(_run.travel.current_id).size() if ns != null else 0
		if n <= 0 or is_kept(one) or not _run.storage.room_for(waiting + n):
			continue
		_run.board.remove_roots(one)
		Feats.on_pulled(_run, one.size())     # COMM-02
		got.append_array(_hand_over(n))
	if not got.is_empty():
		gathered.emit(got)


func at_rest() -> bool:
	return _run.current_node() != null and NodeEvents.effective_type(_run.current_node()) == &"rest"


## 现在拔一片花几点行动钟
func cost() -> int:
	return 0 if at_rest() or has_knife() else rule.pull_cost


## 站在地图上，没有战斗、事件、搜刮等着
func can_pull() -> bool:
	return not paused and _run.phase == RunState.Phase.ON_MAP and not _run.is_over() and not FieldRest.busy(_run) and not _run.in_hideout()


## 拔之前写给玩家看的账，只算不动。reason 空 = 能拔：gone 没有根须 / busy 现在不行 / no_time 拔了倒计时就耗尽
func preview(at: Vector2i) -> Dictionary:
	var cells := cluster(at)
	var out := {"reason": "", "cells": cells, "knots": knots_of(cells), "cost": cost(), "closing_extract": -1}
	if cells.is_empty():
		out["reason"] = "gone"
	elif not can_pull():
		out["reason"] = "busy"
	elif int(out["cost"]) > 0:
		var cd := CountdownModule.of(_run)
		if cd != null and cd.has_countdown() and not cd.paused:
			var after := maxi(0, cd.limit() - cd.spent_at(_run.travel.clock.total + int(out["cost"])))
			out["closing_extract"] = cd.closes_between(cd.left(), after)
			if after == 0:
				out["reason"] = "no_time"
	return out


## 拔掉这一片：换来的放在地上，再花行动钟（侵蚀、猎手、倒计时照走）。返回 [method preview] 那份账，外加 ok 和 items
func pull(at: Vector2i) -> Dictionary:
	var out := preview(at)
	out["ok"] = String(out["reason"]) == ""
	out["items"] = [] as Array[ItemInstance]
	if not out["ok"]:
		return out
	var old := (out["cells"] as Array).filter(is_old).size()
	_run.board.remove_roots(out["cells"])
	Feats.on_pulled(_run, (out["cells"] as Array).size())     # COMM-02
	out["items"] = _hand_over(int(out["knots"]))
	if int(out["cost"]) > 0:
		_run.wait_in_place(int(out["cost"]), REASON)
	out["house"] = RootHouse.pulled(_run, old)     # HIDDEN-06
	return out


## 不花行动钟的时候一次拔光。没有根须、要花行动钟时什么也不做
func pull_all() -> Dictionary:
	var out := {"ok": false, "reason": "busy", "knots": 0, "items": [] as Array[ItemInstance]}
	if _run.board.root_cells().is_empty():
		out["reason"] = "gone"
	elif can_pull() and cost() == 0:
		out["knots"] = all_knots()
		var old: int = clusters().map(func(one: Array) -> int: return one.filter(is_old).size()).max()
		for one: Array[Vector2i] in clusters():
			Feats.on_pulled(_run, one.size())     # COMM-02
		_run.board.remove_roots(_run.board.root_cells())
		out["items"] = _hand_over(int(out["knots"]))
		out["ok"] = true
		out["reason"] = ""
		out["house"] = RootHouse.pulled(_run, old)     # HIDDEN-06
	return out


func all_knots() -> int:
	var n := 0
	for one: Array[Vector2i] in clusters():
		n += knots_of(one)
	return n


func _hand_over(n: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for i in n:
		var inst := ItemInstance.create(_run.items.get_def(rule.knot_item))
		if _run.storage.insert(inst) or _run.board.try_add(inst):
			out.append(inst)
	return out


## 一局结束：根须都没了。撤离的那一下老根照样换，放得下就带走
func settle(extracted: bool) -> void:
	var n := all_knots() if extracted and not paused else 0
	_run.board.remove_roots(_run.board.root_cells())
	for i in n:
		if not _run.board.try_add(ItemInstance.create(_run.items.get_def(rule.knot_item))):
			return
#endregion


func weight() -> int:
	return _run.board.root_cells().size() * rule.root_weight


## 有几格根须挨着这一件
func touching(inst: ItemInstance) -> int:
	var seen := {}
	for c in inst.cells():
		for d in DIRS:
			var p := inst.origin + c + d
			if _run.board.root_age(p) >= 0:
				seen[p] = true
	return seen.size()


## 这一件被拖慢多少（百分数，不受影响是 0）
func slow_of(inst: ItemInstance) -> float:
	if inst == null or inst.def == null or not inst.def.tags.has(&"weapon") or String(inst.def.material) in rule.root_spares:
		return 0.0
	return touching(inst) * rule.root_haste


func compile_into(input: CompileInput) -> void:
	for raw in _run.board.items():
		var inst := raw as ItemInstance
		var slow := slow_of(inst)
		if slow == 0.0:
			continue
		var mods: Array = input.item_mods.get(inst.uid, [])
		mods.append(StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, slow))
		input.item_mods[inst.uid] = mods
