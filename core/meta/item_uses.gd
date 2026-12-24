## USE-01（docs/plans/2026-12-24-what-is-it-for.md）：一种道具在营地里哪里用得到。
##
## 都从现有的配方、科技、委托、菜谱里查，不写名单，以后加内容自动就有。只算已经开放、已经会的；
## 没见过的合成一个 [code]more[/code]，不说是什么。
## 悬浮窗（[HoverTip]）、仓库筛选【眼下用得到】、回营收拾（[HomeTidy]）用的是同一份
class_name ItemUses
extends RefCounted

const SMITHY := &"smithy"
const TECH := &"tech"
const CANTEEN := &"canteen"
const BREW := &"brew"
const ALCHEMY := &"alchemy"
const COMMISSION := &"commission"
const CARGO := &"cargo"
const CHARM := &"charm"
const LAYOUT := &"layout"
## 图标行的先后
const KINDS: Array[StringName] = [SMITHY, TECH, CANTEEN, BREW, ALCHEMY, COMMISSION, CARGO, CHARM]
## 展开最多几条
const MOST := 6

var meta: MetaState = null
var techs: Array = []
var recipes: Array = []
var items: ItemDatabase = null
## 开着的地方：[code]{"smithy", "tech", "canteen", "alchemy", "commissions"}[/code]，没写 = 关着
var open := {}


func _init(p_meta: MetaState, p_techs: Array, p_recipes: Array, p_items: ItemDatabase, p_open: Dictionary) -> void:
	meta = p_meta
	techs = p_techs
	recipes = p_recipes
	items = p_items
	open = p_open


#region 查一种道具
## 亮哪几个图标，照 [constant KINDS] 的先后
func kinds_of(def: ItemDef) -> Array[StringName]:
	var hit := {}
	for row in _found(def)["rows"]:
		hit[row["kind"]] = true
	return KINDS.filter(func(k: StringName) -> bool: return hit.has(k))


## 展开的那一列：{"rows": 最多 [constant MOST] 条, "rest": 还有几条没列, "more": 有没有没见过的用处}。
## 一条 = {"kind", "id", "name", "out": 成品（没有 = null）, "short": 还差几份, "funds": 还差多少金币, "gain": 能炼几点尘, "tracked"}
func rows_of(def: ItemDef) -> Dictionary:
	var found := _found(def)
	var rows: Array = found["rows"]
	for i in rows.size():
		_fill(rows[i], def)
		rows[i]["nth"] = i
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) < _rank(b))
	return {"rows": rows.slice(0, MOST), "rest": maxi(0, rows.size() - MOST), "more": found["more"]}


## 追踪着的在前，做得起的其次，差得少的再次；不指着哪一项的（下锅、入桶、炼尘）放最后
static func _rank(row: Dictionary) -> Array:
	var short := int(row["short"])
	return [int(not row["tracked"]), int(row["id"] == &""), int(short > 0 or int(row["funds"]) > 0), short, int(row["nth"])]


func _found(def: ItemDef) -> Dictionary:
	var out := {"rows": [], "more": false}
	if meta == null or def == null:
		return out
	var one := ItemInstance.create_preview(def, 0, 1)
	_forge(one, out)
	_techs(def, out)
	_kitchen(def, out)
	if _is_open("alchemy") and Alchemy.can_dissolve(one):
		_add(out, ALCHEMY, &"")
	_commissions(def, out)
	if _is_open("commissions") and Cargo.taken(meta) and Cargo.likes(StringName(String(meta.cargo["id"])), def):
		_add(out, CARGO, StringName(String(meta.cargo["id"])), true)
	return out


func _is_open(place: String) -> bool:
	return bool(open.get(place, false))


static func _add(out: Dictionary, kind: StringName, id: StringName, tracked: bool = false) -> void:
	(out["rows"] as Array).append({"kind": kind, "id": id, "tracked": tracked, "name": "", "out": null, "short": 0, "funds": 0, "gain": 0})


