## 星轨看得懂（STAR-READ-01，docs/plans/2026-12-24-roads-you-can-build.md「三」）：差一枚就成的线，缺在哪一格、缺哪种元素，手上和地上哪几件补得上。
##
## 都拿正式的读法（[code]star_grid.gd[/code]、[code]star_opening.gd[/code]）假装放一枚再读一遍，和开战、走图认的是同一份，所以标出来的格子放上去就成。
## 不是占星师的角色，头一次摆成之前什么都不给看（[method learned]）。背包动过才重算（[method mark_dirty]），拖着走不重算
class_name StarHint
extends RefCounted

const Grid := preload("res://core/run/star_grid.gd")
const Items := preload("res://core/inventory/star_items.gd")
const Rules := preload("res://core/run/role_rules.gd")
const Numbers := preload("res://core/inventory/star_numbers.gd")
const FORMED := &"star_formed"
const LETTERS := "ABCD"
## 盘上最多画几颗空心的星
const SHOWN := 2

var _run: RunState
var _dirty := true
var _stars: Array[Dictionary] = []
var _fits: Dictionary = {}


static func watching(run: RunState) -> StarHint:
	var h := StarHint.new()
	h._run = run
	run.board.changed.connect(h.mark_dirty)
	return h


func mark_dirty() -> void:
	_dirty = true


func board() -> GridInventory:
	return _run.board


## 现在该画的空心星（[method near] 的头 [constant SHOWN] 条）
func stars() -> Array[Dictionary]:
	if _dirty:
		_dirty = false
		_fits.clear()
		_stars.clear()
		if learned(_run):
			_stars.assign(near(_run).slice(0, SHOWN))
	return _stars


