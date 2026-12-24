## GALLERY-01 营地陈列室：雕像（[member statues]）摆在 8×6 的地台上，摆不下的收在底座柜；打赢过谁几次（[member wins]）。
##
## 雕像是一份记录：铭牌上的数、占的格子都在做的那一刻抄下来，以后改数值、弄丢原件都不影响它。没有属性，不碰任何出征。
## 局内那半（打赢的战斗、每件打出的伤害、出发时的背包）由 [code]core/meta/gallery_log.gd[/code] 记。
extends RefCounted

const SIZE := Vector2i(8, 6)
const COST := 100
## 出征墙最多挂几张
const WALL := 12
const ITEM := "item"
const ENEMY := "enemy"
## TROPHY-01：带回来的大件。摆法一样，不占一局一座的份，也不算进收费
const TROPHY := "trophy"
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## 每座：{id, kind, ref: 道具 / 敌人 id, names: {语言: 名字}, cells: [[x, y]…]（没转时占的格）, at: [x, y]（空 = 在柜里）, rot,
##  run, map, diff, char, 道具另有 rarity / affixes / dmg，敌人另有 boss / sec / last / last_names / used / nth / replay}。没有的数据不写键
var statues: Array[Dictionary] = []
## 敌人 id → 打赢过几次
var wins: Dictionary = {}
## 从建档起就在数（老存档从半路开始数，「第几次」写不准，铭牌就不写那一行）
var counted_all := true
## FAIR-01：画像的画的，每张 {who: 角色, pack: 那次撤离时的背包（{size, rows, run_no}，同出发背包的写法）}
var portraits: Array[Dictionary] = []
var _next := 1


#region 做
func made(run_id: String) -> bool:
	return run_id != "" and statues.any(func(s: Dictionary) -> bool: return s["run"] == run_id)


## 这一座要多少钱：头一座免费
func cost() -> int:
	return 0 if statues.all(func(s: Dictionary) -> bool: return s["kind"] == TROPHY) else COST


## 按 [param made_from]（[code]GalleryLog[/code] 的一个候选）做一座，直接摆上地台（挑能连金线的位置），摆不下进底座柜。一局只做一座，重复的返回空
func make(made_from: Dictionary) -> Dictionary:
	if made_from.is_empty() or made(String(made_from.get("run", ""))):
		return {}
	var s := MapGraph.normalize(made_from) as Dictionary     # 和读档回来的一个样
	s["id"] = _next
	s["at"] = []
	s["rot"] = 0
	_next += 1
	statues.append(s)
	var spot := find_spot(s)
	if not spot.is_empty():
		s["at"] = [spot["at"].x, spot["at"].y]
		s["rot"] = spot["rot"]
	return s
#endregion


#region 摆
func statue(id: int) -> Dictionary:
	for s in statues:
		if s["id"] == id:
			return s
	return {}


static func placed(s: Dictionary) -> bool:
	return (s.get("at", []) as Array).size() == 2


static func shape_of(s: Dictionary) -> ItemShape:
	var shape := ItemShape.new()
	var cells: Array[Vector2i] = []
	for c in s["cells"]:
		cells.append(Vector2i(int(c[0]), int(c[1])))
	shape.cells = cells
	return shape


