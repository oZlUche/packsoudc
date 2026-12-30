## BREW-01（docs/plans/2026-12-24-brewing.md）：食堂旁边的酿桶，3×3。酿成什么只看怎么摆，过几次出征才开。
##
## - 摆满 [constant MIN_CELLS] 格以上才封得上；封上那一刻就定了是哪一种（[method judge]，两种都满足取表里靠前的）。
## - 食材封在桶里，开桶那一刻才没。放够趟数开出 [constant BOTTLES] 瓶；放满两倍趟数是陈酿；没到时候就开，只有普通的一瓶。
## - 酸了的一桶只出一瓶：它能卖钱，一桶出三瓶的话，拿最便宜的木头去酿就赚了。
## - 酿出来过的方子记下最近一次的摆法，材料够时照原样摆回去。
##
## 「过几次出征」和公灶共用回营次数（[constant LogisticsDeals.RETURNS]）。状态挂在 [member Canteen.barrel]，存盘由 [GameFlow] 做
class_name BrewBarrel
extends RefCounted

const GRID_ID := 109
const SIZE := Vector2i(3, 3)
const MIN_CELLS := 6
const BOTTLES := 3
## 没到时候就开出来的
const EARLY := &"ale"
const SOUR := &"sour_failure"
## 按表里的先后；`turns` = 几趟
const KINDS: Array[StringName] = [&"berry_wine", &"mushroom_brew", &"honey_mead", &"smoked_stout", &"herb_bitters", &"frost_cider", SOUR]
const TURNS := {&"berry_wine": 2, &"mushroom_brew": 3, &"honey_mead": 3, &"smoked_stout": 4, &"herb_bitters": 3, &"frost_cider": 4, SOUR: 2}
## 图鉴、方子单上的第八种：酿出过任意一种陈酿
const AGED := &"old_barrel"

const FRUIT_CELLS := 4
const PAIR_CELLS := 2
const MUSHROOMS: Array[StringName] = [&"glowcap"]
const HONEY: Array[StringName] = [&"honey_jar", &"wild_honey"]
const HERBS: Array[StringName] = [&"dried_herbs", &"mint_bundle", &"datura_flower", &"fragrant_root", &"root_knot"]
const SNOW := &"snow_down"
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

const WHY_LOCKED := "locked"
const WHY_SEALED := "sealed"
const WHY_THIN := "thin"
const WHY_EMPTY := "empty"
const WHY_ROOM := "room"
const WHY_SHORT := "short"
const WHY_SAVE := "save"

var grid: GridInventory = null
## 封着的这一桶 {"kind", "at": 封上时回营了几次}；空 = 没封
var sealed: Dictionary = {}
## 酿出来过的 {种类: 最近一次的摆法 [{"id", "x", "y", "rot"}]}；[constant AGED] 只记有没有
var recipes: Dictionary = {}


func _init() -> void:
	_take_grid(GridInventory.new(SIZE, GRID_ID, false))


func _take_grid(g: GridInventory) -> void:
	g.id = GRID_ID
	g.accept_filter = accepts
	grid = g


#region 桶里要有什么
## 赐福的和本体算同一种
static func base_id(def: ItemDef) -> StringName:
	return def.blessed_of if def.is_blessed() else def.id


static func is_wood(def: ItemDef) -> bool:
	return def.material == &"wood" and def.tags.has(&"material")


static func is_cold(def: ItemDef) -> bool:
	return def.id == SNOW or (def.tags.has(&"ice") and def.tags.has(&"material"))


## 食材都收；木料、冰属性材料、雪绒、草药从主仓库拿
static func accepts(def: ItemDef) -> bool:
	return def != null and (Canteen.is_ingredient(def) or HERBS.has(base_id(def)) or is_wood(def) or is_cold(def))


static func _food(def: ItemDef, category: StringName) -> bool:
	return Canteen.is_ingredient(def) and StringName(String(Canteen.table_entry(def, Canteen.load_rules()).get("category", ""))) == category


## 占了几格
static func filled(g: GridInventory) -> int:
	var n := 0
	for it: ItemInstance in g.items():
		n += it.def.cell_count()
	return n


