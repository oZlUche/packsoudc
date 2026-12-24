## NIGHT-EVENT-01 接雨的：4×4 的地上七处在漏，四只 2×1 的桶。先备好一种全接得住的摆法，再从那八格里留下七处来漏，所以一定有解。
## 漏在哪只看这个点的种子，读档、重开都一样；桶不是玩家的东西，不进背包。结账在 [method NodeEvents.finish_buckets]
class_name RainBuckets
extends RefCounted

const SIDE := 4
const BUCKETS := 4
const LEAKS := 7
## 接住几处算帮上忙，给多少金
const ENOUGH := 5
const COINS := 60
const PICK := &"event_rain_pick"
const BUCKET := &"rain_bucket"

static var _def: ItemDef = null


## 漏雨的七格
static func leaks(node: MapNode) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for spot: Array in _plan(node):
		out.append(spot[0])
		out.append(spot[0] + (Vector2i.RIGHT if int(spot[1]) == 0 else Vector2i.DOWN))
	out.remove_at(_rng(node, "dry").randi_range(0, out.size() - 1))
	return out


## 备好的那种摆法：[[左上格, 转几下], …]
static func _plan(node: MapNode) -> Array:
	var rng := _rng(node, "plan")
	while true:
		var used := {}
		var out := []
		for i in BUCKETS * 4:     # 摆不下就换一个地方，摆死了整个重来
			var turn := rng.randi_range(0, 1)
			var step := Vector2i.RIGHT if turn == 0 else Vector2i.DOWN
			var at := Vector2i(rng.randi_range(0, SIDE - 1 - step.x), rng.randi_range(0, SIDE - 1 - step.y))
			if used.has(at) or used.has(at + step):
				continue
			used[at] = true
			used[at + step] = true
			out.append([at, turn])
			if out.size() == BUCKETS:
				return out
	return []


static func _rng(node: MapNode, what: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rain:%s:%d" % [what, node.content_seed])
	return rng


static func bucket_def() -> ItemDef:
	if _def == null:
		_def = ItemDef.new()
		_def.id = BUCKET
		_def.display_name = "木桶"
		_def.display_names = {"en": "Bucket"}
		_def.shape = ItemShape.from_ascii(["11"])
	return _def


static func empty_floor() -> GridInventory:
	return GridInventory.new(Vector2i(SIDE, SIDE), 0, false)


## 放桶的架子，四只都在上面
static func rack() -> GridInventory:
	var out := GridInventory.new(Vector2i(2, BUCKETS), 0, false)
	for i in BUCKETS:
		out.place(ItemInstance.create_preview(bucket_def(), 0, i + 1), Vector2i(0, i), 0)
	return out


## 照备好的摆法摆满的地（试用台、测试用）
static func solved(node: MapNode) -> GridInventory:
	var out := empty_floor()
	var i := 0
	for spot: Array in _plan(node):
		i += 1
		out.place(ItemInstance.create_preview(bucket_def(), 0, i), spot[0], int(spot[1]))
	return out


## 现在接住几处
static func caught(node: MapNode, floor_board: GridInventory) -> int:
	return leaks(node).filter(func(c: Vector2i) -> bool: return floor_board.cell_uid(c) != GridInventory.EMPTY_UID).size() if floor_board != null else 0