## 占着地台上哪几格（在柜里的为空）
static func cells_on(s: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if placed(s):
		for c in shape_of(s).cells_rotated(int(s["rot"])):
			out.append(c + Vector2i(int(s["at"][0]), int(s["at"][1])))
	return out


## 这座放在 [param at]、朝 [param rot] 行不行（自己现在占的不算）
func fits(s: Dictionary, at: Vector2i, rot: int) -> bool:
	return _fits(shape_of(s).cells_rotated(rot), at, _taken(int(s["id"])))


static func _fits(cells: Array[Vector2i], at: Vector2i, taken: Dictionary) -> bool:
	for c in cells:
		if not Rect2i(Vector2i.ZERO, SIZE).has_point(c + at) or taken.has(c + at):
			return false
	return true


## 格子 → 占着它的雕像编号
func _taken(skip: int = 0) -> Dictionary:
	var out := {}
	for s in statues:
		if s["id"] != skip:
			for c in cells_on(s):
				out[c] = s["id"]
	return out


func statue_at(cell: Vector2i) -> Dictionary:
	return statue(int(_taken().get(cell, 0)))


func place(id: int, at: Vector2i, rot: int) -> bool:
	var s := statue(id)
	if s.is_empty() or not fits(s, at, rot):
		return false
	s["at"] = [at.x, at.y]
	s["rot"] = posmod(rot, 4)
	return true


func shelve(id: int) -> bool:
	var s := statue(id)
	if s.is_empty() or not placed(s):
		return false
	s["at"] = []
	return true


## 给它找个空位：能连上的金线越多越好，一样多先不转、先靠左上。放不下返回空
func find_spot(s: Dictionary) -> Dictionary:
	var taken := _taken(int(s["id"]))
	var best := {}
	var best_n := -1
	var shape := shape_of(s)
	for rot in 4:
		var cells := shape.cells_rotated(rot)
		for y in SIZE.y:
			for x in SIZE.x:
				var at := Vector2i(x, y)
				if not _fits(cells, at, taken):
					continue
				var near := {}
				for c in cells:
					for d in DIRS:
						var id := int(taken.get(c + at + d, 0))
						if id != 0 and related(s, statue(id)):
							near[id] = true
				if near.size() > best_n:
					best_n = near.size()
					best = {"at": at, "rot": rot}
	return best


## 一座是敌人、一座是打赢它那一场里打出过伤害的道具
static func related(a: Dictionary, b: Dictionary) -> bool:
	var foe := a if a["kind"] == ENEMY else b
	var item := b if a["kind"] == ENEMY else a
	return foe["kind"] == ENEMY and item["kind"] == ITEM and (foe.get("used", []) as Array).has(item["ref"])


## 地台上现在的金线：[{enemy: 编号, item: 编号}]，挨着（共边）且 [method related]
func links() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var taken := _taken()
	for foe in statues:
		if foe["kind"] != ENEMY:
			continue
		var near := {}
		for c in cells_on(foe):
			for d in DIRS:
				var id := int(taken.get(c + d, 0))
				if id != 0 and not near.has(id) and related(foe, statue(id)):
					near[id] = true
					out.append({"enemy": foe["id"], "item": id})
	return out
#endregion


## 结算时：这一局打赢过谁
func note_wins(fights: Array) -> void:
	for f in fights:
		var id := String(f["enemy"])
		wins[id] = int(wins.get(id, 0)) + 1


## 出征墙挂哪几局：对局记录里有出发背包的，收藏的先挂，再挂最近的，新的在前
static func wall(history: Array[Dictionary]) -> Array[Dictionary]:
	var rows := history.filter(func(r: Dictionary) -> bool: return r.get("depart", null) is Dictionary)
	var out: Array[Dictionary] = []
	for pinned: bool in [true, false]:
		for r: Dictionary in rows:
			if out.size() < WALL and bool(r.get("pinned", false)) == pinned:
				out.append(r)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("run_no", 0)) > int(b.get("run_no", 0)))
	return out


## FAIR-01：挂一张画像
func hang(who: String, pack: Dictionary) -> void:
	portraits.append({"who": who, "pack": pack.duplicate(true)})


#region 存档
## 老存档还没碰过陈列室：不写键
func untouched() -> bool:
	return statues.is_empty() and wins.is_empty() and portraits.is_empty() and not counted_all


func to_dict() -> Dictionary:
	var out := {"statues": statues.duplicate(true), "wins": wins.duplicate(), "all": counted_all}
	if not portraits.is_empty():
		out["portraits"] = portraits.duplicate(true)
	return out


## [param fresh] = 这个档还没打过一局（没有这个键时才看）
static func from_dict(d: Variant, fresh: bool) -> RefCounted:
	var g := new()
	if not d is Dictionary:
		g.counted_all = fresh
		return g
	g.counted_all = d.get("all", false) == true
	var w: Variant = d.get("wins", {})
	if w is Dictionary:
		for id in w:
			g.wins[String(id)] = maxi(0, int(w[id]))
	for raw in d.get("portraits", []) if d.get("portraits", null) is Array else []:
		if raw is Dictionary and raw.get("pack") is Dictionary and raw["pack"].get("rows") is Array and raw["pack"].get("size") is Array:
			g.portraits.append(MapGraph.normalize(raw))
	var rows: Variant = d.get("statues", [])
	for raw in rows if rows is Array else []:
		var s := _clean(raw)
		if s.is_empty():
			continue
		s["id"] = g._next
		g._next += 1
		var at := s["at"] as Array
		s["at"] = []
		g.statues.append(s)
		if at.size() == 2:
			g.place(s["id"], Vector2i(int(at[0]), int(at[1])), s["rot"])     # 摆不回原位（坏档）就留在柜里
	return g


static func _clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not String(raw.get("kind", "")) in [ITEM, ENEMY, TROPHY] or not raw.get("cells") is Array or (raw["cells"] as Array).is_empty():
		return {}
	var s := MapGraph.normalize((raw as Dictionary).duplicate(true)) as Dictionary
	for c in s["cells"]:
		if not c is Array or c.size() != 2:
			return {}
	if not s.get("at") is Array:
		s["at"] = []
	s["rot"] = posmod(int(s.get("rot", 0)), 4)
	s["ref"] = String(s.get("ref", ""))
	s["run"] = String(s.get("run", ""))
	return s
#endregion
