## YARD-01 门前的院子（docs/plans/2026-12-24-front-yard.md）：主界面门前 8×5 的一块棋盘，摆做过的事换来的东西。没有数值，不提醒。
##
## 十三样各看一条账（[method _earned]），够了就进棚子（[method sync]），得到了不收回。能从别处查到的直接查，查不到的记在 [member pots]、[member harvests]、
## [member pets]、[member areas]；老存档头一次由 [method backfill] 照对局记录补。挨着的会有动静（[method happenings]），看见过的记在 [member seen]
extends RefCounted

const SIZE := Vector2i(8, 5)
const DIRS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const BARREL := "barrel"
const TREE := "tree"
const FLAG := "flag"
const CHAIR := "chair"
const PET := &"pet"
## 哪一样 → 没转时占几格
const PIECES := {
	BARREL: Vector2i(1, 1), "bench": Vector2i(3, 1), "line": Vector2i(4, 1), "lamp": Vector2i(1, 2), "garden": Vector2i(2, 2), "mill": Vector2i(2, 2),
	"scarecrow": Vector2i(1, 2), "well": Vector2i(2, 2), "kennel": Vector2i(1, 1), FLAG: Vector2i(1, 1), "cart": Vector2i(3, 2), TREE: Vector2i(2, 2),
	CHAIR: Vector2i(1, 1),     # PAGES-03
}
const BARRELS := 2
## 各要多少
const FACES := 3
const HARVESTS := 10
const POTS := 10
const SPOTS := 5
const PETS := 5
const REP := 50
const RUNS := 50
const TREE_STAGES := 3
## 动静 → 哪两样挨着；旗子和扫地另算
const PAIRS := {
	"reader": ["bench", "lamp"], "bird": ["line", TREE], "dog": ["kennel", "garden"], "water": ["well", BARREL],
	"flour": ["mill", "cart"], "sitting": ["scarecrow", "bench"],
}
const WIND := "wind"
const SWEEP := "sweep"
## [member MetaState.feat_marks] 里打开过哪几种搜索点的那一组
const SPOT_GROUP := &"spots"

## 每样：{id, kind, at: [x, y]（空 = 在棚子里）, rot}
var pieces: Array[Dictionary] = []
var harvests := 0
## 食堂做过的菜：一锅里有哪几样食材
var pots: Array[String] = []
var pets := 0
var areas := 0
var seen: Array[String] = []
## 老存档照对局记录补过了
var counted := false


func _init() -> void:
	for i in BARRELS:
		_add(BARREL)


func _add(kind: String) -> Dictionary:
	var p := {"id": pieces.size() + 1, "kind": kind, "at": [], "rot": 0}
	pieces.append(p)
	return p


func has(kind: String) -> bool:
	return pieces.any(func(p: Dictionary) -> bool: return p["kind"] == kind)


#region 怎么来
## 够了的都进棚子。返回这次多了哪几样
func sync(meta: MetaState) -> Array[String]:
	var got: Array[String] = []
	for kind: String in PIECES:
		if not has(kind) and _earned(kind, meta):
			_add(kind)
			got.append(kind)
	return got


func _earned(kind: String, meta: MetaState) -> bool:
	match kind:
		"bench": return meta.extractions > 0
		"line": return meta.extracted_faces.size() >= FACES
		"lamp": return meta.boss_kills > 0 or not meta.core_kills.is_empty()
		"garden": return harvests >= HARVESTS
		"mill": return pots.size() >= POTS
		"scarecrow": return (meta.feat_marks.get(String(SPOT_GROUP), []) as Array).size() >= SPOTS
		"well": return areas > 0
		"kennel": return pets >= PETS
		FLAG: return meta.commissions.rep.keys().any(func(f: Variant) -> bool: return meta.commissions.rep_of(StringName(String(f))) >= REP)
		"cart": return int(meta.feats.get(String(Feats.LAST_CART), 0)) > 0
		TREE: return meta.runs >= RUNS
		CHAIR: return meta.flag(LogPages.CHAIR) > 0
	return false


## 树长到第几档（0 起）
static func tree_stage(runs: int) -> int:
	return clampi(floori(float(runs - RUNS) / RUNS), 0, TREE_STAGES)


