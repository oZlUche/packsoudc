## JOINT-01 联合委托（设计稿 docs/plans/2026-12-15-joint-rewards.md 第二节）：两个阵营一起贴的纸条。
##
## - 每局回营补完告示栏之后，[constant CHANCE] 的机会把栏上没接的一张普通纸条换成联合委托，一轮最多一张。
##   先换这一轮新贴的，没有才换最快到期的。换掉以后每一方在栏上仍至少有一张（联合的算两方各一张）；已经接下的不动。
## - 双方都在贴常规委托、声望都到 [constant MIN_REP] 才会有；没有能办成的图时不抽。随机数自己一条，没资格时告示栏逐种子不变。
## - 办成两方各加 [constant REP] 点声望。这一趟的图上没有要去的地方，回来能免费换一张普通纸条（[method swap]）。
## 纸条和普通的存在一处（[member CommissionBook.notes]），多 `joint`（哪一张）和 `partner`（另一方）两个键
class_name JointNotes
extends RefCounted

const CHANCE := 0.2
const MIN_REP := 50
const REP := 2
const GOAL := &"one_trip"

## 每张：两方、权重、酬金、哪几张图办得成、要做的几样（[method CommissionModule.on_trip] 认的 `parts`）。
## `visit` = 走到几处（rest 休息点、resource 资源点），`altar` = 看一处神坛（`hold` = 身上要带着其中一样），`carry` = 带出一件
const ROWS := {
	"road_width": {"factions": ["legion", "cartographers"], "weight": 12, "funds": 32,
		"maps": ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford"],
		"parts": [{"visit": "resource", "count": 1}, {"carry": {"tags": ["material"], "not_tags": ["ingredient"], "rarity_max": 0}}],
		"names": {"zh": "路宽几尺", "en": "How Wide the Road"},
		"texts": {"zh": "同一局到访一处资源点，再带出一件普通工料", "en": "In one run, visit a resource node and bring out a common material"}},
	"test_colors": {"factions": ["society", "pantheon"], "weight": 10, "funds": 40,
		"maps": ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford"],
		"parts": [{"altar": true, "hold": ["fire_crystal_low", "fire_crystal", "fire_crystal_high", "ice_crystal_low", "ice_crystal", "ice_crystal_high",
			"lightning_crystal_low", "lightning_crystal", "lightning_crystal_high"]}],
		"names": {"zh": "试色", "en": "Testing Colors"},
		"texts": {"zh": "带着一枚元素晶石打开一处神坛，再平安撤离，晶石不用交", "en": "Open an altar while carrying an elemental crystal, then extract. You keep the crystal"}},
	"split_lamp": {"factions": ["pantheon", "greylamp"], "weight": 8, "funds": 32,
		"maps": ["free_mode", "clockwork_hourglass"],
		"parts": [{"altar": true}, {"visit": "rest", "count": 2}],
		"names": {"zh": "分灯", "en": "Sharing the Lamp"},
		"texts": {"zh": "同一局打开一处神坛，再走到另一处休息点", "en": "In one run, open an altar and reach another rest point"}},
	"season_soup": {"factions": ["greylamp", "growers"], "weight": 12, "funds": 32,
		"maps": ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford"],
		"crops": 2,
		"names": {"zh": "季节汤", "en": "Soup of the Season"},
		"texts": {"zh": "同一局带出两种能种的食材", "en": "In one run, bring out two kinds of ingredients that can be grown"}},
	"lit_way_home": {"factions": ["cartographers", "greylamp"], "weight": 11, "funds": 20,
		"maps": ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford"],
		"parts": [{"visit": "rest", "count": 1}], "exit": true,
		"names": {"zh": "归途亮灯", "en": "A Light on the Way Home"},
		"texts": {"zh": "到过一处休息点，再从任一撤离点离开", "en": "Reach a rest point, then leave by any extraction point"}},
}


#region 查
## EXTRACT-01：这张写明了要从撤离点离开（搭货车、等信号烟走的不算）
static func needs_exit(note: Dictionary) -> bool:
	return bool((ROWS.get(String(note.get("joint", "")), {}) as Dictionary).get("exit", false))


static func is_joint(note: Dictionary) -> bool:
	return String(note.get("partner", "")) != ""


## 这张纸条算不算这一方的（联合的两方都算）
static func belongs(note: Dictionary, fid: String) -> bool:
	return String(note.get("faction", "")) == fid or String(note.get("partner", "")) == fid


## 现在能贴的几张（按表的先后）
static func eligible(meta: MetaState) -> Array[String]:
	var book := meta.commissions
	var open := NoticeBoard.open_factions(book).map(func(f: FactionDef) -> String: return String(f.id))
	var out: Array[String] = []
	for id: String in ROWS:
		var row: Dictionary = ROWS[id]
		if (row["factions"] as Array).all(func(f: String) -> bool: return open.has(f) and book.rep_of(StringName(f)) >= MIN_REP) \
				and reachable(meta, row["maps"]) and not _around(book, id):
			out.append(id)
	return out


## 这几张图里有没有已经开放的（废墟教程后就开着）
static func reachable(meta: MetaState, maps: Array) -> bool:
	return maps.any(func(m: String) -> bool: return m == "free_mode" or meta.has_unlock(StringName("main:" + m)))


