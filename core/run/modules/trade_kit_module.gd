## KIT-03：分猎包、接穗剪、育苗匣在一局里的账 —— 走了几步、用过几次、这一份猎获能不能换。摆法与档位在 [TradeKits]。
##
## - 只数**自己走到**的新地点（[member MapTravel.last_fresh]）；摆法不对时停着不数，不清零。
## - 步数、次数按「哪一种」记，卸下、换同种、升档都不重发；同种带几只时看摆对了的里头最高的那档。
## - 换成什么按这一局的种子定：同档等权、不放回，读档、反复看都不变。先挑、再确认，中间随时可以原样留着。
## - 一件东西只换一次、只标一次；分猎包换过的猎获记着 [constant TradeKits.TOUCHED]，别的效果不要再动它。
## 进度跟这一局的存档走（`modules.trade_kits`）
class_name TradeKitModule
extends RunModule

const ID := &"trade_kits"
const SWAP := "swap"
const MARK := "mark"

## 哪种 → 走了几个新地点、用过几次
var steps: Dictionary = {}
var uses: Dictionary = {}
## 接穗剪这一趟标记过的作物
var marked: Array[String] = []
## 分猎包摆好后打赢的那一场：{"node", "picks"}；换过、或又打了一场就清
var loot: Dictionary = {}
## 挑了还没确认的那一件：{"tool", "uid", "to"（空 = 做标记）}。不存档
var picked: Dictionary = {}
var _wired: NodeEvents = null


static func of(run: RunState) -> TradeKitModule:
	return run.module(ID) as TradeKitModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)
	if run.events != null and _wired != run.events:
		_wired = run.events
		run.events.loot_ready.connect(_on_loot)


func dispose() -> void:
	if _wired != null and _wired.loot_ready.is_connected(_on_loot):
		_wired.loot_ready.disconnect(_on_loot)
	if _run != null and _run.travel != null and _run.travel.moved.is_connected(_on_moved):
		_run.travel.moved.disconnect(_on_moved)
	_wired = null
	super()


func to_dict() -> Dictionary:
	return {"steps": steps.duplicate(), "uses": uses.duplicate(), "marked": marked.duplicate(), "loot": loot.duplicate()}


func restore(d: Dictionary) -> void:
	steps = FieldBagModule._ints(d.get("steps", {}))
	uses = FieldBagModule._ints(d.get("uses", {}))
	loot = FieldBagModule._ints(d.get("loot", {}))
	marked.clear()
	for m in d.get("marked", []):
		marked.append(String(m))


#region 走步与状态
## 棋盘上这一种里说了算的那只：摆对了的先，其次档位高的，再其次 uid 小的；没带 = null
func active(kind: String) -> ItemInstance:
	var best: ItemInstance = null
	var best_key := -1
	if _run == null or _run.board == null:
		return null
	for it: ItemInstance in _run.board.items():
		if TradeKits.kind_of(it.def) != kind or TradeKits.tier_of(it.def).is_empty():
			continue
		var key := (100 if TradeKits.layout_why(_run.board, it, _run.meta) == "" else 0) + it.def.rarity
		if key > best_key or (key == best_key and it.uid < best.uid):
			best = it
			best_key = key
	return best


func steps_left(tool_: ItemInstance) -> int:
	return maxi(0, int(TradeKits.tier_of(tool_.def).get("steps", 0)) - int(steps.get(TradeKits.kind_of(tool_.def), 0)))


func uses_left(tool_: ItemInstance) -> int:
	return maxi(0, int(TradeKits.tier_of(tool_.def).get("uses", 0)) - int(uses.get(TradeKits.kind_of(tool_.def), 0)))


## 还能标几种（换过一件就一种也不能标）
func marks_left(tool_: ItemInstance) -> int:
	return maxi(0, int(TradeKits.tier_of(tool_.def).get("mark", 0)) - marked.size()) if int(uses.get(TradeKits.SHEARS, 0)) == 0 else 0


func _spent(tool_: ItemInstance) -> bool:
	if TradeKits.kind_of(tool_.def) == TradeKits.SHEARS and not marked.is_empty():
		return marks_left(tool_) == 0
	return uses_left(tool_) == 0


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	picked = {}
	if paused or _run == null or intent == null or intent.kind != MoveIntent.STEP or not _run.travel.last_fresh:
		return
	for kind: String in [TradeKits.SHEARS, TradeKits.CASE]:
		var it := active(kind)
		if it != null and not _spent(it) and steps_left(it) > 0 and TradeKits.layout_why(_run.board, it, _run.meta) == "":
			steps[kind] = int(steps.get(kind, 0)) + 1


