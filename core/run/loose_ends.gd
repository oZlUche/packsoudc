## ENDS-01 手头的事（docs/plans/2026-12-24-loose-ends.md 第一节）：跨几趟才做完的事，出征页上一张纸，一行一件，写着下一步。
##
## - **只读**各处自己的进度，这里不另记。以后新做的跨趟的事，在 [method _sources] 里登记一个函数就会出现。
## - 只写玩家已经知道的：没听过、没碰过的不出现；没定去处的只写名字和进度。
## - 存档里有收起了哪几行（[member MetaState.ends_off]），和上次出发时的那张纸（[member MetaState.ends_last]）。
## - 做完的那几行划一道线、留到下次出发：和上次那张纸比出来，关掉游戏再开还在。
##
## 一行：{"id", "name", "next": 下一步, "when": [constant NOW] …, "map": 去哪张图（没有 = 空）, "tab": 营地哪一页管它（没有 = 空）,
## "art": {"item": 道具 id} / {"faction": 哪一方} / {"npc": 头像} / {"tab": 页签图}, "done": 做完了}
class_name LooseEnds
extends RefCounted

## 纸上最多几行
const MOST := 5
## 排法：接着的委托、这趟就能做的、只有进度的、等时间的
const COMMISSION := 0
const NOW := 1
const OPEN := 2
const WAIT := 3


## 每样一个 `func(flow) -> Array[Dictionary]`，同一档里照这个先后排
static func _sources(hand: Array) -> Array[Callable]:
	return [_commissions, _letter.bind(hand), _umbrella.bind(hand), _cargo, _parcels, _regulars, _relics, _mended, _watch, _brew, _nursery, _pages]


## 手头的全部，排好；收起的也在里面。[param hand] = 已经从仓库拿出来、摆在出征棋盘上的道具 id
static func open_rows(flow: GameFlow, hand: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flow == null or flow.meta == null or flow.items == null:
		return out
	for source in _sources(hand):
		for row: Dictionary in source.call(flow):
			row["at"] = out.size()
			out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["when"] < b["when"] if a["when"] != b["when"] else a["at"] < b["at"])
	return out


