## 边境使团 · 行商执照（ENVOY-01）：借一只占 2 格的封签货箱。站在一家店里把一件本局捡到的普通货封进去，到另一家店交掉：
## 拿那家的正常卖价，另加 [constant PCT]%（最多 [constant CAP] 金）。一局一次；封好不能取用、不能换，没交掉就带出去，原样归还。
## 封蜡秤记过价的、对开货囊正摆成对的不收；交货不走柜台，那两样的加价也碰不到它。走不到两家店的图不能选
##
## 关税协定（ENVOY-02，100 声望）：交货时可以改成只多 [constant PACT_PCT]%，货箱留下，再封一件交第二回；两回合计也不超过 [constant CAP] 金
extends SpecialtyEffect

const CRATE := &"envoy_crate"
const PCT := 20
const CAP := 30
const PACT_PCT := 10
## 出征时协定已经开了 / 已经按协定交过一回，多得了几金
const PACT := "pact"
const PACT_GOT := "pact_got"
## 封的时候在哪家店
const FROM := "from"
const DONE := "done"


func text_values() -> Dictionary:
	return {"cells": 2, "pct": PCT, "cap": CAP}


func loan() -> StringName:
	return CRATE


func why(ctx: Dictionary, _pick: StringName) -> String:
	var graph := ctx.get("graph") as MapGraph
	if graph == null:
		return ""     # 还没有预览：开局再核
	var from := int(ctx.get("from", -1))
	var starts: Array = [from] if from >= 0 else graph.entry_ids
	return "" if starts.any(func(id: int) -> bool: return two_shops(graph, id)) else UiText.t("spec.two_shops")


func start(m: SpecialtyModule) -> String:
	if bool(m.run().module_input(SpecialtyModule.ID).get("pact", false)):
		m.data[PACT] = true     # 出征时的声望：跟局存
	return "" if two_shops(m.run().map, m.run().travel.current_id) else UiText.t("spec.two_shops")


## 从 [param from] 走得到一家店，再从那家走得到另一家（单向图上岔开的两家不算）
static func two_shops(graph: MapGraph, from: int) -> bool:
	for a in _shops(graph, from):
		if _shops(graph, a).any(func(b: int) -> bool: return b != a):
			return true
	return false


static func _shops(graph: MapGraph, from: int) -> Array[int]:
	var out: Array[int] = []
	for id: int in MapNavigator.distance_map(graph, from):
		if graph.get_node(id).type == &"shop":
			out.append(id)
	return out


## 棋盘上借来的那一只（丢在地上的不算）
static func crate_of(run: RunState) -> ItemInstance:
	if run != null and run.board != null:
		for inst: ItemInstance in run.board.items():
			if inst.def.id == CRATE and LoanCase.is_loan(inst):
				return inst
	return null


## 站在哪家店里（-1 = 没有；随行商人不算一家店）
static func _shop_here(run: RunState) -> int:
	var shop := run.events.current_shop if run != null and run.events != null else null
	return shop.node.id if shop != null and shop.node != null and not shop.private else -1


## 封得了：本局捡到的普通货，店里收，没有别的加价挂在身上
static func fits(run: RunState, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or _shop_here(run) < 0 or run.board.get_item(inst.uid) != inst:
		return false
	var d := inst.def
	var shop := run.events.current_shop
	if d.is_bag or d.is_blessed() or d.is_unique() or d.is_ticket() or d.is_token() or d.is_commission() or d.is_signature() or d.is_keepsake() or d.is_bullion():
		return false
	if not KitModule.SEAL_FROM.has(String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))):
		return false
	if shop.unsettled(inst.uid) or shop.refuse_reason(inst) != "" or shop.sell_price_of(d, inst) <= 0:
		return false
	var kits := KitModule.of(run)
	var field := FieldBagModule.of(run)
	return not (kits != null and (kits.seals.has(str(inst.uid)) or kits.seal_done.has(str(inst.uid)))) and not (field != null and field.is_bundled(inst))


