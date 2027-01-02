## JOINT-02：旧存档里这一局带的联合服务（[JointServices]，已取消，新的一局不再有）。没带就没有这个模块，地图、休息点和随机都不变。一局用一次，进度跟存档走（`modules.joint`）。
##
## - 行路图：挑材料点，标出从那儿到最近能用的撤离点几步；二档挑两个，三档再写按现在的负重多花多少倒计时。
## - 避难小径：挑休息点，标出离脚下几步；二档挑两个并写各自到撤离点几步；三档走到其中一处时揭开回程上一个未知点。
## - 晶石献仪、灯下施食：在神坛上用，规则在 [JointAltar]。
## - 生态分布图、兽径护田：规则在 [JointTrail]；种苗集市、回程配货：在店里用，规则在 [JointMarket]（JOINT-04）。
## - 晶货鉴样、腺体分离：拿一件换一件，规则在 [JointTrade]。
## - 刻印试样：从前在试阵台里用，局内只记着三档带来的缺件，见到时提一句。
## - 一锅两吃：站在休息点交两种普通食材，换一份现成的吃掉；二档多一样可选；三档可以留到下一处休息点吃。
class_name JointModule
extends RunModule

const ID := &"joint"
const DISHES: Array[StringName] = [&"vegetable_soup", &"ration", &"roast_meat_0"]
const NEED := 2     # 一锅两吃收几种食材

signal updated()
## 路上要说的一句
signal noticed(text: String)

var service: StringName = &""
var tier := 0
var used := false
## 标过的点 [{"node", "steps": 走过去几步, "exit": 从那儿到撤离点几步（-1 = 没有）, "extra": 多花的倒计时（-1 = 说不准，-2 = 这一档不写）}]
var marks: Array[Dictionary] = []
## 三档留着的那一份：道具 id；[member kept_at] = 在哪个休息点做的
var kept: StringName = &""
var kept_at := -1
## 三档避难小径：揭过了
var scouted := false
## 生态分布图标的几片 [{"beast", "nodes"}]；三档的绕行 {"path", "extra"}（空 = 绕不开或不是三档）
var areas: Array[Dictionary] = []
var detour := {}
## 兽径护田看过的点 {点号: [constant JointTrail.BEAST] / NEAR / NONE}
var seen := {}
## 回程配货：{"from": 在哪家店问的, "at": 哪家店的货, "asked": [{"id", "has", "price"}], "locked": 锁了哪种（空 = 没锁）, "sent": 送到了}
var order := {}
## 晶货鉴样：进过的店各报过什么 [{"node", "quotes": [method JointTrade.quotes]}]，后进的在后
var shops: Array[Dictionary] = []
## 刻印试样：要找的那件（空 = 没带）
var want: StringName = &""


static func of(run: RunState) -> JointModule:
	return run.module(ID) as JointModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if service == &"":
		service = StringName(String(run.module_input(ID).get("service", "")))
		tier = int(run.module_input(ID).get("tier", 0))
		want = StringName(String(run.module_input(ID).get("want", "")))
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)
	if service in [JointServices.ORDER, JointServices.ASSAY] and run.events != null and not run.events.shop_opened.is_connected(_on_shop):
		run.events.shop_opened.connect(_on_shop)
	if service == JointServices.IMPRINT and run.events != null and not run.loot_pending.is_connected(_look_in):
		run.loot_pending.connect(_look_in)
		run.events.shop_opened.connect(_on_shop)
		run.board.changed.connect(_look_around)
		run.storage.changed.connect(_look_around)


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if paused or scouted or service != JointServices.REFUGE or tier < 3 or not marks.any(func(m: Dictionary) -> bool: return int(m["node"]) == intent.to_id):
		return
	scouted = true
	var goal := RoadSketchModule.nearest_exit(_run, intent.to_id)
	var node := RoadSketchModule.unknown_between(_run, intent.to_id, int(goal["id"])) if not goal.is_empty() else null
	if node != null:
		_run.events.reveal(node)
	updated.emit()