## 上次出发时还在、现在做完了的
static func done_rows(flow: GameFlow, hand: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if flow == null or flow.meta == null:
		return out
	var now := {}
	for row in open_rows(flow, hand):
		now[row["id"]] = true
	for was in flow.meta.ends_last:
		if not now.has(was["id"]) and (was.get("won", false) or _finished(flow, String(was["id"]))):
			var row := was.duplicate()
			row["done"] = true
			row["next"] = ""
			out.append(row)
	return out


## 【看全部】：没做完的在前，划了线的在后
static func all_rows(flow: GameFlow, hand: Array = []) -> Array[Dictionary]:
	return open_rows(flow, hand) + done_rows(flow, hand)


## 纸上那几行：收起的不算，做完的排最后
static func paper(flow: GameFlow, hand: Array = []) -> Array[Dictionary]:
	return all_rows(flow, hand).filter(func(r: Dictionary) -> bool: return not is_off(flow.meta, r["id"])).slice(0, MOST)


static func is_off(meta: MetaState, id: String) -> bool:
	return meta.ends_off.has(id)


## 收起一行 / 放回来。顺手把已经没有了的那几行从收起的名单里去掉
static func set_off(flow: GameFlow, id: String, off: bool, hand: Array = []) -> void:
	var here := all_rows(flow, hand).map(func(r: Dictionary) -> String: return r["id"])
	flow.meta.ends_off.assign(flow.meta.ends_off.filter(func(k: String) -> bool: return k != id and here.has(k)))
	if off and here.has(id):
		flow.meta.ends_off.append(id)
	flow.meta.changed.emit()


## 出发那一刻记下这张纸：上回划了线的从此没有了
static func depart(flow: GameFlow, hand: Array = []) -> void:
	flow.meta.ends_last = open_rows(flow, hand)


## 办成了、别处又不留底的（捎的货），记在那张纸上
static func won(meta: MetaState, id: String) -> void:
	for row in meta.ends_last:
		if row["id"] == id:
			row["won"] = true


static func from_save(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	for k in raw if raw is Array else []:
		if k is String and not out.has(k):
			out.append(k)
	return out


## 存那张纸：只留划线要用的，下一步不存（做完就不写了）
static func last_to_save(rows: Array[Dictionary]) -> Array:
	return rows.map(func(r: Dictionary) -> Dictionary:
		var out := {"id": r["id"], "name": r["name"], "when": r["when"], "art": r["art"].duplicate(), "map": String(r["map"]), "tab": r["tab"]}
		if r.get("won", false):
			out["won"] = true
		return out)


## 读那张纸：缺字段、类型不对的那一行不要；老档没有 = 空
static func last_from_save(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d: Variant in raw if raw is Array else []:
		if not (d is Dictionary and d.get("id") is String and d.get("name") is String and d.get("art") is Dictionary):
			continue
		var art := {}
		for k: Variant in d["art"]:
			art[String(k)] = StringName(str(d["art"][k]))
		var row := _row(d["id"], d["name"], "", int(d.get("when", OPEN)), art, StringName(str(d.get("map", ""))), str(d.get("tab", "")))
		if d.get("won") is bool and d["won"]:
			row["won"] = true
		out.append(row)
	return out


static func _row(id: String, name: String, next: String, when: int, art: Dictionary, map: StringName = &"", tab: String = "") -> Dictionary:
	return {"id": id, "name": name, "next": next, "when": when, "art": art, "map": map, "tab": tab, "done": false}


## 去得了的那张图的名字；没开的图是空的
static func _map_name(flow: GameFlow, id: StringName) -> String:
	var c := flow.chapter_of(id)
	return Names.of(c) if c != null and flow.main_map_open(c) else ""


static func _item_name(flow: GameFlow, id: StringName) -> String:
	var def := flow.items.get_def(id)
	return Names.of(def) if def != null else String(id)


static func _npc_name(npc: StringName) -> String:
	var def := NpcChatter.get_def(npc)
	return Names.of(def) if def != null else String(npc)


## 真的做完了（不是丢了、不带了）
static func _finished(flow: GameFlow, id: String) -> bool:
	var meta := flow.meta
	var part := id.split(":")
	match part[0]:
		"commission":
			return meta.commissions.is_done(StringName(id.trim_prefix("commission:")))
		"letter":
			return meta.flag(UndeliveredLetter.HOME) > 0 or meta.flag(UndeliveredLetter.CLOSED) > 0
		"umbrella":
			return meta.flag(BorrowedUmbrella.RETURNED) > 0 or meta.flag(BorrowedUmbrella.CLOSED) > 0
		"parcel":
			return P06MapParcels.of(meta, StringName(part[1])).is_empty()
		"regular":
			return Regulars.done(meta, StringName(part[1])) > int(part[2])
		"relic":
			return Relics.has(meta, StringName(part[1]))
		"mend":
			return MendedPlaces.done(meta, StringName(part[1]))
		"pages":
			return LogPages.complete(meta) if part[1] == "0" else meta.flag(LogPages.MENDED) > 0
		"watch", "brew", "nursery":
			return true     # 回了信、开了桶、收了菜，才会从纸上下来
	return false


#region 各样的事
## 接着的委托
static func _commissions(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var book := flow.meta.commissions
	if not flow.commissions_visible():
		return out
	for id in book.in_hand():
		var d := Commissions.def(id)
		if d == null:
			continue
		var tab := "commission_story" if Commissions.is_story(d) else "commission_regular"
		var map := &""
		var next := UiText.t("ends.finish")
		if not Commissions.is_ready(book, id) and not Commissions.finishable(book, d):
			var s := Commissions.current_stage(book, id)
			var stage: CommissionStage = d.stages[s] if s >= 0 and s < d.stages.size() else null
			var c := flow.commission_map(d) if stage != null and stage.where != CommissionStage.CAMP else null
			next = UiText.t("ends.go") % Names.of(c) if c != null else UiText.t("ends.camp" if stage != null and stage.where == CommissionStage.CAMP else "ends.any")
			map = c.id if c != null else &""
			if stage != null and stage.count > 1:
				next += UiText.t("ends.count") % [int(book.entry(id).get("progress", 0)), stage.count]
		out.append(_row("commission:%s" % id, Names.of(d), next, COMMISSION, {"faction": d.faction}, map, tab))
	return out


## 没送到的信（CHAIN-02）：信得还在
static func _letter(flow: GameFlow, hand: Array) -> Array[Dictionary]:
	var meta := flow.meta
	if meta.flag(UndeliveredLetter.FOUND) == 0 or meta.flag(UndeliveredLetter.HOME) > 0 or meta.flag(UndeliveredLetter.CLOSED) > 0:
		return []
	var ferry := meta.flag(UndeliveredLetter.FERRY) > 0
	for id: StringName in [UndeliveredLetter.LETTER, UndeliveredLetter.ENVELOPE]:
		if (not hand.has(id) and not UniqueItems.owned(id, meta, null, flow.items)) or (id == UndeliveredLetter.ENVELOPE and not ferry):
			continue
		var map := UndeliveredLetter.WOOD if ferry else UndeliveredLetter.FORD
		var at := _map_name(flow, map)
		return [_row("letter", _item_name(flow, id), UiText.t("ends.deliver" if ferry else "ends.post") % at if at != "" else "", NOW if at != "" else OPEN,
			{"item": id}, map if at != "" else &"")]
	return []


## 借来的伞（CHAIN-03）：借着、没了结。下一段在哪张图不写；东西在仓库里就提醒带上，不带着遇不到
static func _umbrella(flow: GameFlow, hand: Array) -> Array[Dictionary]:
	var meta := flow.meta
	if meta.flag(BorrowedUmbrella.LENT) == 0 or meta.flag(BorrowedUmbrella.RETURNED) > 0 or meta.flag(BorrowedUmbrella.CLOSED) > 0:
		return []
	for id: StringName in [BorrowedUmbrella.LENT_UMBRELLA, BorrowedUmbrella.BUTTON]:
		if hand.has(id) or UniqueItems.owned(id, meta, null, flow.items):
			return [_row("umbrella", _item_name(flow, id), UiText.t("ends.bring"), NOW, {"item": id})]
	return [_row("umbrella", _item_name(flow, BorrowedUmbrella.LENT_UMBRELLA), "", OPEN, {"item": BorrowedUmbrella.LENT_UMBRELLA})]


## 捎的货（CARGO-01）
static func _cargo(flow: GameFlow) -> Array[Dictionary]:
	if not Cargo.taken(flow.meta):
		return []
	var id := StringName(String(flow.meta.cargo["id"]))
	var map := StringName(String(flow.meta.cargo["chapter"]))
	var at := _map_name(flow, map)
	return [_row("cargo:%s" % id, _item_name(flow, id), UiText.t("ends.deliver") % at if at != "" else "", NOW, {"item": id}, map if at != "" else &"", "commission_cargo")]


## 每张图落下的包裹
static func _parcels(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in flow.chapters:
		if not P06MapParcels.of(flow.meta, c.id).is_empty() and flow.main_map_open(c):
			out.append(_row("parcel:%s" % c.id, UiText.t("ends.parcel"), UiText.t("ends.fetch") % Names.of(c), NOW, {"tab": "warehouse"}, c.id))
	return out


## 三位老相识（NPC-01）：听他说过的那一段
static func _regulars(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for npc: StringName in Regulars.STAGES:
		var st := Regulars.stage(flow.meta, npc)
		if st.is_empty() or not Regulars.heard(flow.meta, npc):
			continue
		var tab := "smithy" if npc == NpcDef.BLACKSMITH else ("market" if npc == NpcDef.STALL_KEEPER else "")
		var ready := Regulars.ready(flow.meta, npc)
		var map: StringName = st.get("chapter", &"") if not ready else &""
		if map != &"" and _map_name(flow, map) == "":
			map = &""
		var next := Regulars.goal(st)
		if ready:
			next = UiText.t("ends.see_him" if tab != "" else "ends.meet_him")
		elif st["need"] == Regulars.CARRY:
			next = UiText.t("ends.carry") % _item_name(flow, st["id"]) if map == &"" else UiText.t("ends.go") % _map_name(flow, map)
		elif st["need"] == Regulars.CHEST:
			next += UiText.t("ends.count") % [int((flow.meta.regulars.get(String(npc), {}) as Dictionary).get("n", 0)), int(st["count"])]
		out.append(_row("regular:%s:%d" % [npc, Regulars.done(flow.meta, npc)], _npc_name(npc), next, NOW, {"npc": npc}, map, tab))
	return out


## 旧物的碎块（RELIC-01）：有一块起
static func _relics(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for relic: StringName in Relics.ROWS:
		var n := Relics.count(flow.meta, relic)
		var maps: Array = Relics.ROWS[relic]["maps"]
		if n == 0 or Relics.has(flow.meta, relic):
			continue
		var next := UiText.t("ends.join")
		var map := &""
		var piece := 0
		for i in range(maps.size() - 1, -1, -1):
			if Relics.have(flow.meta, relic, i):
				piece = i
			elif _map_name(flow, maps[i]) != "":
				map = maps[i]
		if n < maps.size():
			next = UiText.t("ends.pieces") % [n, maps.size()] + (UiText.t("ends.sep") + UiText.t("ends.go") % _map_name(flow, map) if map != &"" else "")
		out.append(_row("relic:%s" % relic, Names.pick(Relics.ROWS[relic]["names"], ""), next, NOW if n == maps.size() or map != &"" else OPEN,
			{"item": Relics.piece_id(relic, piece)}, map, "gallery"))
	return out


## 修了一半的地方（TRACE-01）：交过一点才算知道
static func _mended(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in MendedPlaces.PLACES:
		var at := _map_name(flow, id)
		if at == "" or not MendedPlaces.due(flow.meta, id) or MendedPlaces.given(flow.meta, id).all(func(n: int) -> bool: return n == 0):
			continue
		var left := 0
		for n in MendedPlaces.left(flow.meta, id):
			left += n
		out.append(_row("mend:%s" % id, UiText.t("mend.%s" % MendedPlaces.place_of(id)["key"]), UiText.t("ends.mend") % [at, left], NOW, {"tab": "logistics"}, id))
	return out


## 守夜人的信（LETTER-01）：等着回的那封
static func _watch(flow: GameFlow) -> Array[Dictionary]:
	var at := WatchLetters.waiting(flow.meta)
	return [_row("watch:%d" % at, UiText.t("letters.title"), UiText.t("ends.reply"), NOW, {"tab": "shelf"}, &"", "expedition")] if at >= 0 else []


## 酿着的酒（BREW-01）
static func _brew(flow: GameFlow) -> Array[Dictionary]:
	var barrel := flow.meta.canteen.barrel
	if barrel == null or not barrel.is_sealed():
		return []
	var left := barrel.turns() - barrel.waited(flow.meta)
	return [_row("brew", UiText.t("brew.title"), UiText.tn("ends.brew_wait", left) % left if left > 0 else UiText.t("ends.brew_ready"), WAIT if left > 0 else NOW,
		{"tab": "logistics"}, &"", "canteen")]


## 种下的苗（342 B3）
static func _nursery(flow: GameFlow) -> Array[Dictionary]:
	var nursery := flow.meta.nursery
	var ripe := nursery.ripe_count()
	if ripe > 0:
		return [_row("nursery", UiText.t("nursery.title"), UiText.t("ends.ripe") % ripe, NOW, {"tab": "logistics"}, &"", "nursery")]
	var soonest := 0
	for uid: int in nursery.growth:
		var left := nursery.left_of(uid)
		soonest = left if soonest == 0 else mini(soonest, left)
	return [_row("nursery", UiText.t("nursery.title"), UiText.tn("ends.grow", soonest) % soonest, WAIT, {"tab": "logistics"}, &"", "nursery")] if soonest > 0 else []


## 巡路员的日志（PAGES-01）：收过一页起；在哪张图翻到不写
static func _pages(flow: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var parts := [LogPages.PAGES]
	if LogPages.later_open(flow.meta):
		parts.append(LogPages.LATER)
	for i in parts.size():
		var all: Array = (parts[i] as Dictionary).keys()
		var n := all.filter(func(id: StringName) -> bool: return LogPages.found(flow.meta, id)).size()
		if n > 0 and n < all.size():
			out.append(_row("pages:%d" % i, UiText.t("ends.pages"), UiText.t("ends.pages_n") % [n, all.size()], OPEN, {"tab": "shelf"}, &"", "codex"))
	return out
#endregion