## 现在这么摆会酿成哪一种
static func judge(g: GridInventory) -> StringName:
	var at := {}     # 格子 → 那件
	for it: ItemInstance in g.items():
		for c in it.def.cells_rotated(it.rotation):
			at[it.origin + c] = it
	for k in KINDS:
		if _meets(k, at, g.items()):
			return k
	return SOUR


static func _meets(k: StringName, at: Dictionary, items: Array) -> bool:
	match k:
		&"berry_wine":
			return _cells(at, _food.bind(CanteenRules.FRUIT)).size() >= FRUIT_CELLS
		&"mushroom_brew":
			return _full_line(_cells(at, func(d: ItemDef) -> bool: return MUSHROOMS.has(base_id(d))))
		&"honey_mead":
			var mid: ItemInstance = at.get(Vector2i(1, 1))
			return mid != null and HONEY.has(base_id(mid.def))
		&"smoked_stout":
			var meat := _cells(at, _food.bind(CanteenRules.MEAT))
			var wood := _cells(at, is_wood)
			return meat.size() >= PAIR_CELLS and wood.size() >= PAIR_CELLS \
				and meat.any(func(c: Vector2i) -> bool: return SIDES.any(func(s: Vector2i) -> bool: return wood.has(c + s)))
		&"herb_bitters":
			return _apart(items.filter(func(it: ItemInstance) -> bool: return HERBS.has(base_id(it.def))), at, [])
		&"frost_cider":
			var cold := _cells(at, is_cold)
			return [Vector2i.ZERO, Vector2i(SIZE.x - 1, 0), Vector2i(0, SIZE.y - 1), SIZE - Vector2i.ONE].all(func(c: Vector2i) -> bool: return cold.has(c))
	return false