## 现在用不了的原因（文案键；空 = 能用）。分猎包在战利品屏上用，背包里只说摆没摆对
func why(tool_: ItemInstance) -> String:
	if paused or _run == null or tool_ == null or not _run.board.has_item(tool_.uid) or TradeKits.kind_of(tool_.def) == "":
		return "field.off"
	if _spent(tool_):
		return "field.used"
	var lay := TradeKits.layout_why(_run.board, tool_, _run.meta)
	if lay != "":
		return lay
	if TradeKits.kind_of(tool_.def) == TradeKits.HUNT:
		return "trade.hunt_ready"
	if steps_left(tool_) > 0:
		return "field.walk"
	return "" if not _offers(tool_).is_empty() else "trade.none"


## 该亮记号的
func ready_uids() -> Array[int]:
	var out: Array[int] = []
	for kind: String in [TradeKits.SHEARS, TradeKits.CASE]:
		var it := active(kind)
		if it != null and why(it) == "":
			out.append(it.uid)
	return out


## 悬停多写的一句
func tip_line(inst: ItemInstance) -> String:
	if _run == null or inst == null or TradeKits.kind_of(inst.def) == "" or not _run.board.has_item(inst.uid):
		return ""
	var w := why(inst)
	if w == "field.off":
		return ""
	if w == "":
		return UiText.t("field.ready")
	return UiText.t(w) % steps_left(inst) if w == "field.walk" else TipTone.tell(UiText.t(w), w == "trade.hunt_ready")
#endregion


#region 换作物、做标记
## 能动的那几件：匣里对角的两件，或身上的作物；锁着的、经过手的、叠着的不算
func _crops(tool_: ItemInstance) -> Array[ItemInstance]:
	var from: Array[ItemInstance] = []
	if TradeKits.kind_of(tool_.def) == TradeKits.CASE:
		from = TradeKits.case_pair(_run.board, tool_, _run.meta)
	else:
		for it: ItemInstance in _run.board.items():
			if TradeKits.is_crop(_run.meta, it.def):
				from.append(it)
		from.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return from.filter(_free)


func _free(it: ItemInstance) -> bool:
	return not TradeKits.touched(it) and it.stack_count() == 1 and not it.is_locked_by_player() and not it.is_pinned() and not it.is_issued() and not TempLayers.held(it)


## 同档的别种，按种子抽 [param n] 种：等权、不放回；不够就有几种给几种
func suggestions(kind: String, def: ItemDef, n: int, at: int = 0) -> Array[StringName]:
	var fits := (func(d: ItemDef) -> bool: return TradeKits.is_hide(d)) if kind == TradeKits.HUNT else (func(d: ItemDef) -> bool: return TradeKits.is_crop(_run.meta, d))
	var pool: Array = _run.items.ids_where(func(d: ItemDef) -> bool: return d.id != def.id and d.rarity == def.rarity and bool(fits.call(d)))
	pool.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%d:%s" % [_run.run_seed, kind, at, def.id])
	var out: Array[StringName] = []
	while out.size() < n and not pool.is_empty():
		out.append(StringName(String(pool.pop_at(rng.randi_range(0, pool.size() - 1)))))
	return out


