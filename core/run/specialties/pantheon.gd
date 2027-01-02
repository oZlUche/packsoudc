## 万神院 · 巡礼：每座神坛多一次赐福，自己挑一件，不占那座神坛原来的机会（先用后用都行）。开局指出最近的神坛，走到就指下一座。
## 万神院声望还没开神坛【赐福】的也能用这一次。不奉神的选不了
extends SpecialtyEffect

const REST := &"rest"
const ALTAR := "altar"
## 用过这一次的神坛（点号）
const BLESSED := "blessed"

## 神坛按键认的是同一个对象（[method AltarModule.special]），所以留一份，每次用前换上现在的数
static var _perk := PilgrimPerk.new()


## 图上没有休息点（神坛都在休息点上）就不列
func hidden(ctx: Dictionary) -> bool:
	return not SpecialtyRoute.may_have(ctx.get("graph"), REST)


func why(ctx: Dictionary, _pick: StringName) -> String:
	if hidden(ctx):
		return UiText.t("spec.no_target") % UiText.t("spec.kind_altar")
	return UiText.t("spec.no_faith") if StringName(String(ctx.get("faith", ""))) == &"" else ""


func start(m: SpecialtySlot) -> String:
	if m.run().active_faith() == null:
		return UiText.t("spec.no_faith")
	_point(m)
	return ""


func on_moved(m: SpecialtySlot, _node: MapNode) -> void:
	_point(m)


func _point(m: SpecialtySlot) -> void:
	var ahead := SpecialtyRoute.still_ahead(m.run(), m.hints)
	m.hints.clear()
	if ahead.is_empty():
		var hint := SpecialtyRoute.find(m.run(), REST)
		if not hint.is_empty():
			hint["kind"] = ALTAR
			SpecialtyRoute.point(m, hint)
	else:
		m.hints.append(ahead[0])     # 只是步数变了，不算新指的
	m.updated.emit()


static func used(m: SpecialtySlot, at: int) -> bool:
	return (m.data.get(BLESSED, []) as Array).any(func(id: Variant) -> bool: return int(id) == at)


func altar_perks(m: SpecialtySlot) -> Array[FaithPerk]:
	var run := m.run()
	var out: Array[FaithPerk] = []
	if run.travel != null and not used(m, run.travel.current_id):
		_perk.offer(candidates(run))
		out.append(_perk)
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


static func bless(m: SpecialtySlot, uid: int) -> String:
	var run := m.run()
	var it := run.board.get_item(uid)
	if it == null or used(m, run.travel.current_id) or not candidates(run).has(it):
		return ""
	var line := AltarBlessPerk.bless(run, it, run.board)
	if line != "":
		(m.data.get_or_add(BLESSED, []) as Array).append(run.travel.current_id)
		m.updated.emit()
	return line
