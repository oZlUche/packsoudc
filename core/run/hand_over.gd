## 委托道具写明交给谁、交到哪（作者 2027-01-02）：悬浮窗效果区的两行。带 `commission` 标签的道具都由这里生成，不用逐件写字。
##
## - 委托发的、要带回的：在委托步骤里找到引用它的那一步（[member CommissionStage.item]，或参数里写着它的 id），人和地点照那一步写 —— 新加的委托自带。
## - 捎的货、承运货、救援包裹、旧钱袋各有自己的账，按账上的收货点写。
## 普通材料交货不写：同一件材料还有别的用处，交什么看委托卡
class_name HandOver
extends RefCounted


## 两行以内的 [[名称, 内容]…]；不是委托物、说不出交给谁 = 空。[param flow] 没有（图鉴、测试）就只写定死的那部分
static func rows(inst: ItemInstance, flow: GameFlow = null) -> Array:
	if inst == null or inst.def == null or not inst.def.has_tag(ItemDef.COMMISSION):     # is_commission() 还管着不算委托的本局道具
		return []
	var id := inst.def.id
	var run := flow.run if flow != null else null
	var who := ""
	var where := ""
	if Cargo.ROWS.has(id):
		who = Names.of(Commissions.faction(Cargo.faction_of(id)))
		where = _cargo_place(flow)
	elif id in [MerchantRoute.CARGO, MerchantRoute.PACK]:
		where = _order_place(run, inst.uid)
	elif id == RescueParcel.PARCEL:
		where = UiText.t("hand.safe_point")
	elif id == Regulars.PURSE:
		who = Names.of(NpcChatter.get_def(NpcDef.SHOPKEEPER))
		where = _purse_place(flow)
	elif id == SecondNotes.PARCEL:
		who = Names.of(Commissions.faction(&"legion"))
		where = UiText.t("hand.camp")
	else:
		for d in Commissions.defs():
			for s in d.stages:
				if uses(s, id):
					return _pack(_receiver(d, s), _stage_place(s))
	return _pack(who, where)


static func _pack(who: String, where: String) -> Array:
	var out := []
	if who != "":
		out.append([UiText.t("hand.to"), who])
	if where != "":
		out.append([UiText.t("hand.at"), where])
	return out


## 这一步要不要交 [param id] 这件
static func uses(stage: CommissionStage, id: StringName) -> bool:
	return stage.item == id or stage.params.values().any(func(v: Variant) -> bool: return (v is String or v is StringName) and String(v) == String(id))


static func _receiver(d: CommissionDef, stage: CommissionStage) -> String:
	if stage.goal == &"deliver_letter":
		return UiText.t("hand.attendant")     # 交信交给撤离点上的人，不是委托人
	var client := Names.pick(d.clients, d.client)
	return client if client != "" else Names.of(Commissions.faction(d.faction))


static func _stage_place(stage: CommissionStage) -> String:
	if stage.where != CommissionStage.FIELD:
		return UiText.t("hand.camp")
	if stage.goal == &"deliver_letter":
		var kind := String(stage.params.get("kind", ""))
		return UiText.t("hand.extract_" + kind if kind in ["free", "paid"] else "hand.extract")
	var type := StringName(String(stage.params.get("type", "")))
	return NodeText.label_of(type) if type != &"" else ""


## 局里收货点定了写那个点，没定（营地、出征页）写哪张图
static func _cargo_place(flow: GameFlow) -> String:
	if flow == null:
		return ""
	var mod := CargoModule.of(flow.run)
	if mod != null and mod.to >= 0:
		return UiText.t("hand.marked") % _node_name(flow.run, mod.to)
	return _map_name(flow, StringName(String(flow.meta.cargo.get("chapter", "")))) if flow.meta != null else ""


static func _order_place(run: RunState, uid: int) -> String:
	for order in MerchantRoute.open_orders(run):
		if MerchantRoute.left_uids(order).has(uid):
			var two := MerchantRoute.dest_choices(order)
			if two.is_empty():
				return UiText.t("hand.marked") % _node_name(run, int(order["to"]))
			return UiText.t("hand.either") % [_node_name(run, two[0]), _node_name(run, two[1])]     # 【挑终点】还没挑
	return ""


## 哈基姆的钱袋：从说好的那张图带出去就算交到
static func _purse_place(flow: GameFlow) -> String:
	var at := _map_name(flow, Regulars.MINE)
	return UiText.t("hand.extract_of") % at if at != "" else ""


static func _map_name(flow: GameFlow, id: StringName) -> String:
	var c := flow.chapter_of(id) if flow != null and id != &"" else null
	return Names.of(c) if c != null else ""


static func _node_name(run: RunState, id: int) -> String:
	var n := run.map.get_node(id)
	return NodeText.label_of(NodeEvents.effective_type(n)) if n != null else "?"