func _on_shop(at: MapNode, session: ShopSession) -> void:
	if service == JointServices.IMPRINT:
		_look_in(session.board)
	elif service == JointServices.ORDER:
		_deliver(at, session)
	elif not paused and at != null and not session.private:
		_note_shop(session)
		var wr: WeakRef = weakref(session)     # 237：不让会话绑住自己
		session.closed.connect(func(): _note_shop(wr.get_ref() as ShopSession))     # 走的时候货架可能变了


func _note_shop(session: ShopSession) -> void:
	if session == null:
		return
	shops = shops.filter(func(s: Dictionary) -> bool: return int(s["node"]) != session.node.id)
	shops.append({"node": session.node.id, "quotes": JointTrade.quotes(session)})


#region 刻印试样：找缺件
func _look_around() -> void:
	_look_in(_run.board)
	_look_in(_run.storage)


## 头一回见到就提一句，以后不再提
func _look_in(where_: ItemContainer) -> void:
	if paused or used or want == &"" or where_ == null:
		return
	for inst: ItemInstance in where_.items():
		if inst.def.id == want or inst.def.blessed_of == want:
			used = true
			updated.emit()
			noticed.emit(UiText.t("joint.found") % Names.of(inst.def))
			return
#endregion


#region 两种情报
func is_route() -> bool:
	return service in [JointServices.WAYBILL, JointServices.REFUGE]


## 一次最多挑几个
func room() -> int:
	return 1 if tier < 2 else 2


## 能挑的点，近的在前：[{"node", "steps"}]。只算看得见、走得到、没去过的；勘探员已经指过的休息点不再列
func places() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _run == null or _run.map == null or _run.travel == null:
		return out
	var kind := SpecialtyRoute.RESOURCE if service == JointServices.WAYBILL else &"rest"
	var spec := SpecialtyModule.of(_run)
	var told: Array = spec.hints.map(func(h: Dictionary) -> int: return int(h["to"])) if spec != null and service == JointServices.REFUGE else []
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	for at in _run.map.node_ids():
		var node := _run.map.get_node(at)
		if at != _run.travel.current_id and dist.has(at) and not node.is_visited() and not told.has(at) and SpecialtyRoute.is_kind(node, kind):
			out.append({"node": at, "steps": int(dist[at])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["steps"]) < int(b["steps"]) if a["steps"] != b["steps"] else int(a["node"]) < int(b["node"]))
	return out


## 标上挑的这几个。成了就算用掉
func mark(ids: Array[int]) -> bool:
	if not is_route() or why_not() != "" or ids.is_empty() or ids.size() > room():
		return false
	var legal := {}
	for p in places():
		legal[int(p["node"])] = int(p["steps"])
	var picked: Array[Dictionary] = []
	for at in ids:
		if not legal.has(at) or picked.any(func(r: Dictionary) -> bool: return int(r["node"]) == at):
			return false
		var goal := RoadSketchModule.nearest_exit(_run, at)
		var row := {"node": at, "steps": int(legal[at]), "exit": int(goal.get("steps", -1)), "extra": -2}
		if service == JointServices.WAYBILL and tier >= 3 and not goal.is_empty():
			row["extra"] = extra_cost(at, int(goal["id"]))
		picked.append(row)
	marks = picked
	used = true
	updated.emit()
	return true


## 从 [param from] 走最短路到 [param to]，按现在的负重比不超重多花几点倒计时；路上有未知点就说不准（-1）
func extra_cost(from: int, to: int) -> int:
	var mult := maxi(1, _run.travel.action_cost_mult)
	var there := MapNavigator.distance_map(_run.map, to)
	var at := from
	var cost := 0
	while at != to:
		var next := -1
		for n in _run.map.neighbors(at):
			if there.has(n) and int(there[n]) == int(there[at]) - 1 and (next < 0 or JointServices.is_unknown(_run.map.get_node(next))):
				next = n     # 一样近时走看得见的那条
		if next < 0 or JointServices.is_unknown(_run.map.get_node(next)):
			return -1
		cost += MapNavigator.edge_for_step(_run.map, at, next).action_cost
		at = next
	return cost * (mult - 1)


## 写在地图那个点下面的一句（没标过 = 空）
func tag_of(node: int) -> String:
	for m in marks:
		if int(m["node"]) == node:
			return line_of(m)
	return ""


