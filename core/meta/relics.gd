## RELIC-01 拼起来的旧物（docs/plans/2026-12-24-broken-relics.md）：四件旧物各碎成四块，每块只在指定的一张图、最深一层的搜索点里。
##
## - 出：新开的一局按 [constant CHANCE] 掷一次，连着三趟没出，第四趟一定出（[method place]、[method after_run]）；一趟最多一块，没出过的先出，拥有的不再出。
## - 收：碎块带回营地（撤离、托付都算）就收进陈列室，不进仓库（[method collect]）；战败丢了，以后还会出。
## - 拼：4×4 的桌子，四块都能转（[method put]）；花纹全接上就拼好（[method solved]），只有一种拼法，整张桌子转过来也算同一种。
## - 拼好以后各有一样便利（[method has]）。局内用过没有记在地图上，跟着那一局存。
##
## 状态全在 [member MetaState.relics]，什么都没有时是空字典、不写存档
class_name Relics
extends RefCounted

const PLATE := &"relic_plate"
const MAP := &"relic_map"
const CLOCK := &"relic_clock"
const MIRROR := &"relic_mirror"

const SIDE := 4
const CHANCE := 0.5
## 连着几趟没出，下一趟一定出
const DRY_MAX := 3
const MEAL_MORE := 3
## 地图的 `layout_meta`：这一局放了哪块、镜子用过没有
const PLACED := "relic"
const MIRROR_USED := "relic_mirror_used"
## 节点内容：第一次搜这里会找到的碎块
const NODE_KEY := "relic"
## 道具状态：左右翻过来了
const FLIP_KEY := "relic_flip"

## 上、右、下、左
const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
## 图例里一格属于哪一块
const LETTERS := "ABCD"

