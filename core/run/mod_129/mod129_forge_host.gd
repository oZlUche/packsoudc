## MOD-129：只把「锻造」换成不记委托的同一流程，其余全部沿用 [Mod05CampHost]。
## 原 GameFlow.forge = can_forge → picks_ok → Smithy.forge → _credit_forge → save_meta；这里去掉 _credit_forge 一步，
## 委托由 [Mod129ForgeCredit] 在同一笔成交里记（唯一写点），不让原入口和回执各记一次。
class_name Mod129ForgeHost
extends Mod05CampHost

var last_made: ItemInstance = null     # 上一次成交的产物（委托记账要它的 UID）


func _init(p_flow: GameFlow, p_snap: Dictionary) -> void:
	super(p_flow, p_snap)


func forge(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}) -> String:
	last_made = null
	var r := ask("smithy.forge")
	if not bool(r["ok"]):
		return refused(r)
	var recipe := SmithRecipeDef.find(flow.smith_recipes, id)
	var why := Smithy.can_forge(flow.meta, recipe, flow.items, dust)
	if why == "" and not picks.is_empty() and not Smithy.picks_ok(flow.meta, recipe, picks, dust):
		why = UiText.t("smithy.missing")
	if why != "":
		return why
	var made := Smithy.forge(flow.meta, recipe, flow.items, dust, picks)
	if made == null:
		return UiText.t("smithy.full")
	last_made = made
	flow.save_meta()
	return ""