func line_of(m: Dictionary) -> String:
	if service == JointServices.GLAND:
		return UiText.t("joint.maybe") % Names.of(_run.items.get_def(StringName(String(m["want"]))))
	var exit := UiText.t("joint.exit") % int(m["exit"]) if int(m["exit"]) >= 0 else UiText.t("joint.no_exit")
	if service == JointServices.REFUGE:
		var here := UiText.t("joint.steps") % int(m["steps"])
		return here if tier < 2 else here + UiText.t("tip.list_sep") + exit
	match int(m["extra"]):
		-2:
			return exit
		-1:
			return exit + UiText.t("tip.list_sep") + UiText.t("joint.extra_unknown")
		0:
			return exit + UiText.t("tip.list_sep") + UiText.t("joint.extra_none")
	return exit + UiText.t("tip.list_sep") + UiText.t("joint.extra") % int(m["extra"])


func tags() -> Dictionary:
	var out := {}
	if not paused:
		for m in marks:
			out[int(m["node"])] = line_of(m)
		_trail_tags(out)
		if not order.is_empty() and not _run.map.get_node(int(order["at"])).is_visited():
			var line := order_line()
			if line != "":
				out[int(order["at"])] = line
	return out
#endregion


#region 看野兽的两种（[JointTrail]）
func _trail_tags(out: Dictionary) -> void:
	for a in areas:
		for at: int in a["nodes"]:
			if not _run.map.get_node(at).is_visited():
				out[at] = UiText.t("joint.area") % beast_name(StringName(String(a["beast"])))
	var path: Array = detour.get("path", [])
	for i in path.size():
		if not _run.map.get_node(int(path[i])).is_visited():
			out[int(path[i])] = UiText.t("joint.detour_tag") % (i + 1)
	for at: int in seen:
		if not _run.map.get_node(at).is_visited():
			out[at] = UiText.t("joint.saw_%s" % seen[at])


func beast_name(id_: StringName) -> String:
	return Names.of(_run.enemies.enemy(id_))


## 生态分布图：标上。[param want] = 二档起可以只挑一种野兽。返回说给玩家的一句，空 = 没成
func survey(what: StringName = &"") -> String:
	if service != JointServices.ECOLOGY or why_not() != "" or (what != &"" and tier < 2):
		return ""
	var found := JointTrail.areas(_run, what)
	if found.is_empty():
		return ""
	areas = found
	used = true
	var said := UiText.t("joint.marked")
	if tier >= 3:
		var avoid := []
		for a in areas:
			avoid.append_array(a["nodes"])
		detour = JointTrail.detour(_run, avoid)
		said = UiText.t("joint.no_detour") if detour.is_empty() else UiText.t("joint.detour_same") if int(detour["extra"]) <= 0 else UiText.t("joint.detour") % int(detour["extra"])
	updated.emit()
	return said


## 兽径护田：交一件作物，看 [param ways] 这几个方向
func follow(crop: int, ways: Array[int]) -> String:
	if service != JointServices.TRAIL or why_not() != "" or ways.is_empty() or ways.size() > room():
		return ""
	var legal := JointTrail.ways(_run)
	if not ways.all(func(w: int) -> bool: return legal.has(w) and ways.count(w) == 1) or not JointMarket.crops(_run).any(func(i: ItemInstance) -> bool: return i.uid == crop):
		return ""
	preload("res://core/run/scavenger_bundle.gd").take_one(_run.board, crop)
	used = true
	for w in ways:
		var next := JointTrail.beyond(_run, w) if tier >= 3 else -1
		seen[w] = JointTrail.look(_run, w)
		if next >= 0 and not ways.has(next):
			seen[next] = JointTrail.look(_run, next)
	for at: int in seen:     # 后揭开的点上有野兽：先看过的那几个跟着改
		seen[at] = JointTrail.look(_run, at)
	_run.refresh_encumbrance()
	updated.emit()
	return UiText.t("joint.marked")
#endregion


