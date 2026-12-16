## P07-L2-15 A1：偷取的原池 —— 一个敌人实例的原掉落批次锁定一次，之后按手从剩下的合格物里抽。
##
## 只读：输入是调用方已经生成好的隔离实例副本（[ItemInstance] 或定义 + 编号），本模块不生成掉落、不碰全局随机流，
## 也不改传进来的实例。每个操作收一份状态、给一份新状态（`{ok, why, state, res}`），传进来的状态从不改动。
##
## - **筛选**：金银、包体、券、委托物、唯一品（含劣化版）、专属件（随身之物、铸牌、特殊道具）、受保护物（玩家锁定、
##   基石、调用方标记）、额外宝箱，一律不进池；其余按实例进池，同名不同实例各占一份
## - **顺序**：抽取表按实例编号升序排定（编号相同按原批次先后），换页、读回、再入都不变；
##   结算与剩余清单按原批次顺序。一律按完整身份（批次 + 编号）找物品，不按编号反查
## - **抽取**：第 n 手的候选用（敌人、批次、种子、手序）定下的独立随机数，从当前剩余池里等概率、不放回抽 k 件。
##   第一件与 k 无关，所以暗记预告的第一件就是第一手的第一件
## - **预告**：没有暗记不预告；有暗记只给第一手第一件的占格档位；空池与隐藏敌情给同一句「看不出」
class_name P07TheftPool
extends RefCounted

const V := 1

## 不进池的原因（第一个命中的）
const OUT_COIN := "coin"
const OUT_BAG := "bag"
const OUT_TICKET := "ticket"
const OUT_TASK := "task"
const OUT_UNIQUE := "unique"
const OUT_OWN := "own"
const OUT_GUARDED := "guarded"
const OUT_CHEST := "chest"
const OUTS: Array[String] = [OUT_COIN, OUT_BAG, OUT_TICKET, OUT_TASK, OUT_UNIQUE, OUT_OWN, OUT_GUARDED, OUT_CHEST]

## 调用方可加的标记（隔离副本上没有的信息）
const SRC_CHEST := "chest"
const SRC_BOUNTY := "bounty"

## 占格档位（与趁乱脱身同一套分档）
const TIER_ONE := "one"
const TIER_SMALL := "small"
const TIER_BIG := "big"

## 操作结果
const X_OK := ""
const X_BAD := "bad"
const X_EMPTY := "empty"
const X_NOT_IN := "not_in"
const X_TAKEN := "taken"
const X_NOT_TAKEN := "not_taken"
const X_DROPPED := "dropped"
const X_NO_MARK := "no_mark"
const X_UNSEEN := "unseen"
const X_USED := "used"
const X_HOLD := "hold"
const REASONS: Array[String] = [X_BAD, X_EMPTY, X_NOT_IN, X_TAKEN, X_NOT_TAKEN, X_DROPPED, X_NO_MARK, X_UNSEEN, X_USED, X_HOLD]


#region entries
## 一件隔离副本的身份与原始数据。[param batch] 是原掉落批次的身份（调用方给：存档槽、远征、地图、敌人实例、结算）；
## [param extra]：`src`（chest / bounty 为额外宝箱）、`guarded`（调用方另有的保护）
static func entry_of(inst: ItemInstance, batch: String, extra: Dictionary = {}) -> Dictionary:
	if inst == null or inst.def == null:
		return {}
	var w := ItemWeight.of_in(inst, null)
	return _entry(inst.def, inst.uid, batch, inst.stack_count(), w, inst.is_locked_by_player(), inst.is_pinned(), extra)


## 只有定义和编号时（演练样本）：数量、重量增减、保护等放在 [param extra]（`count`、`weight_add`、`guarded`、`src`）
static func entry_of_def(def: ItemDef, uid: int, batch: String, extra: Dictionary = {}) -> Dictionary:
	if def == null:
		return {}
	var n := maxi(1, int(extra.get("count", 1)))
	var w := (ItemWeight.of(def) + int(extra.get("weight_add", 0))) * n
	return _entry(def, uid, batch, n, w, false, false, extra)