func _forge(one: ItemInstance, out: Dictionary) -> void:
	for r: SmithRecipeDef in recipes:
		if not Smithy.line_keys(r).any(func(key: String) -> bool: return Smithy.line_fits(r, key, one)):
			continue
		if _is_open("smithy") and Smithy.knows(meta, r) and r.level <= Smithy.level(meta):
			_add(out, CHARM if r.group == SmithRecipeDef.CHARM else SMITHY, r.id, PrepList.is_on(meta, r))
		else:
			out["more"] = true


func _techs(def: ItemDef, out: Dictionary) -> void:
	for d: TechDef in techs:
		if _is_open("tech") and TechService.prereqs_met(meta, d) and TechService.can_submit(meta, d, def):
			_add(out, TECH, d.id, meta.tracked_tech == d.id)
			continue
		for i in range(TechService.level(meta, d.id), d.tiers.size()):
			var need: Dictionary = d.tiers[i].items
			if need.keys().any(func(key: Variant) -> bool: return TechService.accepts(String(key), def)):
				out["more"] = out["more"] or i > TechService.level(meta, d.id) or not (_is_open("tech") and TechService.prereqs_met(meta, d))     # 这一级交够了的不算


func _kitchen(def: ItemDef, out: Dictionary) -> void:
	if not _is_open("canteen"):
		out["more"] = out["more"] or Canteen.is_ingredient(def) or BrewBarrel.accepts(def)
		return
	var pot := meta.canteen
	if Canteen.is_ingredient(def):
		var named := false
		for i in pot.menus.size():
			if (pot.menus[i].get("cells", []) as Array).any(func(c: Dictionary) -> bool: return String(c.get("id", "")) == String(def.id)):
				_add(out, CANTEEN, StringName(str(i)))
				named = true
		if not named:
			_add(out, CANTEEN, &"")
	if BrewBarrel.accepts(def):
		var known := false
		for k: String in pot.barrel.recipes:
			if (pot.barrel.recipes[k] as Array).any(func(c: Dictionary) -> bool: return String(c["id"]) == String(BrewBarrel.base_id(def))):
				_add(out, BREW, StringName(k))
				known = true
		if not known:
			_add(out, BREW, &"")


func _commissions(def: ItemDef, out: Dictionary) -> void:
	if not _is_open("commissions"):
		return
	var book := meta.commissions
	for d in _all_commissions():
		var on := book.state_of(d.id) == CommissionBook.TAKEN
		var why := "" if on else Commissions.why_not(book, d)
		for i in d.stages.size():
			if d.stages[i].goal != &"hand_in" or not Commissions.hand_in_fits(d.stages[i], def):
				continue
			if on and i == Commissions.current_stage(book, d.id) and Commissions.hand_in_need(meta, d, i) > 0:
				_add(out, COMMISSION, d.id, true)
			elif not on and i == 0 and why in ["", Commissions.WHY_SLOTS]:     # 板上看得见、还没接的
				_add(out, COMMISSION, d.id)
			elif (not on and why in [Commissions.WHY_HIDDEN, Commissions.WHY_REP, Commissions.WHY_REQUIRES]) or i > maxi(0, Commissions.current_stage(book, d.id)):
				out["more"] = true


func _all_commissions() -> Array[CommissionDef]:
	var out: Array[CommissionDef] = []
	var seen := {}
	var ids: Array = Commissions.defs().map(func(d: CommissionDef) -> StringName: return d.id)
	ids.append_array(meta.commissions.taken())
	ids.append_array(NoticeBoard.posted(meta.commissions))
	for id in ids:
		var d := Commissions.def(StringName(String(id)))
		if d != null and not seen.has(d.id):
			seen[d.id] = true
			out.append(d)
	return out
#endregion


