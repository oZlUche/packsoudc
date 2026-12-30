## HANDS-01 要自己动手的四件事（docs/plans/2026-12-24-hands-on-events.md）：事件里给一块小板子，用背包里真有的东西去摆。
##
## 做法同矿车的车斗（[MineCart]）：放上去只是借用，收起、读档都退回原处；只有 [method judge] 标出来的那几件（`doomed`）做完会没。
## 洞的形状、天平的数都从这个点的种子算出来，不另外存，读档、重开都一样。成了由 [method NodeEvents.finish_hands] 结账。
## 这里只有摆法和账，不碰界面
class_name HandsTable
extends MineCart

const BRIDGE := &"event_hands_bridge"
const SCALE := &"event_hands_scale"
const WINDOW := &"event_hands_window"
const PICNIC := &"event_hands_picnic"
const EVENTS: Array[StringName] = [BRIDGE, SCALE, WINDOW, PICNIC]
const SIZES := {BRIDGE: Vector2i(5, 2), SCALE: Vector2i(3, 3), PICNIC: Vector2i(3, 3)}

const BRIDGE_MIN_WEIGHT := 2
const SCALE_RANGE := Vector2i(15, 30)
const SCALE_SLACK := 1
const SCALE_COINS := 60
const HOLES := 3
const HOLE_COINS := 45
## 桥：对岸的箱子里几件挑一件，每件值掉下去那件的几倍；凑不满就放宽；一件也没有就给钱。掉的不到底价按底价算
const PRIZES := 3
const PRIZE_RANGES := [Vector2(1.2, 1.6), Vector2(1.0, 2.0)]
const PRIZE_CAP := 3
const PRIZE_COINS := 1.4
const PRIZE_FLOOR := 60
## 一桌：管到这么多人，材料多回一份
const GUESTS_BONUS := 2
const GUESTS := 4
const MATERIALS: StringName = &"light_salvage"
## 洞的形状 → 抽中的份量：照背包里常见的形状配
const HOLE_SHAPES := [
	[[Vector2i(0, 0), Vector2i(1, 0)], 5],
	[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)], 4],
	[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], 3],
	[[Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)], 2],
	[[Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)], 1],
]

const WHY_FOOD := "food"

var kind: StringName = &""
var node: MapNode = null
## 窗上的三个洞，各是一串格子
var holes: Array = []
## 桥：掉哪一样、值多少 → 箱子里那几件，算过的记着
var _boxes := {}


#region 投放
## 新开的一局，别的事件都放好以后调。份额写在章节上（[member ChapterDef.hands_share]），用自己的随机数，没换到的点一概不动。返回换了几则
static func place(run: RunState) -> int:
	if run == null or run.map == null or run.chapter == null or run.node_rules == null or run.chapter.hands_share <= 0.0 or PuzzleSpot._fixed_map(run.chapter):
		return 0
	var left := EVENTS.duplicate()
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("hands_on:%d:%d" % [run.run_seed, id])
		if left.is_empty() or rng.randf() >= run.chapter.hands_share or not EventChain._plain_event(run, n):
			continue
		var eid: StringName = left.pop_at(rng.randi_range(0, left.size() - 1))
		n.content["event"] = String(eid)
	return EVENTS.size() - left.size()
#endregion


#region 开板子
static func kind_at(p_node: MapNode) -> StringName:
	var id := StringName(String(p_node.content.get("event", ""))) if p_node != null else &""
	return id if EVENTS.has(id) else &""


