## 万神院 · 巡礼：带一本占 1 格的巡礼册（借的）。走到的第一座神坛上，可以挑一件能受赐福的东西，把这次赐福留到后面的神坛：
## 第一座的机会当场用掉，到了下一座再领，不占下一座的机会。前面没有别的神坛就不能留。
## 神坛还没有【赐福】（万神院声望没到，或这位神没有）时，改为开局指出最近一座神坛在哪边。
## 不动信仰：不奉神的选不了，改信以后只有改回来才能领
extends SpecialtyEffect

const BOOK := &"pantheon_pilgrim_book"
const REST := &"rest"
const ALTAR := "altar"

## 神坛按键认的是同一个对象（[method AltarModule.special]），所以各留一份，每次用前换上现在的数
static var _keep := PilgrimPerk.new(PilgrimPerk.KEEP)
static var _claim := PilgrimPerk.new(PilgrimPerk.CLAIM)


func text_values() -> Dictionary:
	return {"cells": 1}


func loan() -> StringName:
	return BOOK


## 图上没有休息点（神坛都在休息点上）就不列
func hidden(ctx: Dictionary) -> bool:
	return not SpecialtyRoute.may_have(ctx.get("graph"), REST)


func why(ctx: Dictionary, _pick: StringName) -> String:
	if hidden(ctx):
		return UiText.t("spec.no_target") % UiText.t("spec.kind_altar")
	return UiText.t("spec.no_faith") if StringName(String(ctx.get("faith", ""))) == &"" else ""


## 这一局的神坛上有没有【赐福】
static func can_bless(run: RunState) -> bool:
	var altar := AltarModule.of(run)
	return altar != null and run.faith_bless and altar.perks().any(func(p: FaithPerk) -> bool: return p is AltarBlessPerk)


static func book(run: RunState) -> ItemInstance:
	if run != null and run.board != null:
		for inst: ItemInstance in run.board.items():
			if inst.def.id == BOOK and LoanCase.is_loan(inst):
				return inst
	return null


func start(m: SpecialtyModule) -> String:
	var run := m.run()
	if run.active_faith() == null:
		return UiText.t("spec.no_faith")
	var hint := SpecialtyRoute.find(run, REST)
	if hint.is_empty():
		return UiText.t("spec.no_target") % UiText.t("spec.kind_altar")
	if not can_bless(run):
		hint["kind"] = ALTAR
		SpecialtyRoute.point(m, hint)
	return ""


func on_moved(m: SpecialtyModule, node: MapNode) -> void:
	if not m.data.has("first") and NodeEvents.effective_type(node) == REST:
		m.data["first"] = node.id


## 前面还有没有别的神坛：看得见、没去过、走得到
static func has_next(run: RunState, here: int) -> bool:
	for id: int in MapNavigator.distance_map(run.map, here):
		var n := run.map.get_node(id)
		if id != here and not n.is_visited() and NodeEvents.effective_type(n) == REST:
			return true
	return false


## 神坛上多出来的操作：第一座 = 留，后面的 = 领
func altar_perks(m: SpecialtyModule) -> Array[FaithPerk]:
	var run := m.run()
	var out: Array[FaithPerk] = []
	if book(run) == null or run.travel == null:
		return out
	var here := run.travel.current_id
	if m.data.has("kept"):
		if int((m.data["kept"] as Dictionary)["at"]) != here:
			out.append(_claim)
	elif not m.data.has("done") and int(m.data.get("first", -1)) == here and can_bless(run):
		_keep.offer(run, candidates(run))
		out.append(_keep)
	return out


## 棋盘上能受现在这位神赐福的（值钱的在前）
static func candidates(run: RunState) -> Array[ItemInstance]:
	var god := run.active_faith_id()
	var out: Array[ItemInstance] = []
	for it: ItemInstance in run.board.items():
		if not TempLayers.held(it) and Blessings.variant_of(run.items, it.def.id, god) != null:
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of(a.def)
		var vb := ItemValue.of(b.def)
		return va > vb if va != vb else a.uid < b.uid)
	return out


static func kept_item(m: SpecialtyModule) -> ItemInstance:
	return m.run().board.get_item(int((m.data["kept"] as Dictionary)["uid"])) if m.data.has("kept") else null


static func keep(m: SpecialtyModule, uid: int) -> String:
	var run := m.run()
	var it := run.board.get_item(uid)
	if it == null or AltarModule.of(run).aided_by_other(BOOK) or not candidates(run).has(it) or not has_next(run, run.travel.current_id):
		return ""
	AltarModule.of(run).aid(BOOK)
	m.data["kept"] = {"uid": uid, "god": String(run.active_faith_id()), "at": run.travel.current_id}
	m.updated.emit()
	return UiText.t("spec.pilgrim_kept") % Names.of(it.def)


static func claim_why(m: SpecialtyModule) -> String:
	var run := m.run()
	var k: Dictionary = m.data.get("kept", {})
	if k.is_empty():
		return UiText.t("spec.pilgrim_gone")
	if run.active_faith_id() != StringName(String(k["god"])):
		return UiText.t("spec.pilgrim_god") % Names.of(run.faith_defs.get(StringName(String(k["god"]))))
	if AltarModule.of(run).aided_by_other(BOOK):
		return UiText.t("altar.aided")
	return "" if candidates(run).has(kept_item(m)) else UiText.t("spec.pilgrim_gone")


static func claim(m: SpecialtyModule) -> String:
	if claim_why(m) != "":
		return ""
	var run := m.run()
	var it := kept_item(m)
	var was := Names.of(it.def)
	var god := run.active_faith_id()
	if Blessings.bless_instance(it, run.items, god) == null:
		return ""
	AltarModule.of(run).aid(BOOK)
	m.data.erase("kept")
	m.data["done"] = true
	run.board.changed.emit()
	AltarModule.of(run).item_blessed.emit(it, god)
	m.updated.emit()
	return UiText.t("perk.bless_done") % [was, Names.of(it.def)]


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	if not m.data.has("kept"):
		return []
	var it := kept_item(m)
	return [{"name": UiText.t("spec.pilgrim_row"), "side": Names.of(it.def) if it != null else UiText.t("spec.pilgrim_lost"),
		"def": UiText.t("spec.pilgrim_tip")}]
