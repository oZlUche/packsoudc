## AREA-04：一只蜂箱。上下两层：底下是东西，上面压着蜂脾；蜂脾拿起来放到箱盖上，露全了的才拿得走。
## 蜂脾是只活在内存里的道具，形状一箱里不重样，不登记进 [ItemDatabase]
class_name BeeHive
extends RefCounted

const COMB := "bee_comb_"
## 拿起这一块时加过几点火气，放回去最多退这么多
const PAID := "bee_paid"
const SHAPES: Array = [["111"], ["11", "10"], ["11", "11"], ["111", "010"], ["111", "100"], ["111", "001"], ["110", "011"], ["011", "110"], ["1111"],
	["110", "111"], ["011", "111"], ["101", "111"], ["100", "110", "011"], ["111", "010", "010"], ["100", "100", "111"]]
const TRIES := 400

var items: GridInventory = null
var combs: GridInventory = null
var lid: GridInventory = null
## 拿起过几次蜂脾
var lifts := 0
var closed := false
## 打开时最值钱的那件
var best := GridInventory.EMPTY_UID


static func comb(k: int) -> ItemInstance:
	var d := ItemDef.new()
	d.id = StringName(COMB + str(k))
	d.display_name = UiText.TEXT["bee.comb"]["zh"]
	d.display_names = {"en": UiText.TEXT["bee.comb"]["en"]}
	d.rarity = 1
	d.shape = ItemShape.new()
	var cells: Array[Vector2i] = []
	for y in (SHAPES[k] as Array).size():
		for x in String(SHAPES[k][y]).length():
			if String(SHAPES[k][y])[x] == "1":
				cells.append(Vector2i(x, y))
	d.shape.cells = cells
	return ItemInstance.create(d)


static func is_comb(def: ItemDef) -> bool:
	return String(def.id).begins_with(COMB)


#region 摆一箱
## [param loot] 照 [member BeeRule.hives] 里那一格抽好的东西
static func lay(rule: BeeRule, loot: Array[ItemDef], over: Vector2i, rng: RandomNumberGenerator) -> BeeHive:
	var last: BeeHive = null
	var prize := loot[0]
	for d in loot:
		if ItemValue.of(d) > ItemValue.of(prize):
			prize = d
	var least := mini(over.x, prize.cell_count())     # 一格大的东西上面只压得住一块
	for i in TRIES:
		var mark := ItemInstance._next_uid
		var h := _try(rule, loot, rng)
		if h != null:
			last = h
			if h._sound(Vector2i(least, over.y)):
				return h
		ItemInstance._next_uid = mark
	push_error("蜂箱摆不出来：%s" % [loot.map(func(d: ItemDef) -> StringName: return d.id)])
	return last


static func empty(rule: BeeRule) -> BeeHive:
	var h := BeeHive.new()
	h.items = GridInventory.new(rule.box, 0, false)
	h.combs = GridInventory.new(rule.box, 0, false)
	h.lid = GridInventory.new(rule.lid, 0, false)
	return h


static func _try(rule: BeeRule, loot: Array[ItemDef], rng: RandomNumberGenerator) -> BeeHive:
	var h := empty(rule)
	var worth := -1
	for d in loot:
		var inst := ItemInstance.create(d)
		if not _drop(h.items, inst, rng):
			return null
		if ItemValue.of(d) > worth:
			worth = ItemValue.of(d)
			h.best = inst.uid
	var kinds := range(SHAPES.size())
	LanternRow.shuffle(kinds, rng)
	var want := rng.randi_range(rule.combs.x, rule.combs.y)
	for k: int in kinds:
		if h.combs.item_count() < want:
			_drop(h.combs, comb(k), rng)     # 塞不下的形状换下一种
	return h if h.combs.item_count() >= rule.combs.x else null


## 随便找一处放得下的
static func _drop(board: GridInventory, inst: ItemInstance, rng: RandomNumberGenerator) -> bool:
	var spots: Array = []
	for rot in 4:
		for y in board.size.y:
			for x in board.size.x:
				if board.can_place_item(inst, Vector2i(x, y), rot):
					spots.append([Vector2i(x, y), rot])
	if spots.is_empty():
		return false
	var at: Array = spots[rng.randi_range(0, spots.size() - 1)]
	return board.place(inst, at[0], at[1])


## 每件都压着；最值钱那件上面的蜂脾块数对，而且一次全摆得上箱盖
func _sound(over: Vector2i) -> bool:
	for inst: ItemInstance in items.items():
		if over_of(inst).is_empty():
			return false
	var top := over_of(items.get_item(best))
	return top.size() >= over.x and top.size() <= over.y and fits_lid(top, lid.size)


## 这几块能不能同时摆在箱盖上
static func fits_lid(list: Array[ItemInstance], size: Vector2i) -> bool:
	return _pack(list, 0, GridInventory.new(size, 0, false))


static func _pack(list: Array[ItemInstance], i: int, board: GridInventory) -> bool:
	if i >= list.size():
		return true
	for rot in 4:
		for y in board.size.y:
			for x in board.size.x:
				if board.can_place_def(list[i].def, Vector2i(x, y), rot):
					var copy := ItemInstance.create_preview(list[i].def, 0, i + 1)
					board.place(copy, Vector2i(x, y), rot)
					if _pack(list, i + 1, board):
						return true
					board.remove(copy.uid)
	return false
#endregion


## 压在 [param inst] 上面的蜂脾
func over_of(inst: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for c: Vector2i in inst.cells():
		var top := combs.get_item(combs.cell_uid(inst.origin + c))
		if top != null and not out.has(top):
			out.append(top)
	return out


func bare(uid: int) -> bool:
	var inst := items.get_item(uid)
	return inst != null and over_of(inst).is_empty()


#region 存档
func to_dict() -> Dictionary:
	return {"items": WellThings.pack(items), "combs": _rows(combs), "lid": _rows(lid), "lifts": lifts, "closed": closed, "best": items.has_item(best)}


static func _rows(board: GridInventory) -> Array:
	return board.items().map(func(i: ItemInstance) -> Array: return [int(String(i.def.id).trim_prefix(COMB)), i.origin.x, i.origin.y, i.rotation, int(i.state.get(PAID, 0))])


static func from_dict(d: Dictionary, rule: BeeRule, db: ItemDatabase) -> BeeHive:
	var h := empty(rule)
	h.items = WellThings.unpack(rule.box, d.get("items", []), db)
	for inst: ItemInstance in (h.items.items() if bool(d.get("best", true)) else []):     # 最值钱那件拿走了的，别拿第二值钱的顶上
		if h.best == GridInventory.EMPTY_UID or ItemValue.of(inst.def) > ItemValue.of(h.items.get_item(h.best).def):
			h.best = inst.uid
	for pair: Array in [[h.combs, "combs"], [h.lid, "lid"]]:
		for r: Array in d.get(pair[1], []):
			var inst := comb(int(r[0]))
			if int(r[4]) > 0:
				inst.state[PAID] = int(r[4])
			(pair[0] as GridInventory).place(inst, Vector2i(int(r[1]), int(r[2])), int(r[3]))
	h.lifts = int(d.get("lifts", 0))
	h.closed = bool(d.get("closed", false))
	return h
#endregion