#region 店里的两种（[JointMarket]）
func swap_crops(uids: Array[int], what: StringName) -> ItemInstance:
	var got := JointMarket.swap(_run, tier, uids, what) if service == JointServices.SEEDS and why_not() == "" else null
	if got != null:
		used = true
		updated.emit()
	return got


## 回程配货一次问几种
func order_room() -> int:
	return 1 if tier < 3 else 2


## 问：记下前面那家店有没有
func ask(ids: Array[StringName]) -> bool:
	if service != JointServices.ORDER or why_not() != "" or ids.is_empty() or ids.size() > order_room():
		return false
	var at := JointMarket.next_shop(_run)
	var listed := JointMarket.listed(_run, at)
	if not ids.all(func(id_: StringName) -> bool: return listed.has(id_) and ids.count(id_) == 1):
		return false
	order = {"from": JointMarket.shop(_run).node.id, "at": at, "locked": "", "sent": false,
		"asked": ids.map(func(id_: StringName) -> Dictionary: return {"id": String(id_), "has": JointMarket.in_stock(_run, at, id_), "price": JointMarket.price(_run, id_)})}
	used = true
	updated.emit()
	return true


## 问过了、还在这家店里、能付定金锁一件
func can_lock() -> bool:
	return not paused and tier >= 2 and not order.is_empty() and String(order["locked"]) == "" and JointMarket.shop(_run) != null \
		and JointMarket.shop(_run).node.id == int(order["from"]) and (order["asked"] as Array).any(func(r: Dictionary) -> bool: return bool(r["has"]))


func lock(id_: StringName) -> bool:
	if not can_lock():
		return false
	for r: Dictionary in order["asked"]:
		if String(r["id"]) == String(id_) and bool(r["has"]) and _run.wallet.spend(JointMarket.deposit(int(r["price"])), &"joint_order"):
			order["locked"] = String(id_)
			updated.emit()
			return true
	return false


## 到了那家店：有货的摆上货架，锁的那件扣掉定金。再进店时把还没买走的价挂回去
func _deliver(at: MapNode, session: ShopSession) -> void:
	if order.is_empty() or at == null or session == null or session.private or at.id != int(order["at"]):
		return
	if not bool(order["sent"]):
		order["sent"] = true
		for r: Dictionary in order["asked"]:
			if bool(r["has"]):
				var left := int(r["price"]) - (JointMarket.deposit(int(r["price"])) if String(r["id"]) == String(order["locked"]) else 0)
				var inst := ItemInstance.create(_run.items.get_def(StringName(String(r["id"]))), 0)
				inst.state[JointMarket.ORDER_KEY] = left
				session.bring_in(inst, left)
	for inst: ItemInstance in session.board.items():
		if inst.state.has(JointMarket.ORDER_KEY):
			session.resale[inst.uid] = int(inst.state[JointMarket.ORDER_KEY])
	session.dealt.connect(func(got: Array, _gave: Array, _paid: int, _change: int) -> void:
		for inst: ItemInstance in got:
			inst.state.erase(JointMarket.ORDER_KEY))


## 前面那家店有什么：锁了的写还差多少，没锁的写有货的
func order_line() -> String:
	var names: PackedStringArray = []
	for r: Dictionary in order.get("asked", []):
		var name_ := item_name(StringName(String(r["id"])))
		if String(r["id"]) == String(order["locked"]):
			return UiText.t("joint.locked") % [name_, int(r["price"]) - JointMarket.deposit(int(r["price"]))]
		if bool(r["has"]):
			names.append(name_)
	return UiText.t("joint.has") % UiText.t("tip.list_sep").join(names) if not names.is_empty() else ""


func item_name(id_: StringName) -> String:
	return Names.of(_run.items.get_def(id_))
#endregion


#region 一锅两吃
func where() -> int:
	return _run.travel.current_id if _run != null and _run.travel != null else -1


func _at_rest() -> bool:
	return _run.map != null and _run.travel != null and _run.map.has_node(_run.travel.current_id) \
		and NodeEvents.effective_type(_run.map.get_node(_run.travel.current_id)) == &"rest"


