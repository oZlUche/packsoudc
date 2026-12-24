## NOTE-02（设计稿 docs/plans/2026-12-15-faction-rewards.md 第三节右列）：每个阵营第二种新纸条，提醒玩家换一种做法。
##
## - 告示栏照旧贴完（[NoticeBoard]，随机数一颗不多抽）。这一轮新贴的里有左列新条（模板带 `fresh`）时，[constant SHARE] 的机会原地换成右列这一条，
##   一方一轮最多换一张；用自己的随机数，所以没有左列新条的告示逐种子不变。
## - 现在办不成的不抽（[method available]）；栏上、手头已经有这一条也不抽。
## - 换下来的那张记在 `orig`。接下以后办不成了（这趟图上没有要去的地方，或营地里的条件没了）能免费换回它（[method swap]）。
## - 「原封送达」的货捆是借的：接着这张时摆进出征的棋盘，撤离交回；丢了、战败都不罚钱，纸条作废（[method spoil]）
class_name SecondNotes
extends RefCounted

const SHARE := 0.4
const PARCEL := &"legion_sealed_bundle"
## 比较过两种报价的配方：记在 [member CommissionBook.perks]，同一张只算一次
const COMPARED := "compared"

## 阵营 → 这一条。件数都是 1
const ROWS := {
	"legion": {"goal": "carry_parcel", "funds": 20,
		"names": {"zh": "原封送达", "en": "Delivered Intact"},
		"texts": {"zh": "出征时带上借来的货捆，原样带回来", "en": "Take the borrowed bundle on a run and bring it back intact"}},
	"cartographers": {"goal": "rest_exit", "funds": 15,
		"names": {"zh": "返程路标", "en": "Waymark Home"},
		"texts": {"zh": "先到一处休息点，再从指定的撤离点离开", "en": "Reach a rest spot, then leave by the marked extraction point"}},
	"greylamp": {"goal": "donate_meal", "funds": 15,
		"names": {"zh": "留给晚到的人", "en": "For Late Arrivals"},
		"texts": {"zh": "在休息点留下一份自己带来的普通餐食", "en": "Leave a common meal from home at a rest spot"}},
	"growers": {"goal": "sow_change", "funds": 12,
		"names": {"zh": "换季", "en": "Change of Season"},
		"texts": {"zh": "在种过的地里接种另一种作物", "en": "Plant a different crop in a used plot"}},
	"society": {"goal": "compare_quotes", "funds": 10,
		"names": {"zh": "两种办法", "en": "Two Ways"},
		"texts": {"zh": "在铁匠铺打开同一张配方，看过真料和补料两种做法的报价", "en": "At the smithy, view one recipe's quotes for both real materials and dust"}},
	"pantheon": {"goal": "use_aid", "funds": 12,
		"names": {"zh": "记下选择", "en": "Note the Choice"},
		"texts": {"zh": "出征升级选牌时，重选或跳过一次", "en": "Reroll or skip once when picking a level-up card on a run"}},
}


#region 查
static func is_second(note: Dictionary) -> bool:
	return String(note.get("second", "")) != ""