static func _cells(at: Dictionary, wanted: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in at:
		if wanted.call((at[c] as ItemInstance).def):
			out.append(c)
	return out


## 横着或竖着排满一排三格
static func _full_line(cells: Array[Vector2i]) -> bool:
	for i in SIZE.x:
		if range(SIZE.y).all(func(y: int) -> bool: return cells.has(Vector2i(i, y))) \
				or range(SIZE.x).all(func(x: int) -> bool: return cells.has(Vector2i(x, i))):
			return true
	return false


## 挑不挑得出三种不同、互不挨着的（只有共一条边才算挨着）
static func _apart(herbs: Array, at: Dictionary, picked: Array) -> bool:
	if picked.size() == 3:
		return true
	for i in herbs.size():
		var it: ItemInstance = herbs[i]
		if picked.any(func(o: ItemInstance) -> bool: return base_id(o.def) == base_id(it.def) or _touch(o, it, at)):
			continue
		if _apart(herbs.slice(i + 1), at, picked + [it]):
			return true
	return false


static func _touch(a: ItemInstance, b: ItemInstance, at: Dictionary) -> bool:
	for c in a.def.cells_rotated(a.rotation):
		for s in SIDES:
			if at.get(a.origin + c + s) == b:
				return true
	return false
#endregion


#region 封、开
static func now(meta: MetaState) -> int:
	return int(meta.commissions.perks.get(LogisticsDeals.RETURNS, 0))


func is_sealed() -> bool:
	return not sealed.is_empty()


func kind() -> StringName:
	return StringName(String(sealed.get("kind", "")))


func turns() -> int:
	return int(TURNS.get(kind(), 0))


## 封了几趟
func waited(meta: MetaState) -> int:
	return maxi(0, now(meta) - int(sealed.get("at", 0))) if is_sealed() else 0


func why_not_seal() -> String:
	if is_sealed():
		return WHY_SEALED
	return WHY_THIN if filled(grid) < MIN_CELLS else ""


func seal(meta: MetaState) -> String:
	var why := why_not_seal()
	if why == "":
		sealed = {"kind": String(judge(grid)), "at": now(meta)}
	return why


## 现在开会得到什么 {"id", "count", "aged"}
func yields(meta: MetaState) -> Dictionary:
	var n := waited(meta)
	if n < turns():
		return {"id": EARLY, "count": 1, "aged": false}
	var aged := n >= turns() * 2
	return {"id": aged_id(kind()) if aged else kind(), "count": 1 if kind() == SOUR else BOTTLES, "aged": aged}


static func aged_id(k: StringName) -> StringName:
	return StringName("aged_%s" % k)


## 开桶：里面的食材用掉，返回 [method yields]。放够了的把方子记下
func open(meta: MetaState) -> Dictionary:
	if not is_sealed():
		return {}
	var got := yields(meta)
	if got["id"] != EARLY:
		recipes[String(kind())] = layout()
		if got["aged"]:
			recipes[String(AGED)] = []
	for it: ItemInstance in grid.items():
		grid.remove(it.uid)
	sealed = {}
	return got


## [method yields] 开出来的算不算酿成了：没到时候的、酸了的不算
static func is_good(got: Dictionary) -> bool:
	return not got.is_empty() and not [EARLY, SOUR, aged_id(SOUR)].has(StringName(String(got["id"])))


func layout() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it: ItemInstance in grid.items():
		out.append({"id": String(base_id(it.def)), "x": it.origin.x, "y": it.origin.y, "rot": it.rotation})
	return out


func brewed(k: StringName) -> bool:
	return recipes.has(String(k))
#endregion


#region 照方子摆
## 方子 [param k] 要的每一格由哪件补上，同 [method supply_cells]
func supply(meta: MetaState, k: StringName) -> Dictionary:
	return supply_cells(meta, recipes.get(String(k), []))


## 摆法 [param cells] 要的每一格由哪件补上：桶里的、食材仓库的、主仓库的都算，锁着的不算。
## 返回 {"items": 一一对应（缺的是 null）, "miss": 缺几件, "gaps": 缺的那几格}
func supply_cells(meta: MetaState, cells: Array) -> Dictionary:
	var pool := {}
	for it: ItemInstance in grid.items() + meta.canteen.store.items() + meta.warehouse.items():
		if not it.is_locked_by_player() and accepts(it.def):
			pool.get_or_add(String(base_id(it.def)), []).append(it)
	var out := {"items": [], "miss": 0, "gaps": [] as Array[Dictionary]}
	for cell: Dictionary in cells:
		var left: Array = pool.get(String(cell["id"]), [])
		(out["items"] as Array).append(left.pop_front())
		if out["items"].back() == null:
			out["miss"] += 1
			out["gaps"].append(cell)
	return out


## 照方子摆好：桶里不用的退回仓库
func relay(meta: MetaState, k: StringName) -> String:
	if is_sealed():
		return WHY_SEALED
	var got := supply(meta, k)
	if (got["items"] as Array).is_empty() or int(got["miss"]) > 0:
		return WHY_SHORT
	return lay_out(meta, recipes[String(k)])


## 照一份摆法摆，缺的那几格空着；桶里不用的退回仓库
func lay_out(meta: MetaState, cells: Array) -> String:
	if is_sealed():
		return WHY_SEALED
	var got := supply_cells(meta, cells)
	if int(got["miss"]) >= cells.size():
		return WHY_SHORT
	for it: ItemInstance in grid.items():
		grid.remove(it.uid)
		if not got["items"].has(it):
			send_home(meta, it)
	for i in cells.size():
		var it: ItemInstance = got["items"][i]
		if it == null:
			continue
		if meta.canteen.store.has_item(it.uid):
			meta.canteen.store.remove(it.uid)
		elif meta.warehouse.has_item(it.uid):
			meta.warehouse.remove(it.uid)
		if not grid.place(it, Vector2i(int(cells[i]["x"]), int(cells[i]["y"])), int(cells[i]["rot"])):
			send_home(meta, it)
	return ""


## [param cells] 里现在没摆着的那几格
func gaps_of(cells: Array) -> Array[Dictionary]:
	var here := layout()
	var out: Array[Dictionary] = []
	for c: Dictionary in cells:
		if not here.has(c):
			out.append(c)
	return out


## 从主仓库放一件进桶
func put(meta: MetaState, uid: int) -> String:
	if is_sealed():
		return WHY_SEALED
	return "" if InventoryService.transfer_auto(meta.warehouse, uid, grid) else WHY_ROOM


## 从桶里拿出一件
func take(meta: MetaState, uid: int) -> String:
	if is_sealed():
		return WHY_SEALED
	var it := grid.remove(uid)
	if it == null:
		return WHY_EMPTY
	send_home(meta, it)
	return ""


static func send_home(meta: MetaState, it: ItemInstance) -> void:
	if not meta.canteen.stash(it) and not meta.warehouse.try_add(it, true):
		meta.reward_pending.append(it)     # 不丢：进待入库


## 仓库里能放进桶的（食材仓库那块盘直接拖，不列）
static func shelf(meta: MetaState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it: ItemInstance in meta.warehouse.items():
		if accepts(it.def) and not it.is_locked_by_player():
			out.append(it)
	return out
#endregion


#region 存档
## 存不上时照它退回去：三处的东西各在哪、桶封没封、待入库、图鉴
func snapshot(meta: MetaState) -> Dictionary:
	return {"spots": spots_of(meta, grid), "sealed": sealed.duplicate(), "recipes": recipes.duplicate(true), "pending": meta.reward_pending.duplicate(),
		"codex": meta.codex.duplicate(true), "lore": meta.lore.items.duplicate()}


func restore(meta: MetaState, snap: Dictionary) -> void:
	spots_back(meta, grid, snap["spots"])
	sealed = snap["sealed"]
	recipes = snap["recipes"]
	meta.reward_pending.assign(snap["pending"])
	meta.codex = snap["codex"]
	meta.lore.items = snap["lore"]


static func _boxes(meta: MetaState, p_grid: GridInventory) -> Array[ItemContainer]:
	return [meta.warehouse, meta.canteen.store, p_grid]


## 仓库、食材仓库、[param p_grid] 里每件现在在哪；[method spots_back] 原样放回去（小摊的【照上回】也用）
static func spots_of(meta: MetaState, p_grid: GridInventory) -> Array[Dictionary]:
	var spots: Array[Dictionary] = []
	for box: ItemContainer in _boxes(meta, p_grid):
		var at := {}
		for it: ItemInstance in box.items():
			at[it.uid] = [it, it.origin, it.rotation, meta.warehouse.page_of(it.uid), it.placed_seq]
		spots.append(at)
	return spots


static func spots_back(meta: MetaState, p_grid: GridInventory, spots: Array[Dictionary]) -> void:
	var boxes := _boxes(meta, p_grid)
	for i in boxes.size():
		for it: ItemInstance in boxes[i].items():
			if boxes[i] == p_grid or not spots[i].has(it.uid):
				boxes[i].remove(it.uid)
	for i in boxes.size():
		for uid: int in spots[i]:
			var was: Array = spots[i][uid]
			if boxes[i].has_item(uid):
				continue
			if boxes[i] == meta.warehouse:
				meta.warehouse.place(was[0], was[1], was[2], was[3])
			else:
				(boxes[i] as GridInventory).place(was[0], was[1], was[2])
			(was[0] as ItemInstance).placed_seq = was[4]


func is_blank() -> bool:
	return grid.item_count() == 0 and sealed.is_empty() and recipes.is_empty()


func to_dict() -> Dictionary:
	return {"grid": grid.to_dict(), "sealed": sealed.duplicate(), "recipes": recipes.duplicate(true)}


static func from_dict(raw: Variant, items: ItemDatabase, spilled: Array = []) -> BrewBarrel:
	var b := BrewBarrel.new()
	if not raw is Dictionary or items == null:
		return b
	var d: Dictionary = raw
	if d.get("grid") is Dictionary:
		b._take_grid(GridInventory.from_dict(d["grid"], items, Vector2i.ZERO, spilled))
	var s: Variant = d.get("sealed", {})
	if s is Dictionary and KINDS.has(StringName(String(s.get("kind", "")))):
		b.sealed = {"kind": String(s["kind"]), "at": int(s.get("at", 0))}
	var r: Variant = d.get("recipes", {})
	for k in r if r is Dictionary else {}:
		if not KINDS.has(StringName(String(k))) and StringName(String(k)) != AGED:
			continue
		var cells: Array[Dictionary] = []
		for c in r[k] if r[k] is Array else []:
			if c is Dictionary:
				cells.append({"id": String(c.get("id", "")), "x": int(c.get("x", 0)), "y": int(c.get("y", 0)), "rot": int(c.get("rot", 0))})
		b.recipes[String(k)] = cells
	return b
#endregion