## 栏上或手头已经有这一张
static func _around(book: CommissionBook, id: String) -> bool:
	return book.notes.values().any(func(n: Dictionary) -> bool: return String(n.get("joint", "")) == id and not n.has("done_run"))
#endregion


#region 贴
## 回营补完栏之后问一次；[param since] = 这一轮之前最后一张纸条的编号。返回贴了没有
static func offer(meta: MetaState, since: int) -> bool:
	var ids := eligible(meta).filter(func(j: String) -> bool: return not _spots(meta.commissions, since, ROWS[j]["factions"]).is_empty())
	if ids.is_empty():
		return false
	var rng := NoticeBoard._rng(meta, "joint")
	if rng.randf() >= CHANCE:
		return false
	var id := _pick(ids, rng)
	var spots := _spots(meta.commissions, since, ROWS[id]["factions"])
	var pin: int = spots[rng.randi_range(0, spots.size() - 1)]
	var book := meta.commissions
	book.notes.erase(String(book.pins[pin]))
	book.note_seq += 1
	var nid := NoticeBoard.PREFIX + str(book.note_seq)
	book.notes[nid] = note_of(id)
	book.pins[pin] = nid
	return true


static func _pick(ids: Array, rng: RandomNumberGenerator) -> String:
	var total := 0
	for id in ids:
		total += int(ROWS[id]["weight"])
	var roll := rng.randi_range(0, total - 1)
	for id in ids:
		roll -= int(ROWS[id]["weight"])
		if roll < 0:
			return id
	return ids[-1]


## 能换掉的钉位：没接的普通纸条，换掉以后那一方在栏上还有一张。有这一轮新贴的只换新贴的，没有才换最快到期的
static func _spots(book: CommissionBook, since: int, factions: Array) -> Array[int]:
	var fresh: Array[int] = []
	var old: Array[int] = []
	var least := NoticeBoard.LIFE + 1
	var posted := NoticeBoard.posted(book)
	for i in book.pins.size():
		var nid := String(book.pins[i])
		if not posted.has(nid) or is_joint(book.notes[nid]):
			continue
		var fid := String(book.notes[nid]["faction"])
		if not factions.has(fid) and not posted.any(func(o: String) -> bool: return o != nid and belongs(book.notes[o], fid)):
			continue
		if int(nid.trim_prefix(NoticeBoard.PREFIX)) > since:
			fresh.append(i)
			continue
		var left := int(book.notes[nid].get("left", NoticeBoard.LIFE))
		if left < least:
			least = left
			old.clear()
		if left == least:
			old.append(i)
	return fresh if not fresh.is_empty() else old


static func note_of(id: String) -> Dictionary:
	var row: Dictionary = ROWS[id]
	var goal := GOAL
	var count := 0
	var params := {"one_run": true}
	if row.has("crops"):
		goal = &"carry_kinds"
		count = int(row["crops"])
		params["ids"] = crops()
	else:
		count = (row["parts"] as Array).size()
		params["parts"] = (row["parts"] as Array).duplicate(true)
	return {"joint": id, "faction": row["factions"][0], "partner": row["factions"][1], "goal": String(goal), "params": params, "count": count, "band": 1,
		"left": NoticeBoard.LIFE, "funds": int(row["funds"]), "name": row["names"]["zh"], "text": row["texts"]["zh"],
		"names": {"en": row["names"]["en"]}, "texts": {"en": row["texts"]["en"]}}


## 能吃又能种的收成
static func crops() -> Array[String]:
	var out: Array[String] = []
	for key in Nursery.CROPS:
		var crop: Dictionary = Nursery.CROPS[key]
		if crop.has("food"):
			out.append(String(crop["product"]))
	return out
#endregion


#region 换回普通纸条
## 这一趟的图上没有要去的地方：记下来，回营能换
static func mark_stuck(book: CommissionBook, id: StringName) -> void:
	if book.state_of(id) == CommissionBook.TAKEN and (is_joint(book.notes.get(String(id), {})) or SecondNotes.is_second(book.notes.get(String(id), {}))):
		(book.notes[String(id)] as Dictionary)["stuck"] = true


static func can_swap(book: CommissionBook, id: StringName) -> bool:
	return book.state_of(id) == CommissionBook.TAKEN and is_joint(book.notes.get(String(id), {})) and bool((book.notes[String(id)] as Dictionary).get("stuck", false))


## 手头这张免费换成两方之一的普通纸条，直接接在手头。没换成（两方都没有能贴的）原样留着
static func swap(meta: MetaState, id: StringName) -> bool:
	var book := meta.commissions
	if not can_swap(book, id):
		return false
	var note: Dictionary = book.notes[String(id)]
	var rng := NoticeBoard._rng(meta, "swap:" + String(id))
	var sides: Array = [String(note["faction"]), String(note["partner"])]
	if rng.randi_range(0, 1) == 1:
		sides.reverse()
	book.pins.append("")     # 栏满了也有地方落一下，接下就空出来
	var ok := false
	for fid: String in sides:
		if NoticeBoard._post(book, rng, Commissions.faction(StringName(fid)), NoticeBoard.max_open_a(meta)):
			ok = true
			break
	if ok:
		NoticeBoard.discard(book, id)
		Commissions.take(book, Commissions.def(StringName(NoticeBoard.PREFIX + str(book.note_seq))))
	if String(book.pins[-1]) == "":
		book.pins.pop_back()
	return ok
#endregion
