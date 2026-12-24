## LINE-01 没停下来的流水线（docs/plans/2026-12-24-abandoned-line.md）：一个普通搜索点换成的一条传送带，规则在 [LineBoard]。
##
## 状态是 `node.content["spot"]`，同架子、枯井（[PuzzleSpot]）：板子、铺好的路、用过几次，跟着图存。
## 进料口（[member bed]）做法同矿车的车斗：放上去只是借用，收起、读档都退回背包；[method pull] 才真的变样
class_name LineTable
extends MineCart

const FEED := Vector2i(3, 2)
const USES := 3
## 用一次的行动钟
const ACTIONS := 2

const WHY_PILE := "pile"       # 折着、捆着的
const WHY_EMPTY := "empty"
const WHY_PAIR := "pair"       # 放了两件，路上没有打包机，或者不是一样的材料
const WHY_STOPPED := "stopped"

var node: MapNode = null
var board: LineBoard = null


#region 投放
## 新开的一局，别的都放好以后调：每个点按自己的种子掷，掷中的里留一处。没换到的点一概不动。返回那个点的编号，没有 = -1
static func place(run: RunState) -> int:
	if run == null or run.map == null or run.chapter == null or run.chapter.line_share <= 0.0 or PuzzleSpot._fixed_map(run.chapter):
		return -1
	var hits: Array[int] = []
	for id in run.map.node_ids():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("line_spot:%d:%d" % [run.run_seed, id])
		if rng.randf() < run.chapter.line_share and _plain(run, run.map.get_node(id)):
			hits.append(id)
	if hits.is_empty():
		return -1
	var at := hits[posmod(hash("line_pick:%d" % run.run_seed), hits.size())]
	put(run.map.get_node(at), hash("line:%d:%d" % [run.run_seed, at]))
	return at


## 什么也没安排的普通搜索点；委托标着的、开局站着的不换
static func _plain(run: RunState, n: MapNode) -> bool:
	return PuzzleSpot._free(run, n) and not n.content.has(PuzzleSpot.KEY) and n.id != run.travel.current_id and EventChain.free_spot(run, n)


static func put(n: MapNode, seed_value: int) -> void:
	PuzzleSpot.put(n, PuzzleSpot.LINE)
	var s := PuzzleSpot.state(n)
	s["used"] = 0
	s["board"] = LineBoard.build(seed_value).to_dict()
#endregion


static func open(run: RunState) -> LineTable:
	var here := run.current_node() if run != null else null
	if here == null or String(PuzzleSpot.state(here).get("kind", "")) != PuzzleSpot.LINE:
		return null
	var t := LineTable.new()
	t.bed = GridInventory.new(FEED, BED_ID, false)
	t._board_up(run)
	t.node = here
	t.board = LineBoard.from_dict(PuzzleSpot.state(here)["board"])
	return t


static func uses_left(n: MapNode) -> int:
	return USES - int(PuzzleSpot.state(n).get("used", 0))


## 记一次；用满了返回 true
static func use(n: MapNode) -> bool:
	PuzzleSpot.state(n)["used"] = int(PuzzleSpot.state(n).get("used", 0)) + 1
	return uses_left(n) <= 0


#region 铺路（铺好的留着，下一次接着用）
func lay(at: Vector2i, kind: String) -> bool:
	return board.lay(at, kind) and _keep()


func turn(at: Vector2i) -> bool:
	return board.turn(at) and _keep()


func lift(at: Vector2i) -> bool:
	return board.lift(at) and _keep()


func _keep() -> bool:
	PuzzleSpot.state(node)["board"] = board.to_dict()
	return true
#endregion


#region 进料
func why_not(inst: ItemInstance) -> String:
	if inst != null and inst.state.has(FoldedGoods.MEMBERS):
		return WHY_PILE
	var why := super.why_not(inst)
	if why == WHY_SIZE or (why == "" and not LineBoard.fits(inst.def)):
		return WHY_SIZE
	return why


## 现在这样拉下去会怎样，只看不动：`why` 拉不了的原因（空 = 走得到头），`roll` 见 [method LineBoard.roll]
func judge() -> Dictionary:
	var load_ := LineBoard.Load.new()
	load_.units.assign(bed.items())
	load_.units.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	var got := board.roll(load_, _run.items)
	var why := ""
	if load_.units.is_empty():
		why = WHY_EMPTY
	elif load_.units.size() > 1 and not (LineBoard.can_pair(load_.units) and got["passed"].any(func(p: Dictionary) -> bool: return p["kind"] == LineBoard.PACK)):
		why = WHY_PAIR
	elif not got["ok"]:
		why = WHY_STOPPED
	return {"why": why, "roll": got}


## 真的走一遍：进料口里的换成出来的，线索记进这一局。走不到头返回 false，什么也不动
func pull() -> bool:
	var got := judge()
	if got["why"] != "":
		return false
	unpack(bed)
	for load_: LineBoard.Load in got["roll"]["out"]:
		_run.affix_clues.append_array(load_.clues)
		for u in load_.units:
			if u.uid == ItemInstance.NONE:
				u.uid = ItemInstance.create(u.def).uid     # 分出来的那一半
		var out: Array = load_.units
		if load_.packed and out.size() > 1:
			FoldedGoods.bale(out[0], out.slice(1).map(func(u: ItemInstance) -> int: return u.uid))
			out = [out[0]]
		for u: ItemInstance in out:
			if not bed.try_add(u):
				_run.storage.insert(u)
	return true
#endregion