## [param it] 补得上哪几颗（[method stars] 里的第几颗）。已经在星轨盘里的不算：挪走它，线就变了
func fits(it: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	if it == null or it.def == null or it.def.is_bag or stars().is_empty():
		return out
	if _run.board.has_item(it.uid) and _stars.any(func(s: Dictionary) -> bool: return _run.board.bags_touching(it.uid).has(s["plate"])):
		return out
	var key := [it.uid, it.kept_rotation()]
	if not _fits.has(key):
		for i in _stars.size():
			if fills(_run, it, _stars[i]):
				out.append(i)
		_fits[key] = out
	return _fits[key]


#region 看不看得见
static func learned(run: RunState) -> bool:
	if run == null or run.board == null or run.star_core == null:
		return false
	if StarColumns.reads(run) or run.meta == null or run.meta.flag(FORMED) > 0:
		return true
	if StarLinesFill.laid_out(run).is_empty():
		return false
	run.meta.set_flag(FORMED)
	return true
#endregion


#region 读
## 能读的几块盘：{bag, model, elements, sealed, recolor, tail, rows, dist, calibration}；没带、读不了的不在里面
static func _plates(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var core := run.star_core
	var own := Rules.bag(run, &"star_ruler")
	if own != null:
		out.append({"bag": own.uid, "model": "ruler", "elements": Items.LISTED, "sealed": StarColumns.shut_uids(run), "recolor": StarColumns.prism(run), "tail": StarColumns.tail(run, own.uid),
			"rows": StarGods.rows(run) + core.plain_rows(), "dist": core.own if StarGods.has(run) else core.Distance.new()})
	out.append_array(core.readings(run))
	return out


## 这块盘每条线对上谁，没成的那条是空的
static func _hits(run: RunState, plate: Dictionary, ghost: Dictionary = {}) -> Array:
	return run.star_core.name_lines(StarGods.Core.read_plate(run, plate, ghost), plate["rows"], plate["dist"], false, run.board)


static func _hit(run: RunState, plate: Dictionary, lane: int, ghost: Dictionary = {}) -> Dictionary:
	var all := _hits(run, plate, ghost)
	return all[lane] if lane < all.size() else {}


static func _length(hit: Dictionary) -> int:
	return (hit["uids"] as Array).size() if not hit.is_empty() else 0


## 现在成了的：[{id, extra, uids}…]
static func formed(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for plate in _plates(run):
		for hit: Dictionary in _hits(run, plate):
			if not hit.is_empty():
				out.append(hit)
	return out


## 差一枚就成的线：[{id, cell 棋盘格, letter 缺的元素, at 是次序里的第几枚, plate}…]，离得最近的（已经摆好的枚数最多）在前。
## 比现在成了的那条长才算；同一条只留最靠前的一格，同一格只留最长的一条
static func near(run: RunState) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for plate in _plates(run):
		var bag := run.board.get_item(plate["bag"])
		var lanes := Grid.lanes_of(plate["model"])
		for lane in lanes.size():
			_near_lane(run, plate, bag, lane, (lanes[lane] as Array) + ([Grid.TURNS[plate["model"]]] if lane == 0 and Grid.TURNS.has(plate["model"]) else []), all)
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [-String(a["id"]).length(), a["order"]] < [-String(b["id"]).length(), b["order"]])
	var out: Array[Dictionary] = []
	for row in all:
		if not out.any(func(o: Dictionary) -> bool: return o["id"] == row["id"] or o["cell"] == row["cell"]):
			out.append(row)
	return out


static func _near_lane(run: RunState, plate: Dictionary, bag: ItemInstance, lane: int, locals: Array, all: Array[Dictionary]) -> void:
	var now := _length(_hit(run, plate, lane))
	for local: Vector2i in locals:
		var cell: Vector2i = bag.origin + bag.def.shape.transform_point(local, bag.rotation)
		if run.board.cell_uid(cell) != GridInventory.EMPTY_UID or run.board.bag_at(cell) != bag.uid or not run.board.is_covered(cell):
			continue
		for letter in LETTERS:
			var hit := _hit(run, plate, lane, {cell: [letter, Items.FIRST]})
			if not _counts(hit, now):
				continue
			# 后来才认得的（看轻重的武器、带元素的材料）读法略有不同：两种都成同一条，才敢标
			var later: Array = {"B": [Items.GAPPED], "C": [Items.GAPPED, Items.NOW], "D": [Items.GAPPED]}.get(letter, [])
			if later.any(func(since: int) -> bool: return _hit(run, plate, lane, {cell: [letter, since]}).get("id", "") != hit["id"]):
				continue
			all.append({"id": hit["id"], "cell": cell, "letter": letter, "at": (hit["uids"] as Array).find(Grid.GHOST), "plate": bag.uid, "lane": lane,
				"uids": (hit["uids"] as Array).filter(func(uid: int) -> bool: return uid != Grid.GHOST), "extra": hit["extra"], "order": all.size()})


static func _counts(hit: Dictionary, now: int) -> bool:
	return _length(hit) > now and (hit["uids"] as Array).has(Grid.GHOST)


## [param it] 有没有一种放法，压住 [param star] 那一格、不碰别的东西，放完那条线就成了
static func fills(run: RunState, it: ItemInstance, star: Dictionary) -> bool:
	var plates := _plates(run).filter(func(p: Dictionary) -> bool: return p["bag"] == star["plate"])
	if plates.is_empty() or (plates[0]["sealed"] as Dictionary).has(it.uid):
		return false
	var now := _length(_hit(run, plates[0], star["lane"]))
	for turn in 4:
		if Items.letter_of(it.def, turn, plates[0]["elements"]) != star["letter"]:
			continue
		var since: int = Items.FIRST
		while since < Items.NOW and Items.letter_of(it.def, turn, plates[0]["elements"], since) == "":
			since += 1
		var cells := it.def.cells_rotated(turn)
		for c in cells:
			var origin: Vector2i = star["cell"] - c
			if not cells.all(func(d: Vector2i) -> bool: return run.board.bag_at(origin + d) == star["plate"]) or not run.board.can_place_item(it, origin, turn):
				continue
			var ghost := {}
			for d in cells:
				ghost[origin + d] = [star["letter"], since]
			var hit := _hit(run, plates[0], star["lane"], ghost)
			if _counts(hit, now) and hit["id"] == star["id"]:
				return true
	return false
#endregion


#region 停在经尺上的三段
## 这一局认的次序，短的在前；拿了渎神，借成神牌的两条不重复
static func known(run: RunState) -> Array[String]:
	var out: Array[String] = Numbers.IDS.duplicate()
	if StarGods.has(run):
		for id: String in StarGods.ORDERS:
			if not out.has(id):
				out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return [a.length(), a] < [b.length(), b])
	return out


## [已经成的（[method formed]）, 差一枚的（[method near]）, 别的次序]
static func page(run: RunState) -> Array:
	var done := formed(run)
	var close := near(run)
	var seen := (done + close).map(func(r: Dictionary) -> String: return r["id"])
	return [done, close, known(run).filter(func(id: String) -> bool: return not seen.has(id))]
#endregion


#region 背包窗的【星轨】页
## 背包里带着读得了的盘，也已经会看星轨
static func shows_chart(run: RunState) -> bool:
	return learned(run) and not _plates(run).is_empty()


## 三段：[code]on[/code] 摆成了的、[code]near[/code] 差一枚的、[code]rest[/code] 别的。每行 {id, name, text 效果, off 停用了, wait 还要走几点才换上}，
## 摆成了的另有 uids，差一枚的另有 uids、cell、letter、at
static func chart(run: RunState) -> Dictionary:
	var off := run.star_core.disabled
	var on: Array[Dictionary] = []
	for hit in formed(run):
		on.append(_row(run, hit["id"], hit["extra"]).merged({"uids": hit["uids"]}))
	var laid := StarLinesFill.laid_out(run).filter(func(id: String) -> bool: return off.has(id)).map(func(id: String) -> Array: return [id, 0])
	laid.append_array(StarGods.laid_out(run).filter(func(r: Array) -> bool: return off.has(r[0]) or int(r[1]) > 0))
	for r: Array in laid:     # 摆成了但停用的、还在等换名的
		if not _listed(on, r[0]):
			on.append(_row(run, r[0]).merged({"uids": [], "wait": 0 if off.has(r[0]) else int(r[1])}, true))
	var close: Array[Dictionary] = []
	for star in near(run):
		if not _listed(on, star["id"]):
			close.append(_row(run, star["id"], star["extra"]).merged(star))
	var rest: Array[Dictionary] = []
	for id in known(run):
		if not _listed(on, id) and not _listed(close, id):
			rest.append(_row(run, id))
	return {"on": on, "near": close, "rest": rest}


static func _listed(rows: Array[Dictionary], id: String) -> bool:
	return rows.any(func(r: Dictionary) -> bool: return r["id"] == id)


static func _row(run: RunState, id: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"id": id, "off": run.star_core.disabled.has(id), "wait": 0}
	if StarGods.has(run) and StarGods.ORDERS.has(id):
		return out.merged({"name": StarGods.god_name(run, id), "text": LevelModule.of(run).card_text(StarGods.ORDERS[id])})
	return out.merged({"name": StarLines.name_of(id), "text": StarRoad.tip(run, id) if StarRoad.active(run).has(id) else StarRoad.describe(id, extra)})
#endregion
