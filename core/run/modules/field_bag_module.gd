## BAG-FIELD-01：四只路上办事的背包在一局里的账 —— 带着走了几个新地点、用过几次，和各自办的那件事。摆法判定在 [FieldBags]。
##
## - 只数**自己走到**的新地点（[member MapTravel.last_fresh]）；摆法不对时停着不数，不清零。
## - 步数、次数按「哪一种」记，卸下、换同种、升档都不重发；同种带几只时看摆对了的里头最高的那档。
## - 办成条件够了只在包上亮记号（[method ready_uid]），做不做、选哪个由玩家点（[method choices]），不自己弹窗。
## 进度跟这一局的存档走（`modules.field_bags`）
class_name FieldBagModule
extends RunModule

const ID := &"field_bags"

## 行愿袋办完了（赐福落定）：神坛屏接上，说一句、收屏
signal prayed(line: String)
## 折页图囊看清了一个点：地图屏重画
signal looked(node_id: int)

## 哪种 → 走了几个新地点
var steps: Dictionary = {}
## 哪种 → 用过几次
var uses: Dictionary = {}
## 实验匣用过的地点（金档两次要在两处）
var lab_nodes: Array[int] = []
## 行愿袋换出来、还没选的那一份：{"node", "faith", "options": [uid]}，第一个是神坛原本会赐福的那件
var prayer: Dictionary = {}
## 对开货囊放上桌的一对：{"a", "b", "node", "bonus"}
var bundle: Dictionary = {}
## 成对卖多得的合计（对账用）
var bundle_paid: int = 0


static func of(run: RunState) -> FieldBagModule:
	return run.module(ID) as FieldBagModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)
	if run.events != null:
		if not run.events.shop_opened.is_connected(_on_shop_opened):
			run.events.shop_opened.connect(_on_shop_opened)
		if not run.events.shop_closed.is_connected(_on_shop_closed):
			run.events.shop_closed.connect(_on_shop_closed)


func to_dict() -> Dictionary:
	return {"steps": steps.duplicate(), "uses": uses.duplicate(), "lab_nodes": lab_nodes.duplicate(), "prayer": prayer.duplicate(true),
		"bundle": bundle.duplicate(), "bundle_paid": bundle_paid}


func restore(d: Dictionary) -> void:
	steps = _ints(d.get("steps", {}))
	uses = _ints(d.get("uses", {}))
	lab_nodes.clear()
	for n in d.get("lab_nodes", []):
		lab_nodes.append(int(n))
	prayer = {}
	var p: Dictionary = d.get("prayer", {})
	if not p.is_empty():
		prayer = {"node": int(p.get("node", -1)), "faith": String(p.get("faith", "")), "options": (p.get("options", []) as Array).map(func(v: Variant) -> int: return int(v))}
	bundle = _ints(d.get("bundle", {}))
	bundle_paid = int(d.get("bundle_paid", 0))


static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out


#region 走步与状态
## 棋盘上这一种里说了算的那只：摆对了的先，其次档位高的，再其次 uid 小的；没带 = null
func active(kind: String) -> ItemInstance:
	var best: ItemInstance = null
	var best_key := -1
	if _run == null or _run.board == null:
		return null
	for raw in _run.board.bags():
		var bag := raw as ItemInstance
		if FieldBags.kind_of(bag.def) != kind or FieldBags.tier_of(bag.def).is_empty():
			continue
		var key := (100 if FieldBags.layout_why(_run.board, bag) == "" else 0) + bag.def.rarity
		if key > best_key or (key == best_key and bag.uid < best.uid):
			best = bag
			best_key = key
	return best


func steps_left(bag: ItemInstance) -> int:
	return maxi(0, int(FieldBags.tier_of(bag.def).get("steps", 0)) - int(steps.get(FieldBags.kind_of(bag.def), 0)))


func uses_left(bag: ItemInstance) -> int:
	return maxi(0, int(FieldBags.tier_of(bag.def).get("uses", 0)) - int(uses.get(FieldBags.kind_of(bag.def), 0)))


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if paused or _run == null or intent == null or intent.kind != MoveIntent.STEP or not _run.travel.last_fresh:
		return
	for kind in FieldBags.KINDS:
		var bag := active(kind)
		if bag != null and uses_left(bag) > 0 and steps_left(bag) > 0 and FieldBags.layout_why(_run.board, bag) == "":
			steps[kind] = int(steps.get(kind, 0)) + 1