#region 一条还差多少
func _fill(row: Dictionary, def: ItemDef) -> void:
	var id: StringName = row["id"]
	match row["kind"]:
		SMITHY, CHARM:
			var r := SmithRecipeDef.find(recipes, id)
			row["out"] = items.get_def(r.output)
			row["name"] = r.shown_name(row["out"])
			row["short"] = forge_short(meta, r)
			row["funds"] = maxi(0, LogisticsDeals.fee(meta, r, items) - meta.funds)
		TECH:
			var d := TechService.find(techs, id)
			row["name"] = Names.of(d)
			var short: Dictionary = TechTarget.shortfall(meta, d)["items"]
			row["short"] = short.values().reduce(func(a: int, n: int) -> int: return a + n, 0)
			row["funds"] = maxi(0, TechService.next_tier(meta, d).funds - meta.funds)
		COMMISSION:
			var d := Commissions.def(id)
			var at := maxi(0, Commissions.current_stage(meta.commissions, id))
			row["name"] = Names.of(d)
			row["short"] = maxi(0, Commissions.hand_in_need(meta, d, at) - Commissions.hand_in_choices(meta, d, at).size())
		CANTEEN:
			if id != &"":
				var menu: Dictionary = meta.canteen.menus[int(String(id))]
				row["name"] = String(menu.get("name", ""))
				row["short"] = (meta.canteen.coverage(menu.get("cells", []))["gaps"] as Array).size()
		BREW:
			if id != &"":
				row["out"] = items.get_def(id)
				row["name"] = Names.of(row["out"])
				row["short"] = int(meta.canteen.barrel.supply(meta, id)["miss"])
		CARGO:
			row["out"] = items.get_def(id)
			row["name"] = Names.of(row["out"])
		ALCHEMY:
			row["gain"] = Alchemy.dust_of_one(ItemInstance.create_preview(def, 0, 1), Alchemy.loss(meta), items)


## 这张配方还差几份料（铁匠铺每一行差的加起来）
static func forge_short(p_meta: MetaState, r: SmithRecipeDef) -> int:
	var got := Smithy.have(p_meta, r)
	var out := 0
	for key in Smithy.line_keys(r):
		out += maxi(0, Smithy.line_need(r, key) - int(got.get(key, 0)))
	return out
#endregion


#region 眼下用得到
## 玩家正等着的几样：追踪的科技、接下的委托、摆法册里记着的。一条 = {"kind", "id", "fits": func(ItemDef) -> bool, "left": 仓库里还差几件}
static func wanted(p_meta: MetaState, p_techs: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var d := TechService.find(p_techs, p_meta.tracked_tech)
	if d != null:
		var short: Dictionary = TechTarget.shortfall(p_meta, d).get("items", {})
		var need := TechService.needed(p_meta, d)
		for id: String in need:
			if int(need[id]) > 0:
				out.append({"kind": TECH, "id": d.id, "fits": func(i: ItemDef) -> bool: return TechService.accepts(id, i), "left": int(short.get(id, 0))})
	for id in p_meta.commissions.taken():
		var c := Commissions.def(id)
		var at := Commissions.current_stage(p_meta.commissions, id)
		if c == null or at < 0 or at >= c.stages.size() or c.stages[at].goal != &"hand_in":
			continue
		var need := Commissions.hand_in_need(p_meta, c, at)
		if need > 0:
			out.append({"kind": COMMISSION, "id": id, "fits": func(i: ItemDef) -> bool: return Commissions.hand_in_fits(c.stages[at], i),
				"left": need - Commissions.hand_in_choices(p_meta, c, at).size()})
	if MetaState.LayoutBook.unlocked(p_meta):
		var ids := {}
		for page: Dictionary in p_meta.layout_book.pages:
			for row: Dictionary in page["rows"]:
				ids[String(row["id"])] = true
		if not ids.is_empty():
			out.append({"kind": LAYOUT, "id": &"", "fits": func(i: ItemDef) -> bool: return ids.has(String(i.id)), "left": 0})
	return out


## 仓库筛选【眼下用得到】：func(ItemDef) -> bool，一种道具只算一遍
static func now_filter(p_meta: MetaState, p_techs: Array) -> Callable:
	var list := wanted(p_meta, p_techs)
	var known := {}
	return func(def: ItemDef) -> bool:
		if not known.has(def.id):
			known[def.id] = list.any(func(w: Dictionary) -> bool: return bool((w["fits"] as Callable).call(def)))
		return known[def.id]
#endregion