## 背包里能下锅的普通食材
func ingredients() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in _run.board.items() if _run != null and _run.board != null else []:
		if Canteen.is_ingredient(inst.def) and not OrganTraits.is_organ(inst.def) and inst.def.rarity == 0 and not inst.is_locked_by_player() \
				and not inst.is_reserved() and not inst.is_staked() and not LoanCase.is_loan(inst) and not ShopSession.blocks(_run, inst.uid):
			out.append(inst)
	return out


func dishes() -> Array[StringName]:
	return DISHES.slice(0, 2 if tier < 2 else 3)


func can_keep() -> bool:
	return tier >= 3


## 交两种食材换 [param dish]；[param keep] = 留到下一处休息点。返回说给玩家的一句，空 = 没成
func cook(uids: Array[int], dish: StringName, keep: bool = false) -> String:
	var picked := ingredients().filter(func(i: ItemInstance) -> bool: return uids.has(i.uid))
	if service != JointServices.HOTPOT or why_not() != "" or not dishes().has(dish) or (keep and not can_keep()) \
			or uids.size() != NEED or picked.size() != NEED or picked[0].def.id == picked[1].def.id or FoodModule.of(_run) == null:
		return ""
	for inst: ItemInstance in picked:
		preload("res://core/run/scavenger_bundle.gd").take_one(_run.board, inst.uid)
	used = true
	var said := UiText.t("joint.kept") % _dish_name(dish)
	if keep:
		kept = dish
		kept_at = _run.travel.current_id
	else:
		said = _serve(dish)
	_run.refresh_encumbrance()
	updated.emit()
	return said


## 留着的那一份现在能不能吃：到了另一处休息点
func kept_ready() -> bool:
	return not paused and kept != &"" and _at_rest() and _run.travel.current_id != kept_at


func eat_kept() -> String:
	if not kept_ready():
		return ""
	var dish := kept
	kept = &""
	var said := _serve(dish)
	updated.emit()
	return said


func _serve(dish: StringName) -> String:
	var got := FoodModule.of(_run).serve(_run.items.get_def(dish))
	return UiText.t("joint.ate") % [_dish_name(dish), int(got.get("steps", 0))]


func item(dish: StringName) -> ItemDef:
	return _run.items.get_def(dish)


func _dish_name(dish: StringName) -> String:
	return Names.of(_run.items.get_def(dish))
#endregion


#region 换一件（[JointTrade]）
## 二档起：最近进过的另一家店 {"node", "quotes"}（没有 = 空）
func other_shop() -> Dictionary:
	if tier >= 2:
		for i in range(shops.size() - 1, -1, -1):
			if int(shops[i]["node"]) != where():
				return shops[i]
	return {}


func assay(crystal: int, target: StringName) -> String:
	return _spent(JointTrade.assay(_run, tier, crystal, target) if service == JointServices.ASSAY and why_not() == "" else "")


func split(gland: int, target: StringName) -> String:
	return _spent(JointTrade.split(_run, tier, gland, target) if service == JointServices.GLAND and why_not() == "" else "")


## 三档：原件留着，标出一处可能有 [param target] 的战斗点
func track(gland: int, target: StringName) -> String:
	var inst := _run.board.get_item(gland)
	if service != JointServices.GLAND or tier < 3 or why_not() != "" or not JointTrade.glands(_run).has(inst) or not JointTrade.others(_run, inst).has(target):
		return ""
	var at := JointTrade.lair(_run, target)
	if at < 0:
		return ""
	marks = [{"node": at, "want": String(target)}]
	return _spent(UiText.t("joint.marked"))
#endregion


#region 神坛上的两种（[JointAltar]）
func run_state() -> RunState:
	return _run


func rite(crystal: int, target: int) -> String:
	return _spent(JointAltar.rite(_run, tier, crystal, target) if service == JointServices.RITE and why_not() == "" else "")


func lamp(food: int, picks: Array[int]) -> String:
	return _spent(JointAltar.lamp(_run, tier, food, picks) if service == JointServices.LAMP and why_not() == "" else "")


func _spent(said: String) -> String:
	if said != "":
		used = true
		updated.emit()
	return said
#endregion