## maps：四块各在哪张图；tiles：拼好时每格是哪一块；lines：花纹，一圈一圈连着的格子
const ROWS := {
	PLATE: {
		"maps": [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine"],
		"tiles": ["AAAA", "CBBD", "CBBD", "CCDD"],
		"lines": ["00 10 20 30 31 32 33 23 13 03 02 01", "11 21 22 12"],
		"names": {"zh": "宴会上的大盘", "en": "The Banquet Platter"},
		"boon": {"zh": "出征前用餐的饱腹效果延长 3 步", "en": "The meal you eat before each run lasts 3 more steps"},
		"words": {"zh": "盘底写着一排名字，最后一个被刮掉了。", "en": "A row of names is written underneath. The last one has been scraped off."},
	},
	MAP: {
		"maps": [&"clockwork_hourglass", &"frozen_ford", &"tangled_wood", &"free_mode"],
		"tiles": ["AAAA", "BCCC", "BDDC", "BBDD"],
		"lines": ["00 10 11 21 20 30 31 32 22 23 13 12 02 01"],
		"names": {"zh": "画错的地图", "en": "The Map Drawn Wrong"},
		"boon": {"zh": "每次出征前，可在目标地图上额外选择 1 个地点查看类型", "en": "Before each run, choose one place on the map you're heading for and see what kind it is"},
		"words": {"zh": "画图的人把自己家画在了正中间。", "en": "Whoever drew it put their own house right in the middle."},
	},
	CLOCK: {
		"maps": [&"clockwork_hourglass", &"sunken_mine", &"frozen_ford", &"stranded_hulk"],
		"tiles": ["AAAA", "BBBC", "BDDC", "DDCC"],
		"lines": ["10 20 21 31 32 22 23 13 12 02 01 11"],
		"names": {"zh": "没有针的钟", "en": "The Clock Without Hands"},
		"boon": {"zh": "倒计时归零后仍可移动 1 步", "en": "When the Countdown runs out, you can still take 1 more step"},
		"words": {"zh": "你把它挂起来。没有声音，但屋里的人都抬了一下头。", "en": "You hang it up. It makes no sound, but everyone in the room looks up."},
	},
	MIRROR: {
		"maps": [&"frozen_ford", &"tangled_wood", &"stranded_hulk", &"thunder_ridge"],
		"tiles": ["AAAA", "CBBD", "CBBD", "CCDD"],
		"lines": ["00 10 11 12 13 03 02 01", "20 30 31 32 33 23 22 21"],
		"names": {"zh": "照不见人的镜子", "en": "The Mirror That Shows No One"},
		"boon": {"zh": "可水平翻转背包内 1 件道具。每次出征限 1 次", "en": "Once per run, flip one item in your pack left to right"},
		"words": {"zh": "镜子里是这间屋子，没有你。桌上多一杯水。", "en": "The mirror shows this room without you in it. There is one more glass of water on the table."},
	},
}


#region 碎块
static func piece_id(relic: StringName, i: int) -> StringName:
	return StringName("%s_%d" % [relic, i + 1])


static func piece_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for relic: StringName in ROWS:
		for i in LETTERS.length():
			out.append(piece_id(relic, i))
	return out


## 哪件旧物的第几块；不是碎块 = 空
static func piece_of(id: StringName) -> Dictionary:
	var s := String(id)
	var relic := StringName(s.left(maxi(0, s.length() - 2)))
	var i := int(s.right(1)) - 1
	return {"relic": relic, "i": i} if ROWS.has(relic) and i >= 0 and i < LETTERS.length() and piece_id(relic, i) == id else {}


static func is_piece(def: ItemDef) -> bool:
	return def != null and not piece_of(def.id).is_empty()


static func map_of(relic: StringName, i: int) -> StringName:
	return ROWS[relic]["maps"][i]


## 第 [param i] 块在拼好的样子里占哪几格
static func home_cells(relic: StringName, i: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in SIDE:
		for x in SIDE:
			if String(ROWS[relic]["tiles"][y])[x] == LETTERS[i]:
				out.append(Vector2i(x, y))
	return out


static func shape_of(relic: StringName, i: int) -> ItemShape:
	var home := home_cells(relic, i)
	var lo := ItemShape.min_of(home)
	var out := ItemShape.new()
	var cells: Array[Vector2i] = []
	for c in home:
		cells.append(c - lo)
	out.cells = cells
	return out


## 花纹：整张图上每一格往哪几边连（[constant DIRS] 的下标）
static func lines_of(relic: StringName) -> Dictionary:
	var out := {}
	for loop: String in ROWS[relic]["lines"]:
		var path: Array[Vector2i] = []
		for s in loop.split(" "):
			path.append(Vector2i(int(s[0]), int(s[1])))
		for k in path.size():
			var a := path[k]
			var b := path[(k + 1) % path.size()]
			_link(out, a, DIRS.find(b - a))
			_link(out, b, DIRS.find(a - b))
	return out


static func _link(out: Dictionary, at: Vector2i, dir: int) -> void:
	if not out.has(at):
		out[at] = [] as Array[int]
	(out[at] as Array[int]).append(dir)


## 第 [param i] 块转 [param rot] 次、左上角放在 [param at]：{格: 往哪几边连}
static func laid(relic: StringName, i: int, at: Vector2i, rot: int) -> Dictionary:
	var lines := lines_of(relic)
	var shape := shape_of(relic, i)
	var home := home_cells(relic, i)
	var lo := ItemShape.min_of(home)
	var out := {}
	for c in home:
		var to: Array[int] = []
		for d: int in lines.get(c, []):
			to.append(posmod(d + rot, 4))
		out[at + shape.transform_point(c - lo, rot)] = to
	return out
#endregion


#region 收着的、拼到哪
static func _list(meta: MetaState, key: String) -> Array:
	return meta.relics.get(key, []) if meta != null else []


static func have(meta: MetaState, relic: StringName, i: int) -> bool:
	return _list(meta, "have").has(String(piece_id(relic, i)))


static func count(meta: MetaState, relic: StringName) -> int:
	return range(LETTERS.length()).filter(func(i: int) -> bool: return have(meta, relic, i)).size()


## 收着哪怕一块
static func any(meta: MetaState) -> bool:
	return not _list(meta, "have").is_empty()


## 拼好了没有
static func has(meta: MetaState, relic: StringName) -> bool:
	return _list(meta, "done").has(String(relic))


## 带回营地的一件是碎块：收进陈列室，返回 true（调用方别再往仓库里放）
static func collect(meta: MetaState, inst: ItemInstance) -> bool:
	if inst == null or not is_piece(inst.def):
		return false
	_note(meta, "have", String(inst.def.id))
	_note(meta, "seen", String(inst.def.id))
	meta.changed.emit()
	return true


static func _note(meta: MetaState, key: String, id: String) -> void:
	if not meta.relics.has(key):
		meta.relics[key] = []
	if not (meta.relics[key] as Array).has(id):
		(meta.relics[key] as Array).append(id)


## 桌上摆着的：{第几块: [x, y, 转几次]}
static func on_table(meta: MetaState, relic: StringName) -> Dictionary:
	var out := {}
	var raw: Dictionary = (meta.relics.get("table", {}) as Dictionary).get(String(relic), {})
	for k: String in raw:
		out[int(k)] = raw[k]
	return out


## 能不能放：收着、没出桌、不压着别的块
static func fits(meta: MetaState, relic: StringName, i: int, at: Vector2i, rot: int) -> bool:
	if not ROWS.has(relic) or not have(meta, relic, i) or has(meta, relic):
		return false
	var used := {}
	var table := on_table(meta, relic)
	for k: int in table:
		if k != i:
			used.merge(laid(relic, k, Vector2i(int(table[k][0]), int(table[k][1])), int(table[k][2])))
	return laid(relic, i, at, rot).keys().all(func(c: Vector2i) -> bool: return Rect2i(0, 0, SIDE, SIDE).has_point(c) and not used.has(c))


## 放一块。返回放没放成；四块都在、花纹全接上就记拼好
static func put(meta: MetaState, relic: StringName, i: int, at: Vector2i, rot: int) -> bool:
	if not fits(meta, relic, i, at, rot):
		return false
	if not meta.relics.has("table"):
		meta.relics["table"] = {}
	var all: Dictionary = meta.relics["table"]
	if not all.has(String(relic)):
		all[String(relic)] = {}
	all[String(relic)][str(i)] = [at.x, at.y, posmod(rot, 4)]
	if solved(relic, on_table(meta, relic)):
		_note(meta, "done", String(relic))
	meta.changed.emit()
	return true


## 照 [param table] 整桌摆回去（【撤回】用）；拼好了的不能再动
static func lay(meta: MetaState, relic: StringName, table: Dictionary) -> bool:
	if has(meta, relic) or not table.keys().all(func(i: int) -> bool: return have(meta, relic, i)):
		return false
	var rows := {}
	for i: int in table:
		rows[str(i)] = (table[i] as Array).duplicate()
	(meta.relics.get_or_add("table", {}) as Dictionary)[String(relic)] = rows
	meta.changed.emit()
	return true


## 拿下来一块
static func lift(meta: MetaState, relic: StringName, i: int) -> bool:
	var all: Dictionary = meta.relics.get("table", {})
	if has(meta, relic) or not (all.get(String(relic), {}) as Dictionary).has(str(i)):
		return false
	(all[String(relic)] as Dictionary).erase(str(i))
	meta.changed.emit()
	return true


## [param table]（[method on_table] 的样子）是不是拼好了：铺满、每条线都接得上、没有伸出桌子的
static func solved(relic: StringName, table: Dictionary) -> bool:
	if table.size() != LETTERS.length():
		return false
	var all := {}
	for k: int in table:
		var one := laid(relic, k, Vector2i(int(table[k][0]), int(table[k][1])), int(table[k][2]))
		for c: Vector2i in one:
			if all.has(c) or not Rect2i(0, 0, SIDE, SIDE).has_point(c):
				return false
		all.merge(one)
	return joined(all)


## 已经摆下的格子之间线都接得上，也没有线伸出桌子（[method solved]、数拼法时剪枝用）
static func joined(all: Dictionary) -> bool:
	for c: Vector2i in all:
		for d in 4:
			var next := c + DIRS[d]
			var out: bool = (all[c] as Array).has(d)
			if all.has(next):
				if out != (all[next] as Array).has((d + 2) % 4):
					return false
			elif out and not Rect2i(0, 0, SIDE, SIDE).has_point(next):
				return false
	return true
#endregion


#region 出
## 这张图还差哪几块；没出过的在就只列没出过的
static func missing(meta: MetaState, chapter: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for relic: StringName in ROWS:
		for i in LETTERS.length():
			if map_of(relic, i) == chapter and not have(meta, relic, i):
				out.append(piece_id(relic, i))
	var fresh := out.filter(func(id: StringName) -> bool: return not _list(meta, "seen").has(String(id)))
	return fresh if not fresh.is_empty() else out


static func dry(meta: MetaState, chapter: StringName) -> int:
	return int((meta.relics.get("dry", {}) as Dictionary).get(String(chapter), 0))


## 能藏东西的搜索点里最深的那一层
static func spots(state: RunState) -> Array[int]:
	var out: Array[int] = []
	var deep := -1
	for id in state.map.node_ids():
		var node := state.map.get_node(id)
		if node.type != &"search" or node.content.has(PuzzleSpot.KEY) or node.content.has("search_finds"):
			continue
		if node.tier > deep:
			deep = node.tier
			out.clear()
		if node.tier == deep:
			out.append(id)
	return out


## 新开的一局藏一块。返回藏在哪个点，没藏返回 -1。写进节点内容，跟着地图存，读档不重抽
static func place(state: RunState, meta: MetaState) -> int:
	if state == null or state.map == null or state.chapter == null or meta == null:
		return -1
	var pool: Array[StringName] = []
	for piece in missing(meta, state.chapter.id):     # 还放在路上包裹里的那块也算有了
		if UniqueItems.can_give(state.items.get_def(piece), meta, null, state.items):
			pool.append(piece)
	if pool.is_empty():
		return -1
	var at := spots(state)
	if at.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("relic:%s:%d" % [state.chapter.id, state.run_seed])
	var lucky := rng.randf() < CHANCE
	if not lucky and dry(meta, state.chapter.id) < DRY_MAX:
		return -1
	var id := pool[rng.randi_range(0, pool.size() - 1)]
	var node := at[rng.randi_range(0, at.size() - 1)]
	state.map.get_node(node).content[NODE_KEY] = String(id)
	state.map.layout_meta[PLACED] = String(id)
	return node


## 一趟结束记一笔：出过的记下来，没出的多欠一趟。这张图没有要出的就什么都不记
static func after_run(meta: MetaState, run: RunState) -> void:
	if meta == null or run == null or run.map == null or run.chapter == null:
		return
	var id := String(run.map.layout_meta.get(PLACED, ""))
	var chapter := String(run.chapter.id) if run.link.is_empty() else String(run.link["first"]["chapter"])     # LINK-01：碎块只藏在第一张图里
	if id == "" and missing(meta, StringName(chapter)).is_empty():
		return
	if id != "":
		_note(meta, "seen", id)
	if not meta.relics.has("dry"):
		meta.relics["dry"] = {}
	(meta.relics["dry"] as Dictionary)[chapter] = 0 if id != "" else dry(meta, StringName(chapter)) + 1


## 搜这个点第一次翻出来的碎块（拿走就没了）；没有 = 空
static func take_from(node: MapNode) -> StringName:
	if node == null or not node.content.has(NODE_KEY):
		return &""
	var id := StringName(String(node.content[NODE_KEY]))
	node.content.erase(NODE_KEY)
	return id
#endregion


#region 画错的地图：出发前看一个点
## [param key] = 种子、图和规模；看过哪个点（-1 = 还没看）
static func peeked(meta: MetaState, key: String) -> int:
	var p: Dictionary = meta.relics.get("peek", {})
	return int((p.get("nodes", {}) as Dictionary).get(key, -1)) if int(p.get("at", -1)) == _trip(meta) else -1


static func peek(meta: MetaState, key: String, node: int) -> bool:
	if not has(meta, MAP) or peeked(meta, key) >= 0 or node < 0:
		return false
	if int((meta.relics.get("peek", {}) as Dictionary).get("at", -1)) != _trip(meta):
		meta.relics["peek"] = {"at": _trip(meta), "nodes": {}}
	(meta.relics["peek"]["nodes"] as Dictionary)[key] = node
	return true


static func _trip(meta: MetaState) -> int:
	return int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0))
#endregion


#region 照不见人的镜子：翻一件
static func can_flip(run: RunState) -> bool:
	return run != null and run.map != null and has(run.meta, MIRROR) and not bool(run.map.layout_meta.get(MIRROR_USED, false))


## 这一件翻了有没有用（空 = 能翻；不给这一项的 = "no"，没地方放 = "room"）
static func flip_why(run: RunState, inst: ItemInstance) -> String:
	if not can_flip(run) or inst == null or inst.def == null or run.board.get_item(inst.uid) != inst or inst.def.is_bag \
			or inst.def.stackable or inst.is_pinned() or inst.kept_rotation() >= 0 or not lopsided(inst.def.shape):
		return "no"
	return "" if not _flip_spot(run.board, inst).is_empty() else "room"


## 翻过来和转过来不是一回事
static func lopsided(shape: ItemShape) -> bool:
	if shape == null:
		return false
	var want := _sorted(flipped(shape).cells)
	for r in 4:
		if _sorted(shape.cells_rotated(r)) == want:
			return false
	return true


static func _sorted(cells: Array[Vector2i]) -> Array[Vector2i]:
	var out := cells.duplicate()
	out.sort()
	return out


static func flipped(shape: ItemShape) -> ItemShape:
	var w := shape.size_rotated(0).x
	var cells: Array[Vector2i] = []
	for c in shape.cells_rotated(0):
		cells.append(Vector2i(w - 1 - c.x, c.y))
	var out := ItemShape.new()
	out.cells = cells
	return out


## 翻过来放哪：先原地，再找别的空位。[code]{"at", "rot"}[/code]，没地方 = 空
static func _flip_spot(board: GridInventory, inst: ItemInstance) -> Dictionary:
	var ghost := ItemInstance.new()
	ghost.uid = inst.uid
	ghost.def = inst.def
	ghost.state = inst.state.duplicate(true)
	turn_over(ghost)
	var rot := posmod(-inst.rotation, 4)     # 屏幕上看着正好左右对调
	if board.can_place_item(ghost, inst.origin, rot):
		return {"at": inst.origin, "rot": rot}
	for r in [rot, (rot + 1) % 4, (rot + 2) % 4, (rot + 3) % 4]:
		for y in board.size.y:
			for x in board.size.x:
				if board.can_place_item(ghost, Vector2i(x, y), r):
					return {"at": Vector2i(x, y), "rot": r}
	return {}


## 翻。只动这一件，用掉这一趟的一次
static func flip(run: RunState, inst: ItemInstance) -> bool:
	if flip_why(run, inst) != "":
		return false
	var to := _flip_spot(run.board, inst)
	run.board.begin_batch()
	run.board.remove(inst.uid)
	turn_over(inst)
	run.board.place(inst, to["at"], to["rot"])
	run.board.end_batch()
	run.map.layout_meta[MIRROR_USED] = true
	return true


## 换上翻过来的形状（只动这一件的定义副本和状态）；翻两次就是原样
static func turn_over(inst: ItemInstance) -> void:
	if inst.state.has(FLIP_KEY):
		inst.state.erase(FLIP_KEY)
	else:
		inst.state[FLIP_KEY] = true
	inst.def = turned_def(inst.def, inst.state.has(FLIP_KEY))


## 左右对调过的一份定义
static func turned_def(from: ItemDef, on: bool) -> ItemDef:
	var def := from.duplicate() as ItemDef
	def.shape = flipped(from.shape)
	if on:
		def.set_meta(FLIP_KEY, true)
	elif def.has_meta(FLIP_KEY):
		def.remove_meta(FLIP_KEY)
	return def


## 读档：翻过的那件把形状装回去。直的长武器先不动，折回去时一起翻（[method WeaponFold.turn]）
static func restore(inst: ItemInstance) -> void:
	if inst != null and inst.state.has(FLIP_KEY) and not inst.def.is_bag and not inst.def.has_meta(FLIP_KEY) and not WeaponFold.def_ok(inst.def):
		inst.def = turned_def(inst.def, true)


static func is_flipped(def: ItemDef) -> bool:
	return def != null and def.has_meta(FLIP_KEY)
#endregion


#region 字
static func name_of(relic: StringName) -> String:
	return UiText.pick(ROWS[relic]["names"])


static func boon_of(relic: StringName) -> String:
	return UiText.pick(ROWS[relic]["boon"])


static func words_of(relic: StringName) -> String:
	return UiText.pick(ROWS[relic]["words"])
#endregion


## 存档里的；认不得的丢掉
static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d := raw as Dictionary
	var known := piece_ids().map(func(id: StringName) -> String: return String(id))
	var out := {}
	for key: Variant in d.keys().filter(func(k: Variant) -> bool: return k in ["have", "seen", "done", "dry", "table", "peek"]):     # 照存档里的先后，再存一次逐字节一样
		var v: Variant = d[key]
		if v is Array and key in ["have", "seen", "done"]:
			v = (v as Array).filter(func(id: Variant) -> bool: return ROWS.has(StringName(String(id))) if key == "done" else known.has(String(id)))
		elif not v is Dictionary or key in ["have", "seen", "done"]:
			continue
		if not v.is_empty():
			out[key] = whole(v)
	return out


## 存档读回来的数都是小数，换回整数（再存一次逐字节一样）
static func whole(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		return (v as Array).map(whole)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = whole(v[k])
		return out
	return v