## 现在办不了的原因（文案键；空 = 能办）。说了算的不是这一只时照样按这一只自己的摆法、档位答
func why(bag: ItemInstance) -> String:
	if paused or _run == null or bag == null or not _run.board.has_item(bag.uid):
		return "field.off"
	var kind := FieldBags.kind_of(bag.def)
	if not (kind == FieldBags.PRAYER and not prayer.is_empty()):     # 已经换出来了：只差选一个
		if uses_left(bag) <= 0:
			return "field.used"
		var lay := FieldBags.layout_why(_run.board, bag)
		if lay != "":
			return lay
		if steps_left(bag) > 0:
			return "field.walk"
	match kind:
		FieldBags.LAB:
			if lab_nodes.has(_run.travel.current_id):
				return "field.lab_elsewhere"
			return "" if not FieldBags.lab_choices(_run.board, bag).is_empty() else "field.lab_none"
		FieldBags.MAP:
			return map_why()
		FieldBags.PRAYER:
			return prayer_why(bag)
		FieldBags.TWIN:
			return twin_why(bag)
	return "field.off"


## 该亮记号的包
func ready_uids() -> Array[int]:
	var out: Array[int] = []
	if paused:
		return out
	for kind in FieldBags.KINDS:
		var bag := active(kind)
		if bag != null and why(bag) == "":
			out.append(bag.uid)
	return out