func actions(m: SpecialtyModule, inst: ItemInstance) -> Array[Dictionary]:
	var run := m.run()
	var box := crate_of(run)
	var here := _shop_here(run)
	if box == null or here < 0:
		return []
	if inst == box and LoanCase.is_filled(box):
		var away := here != int(m.data.get(FROM, -1))
		var why_ := "" if away else UiText.t("spec.other_shop")
		var out: Array[Dictionary] = [{"id": &"spec_deliver", "label": UiText.t("spec.deliver") % pay_of(run, box, m), "why": why_, "run": func() -> String: return deliver(m)}]
		if bool(m.data.get(PACT, false)) and not m.data.has(PACT_GOT):
			out.append({"id": &"spec_pact", "label": UiText.t("spec.pact") % pay_of(run, box, m, true), "why": why_, "run": func() -> String: return deliver(m, true)})
		return out
	if not LoanCase.is_filled(box) and fits(run, inst):
		return [{"id": &"spec_seal", "label": UiText.t("spec.seal") % Names.of(box.def), "why": "", "run": func() -> String: return seal(m, inst)}]
	return []


func seal(m: SpecialtyModule, inst: ItemInstance) -> String:
	var run := m.run()
	var box := crate_of(run)
	if box == null or not fits(run, inst) or not LoanCase.fill(box, [inst] as Array[ItemInstance], run.board):
		return ""
	m.data[FROM] = _shop_here(run)
	run.refresh_encumbrance()
	m.updated.emit()
	return UiText.t("spec.crated") % Names.of(inst.def)


static func bonus_of(price: int, pct: int = PCT, used: int = 0) -> int:
	return clampi(floori(price * pct / 100.0), 0, CAP - used)


## 在现在这家店交掉能拿多少。[param pact] = 按协定交第一回；交过一回的，第二回也只多一成
static func pay_of(run: RunState, box: ItemInstance, m: SpecialtyModule = null, pact: bool = false) -> int:
	var goods := LoanCase.members(box, run.items)
	if goods.is_empty() or _shop_here(run) < 0:
		return 0
	var price := run.events.current_shop.sell_price_of(goods[0].def, goods[0])
	var second := m != null and m.data.has(PACT_GOT)
	return price + bonus_of(price, PACT_PCT if pact or second else PCT, int(m.data[PACT_GOT]) if second else 0)


## 交货：给钱，箱子连货一起交走；[param pact] = 按协定，箱子空着留下，再封一件
func deliver(m: SpecialtyModule, pact: bool = false) -> String:
	var run := m.run()
	var box := crate_of(run)
	if box == null or not LoanCase.is_filled(box) or _shop_here(run) < 0 or _shop_here(run) == int(m.data.get(FROM, -1)):
		return ""
	var goods := LoanCase.members(box, run.items)
	if pact and (not bool(m.data.get(PACT, false)) or m.data.has(PACT_GOT)):
		return ""
	var pay := pay_of(run, box, m, pact)
	if goods.is_empty() or pay <= 0:
		return ""
	if pact:
		m.data[PACT_GOT] = pay - run.events.current_shop.sell_price_of(goods[0].def, goods[0])
		m.data.erase(FROM)
		box.state.erase(LoanCase.KEY)
		run.board.touch()
	else:
		run.board.remove(box.uid)
		m.data[DONE] = pay
	run.wallet.earn(pay, &"envoy_licence")
	run.refresh_encumbrance()
	var comm := CommissionModule.of(run)
	if comm != null:
		comm.on_sold(goods[0])     # 告示《路上所得》也算卖掉一件
	m.updated.emit()
	return UiText.t("spec.pact_done" if pact else "spec.delivered") % [Names.of(goods[0].def), pay]


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	var box := crate_of(m.run())
	if box == null and not m.data.has(DONE):
		return []
	var goods := LoanCase.members(box, m.run().items)
	var side := UiText.t("spec.crate_done") if m.data.has(DONE) else UiText.t("spec.crate_empty") if goods.is_empty() else Names.of(goods[0].def)
	var row := {"name": UiText.t("spec.crate_row"), "side": side, "def": null}
	if not goods.is_empty() and not m.data.has(DONE):
		row["def"] = UiText.t("spec.crate_tip")
	return [row]


func tip(m: SpecialtyModule, inst: ItemInstance) -> String:
	var line := super(m, inst)
	return line + "\n" + UiText.t("spec.crate_tip") if line != "" else ""