static func _rng(p_node: MapNode, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("hands:%s:%d" % [what, p_node.content_seed])
	return rng


## 天平左边写着几
static func target(p_node: MapNode) -> int:
	return _rng(p_node, "scale").randi_range(SCALE_RANGE.x, SCALE_RANGE.y)


## 三个洞的形状，各不相同，方向也是随机的
static func hole_shapes(p_node: MapNode) -> Array:
	var rng := _rng(p_node, "window")
	var pool := HOLE_SHAPES.duplicate()
	var out: Array = []
	for i in HOLES:
		var weights := PackedFloat32Array(pool.map(func(pair: Array) -> float: return pair[1]))
		var row: Array = pool.pop_at(rng.rand_weighted(weights))
		out.append(_turned(row[0], rng.randi_range(0, 3)))
	return out


static func _turned(cells: Array, times: int) -> Array:
	var out := cells.duplicate()
	for i in times:
		out = out.map(func(c: Vector2i) -> Vector2i: return Vector2i(-c.y, c.x))
	var corner: Vector2i = out.reduce(func(a: Vector2i, b: Vector2i) -> Vector2i: return Vector2i(mini(a.x, b.x), mini(a.y, b.y)))
	return out.map(func(c: Vector2i) -> Vector2i: return c - corner)


## 给人站着的这个点开一块板子；不是这四则返回 null
static func open(run: RunState) -> HandsTable:
	var here := run.current_node() if run != null else null
	var k := kind_at(here)
	if k == &"":
		return null
	var t := bare(here)
	t._board_up(run)
	return t


## 桥对岸的箱子：掉 [param falls]（没有东西会掉 = null）时能挑的那几件，按这个点的正常掉落抽。
## 只看这个点和掉的是什么，来回换、收起再开都是同样几件。返回 {`items` 编号, `coins` 一件都没有时给的钱}
func box(falls: ItemInstance, rules: SearchRules, items: ItemDatabase, depth: float) -> Dictionary:
	if falls == null:
		return {"items": [] as Array[StringName], "coins": PRIZE_FLOOR}
	var worth := maxi(PRIZE_FLOOR, ItemValue.of_instance(falls))
	var key := "%s:%d" % [falls.def.id, worth]
	if _boxes.has(key):
		return _boxes[key]
	var rng := _rng(node, "bridge:" + key)
	var pool := SearchSession.candidates(rules, items, PRIZE_CAP)
	pool.erase(falls.def.id)
	var weights := SearchSession.item_weights(pool, rules, items, depth, node.danger, node.produce)
	var out: Array[StringName] = []
	for span: Vector2 in PRIZE_RANGES:
		var left: Array[int] = []
		for i in pool.size():
			var v := ItemValue.of(items.get_def(pool[i]))
			if weights[i] > 0.0 and v >= worth * span.x and v <= worth * span.y and not out.has(pool[i]):
				left.append(i)
		while out.size() < PRIZES and not left.is_empty():
			var at := rng.rand_weighted(PackedFloat32Array(left.map(func(i: int) -> float: return weights[i])))
			out.append(pool[left.pop_at(at)])
	_boxes[key] = {"items": out, "coins": roundi(worth * PRIZE_COINS) if out.is_empty() else 0}
	return _boxes[key]


## 现在这样摆，箱子里是什么；桥没连上返回空
func box_now() -> Dictionary:
	var got := judge()
	if not got["joined"]:
		return {}
	var doomed: Array = got["doomed"]
	return box(null if doomed.is_empty() else doomed[0], _run.node_rules.search, _run.items, _run.events._depth_of(node))


## 只有板子，不接背包（检查脚本用）
static func bare(p_node: MapNode) -> HandsTable:
	var t := HandsTable.new()
	t.kind = kind_at(p_node)
	t.node = p_node
	t._lay_out()
	return t


func _lay_out() -> void:
	if kind != WINDOW:
		bed = GridInventory.new(SIZES[kind], BED_ID, false)
		return
	var x := 0
	var high := 0
	holes.clear()
	for cells: Array in hole_shapes(node):
		holes.append(cells.map(func(c: Vector2i) -> Vector2i: return c + Vector2i(x, 0)))
		x += cells.map(func(c: Vector2i) -> int: return c.x).max() + 2     # 洞和洞之间隔一列
		high = maxi(high, cells.map(func(c: Vector2i) -> int: return c.y).max() + 1)
	bed = GridInventory.new(Vector2i(x - 1, high), BED_ID, false)
	var open_cells := {}
	for hole: Array in holes:
		for c: Vector2i in hole:
			open_cells[c] = true
	for cy in high:
		for cx in x - 1:
			if not open_cells.has(Vector2i(cx, cy)):
				bed.set_blocked(Vector2i(cx, cy), true)
#endregion


#region 能不能放上去
## 这一则做完会把东西用掉（窗、一桌）
func consumes() -> bool:
	return kind in [WINDOW, PICNIC]


## 会不会真的没了：借来的、任务的、锁着的、独一件的、绑在身上的都不会
func can_lose(inst: ItemInstance) -> bool:
	return EventContext.takeable(inst) and not inst.def.is_commission() and not inst.is_issued() and not inst.state.has("role_loan") \
		and not inst.is_pinned() and MetaState.keeps(inst.def)


func why_not(inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return WHY_GONE
	if _run._merchant_owns(inst.uid):
		return WHY_MERCHANT
	if inst.def.is_bag:
		return WHY_BAG
	if inst.is_pinned() or (_run.board.has_item(inst.uid) and _run.board.keeps(inst.uid)):
		return WHY_KEPT
	if kind == PICNIC and not FoodModule.is_edible(inst.def):
		return WHY_FOOD
	if consumes() and not can_lose(inst):
		if inst.def.is_commission():
			return WHY_RUN_ONLY if inst.def.is_run_only() else WHY_COMMISSION
		return WHY_BORROWED if inst.is_issued() or inst.state.has("role_loan") else WHY_KEPT
	return "" if bool(_blank().find_first_fit(inst.def, true)["found"]) else WHY_SIZE
#endregion


## 同样形状的一块空板子
func _blank() -> GridInventory:
	var out := GridInventory.new(bed.size, 0, false)
	for y in bed.size.y:
		for x in bed.size.x:
			out.set_blocked(Vector2i(x, y), bed.is_blocked(Vector2i(x, y)))
	return out


#region 摆成什么样了
## 现在这样算什么，只看不动：
## `ok` 能不能收工；`doomed` 收工以后会没的那几件；另外按哪一则带自己的数 ——
## 桥 `joined` 连没连上、`light` 有没有踩上去会翻的；天平 `weight` / `want` / `off`；窗 `filled` 每个洞堵上没有；一桌 `fed` 上右下左四个人各有没有吃的
func judge() -> Dictionary:
	match kind:
		BRIDGE:
			return _judge_bridge()
		SCALE:
			var w := ItemWeight.total(bed)
			var off := absi(w - target(node))
			return {"ok": bed.item_count() > 0 and off <= SCALE_SLACK, "doomed": [], "weight": w, "want": target(node), "off": off}
		WINDOW:
			return _judge_window()
		PICNIC:
			var fed := _fed()
			return {"ok": fed.has(true), "doomed": bed.items(), "fed": fed}
	return {"ok": false, "doomed": []}


## 从左岸连到右岸的那一串（挨着边才算连上）；没连上返回空
func _road() -> Array:
	var seen := {}
	for y in bed.size.y:
		var first := bed.cell_uid(Vector2i(0, y))
		if first <= 0 or seen.has(first):
			continue
		var group := {first: true}
		var todo: Array[int] = [first]
		var across := false
		while not todo.is_empty():
			var inst := bed.get_item(todo.pop_back())
			for c: Vector2i in cells_of(inst):
				across = across or c.x == bed.size.x - 1
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next := bed.cell_uid(c + d) if bed.in_bounds(c + d) else 0
					if next > 0 and not group.has(next):
						group[next] = true
						todo.append(next)
		seen.merge(group)
		if across:
			return group.keys().map(func(uid: int) -> ItemInstance: return bed.get_item(uid))
	return []


static func cells_of(inst: ItemInstance) -> Array:
	return inst.def.cells_rotated(inst.rotation).map(func(c: Vector2i) -> Vector2i: return c + inst.origin)


func _judge_bridge() -> Dictionary:
	var road := _road()
	var light := road.any(func(i: ItemInstance) -> bool: return ItemWeight.of_in(i, bed) < BRIDGE_MIN_WEIGHT)
	var loose := road.filter(can_lose)
	loose.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var wa := ItemWeight.of_in(a, bed)
		var wb := ItemWeight.of_in(b, bed)
		return wa < wb if wa != wb else a.uid < b.uid)
	return {"ok": not road.is_empty() and not light, "doomed": loose.slice(0, 1), "joined": not road.is_empty(), "light": light}


func _judge_window() -> Dictionary:
	var filled: Array[bool] = []
	var used: Array = []
	for hole: Array in holes:
		var uid := bed.cell_uid(hole[0])
		var inst := bed.get_item(uid) if uid > 0 else null
		var fits := inst != null and cells_of(inst).size() == hole.size() and hole.all(func(c: Vector2i) -> bool: return bed.cell_uid(c) == uid)
		filled.append(fits)
		if fits:
			used.append(inst)
	return {"ok": filled.has(true), "doomed": used, "filled": filled}


## 四个人（上、右、下、左）各分到吃的没有：坐在哪边就够得着哪一排；只占一格的只够一个人，长的够两个人
func _fed() -> Array[bool]:
	var last := bed.size - Vector2i.ONE
	var reach: Array = [[], [], [], []]     # 每个人够得着的那几件
	var plates := {}     # 每件还能管几个人
	for inst: ItemInstance in bed.items():
		var cells := cells_of(inst)
		plates[inst.uid] = 1 if cells.size() == 1 else 2
		for c: Vector2i in cells:
			for side in [[0, c.y == 0], [1, c.x == last.x], [2, c.y == last.y], [3, c.x == 0]]:
				if side[1] and not (reach[side[0]] as Array).has(inst.uid):
					(reach[side[0]] as Array).append(inst.uid)
	return _serve(0, reach, plates, [false, false, false, false] as Array[bool])


## 挨个试给谁吃哪件，返回管得最多的那种分法
static func _serve(at: int, reach: Array, plates: Dictionary, fed: Array[bool]) -> Array[bool]:
	if at == reach.size():
		return fed.duplicate()
	var best := _serve(at + 1, reach, plates, fed)
	for uid: int in reach[at]:
		if int(plates[uid]) <= 0:
			continue
		plates[uid] -= 1
		fed[at] = true
		var got := _serve(at + 1, reach, plates, fed)
		fed[at] = false
		plates[uid] += 1
		if got.count(true) > best.count(true):
			best = got
	return best
#endregion


#region 收工
## 把该给的、该没的写进 [param ctx]。[param picks]：窗 = 哪几个洞要体力（别的要钱），桥 = 挑箱子里第几件（不写 = 头一件）。没摆成返回 false，什么也不动
func pay(ctx: EventContext, picks: Array = []) -> bool:
	var got := judge()
	if not bool(got["ok"]):
		return false
	var prize := box_now() if kind == BRIDGE else {}
	for inst: ItemInstance in (got["doomed"] as Array).duplicate():
		if preload("res://core/run/scavenger_bundle.gd").take_one(bed, inst.uid) != null:     # CHK-1225-157
			ctx.items_lost.append(Names.of(inst.def))
	match kind:
		BRIDGE:
			var some: Array[StringName] = prize["items"]
			if some.is_empty():
				_give_coins(ctx, prize["coins"])
			else:
				ctx.items_given.append(some[clampi(int(picks[0]) if not picks.is_empty() else 0, 0, some.size() - 1)])
		SCALE:
			_give_coins(ctx, SCALE_COINS)
			if int(got["off"]) == 0:
				_give_item(ctx, 2)
		WINDOW:
			var healed := 0
			var paid := 0
			for i in HOLES:
				if got["filled"][i]:
					healed += int(picks.has(i))
					paid += int(not picks.has(i))
			if healed > 0:
				var rest := RestoreVitality.new()
				rest.amount = healed
				rest.apply(ctx)
			if paid > 0:
				_give_coins(ctx, HOLE_COINS * paid)
		PICNIC:
			var n: int = (got["fed"] as Array).count(true)
			var gift := GivePoolItem.new()
			gift.pool = MATERIALS
			gift.key = &"hands"
			gift.count = servings(n)
			gift.apply(ctx)
			var level := LevelModule.of(_run)
			if n == GUESTS and level != null:
				level.widen_next()
				ctx.log.append(UiText.pick({"zh": "下一次升级多一张可选的牌", "en": "Your next level-up offers one more card"}))
	return true


## 管到 [param n] 个人，回几份材料
static func servings(n: int) -> int:
	return n + int(n >= GUESTS_BONUS)


func _give_coins(ctx: EventContext, n: int) -> void:
	var coins := ChangeMoney.new()
	coins.amount = n
	coins.apply(ctx)


func _give_item(ctx: EventContext, rarity: int) -> void:
	var prize := GiveRandomItem.new()
	prize.rarity_floor = rarity
	prize.rarity_cap = rarity
	prize.apply(ctx)
#endregion


#region 牌子上的数
const ZH := ["十五", "十六", "十七", "十八", "十九", "二十", "二十一", "二十二", "二十三", "二十四", "二十五", "二十六", "二十七", "二十八", "二十九", "三十"]
const EN := ["fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty", "twenty-one", "twenty-two", "twenty-three", "twenty-four", "twenty-five",
	"twenty-six", "twenty-seven", "twenty-eight", "twenty-nine", "thirty"]


## 正文里 `{hands_weight}` 写成字
static func weight_words(p_node: MapNode) -> String:
	var i := target(p_node) - SCALE_RANGE.x
	return UiText.pick({"zh": ZH[i], "en": EN[i]})
#endregion