## 一锅算哪道菜：食材的种类，不看摆法和份数。空锅返回空
static func pot_key(defs: Array) -> String:
	var ids := {}
	for d: ItemDef in defs:
		if d != null and not Cookware.is_ware(d):
			ids[String(d.blessed_of if d.is_blessed() else d.id)] = true
	var list := ids.keys()
	list.sort()
	return "+".join(list)


func note_pot(defs: Array) -> void:
	var key := pot_key(defs)
	if key != "" and pots.size() < POTS and not pots.has(key):
		pots.append(key)


## 搜索点算哪一种
static func spot_kind(node: MapNode) -> String:
	var puzzle: Variant = node.content.get(PuzzleSpot.KEY)
	if puzzle is Dictionary:
		return String(puzzle.get("kind", ""))
	var kind := String(node.content.get("search_kind", ""))
	return kind if kind != "" else String(node.type)


## 一局结算：[param carried] 带出来的东西
func note_run(extracted: bool, side: bool, carried: Array) -> void:
	if side:
		areas += 1
	if extracted and carried.any(func(it: ItemInstance) -> bool: return it.def.has_tag(PET)):
		pets += 1


## 老存档头一次：对局记录、菜谱、开过的箱子里查得到的补上。只做一次，要在记新的一局之前叫
func backfill(meta: MetaState, items: ItemDatabase, chapters: Array[ChapterDef]) -> void:
	if counted or items == null:
		return
	counted = true
	var side := {}
	for c in chapters:
		if SideAreas.is_side(c):
			side[String(c.id)] = true
	for id: String in side:
		areas += int(meta.side_waits.has(id) or meta.chapter_extractions.has(id))
	for row in meta.history:
		areas += int(side.has(String(row.get("chapter", ""))))
		var ids: Array = row.get("items", []) if row.get("items") is Array else []
		if String(row.get("outcome", "")) == "extracted" and ids.any(func(id: Variant) -> bool:
				var d := items.get_def(StringName(String(id)))
				return d != null and d.has_tag(PET)):
			pets += 1
	for m in meta.canteen.menus + [meta.canteen.last]:
		var cells: Variant = m.get("cells", [])
		if cells is Array:
			note_pot((cells as Array).map(func(c: Variant) -> ItemDef: return items.get_def(StringName(String(c.get("id", "")))) if c is Dictionary else null))
	if meta.feat_marks.has(String(Feats.CHESTS)):
		var spots: Array = meta.feat_marks.get(String(SPOT_GROUP), [])
		if not spots.has("chest"):
			meta.feat_marks[String(SPOT_GROUP)] = spots + ["chest"]
#endregion


#region 摆
func piece(id: int) -> Dictionary:
	return pieces[id - 1] if id > 0 and id <= pieces.size() else {}


static func placed(p: Dictionary) -> bool:
	return (p.get("at", []) as Array).size() == 2


static func size_of(kind: String, rot: int) -> Vector2i:
	var s: Vector2i = PIECES[kind]
	return s if rot % 2 == 0 else Vector2i(s.y, s.x)


static func rect_of(p: Dictionary) -> Rect2i:
	return Rect2i(Vector2i(int(p["at"][0]), int(p["at"][1])), size_of(p["kind"], p["rot"])) if placed(p) else Rect2i()


func fits(p: Dictionary, at: Vector2i, rot: int) -> bool:
	var r := Rect2i(at, size_of(p["kind"], rot))
	return Rect2i(Vector2i.ZERO, SIZE).encloses(r) \
			and not pieces.any(func(o: Dictionary) -> bool: return o["id"] != p["id"] and placed(o) and rect_of(o).intersects(r))


func place(id: int, at: Vector2i, rot: int) -> bool:
	var p := piece(id)
	if p.is_empty() or not fits(p, at, rot):
		return false
	p["at"] = [at.x, at.y]
	p["rot"] = posmod(rot, 4)
	return true


## 每样在哪儿：{编号: [左上角, 转几次]}，在棚子里的是 []（【撤回】用）
func rows() -> Dictionary:
	var out := {}
	for p in pieces:
		out[p["id"]] = [(p["at"] as Array).duplicate(), p["rot"]] if placed(p) else []
	return out


## 照 [param to] 摆回去
func lay(to: Dictionary) -> bool:
	if to.keys() != rows().keys():
		return false
	for p in pieces:
		p["at"] = []
	return to.keys().all(func(id: int) -> bool:
		return to[id].is_empty() or place(id, Vector2i(int(to[id][0][0]), int(to[id][0][1])), to[id][1]))