## 这件器具眼下能做的事：[{"uid", "to"（空 = 做标记）}]
func _offers(tool_: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kind := TradeKits.kind_of(tool_.def)
	var seen := {}
	for it in _crops(tool_):
		if seen.has(it.def.id):
			continue     # 同一种带了几件，动哪一件都一样
		seen[it.def.id] = true
		if marked.is_empty() or kind != TradeKits.SHEARS:     # 标过就不能再换
			for to in suggestions(kind, it.def, int(TradeKits.tier_of(tool_.def)["picks"])):
				out.append({"uid": it.uid, "to": to})
		if kind == TradeKits.SHEARS and marks_left(tool_) > 0 and not marked.has(String(it.def.id)):
			out.append({"uid": it.uid, "to": &""})
	return out


## 按钮：没挑 = 每种结果一颗；挑了 = 确认、原样留着
func choices(tool_: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if why(tool_) != "":
		return out
	var offers := _offers(tool_)
	if int(picked.get("tool", 0)) == tool_.uid:
		var now := {"uid": int(picked["uid"]), "to": StringName(picked["to"])}
		if offers.has(now):
			out.append({"label": UiText.t("trade.confirm") % _label(now), "run": confirm.bind(tool_)})
			out.append({"label": UiText.t("trade.keep"), "run": drop_pick})
			return out
	for o in offers:
		var stuck: bool = o["to"] != &"" and spot_for(_run.board, _run.board.get_item(int(o["uid"])), _run.items.get_def(o["to"])).is_empty()
		out.append({"label": _label(o), "run": pick.bind(tool_, o), "why": UiText.t("trade.no_room") if stuck else ""})
	return out


func _label(o: Dictionary) -> String:
	var it := _run.board.get_item(int(o["uid"]))
	if o["to"] == &"":
		return UiText.t("trade.mark") % [Names.of(it.def), TradeKits.GRAFT_CUT]
	return UiText.t("field.lab_act") % [Names.of(it.def), Names.of(_run.items.get_def(o["to"]))]


func pick(tool_: ItemInstance, offer: Dictionary) -> bool:
	if why(tool_) != "" or not _offers(tool_).has(offer):
		return false
	picked = {"tool": tool_.uid, "uid": int(offer["uid"]), "to": offer["to"]}
	return true


func drop_pick() -> void:
	picked = {}


## 确认刚挑的那一样。返回成没成
func confirm(tool_: ItemInstance) -> bool:
	if picked.is_empty() or int(picked["tool"]) != tool_.uid or why(tool_) != "":
		return false
	var offer := {"uid": int(picked["uid"]), "to": StringName(picked["to"])}
	picked = {}
	if not _offers(tool_).has(offer):
		return false
	var it := _run.board.get_item(int(offer["uid"]))
	var kind := TradeKits.kind_of(tool_.def)
	if offer["to"] == &"":
		it.state[TradeKits.GRAFTED] = true
		marked.append(String(it.def.id))
		_run.board.changed.emit()
		return true
	if not replace(_run.board, it, _run.items.get_def(offer["to"])):
		return false
	uses[kind] = int(uses.get(kind, 0)) + 1
	return true
#endregion


#region 就地换成另一种
## 换成 [param def] 摆哪：先原地（四个朝向），再别处空格；都摆不下 = 空
static func spot_for(g: GridInventory, it: ItemInstance, def: ItemDef) -> Dictionary:
	if g == null or it == null or def == null:
		return {}
	for turn in 4:
		var rot := (it.rotation + turn) % 4
		if g.can_place_def(def, it.origin, rot, it.uid):
			return {"origin": it.origin, "rotation": rot}
	var free := g.find_first_fit(def, true)
	return {"origin": free["origin"], "rotation": free["rotation"]} if bool(free["found"]) else {}


## 换掉：编号、来源沿用原来那件。摆不下就不动
func replace(g: GridInventory, it: ItemInstance, def: ItemDef) -> bool:
	var to := spot_for(g, it, def)
	if to.is_empty() or g.remove(it.uid) == null:
		return false
	var back := {"def": it.def, "origin": it.origin, "rotation": it.rotation}
	it.def = def
	if not g.place(it, to["origin"], int(to["rotation"])):
		it.def = back["def"]
		g.put_back(it, back["origin"], int(back["rotation"]))
		return false
	it.state[TradeKits.TOUCHED] = true
	var row: Dictionary = _run.item_sources.get(str(it.uid), {})
	if row.has("def"):
		row["def"] = String(def.id)
	g.changed.emit()
	return true
#endregion


#region 分猎包
## 打赢一场普通兽战：开打时包摆对了、次数还有，这一份猎获就能换。狩猎之神已经剥取过的那一份不能再换（也不扣次数）
func _on_loot(node: MapNode, _corpse: GridInventory) -> void:
	loot = {}
	if paused or _run == null or node == null:
		return
	var fight: Dictionary = _run.events.last_battle
	if String(fight.get("type", "")) != "battle" or int(fight.get("node", -1)) != node.id:
		return
	var foe := _run.enemies.enemy(StringName(String((fight.get("content", {}) as Dictionary).get("enemy", "")))) if _run.enemies != null else null
	if foe == null or foe.species != &"beast":
		return
	if int(_run.last_mechanic.get("hunt_stage2", 0)) + int(_run.last_mechanic.get(HuntDismantle.SPLIT_KEY, 0)) > 0:
		return
	var bag := active(TradeKits.HUNT)
	if bag != null and uses_left(bag) > 0 and TradeKits.layout_why(_run.board, bag, _run.meta) == "":
		loot = {"node": node.id, "picks": int(TradeKits.tier_of(bag.def)["picks"])}


## 这一份猎获里能换的：[{"uid", "to"}]。[param haul] 必须就是等着拿的那一份；包已经丢下 = 不能换
func hunt_offers(haul: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if paused or loot.is_empty() or haul == null or haul != _run.pending_loot or active(TradeKits.HUNT) == null:
		return out
	var seen := {}
	for it: ItemInstance in haul.items():
		if not TradeKits.is_hide(it.def) or not _free(it) or seen.has(it.def.id):
			continue
		seen[it.def.id] = true
		for to in suggestions(TradeKits.HUNT, it.def, int(loot["picks"]), int(loot["node"])):
			if not spot_for(haul, it, _run.items.get_def(to)).is_empty():
				out.append({"uid": it.uid, "to": to})
	return out


func hunt_swap(haul: GridInventory, uid: int, to: StringName) -> bool:
	if not hunt_offers(haul).has({"uid": uid, "to": to}) or not replace(haul, haul.get_item(uid), _run.items.get_def(to)):
		return false
	uses[TradeKits.HUNT] = int(uses.get(TradeKits.HUNT, 0)) + 1
	loot = {}
	return true
#endregion