## 这只包现在能选的几件事：[{"label", "run": Callable}]。办不了 = 空（原因看 [method why]）
func choices(bag: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if why(bag) != "":
		return out
	match FieldBags.kind_of(bag.def):
		FieldBags.LAB:
			for c in FieldBags.lab_choices(_run.board, bag):
				var to := _run.items.get_def(c["to"])
				if to != null:
					out.append({"label": UiText.t("field.lab_act") % [Names.of(_run.board.get_item(int(c["uid"])).def), Names.of(to)], "run": recolor.bind(bag, int(c["uid"]), StringName(c["to"]))})
		FieldBags.MAP:
			var seen := {}
			for id_ in fork()["unknown"]:
				var way := direction_of(_run, int(fork()["at"]), int(id_))
				seen[way] = int(seen.get(way, 0)) + 1
				out.append({"label": UiText.t("field.map_act") % (way if seen[way] == 1 else "%s %d" % [way, seen[way]]), "run": look.bind(bag, int(id_))})
		FieldBags.PRAYER:
			if prayer.is_empty():
				out.append({"label": UiText.t("field.prayer_act") % Names.of(FieldBags.offering_of(_run.board, bag).def), "run": offer.bind(bag)})
			else:
				for uid in prayer_options():
					out.append({"label": UiText.t("field.prayer_pick") % Names.of(_run.holder_of(uid).get_item(uid).def), "run": pray.bind(uid)})
		FieldBags.TWIN:
			out.append({"label": UiText.t("field.twin_act") % twin_bonus(bag), "run": put_pair.bind(bag)})
	return out


## 悬停多写的一句：还差几步、摆法差什么、能办了、用过了
func tip_line(inst: ItemInstance) -> String:
	if _run == null or inst == null or FieldBags.kind_of(inst.def) == "" or not _run.board.has_item(inst.uid):
		return ""
	var none := _map_lacks(FieldBags.kind_of(inst.def))
	if none != "":
		return TipTone.tell(UiText.t(none), false)
	var w := why(inst)
	if w == "field.off":
		return ""
	if w == "":
		return UiText.t("field.ready")
	if w == "field.walk":
		return UiText.t(w) % steps_left(inst)
	return TipTone.tell(UiText.t(w), false)


## 这张图上根本没地方用的（没有店、没有神坛）
func _map_lacks(kind: String) -> String:
	if kind == FieldBags.TWIN and KitModule.shop_count(_run.map) == 0:
		return "field.no_shop_map"
	if kind == FieldBags.PRAYER:
		if not _run.map.nodes.values().any(func(n: MapNode) -> bool: return NodeEvents.effective_type(n) == &"rest"):
			return "field.no_altar_map"
	return ""


func _spend(kind: String) -> void:
	uses[kind] = int(uses.get(kind, 0)) + 1
#endregion


#region 实验匣
## 把匣里这颗晶石换成 [param to]（同档、位置与磨损都不动），返回成没成
func recolor(bag: ItemInstance, uid: int, to: StringName) -> bool:
	if why(bag) != "" or not FieldBags.lab_choices(_run.board, bag).any(func(c: Dictionary) -> bool: return int(c["uid"]) == uid and StringName(c["to"]) == to):
		return false
	var def := _run.items.get_def(to)
	if def == null:
		return false
	var inst := _run.board.get_item(uid)
	inst.def = def
	inst.state[FieldBags.RECOLORED] = true
	_spend(FieldBags.LAB)
	steps[FieldBags.LAB] = 0     # 金档第二次：再走够步数
	lab_nodes.append(_run.travel.current_id)
	_run.board.changed.emit()
	return true
#endregion


#region 折页图囊
## 往前第一处岔路：{"at": 岔口的点（-1 = 没有）, "ways": [没走过的下一点], "unknown": [其中还看不透的]}。只有一条没走过的路就顺着往前找
func fork() -> Dictionary:
	var out := {"at": -1, "ways": [], "unknown": []}
	if _run == null or _run.map == null or _run.travel == null:
		return out
	var at := _run.travel.current_id
	var been := {}
	while at >= 0 and not been.has(at):
		been[at] = true
		var ways: Array = _run.map.neighbors(at).filter(func(n: int) -> bool: return not been.has(n) and not _run.travel.arrivals.has(n) and not _run.map.get_node(n).is_visited())
		if ways.is_empty():
			break
		if ways.size() > 1:
			ways.sort()
			out["at"] = at
			out["ways"] = ways
			out["unknown"] = ways.filter(func(n: int) -> bool: return NodeEvents.is_unread(_run.map.get_node(n)))
			break
		at = int(ways[0])
	return out


func map_why() -> String:
	var f := fork()
	if int(f["at"]) < 0:
		return "field.map_no_fork"
	return "" if not (f["unknown"] as Array).is_empty() else "field.map_known"


## 看清岔路上 [param node_id] 是哪一类点：看过就锁住，走上去一定是它；里面有什么不说
func look(bag: ItemInstance, node_id: int) -> bool:
	if why(bag) != "" or not (fork()["unknown"] as Array).has(node_id):
		return false
	var node := _run.map.get_node(node_id)
	_run.events.peek(node)
	node.content["seen_ahead"] = true
	_spend(FieldBags.MAP)
	looked.emit(node_id)
	return true


## 从一个地点看过去的方向（八向）；没有布局坐标时用点号
static func direction_of(run: RunState, from: int, to: int) -> String:
	if not run.map_positions.has(from) or not run.map_positions.has(to):
		return str(to)
	var v: Vector2 = run.map_positions[to] - run.map_positions[from]
	return UiText.t("field.dir_%d" % posmod(roundi(v.angle() / (PI / 4.0)), 8))
#endregion


#region 行愿袋
func prayer_why(bag: ItemInstance) -> String:
	var altar := AltarModule.of(_run)
	if altar == null or not _run.faith_bless:
		return "field.prayer_locked"
	if not altar.is_open():
		return "field.prayer_no_altar"
	if altar.aided_by_other(FieldBags.PRAYER):
		return "altar.aided"
	if not prayer.is_empty():
		if int(prayer["node"]) != altar.node or StringName(String(prayer["faith"])) != _run.active_faith_id():
			return "field.used"
		return "" if not prayer_options().is_empty() else "field.used"
	return "" if not _alternates(FieldBags.offering_of(_run.board, bag)).is_empty() else "field.prayer_none"


## 还能选的（换出来以后被卖掉、扔掉、已经赐福的不列）
func prayer_options() -> Array[int]:
	var out: Array[int] = []
	for v in prayer.get("options", []):
		var home := _run.holder_of(int(v))
		if home != null and _can_bless(home.get_item(int(v))):
			out.append(int(v))
	return out


func _can_bless(inst: ItemInstance) -> bool:
	return inst != null and not TempLayers.held(inst) and Blessings.variant_of(_run.items, inst.def.id, _run.active_faith_id()) != null


## 供品交出去之后，神坛原本会赐福的那件（和 [AltarBlessPerk] 同一个挑法）
func _original(gift: ItemInstance) -> ItemInstance:
	var god := _run.active_faith_id()
	var inst := Blessings.best_candidate(_run.board, _run.items, god, gift)
	return inst if inst != null else Blessings.best_candidate(_run.storage, _run.items, god, gift)


## 除了原本那件，还能赐福的别种东西（同种只留一件）。供品自己不算
func _alternates(gift: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var first := _original(gift)
	if first == null:
		return out
	var kinds := {first.def.id: true}
	var all: Array = _run.board.items() + _run.storage.items()
	all.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for raw in all:
		var it := raw as ItemInstance
		if it != gift and not kinds.has(it.def.id) and _can_bless(it):
			kinds[it.def.id] = true
			out.append(it)
	return out


## 献上供品，换出别的赐福选择（按这一局的种子抽，不放回）。没有别的可选时不收供品
func offer(bag: ItemInstance) -> bool:
	if why(bag) != "" or not prayer.is_empty():
		return false
	var gift := FieldBags.offering_of(_run.board, bag)
	var pool := _alternates(gift)
	var options: Array = [_original(gift).uid]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:prayer_pouch:%d" % [_run.run_seed, _run.travel.current_id])
	for _i in int(FieldBags.tier_of(bag.def)["more"]):
		if not pool.is_empty():
			options.append((pool.pop_at(rng.randi_range(0, pool.size() - 1)) as ItemInstance).uid)
	_spend(FieldBags.PRAYER)
	AltarModule.of(_run).aid(FieldBags.PRAYER)
	prayer = {"node": _run.travel.current_id, "faith": String(_run.active_faith_id()), "options": options}
	preload("res://core/run/scavenger_bundle.gd").take_one(_run.board, gift.uid)     # CHK-1225-157
	return true


## 选定一件赐福：占掉这座神坛的那一次机会，和神坛自己的赐福是同一份
func pray(uid: int) -> bool:
	var altar := AltarModule.of(_run)
	if paused or altar == null or prayer.is_empty() or not altar.is_open() or int(prayer["node"]) != altar.node or not prayer_options().has(uid):
		return false
	var line := altar.bless_pick(uid)
	if line == "":
		return false
	prayer = {}
	prayed.emit(line)
	return true
#endregion


#region 对开货囊
## 能成对卖的：这一趟拾取的普通货，没改动过
func _is_goods(inst: ItemInstance) -> bool:
	var source := String((_run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))
	return KitModule.SEAL_FROM.has(source) and not inst.def.is_bag and not inst.def.is_blessed() and not inst.state.has(FieldBags.RECOLORED) and not TempLayers.held(inst)


func twin_why(bag: ItemInstance) -> String:
	var shop := _run.events.current_shop if _run.events != null else null
	if shop == null:
		return "field.twin_no_shop"
	var kits := KitModule.of(_run)
	for it in FieldBags.twin_pair(_run.board, bag):
		if not _is_goods(it):
			return "field.twin_goods"
		if kits != null and kits.seals.has(str(it.uid)):
			return "field.twin_sealed"
		if shop.refuse_reason(it) != "" or shop.sell_price_of(it.def, it) <= 0:
			return "field.twin_goods"
	return ""


## 成对卖多得多少：两件在这家的卖价加起来按档位百分比，向下取整，不超过上限
func twin_bonus(bag: ItemInstance) -> int:
	var shop := _run.events.current_shop
	var sum := 0
	for it in FieldBags.twin_pair(_run.board, bag):
		sum += shop.sell_price_of(it.def, it)
	var t := FieldBags.tier_of(bag.def)
	return mini(int(t["cap"]), floori(sum * int(t["pct"]) / 100.0))


## 两件一起放上桌（放不下就都不放）。成交时两件都在才补钱
func put_pair(bag: ItemInstance) -> bool:
	if why(bag) != "":
		return false
	var shop := _run.events.current_shop
	var pair := FieldBags.twin_pair(_run.board, bag)
	var bonus := twin_bonus(bag)
	var from := pair[0].origin
	var turn := pair[0].rotation
	if not InventoryService.transfer_auto(_run.board, pair[0].uid, shop.board):
		return false
	if not InventoryService.transfer_auto(_run.board, pair[1].uid, shop.board):
		shop.board.remove(pair[0].uid)
		_run.board.place(pair[0], from, turn)
		return false
	bundle = {"a": pair[0].uid, "b": pair[1].uid, "node": shop.node.id if shop.node != null else -1, "bonus": bonus}
	return true


## 这件正成对摆在桌上（封蜡秤不再加价）
func is_bundled(inst: ItemInstance) -> bool:
	return inst != null and not bundle.is_empty() and (int(bundle["a"]) == inst.uid or int(bundle["b"]) == inst.uid)


func _on_shop_opened(_node: MapNode, session: ShopSession) -> void:
	if session != null and not session.dealt.is_connected(_on_dealt):
		session.dealt.connect(_on_dealt)


func _on_shop_closed(_node: MapNode) -> void:
	bundle = {}


func _on_dealt(_got: Array, gave: Array, _paid: int, _change: int) -> void:
	if bundle.is_empty():
		return
	var sold := gave.filter(func(it: ItemInstance) -> bool: return is_bundled(it)).size()
	if sold == 2 and not paused and _run.wallet != null and active(FieldBags.TWIN) != null:
		bundle_paid += _run.wallet.earn(int(bundle["bonus"]), &"twin_sack")
		_spend(FieldBags.TWIN)
	if sold > 0:
		bundle = {}     # 只卖了一件：不成对
#endregion


func dispose() -> void:
	if _run != null:
		if _run.travel != null and _run.travel.moved.is_connected(_on_moved):
			_run.travel.moved.disconnect(_on_moved)
		if _run.events != null and _run.events.shop_opened.is_connected(_on_shop_opened):
			_run.events.shop_opened.disconnect(_on_shop_opened)
			_run.events.shop_closed.disconnect(_on_shop_closed)
	super()
