## 边境使团 · 行商执照（ENVOY-01）：途中捡到的货，在哪家局内商店卖都多得 [constant PCT]%，不设上限。带进来的、店里买的不加。
## 关税协定（ENVOY-02，100 声望）：提到 [constant PACT_PCT]%
extends SpecialtyEffect

const PCT := 20
const PACT_PCT := 30
## 出征时协定已经开了
const PACT := "pact"


func text_values() -> Dictionary:
	return {"pct": PCT}


## 图上没有商店就不列
func hidden(ctx: Dictionary) -> bool:
	return not SpecialtyRoute.may_have(ctx.get("graph"), &"shop")


func why(ctx: Dictionary, _pick: StringName) -> String:
	return UiText.t("spec.no_target") % UiText.t("spec.kind_shop") if hidden(ctx) else ""


func start(m: SpecialtyModule) -> String:
	if bool(m.run().module_input(SpecialtyModule.ID).get("pact", false)):
		m.data[PACT] = true     # 出征时的声望：跟局存
	return ""


static func pct_of(m: SpecialtyModule) -> int:
	return PACT_PCT if bool(m.data.get(PACT, false)) else PCT


func on_shop(m: SpecialtyModule, session: ShopSession) -> void:
	session.found_bonus = func(inst: ItemInstance) -> int:
		return pct_of(m) if not m.paused and not inst.def.is_bullion() and found(m.run(), inst) else 0


func rows(m: SpecialtyModule) -> Array[Dictionary]:
	return [{"name": Specialties.name_of(Commissions.faction(&"envoy")), "side": UiText.t("spec.sell_more") % pct_of(m), "def": UiText.t("spec.sell_tip")}]


## 从 [param from] 走得到一家店，再从那家走得到另一家（单向图上岔开的两家不算）。联合服务也问它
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