static func _entry(def: ItemDef, uid: int, batch: String, n: int, w: int, locked: bool, pinned: bool, extra: Dictionary) -> Dictionary:
	var cells := def.cell_count()
	var e := {"key": key_of(batch, uid), "uid": uid, "id": String(def.id), "count": n, "cells": cells, "weight": w,
		"rarity": def.rarity, "tier": tier_of(cells), "why": ""}
	e["why"] = _why_out(def, locked, pinned, extra)
	return e


## 身份：批次 + 实例编号（批次里已经含敌人实例；同名物、同一摞、不同遭遇都分得开）
static func key_of(batch: String, uid: int) -> String:
	return "%s#%d" % [batch, uid]


static func _why_out(def: ItemDef, locked: bool, pinned: bool, extra: Dictionary) -> String:
	if def.is_bullion():
		return OUT_COIN
	if def.is_bag:
		return OUT_BAG
	if def.is_ticket():
		return OUT_TICKET
	if def.is_commission():
		return OUT_TASK
	if def.is_unique() or def.is_lesser():
		return OUT_UNIQUE
	if def.is_signature() or def.is_token() or def.is_keepsake() or pinned:
		return OUT_OWN
	if locked or bool(extra.get("guarded", false)):
		return OUT_GUARDED
	if String(extra.get("src", "")) in [SRC_CHEST, SRC_BOUNTY]:
		return OUT_CHEST
	return ""


## 占格档位：单格、2～3 格、4 格以上
static func tier_of(cells: int) -> String:
	if cells <= 1:
		return TIER_ONE
	return TIER_SMALL if cells <= 3 else TIER_BIG
#endregion


#region lock
## 锁定一个敌人实例的原池。[param enemy] 敌人身份，[param batch] 原掉落批次，[param entries] 来自 [method entry_of]，
## [param base_seed] 调用方给的种子（与正式随机流无关）。同一批次只锁一次：之后的抽取、拿走都在这份状态上
## 敌人或批次身份为空、或混进了别的批次的东西：这一批先停下（池为空、不能偷），原掉落照原样结算
static func lock(enemy: String, batch: String, entries: Array, base_seed: int) -> Dictionary:
	var hold := hold_why(enemy, batch, entries)
	var items := {}
	var order: Array = []     # QA-Action-Ledger pool-order：原批次顺序（结算、剩余照这个走）
	var rows: Array = []     # [编号, 原批次位置, 身份]：抽取表按编号升序，同号按原批次先后；不按编号反查，同号不同身份都留着
	for raw in entries:
		var e := raw as Dictionary
		if e.is_empty() or items.has(String(e["key"])):
			continue
		var k := String(e["key"])
		items[k] = e.duplicate(true)
		rows.append([int(e["uid"]), order.size(), k])
		order.append(k)
	rows.sort()
	var pool: Array = []
	var out: Array = []
	for row in rows:
		var k := String((row as Array)[2])
		var why := String((items[k] as Dictionary)["why"])
		if why != "":
			out.append({"key": k, "why": why})
		elif hold == "":
			pool.append(k)
	return {"v": V, "enemy": enemy, "batch": batch, "seed": base_seed, "items": items, "order": order, "pool": pool,
		"out": out, "taken": [], "dropped": [], "hand": 0, "offers": {}, "mark_seen": false, "known_empty": false, "ver": 0, "hist": [],
		"hold": hold}


## 身份不明时给原因（"" = 可以锁定）：敌人、批次为空，或有一件的身份不属于这个批次
static func hold_why(enemy: String, batch: String, entries: Array) -> String:
	if enemy == "" or batch == "":
		return "no_id"
	for raw in entries:
		var e := raw as Dictionary
		if not e.is_empty() and not String(e.get("key", "")).begins_with(batch + "#"):
			return "mixed"
	return ""


## 这一批停着（身份或归属不明）：不能偷，也不预告；原掉落不受影响
static func held(s: Dictionary) -> bool:
	return String(s.get("hold", "")) != ""


static func pool_size(s: Dictionary) -> int:
	return (s["pool"] as Array).size()


## 玩家已经知道没货了（请求时查空过，或拿完了最后一件）。没请求过时，没货和有货看起来一样
static func known_empty(s: Dictionary) -> bool:
	return bool(s.get("known_empty", false))


static func entry(s: Dictionary, k: String) -> Dictionary:
	return (s["items"] as Dictionary).get(k, {})
#endregion