static func is_parcel(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.id == PARCEL


## 这一方的那条现在办得成吗。[param items] 没给 = 查不了配方，「两种办法」不抽
static func available(meta: MetaState, fid: String, items: ItemDatabase = null) -> bool:
	if meta == null or not ROWS.has(fid):
		return false
	match String(ROWS[fid]["goal"]):
		"sow_change":
			return meta.commissions.grants.has("nursery") and _used_plot(meta.nursery)
		"compare_quotes":
			return not comparable(meta, items).is_empty()
		"use_aid":
			var aids := Pantheon.access(meta)
			return int(aids["rerolls"]) + int(aids["skips"]) > 0
	return true


## 有没有种过东西的地（收过一批，或正长着）
static func _used_plot(n: Nursery) -> bool:
	for i in n.fields.size():
		if not before_sow(n, i).is_empty():
			return true
	return false


## 第 [param i] 块地播种之前算「种过」的作物：上一批收的，加上正长着的
static func before_sow(n: Nursery, i: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var last := NurseryPerks.last_crop(n, i)
	if last != &"":
		out.append(last)
	for it in n.plants(i):
		var crop := n.crop_of(it.uid)
		if crop != &"" and not out.has(crop):
			out.append(crop)
	return out


## 还没比较过、两种做法都开着的配方
static func comparable(meta: MetaState, items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null or items == null or not meta.commissions.grants.has(String(Alchemy.ID)) \
			or (meta.commissions.gated and not meta.commissions.grants.has("smithy")):
		return out
	for r in SmithRecipeDef.load_all():
		if can_compare(meta, r, items):
			out.append(r.id)
	return out


static func can_compare(meta: MetaState, r: SmithRecipeDef, items: ItemDatabase) -> bool:
	return r != null and not (meta.commissions.perks.get(COMPARED, []) as Array).has(String(r.id)) \
		and Smithy.revealed(meta, r) and StandardCraft.why_closed(meta, r, items) == ""


## 手头正做着的、目标是 [param goal] 的那几张（纸条 id）
static func in_hand(book: CommissionBook, goal: StringName) -> Array[StringName]:
	return book.taken().filter(func(id: StringName) -> bool: return String((book.notes.get(String(id), {}) as Dictionary).get("goal", "")) == String(goal))
#endregion


#region 贴
## 这一轮贴完之后问一次，[param since] = 贴之前最后一张纸条的编号。返回换了几张
static func offer(meta: MetaState, since: int, items: ItemDatabase = null) -> int:
	var book := meta.commissions
	var n := 0
	for fid: String in ROWS:
		var spot := _spot(book, fid, since)
		if spot == "" or _around(book, fid) or not available(meta, fid, items):
			continue
		if NoticeBoard._rng(meta, "second:%s:%s" % [fid, spot]).randf() >= SHARE:
			continue
		book.notes[spot] = note_of(fid, book.notes[spot])
		n += 1
	return n


## 这一轮新贴、还没接的左列新条里最早的一张；没有 = 空
static func _spot(book: CommissionBook, fid: String, since: int) -> String:
	var f := Commissions.faction(StringName(fid))
	if f == null:
		return ""
	var fresh := f.regular.filter(func(t: Dictionary) -> bool: return bool(t.get("fresh", false))).map(func(t: Dictionary) -> String: return String(t["name"]))
	for nid in NoticeBoard.posted(book):
		var note: Dictionary = book.notes[nid]
		if int(nid.trim_prefix(NoticeBoard.PREFIX)) > since and String(note.get("faction", "")) == fid and not JointNotes.is_joint(note) \
				and not is_second(note) and fresh.has(String(note.get("name", ""))):
			return nid
	return ""


static func _around(book: CommissionBook, fid: String) -> bool:
	return book.notes.values().any(func(n: Dictionary) -> bool: return String(n.get("second", "")) == fid and not n.has("done_run"))


static func note_of(fid: String, orig: Dictionary) -> Dictionary:
	var row: Dictionary = ROWS[fid]
	return {"second": fid, "faction": fid, "goal": row["goal"], "params": {}, "count": 1, "band": 0, "left": int(orig.get("left", NoticeBoard.LIFE)),
		"funds": int(row["funds"]), "name": row["names"]["zh"], "text": row["texts"]["zh"],
		"names": {"en": row["names"]["en"]}, "texts": {"en": row["texts"]["en"]}, "orig": orig.duplicate(true)}
#endregion


#region 换回、作废
## 手头这张办不成了：上一趟记了没地方去，或营地里的条件没了
static func can_swap(meta: MetaState, id: StringName, items: ItemDatabase = null) -> bool:
	var note: Dictionary = meta.commissions.notes.get(String(id), {})
	return is_second(note) and meta.commissions.state_of(id) == CommissionBook.TAKEN \
		and (bool(note.get("stuck", false)) or not available(meta, String(note["second"]), items))


## 免费换回被它替下的那张，直接接在手头
static func swap(meta: MetaState, id: StringName, items: ItemDatabase = null) -> bool:
	if not can_swap(meta, id, items):
		return false
	var book := meta.commissions
	var orig: Dictionary = (book.notes[String(id)]["orig"] as Dictionary).duplicate(true)
	NoticeBoard.discard(book, id)
	book.note_seq += 1
	var nid := NoticeBoard.PREFIX + str(book.note_seq)
	book.notes[nid] = orig
	book.pins.append(nid)     # 栏满了也有地方落一下，接下就空出来
	Commissions.take(book, Commissions.def(StringName(nid)))
	book.pins.pop_back()
	return true


## 借的货捆没带回来：不罚钱，这张作废。返回给结算屏看的一条
static func spoil(meta: MetaState, id: StringName) -> Dictionary:
	var book := meta.commissions
	var d := Commissions.def(id)
	if d == null or book.state_of(id) != CommissionBook.TAKEN:
		return {}
	var row := {"id": String(id), "name": Names.of(d), "faction": String(d.faction)}
	book.entries.erase(String(id))
	book.notes[String(id)]["done_run"] = meta.runs     # 下一局结算时清掉，回执上还认得名字
	book.add_receipt({"id": String(id), "kind": "void", "name": row["name"], "stage": 0, "run": meta.runs})
	return row
#endregion


#region 营地里办的两条
## 播种之后：[param before] = 播种前每块地种过的作物（[method before_sow]），[param crops] = 这回在第几块地种下了什么。种的是另一种才记
static func sown(meta: MetaState, plot: int, before: Array[StringName], crop: StringName, items: ItemDatabase = null) -> bool:
	if before.is_empty() or before.has(crop):
		return false
	return _credit(meta, &"sow_change", "sow:%d:%d" % [plot, meta.nursery.seq], items)


## 一张配方的两种报价都看过了
static func compared(meta: MetaState, r: SmithRecipeDef, items: ItemDatabase) -> bool:
	if not can_compare(meta, r, items) or not _credit(meta, &"compare_quotes", "recipe:%s" % r.id, items):
		return false
	var seen: Array = (meta.commissions.perks.get(COMPARED, []) as Array).duplicate()
	seen.append(String(r.id))
	meta.commissions.perks[COMPARED] = seen
	return true


static func _credit(meta: MetaState, goal: StringName, key: String, items: ItemDatabase) -> bool:
	var ok := false
	for id in in_hand(meta.commissions, goal):
		ok = bool(Commissions.credit(meta, Commissions.def(id), 0, key, items)["ok"]) or ok
	return ok
#endregion