func shelve(id: int) -> bool:
	var p := piece(id)
	if p.is_empty() or not placed(p):
		return false
	p["at"] = []
	return true


## 从左上找个放得下的地方：{at, rot}，先不转。放不下返回空
func find_spot(p: Dictionary) -> Dictionary:
	for rot in 2:
		for y in SIZE.y:
			for x in SIZE.x:
				if fits(p, Vector2i(x, y), rot):
					return {"at": Vector2i(x, y), "rot": rot}
	return {}


func piece_at(cell: Vector2i) -> Dictionary:
	for p in pieces:
		if placed(p) and rect_of(p).has_point(cell):
			return p
	return {}
#endregion


#region 动静
## 现在院子里会有哪几种：[{id, a, b}]，a、b 是哪两样（没有就是 0）。同一种只列一处
func happenings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var set_out := pieces.filter(placed)
	if set_out.is_empty():
		return [{"id": SWEEP, "a": 0, "b": 0}]
	for id: String in PAIRS:
		var hit := _pair(set_out, PAIRS[id])
		if not hit.is_empty():
			out.append({"id": id, "a": hit[0], "b": hit[1]})
	for p: Dictionary in set_out:
		if p["kind"] == FLAG and DIRS.all(func(d: Vector2i) -> bool: return piece_at(rect_of(p).position + d).is_empty()):
			out.append({"id": WIND, "a": p["id"], "b": 0})
	return out


static func _pair(list: Array, kinds: Array) -> Array:
	for a: Dictionary in list:
		for b: Dictionary in list:
			if a["kind"] == kinds[0] and b["kind"] == kinds[1] and touching(rect_of(a), rect_of(b)):
				return [a["id"], b["id"]]
	return []


## 共边（只碰到角不算）
static func touching(a: Rect2i, b: Rect2i) -> bool:
	return a.grow_individual(1, 0, 1, 0).intersects(b) or a.grow_individual(0, 1, 0, 1).intersects(b)


## 看见了。头一回返回真
func note_seen(id: String) -> bool:
	if seen.has(id) or not (PAIRS.has(id) or id in [WIND, SWEEP]):
		return false
	seen.append(id)
	return true
#endregion


#region 存档
func untouched() -> bool:
	return pieces.size() == BARRELS and not pieces.any(placed) and harvests == 0 and pots.is_empty() and pets == 0 and areas == 0 and seen.is_empty()


func to_dict() -> Dictionary:
	return {"pieces": pieces.map(func(p: Dictionary) -> Dictionary: return {"kind": p["kind"], "at": (p["at"] as Array).duplicate(), "rot": p["rot"]}),
		"harvests": harvests, "pots": pots.duplicate(), "pets": pets, "areas": areas, "seen": seen.duplicate(), "counted": counted}


static func from_dict(d: Variant) -> RefCounted:
	var y := new()
	if not d is Dictionary:
		return y
	y.counted = d.get("counted", false) == true
	y.harvests = maxi(0, int(d.get("harvests", 0)))
	y.pets = maxi(0, int(d.get("pets", 0)))
	y.areas = maxi(0, int(d.get("areas", 0)))
	for id in d.get("seen", []) if d.get("seen") is Array else []:
		y.note_seen(String(id))
	for key in d.get("pots", []) if d.get("pots") is Array else []:
		if String(key) != "" and not y.pots.has(String(key)):
			y.pots.append(String(key))
	var barrels := 0
	for raw in d.get("pieces", []) if d.get("pieces") is Array else []:
		var kind := String(raw.get("kind", "")) if raw is Dictionary else ""
		if not PIECES.has(kind) or (kind != BARREL and y.has(kind)):
			continue
		if kind == BARREL:
			barrels += 1
			if barrels > BARRELS:
				continue
		var p: Dictionary = y.pieces[barrels - 1] if kind == BARREL else y._add(kind)
		var at: Variant = raw.get("at", [])
		p["rot"] = posmod(int(raw.get("rot", 0)), 4)
		if at is Array and at.size() == 2:
			y.place(p["id"], Vector2i(int(at[0]), int(at[1])), p["rot"])     # 摆不回原位（坏档）就留在棚子里
	return y
#endregion