## 现在用不了的原因（空 = 能用）
func why_not() -> String:
	if paused or used:
		return UiText.t("joint.used")
	if is_route():
		return UiText.t("joint.no_place") if places().is_empty() else ""
	if service == JointServices.RITE:
		return JointAltar.rite_why(_run, tier)
	if service == JointServices.LAMP:
		return JointAltar.lamp_why(_run, tier)
	if service == JointServices.ECOLOGY:
		return UiText.t("joint.no_beast") if JointTrail.beasts(_run).is_empty() else ""
	if service == JointServices.TRAIL:
		return UiText.t("joint.no_way") if JointTrail.ways(_run).is_empty() else UiText.t("joint.need_crop") if JointMarket.crops(_run).is_empty() else ""
	if service == JointServices.SEEDS:
		return JointMarket.seeds_why(_run, tier)
	if service == JointServices.ORDER:
		return JointMarket.order_why(_run)
	if service == JointServices.ASSAY:
		return JointTrade.assay_why(_run, tier)
	if service == JointServices.IMPRINT:
		return UiText.t("joint.in_bench")
	if not _at_rest():
		return UiText.t("joint.at_rest")
	if service == JointServices.GLAND:
		return JointTrade.split_why(_run, tier)
	var ids := {}
	for i in ingredients():
		ids[i.def.id] = true
	return UiText.t("joint.need_food") if ids.size() < NEED else ""


## 地图上那颗钮还要不要：没用过，或者还留着一份饭
func alive() -> bool:
	return not paused and service not in [&"", JointServices.IMPRINT] and (not used or kept != &"" or can_lock())


## 状态里的行
func rows() -> Array[Dictionary]:
	if paused or service == &"":
		return []
	var out: Array[Dictionary] = []
	if kept != &"":
		out.append({"name": JointServices.name_of(service), "side": UiText.t("joint.kept") % _dish_name(kept), "def": null})
	elif not order.is_empty() and not bool(order["sent"]) and order_line() != "":
		out.append({"name": JointServices.name_of(service), "side": order_line(), "def": null})
	elif not used and want != &"":
		out.append({"name": JointServices.name_of(service), "side": UiText.t("joint.seek") % _dish_name(want), "def": null})
	elif not used:
		out.append({"name": JointServices.name_of(service), "side": UiText.t("joint.unused"), "def": JointServices.text_of(service, tier)})
	return out


func to_dict() -> Dictionary:
	return {"service": String(service), "tier": tier, "used": used, "marks": marks.duplicate(true), "kept": String(kept), "kept_at": kept_at, "scouted": scouted,
		"areas": areas.duplicate(true), "detour": detour.duplicate(true), "seen": seen.duplicate(), "order": order.duplicate(true),
		"shops": shops.duplicate(true), "want": String(want)}


func restore(d: Dictionary) -> void:
	service = StringName(String(d.get("service", "")))
	tier = int(d.get("tier", 0))
	used = bool(d.get("used", false))
	kept = StringName(String(d.get("kept", "")))
	kept_at = int(d.get("kept_at", -1))
	scouted = bool(d.get("scouted", false))
	want = StringName(String(d.get("want", "")))
	shops.clear()
	for s in d.get("shops", []):
		if s is Dictionary and s.get("quotes") is Dictionary:
			shops.append(MapGraph.normalize(s))
	marks.clear()
	for m in d.get("marks", []):
		if m is Dictionary:
			marks.append(MapGraph.normalize(m))
	areas.clear()
	for a in d.get("areas", []):
		if a is Dictionary:
			areas.append(MapGraph.normalize(a))
	detour = MapGraph.normalize(d.get("detour", {}))
	order = MapGraph.normalize(d.get("order", {}))
	seen.clear()
	for id_ in d.get("seen", {}):
		seen[int(str(id_))] = String(d["seen"][id_])


func dispose() -> void:
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	if _run != null and _run.events != null and _run.events.shop_opened.is_connected(_on_shop):
		_run.events.shop_opened.disconnect(_on_shop)
	if _run != null and _run.loot_pending.is_connected(_look_in):
		_run.loot_pending.disconnect(_look_in)
		_run.board.changed.disconnect(_look_around)
		_run.storage.changed.disconnect(_look_around)
	super()