#region draw
## 第 [param hand] 手（从 1 数）从当前剩余池里等概率、不放回抽 [param k] 件的候选（只算，不改）
static func draw(s: Dictionary, hand: int, k: int) -> Array:
	var left: Array = (s["pool"] as Array).duplicate()
	var r := rng(s, "offer", hand)
	var got: Array = []
	for i in mini(k, left.size()):
		var at := r.randi_range(0, left.size() - 1)
		got.append(left[at])
		left.remove_at(at)
	return got


## 本模块自己的随机数：只由敌人、批次、种子、用途、手序决定，不碰全局随机流
static func rng(s: Dictionary, what: String, hand: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = ("%s|%s|%d|%s|%d" % [String(s["enemy"]), String(s["batch"]), int(s["seed"]), what, hand]).hash()
	return r
#endregion


#region mark
## 暗记的预告：只给第一手第一件的占格档位。[param marks] 暗记来向数（0 = 没有），[param hidden] 敌情隐藏。
## 空池与隐藏给同一句「看不出」（cause 只给测试和记录用，不给玩家看）
static func mark_preview(s: Dictionary, marks: int, hidden: bool = false) -> Dictionary:
	if marks <= 0:
		return {"tier": "", "why": X_NO_MARK}
	if int(s["hand"]) > 0:
		return {"tier": "", "why": X_USED}
	if hidden or held(s):
		return {"tier": "", "why": X_UNSEEN, "cause": "hidden" if hidden else X_HOLD}
	var first := draw(s, 1, 1)
	if first.is_empty():
		return {"tier": "", "why": X_UNSEEN, "cause": X_EMPTY}
	return {"tier": String(entry(s, String(first[0]))["tier"]), "why": X_OK}


## 预告已经给玩家看过（记下来，再入、读回都不会多给一次别的东西）
static func see_mark(s0: Dictionary) -> Dictionary:
	if bool(s0["mark_seen"]):
		return _done(s0, {"again": true})
	var s := s0.duplicate(true)
	s["mark_seen"] = true
	_log(s, ["mark"])
	return _done(s, {})
#endregion


#region take
## 第 [param hand] 手拿走 [param k]（必须还在池里）。只移出这一件；同手没选的照样留在池里。[param enc] 遭遇号
static func take(s0: Dictionary, k: String, hand: int, enc: int) -> Dictionary:
	if not (s0["items"] as Dictionary).has(k):
		return _no(s0, X_BAD)
	if not k in (s0["pool"] as Array):
		return _no(s0, X_TAKEN if _taken_at(s0, k) >= 0 else X_NOT_IN)
	var s := s0.duplicate(true)
	(s["pool"] as Array).erase(k)
	if (s["pool"] as Array).is_empty():
		s["known_empty"] = true     # 拿完最后一件：此后可以灰显并说明
	var e := entry(s, k)
	var rec := {"key": k, "hand": hand, "enc": enc, "cells": int(e["cells"]), "weight": int(e["weight"]), "count": int(e["count"])}
	(s["taken"] as Array).append(rec)
	s["ver"] = int(s["ver"]) + 1
	_log(s, ["take", k, hand, enc])
	return _done(s, rec)


## 拿到后丢掉：不回池，已经造成的动静（原始格数）照算
static func drop(s0: Dictionary, k: String) -> Dictionary:
	if _taken_at(s0, k) < 0:
		return _no(s0, X_NOT_TAKEN)
	if k in (s0["dropped"] as Array):
		return _no(s0, X_DROPPED)
	var s := s0.duplicate(true)
	(s["dropped"] as Array).append(k)
	_log(s, ["drop", k])
	return _done(s, {"key": k, "dropped": true})


static func _taken_at(s: Dictionary, k: String) -> int:
	var list: Array = s["taken"]
	for i in list.size():
		if String((list[i] as Dictionary)["key"]) == k:
			return i
	return -1
#endregion


#region hand-offs
## 给 L1-17：剩余合格物（按原批次顺序）
static func remaining(s: Dictionary) -> Array:
	var out: Array = []
	for k in s["order"]:
		if k in (s["pool"] as Array):
			out.append(entry(s, String(k)).duplicate())
	return out


## 打赢后给 L1-17：原批次去掉已拿走的实例（丢掉的也算拿走过），其余照原批次顺序，不进池的物品也在内（按原去向结算）；
## 这一批停着（[method held]）时原掉落一件不少
static func settle(s: Dictionary) -> Array:
	var out: Array = []
	for k in s["order"]:
		if _taken_at(s, String(k)) < 0:
			out.append(entry(s, String(k)).duplicate())
	return out


## 给 L2-16：第 [param enc] 次遭遇里成功拿到的原始实格（每件只算一次，丢掉也算）。[param enc] < 0 = 全部遭遇
static func taken_cells(s: Dictionary, enc: int = -1) -> int:
	var n := 0
	for raw in s["taken"]:
		var t := raw as Dictionary
		if enc < 0 or int(t["enc"]) == enc:
			n += int(t["cells"])
	return n
#endregion


#region save
static func to_text(s: Dictionary) -> String:
	return JSON.stringify(s)


static func from_text(raw: String) -> Dictionary:
	var d: Variant = JSON.parse_string(raw)
	if not (d is Dictionary) or int((d as Dictionary).get("v", 0)) != V:
		return {}
	return _ints(d as Dictionary)


static func read_back(s: Dictionary) -> Dictionary:
	return from_text(to_text(s))


## JSON 读回来的数都是浮点：按已知字段还原成整数
static func _ints(d: Dictionary) -> Dictionary:
	for f in ["v", "seed", "hand", "ver"]:
		d[f] = int(d[f])
	for k in d["items"]:
		var e: Dictionary = d["items"][k]
		for f in ["uid", "count", "cells", "weight", "rarity"]:
			e[f] = int(e[f])
	for raw in d["taken"]:
		var t := raw as Dictionary
		for f in ["hand", "enc", "cells", "weight", "count"]:
			t[f] = int(t[f])
	for h in d["offers"]:
		var o: Dictionary = d["offers"][h]
		for f in o:
			if o[f] is float:
				o[f] = int(o[f])
	d["hist"] = _ints_list(d["hist"])
	return d


static func _ints_list(a: Array) -> Array:
	var out: Array = []
	for v in a:
		if v is Array:
			out.append(_ints_list(v))
		elif v is float:
			out.append(int(v))
		else:
			out.append(v)
	return out
#endregion


#region results
static func _done(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _log(s: Dictionary, line: Array) -> void:
	(s["hist"] as Array).append(line)
#endregion


#region text
const TEXT := {
	"zh": {
		OUT_COIN: "金银",
		OUT_BAG: "包体",
		OUT_TICKET: "券",
		OUT_TASK: "委托物",
		OUT_UNIQUE: "唯一品",
		OUT_OWN: "专属件",
		OUT_GUARDED: "受保护",
		OUT_CHEST: "额外宝箱",
		TIER_ONE: "单格",
		TIER_SMALL: "2～3 格",
		TIER_BIG: "4 格以上",
		X_BAD: "不认识这件东西",
		X_EMPTY: "没有可偷的东西了",
		X_NOT_IN: "这件不在可偷的东西里",
		X_TAKEN: "这件已经拿走了",
		X_NOT_TAKEN: "这件还没拿到",
		X_DROPPED: "这件已经丢掉了",
		X_NO_MARK: "没有暗记，看不到预告",
		X_UNSEEN: "暗记看不出什么",
		X_USED: "暗记只预告第一手",
		X_HOLD: "这一批现在偷不了",
		"mark": "暗记：第一手的第一件大小为「%s」",
	},
	"en": {
		OUT_COIN: "bullion",
		OUT_BAG: "bag",
		OUT_TICKET: "ticket",
		OUT_TASK: "commission item",
		OUT_UNIQUE: "one of a kind",
		OUT_OWN: "personal item",
		OUT_GUARDED: "protected",
		OUT_CHEST: "bonus chest",
		TIER_ONE: "one cell",
		TIER_SMALL: "2-3 cells",
		TIER_BIG: "4+ cells",
		X_BAD: "Unknown item",
		X_EMPTY: "Nothing left to steal",
		X_NOT_IN: "That item can't be stolen",
		X_TAKEN: "Already taken",
		X_NOT_TAKEN: "Not taken yet",
		X_DROPPED: "Already dropped",
		X_NO_MARK: "No mark, no hint",
		X_UNSEEN: "The mark shows nothing",
		X_USED: "The mark only hints at the first steal",
		X_HOLD: "This loot can't be stolen right now",
		"mark": "Mark: the first steal's first item is %s",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion
