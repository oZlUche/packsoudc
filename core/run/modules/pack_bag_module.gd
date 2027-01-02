## BAG-PACK-02：炼金背囊、无底袋、探险日志袋、救援背囊在一局里的账和各自办的事。摆法判定在 [PackBags]，折起来的材料在 [FoldedGoods]。
##
## - 炼金背囊的步数跟着「哪两件」走：分开、换了一件就从头数；次数、日志、救援按「哪一种」记，换同种、升档都不重发。
## - 办成条件够了只在包上亮记号（[method ready_uids]），做不做、选哪个由玩家点（[method choices]）。
## 进度跟这一局的存档走（`modules.pack_bags`）
class_name PackBagModule
extends RunModule

## 说给玩家的一句（井口袋掉了东西）
signal said(text: String)

const ID := &"pack_bags"
## 探险日志袋认的四类事
const DEEDS: Array[String] = ["search", "shop", "rest", "battle"]

## 哪种 → 用过几次
var uses: Dictionary = {}
## 炼金背囊：「小 uid:大 uid」→ 挨着走了几个新地点
var pair_steps: Dictionary = {}
## 日志袋：带着它做过的几类事
var deeds: Array[String] = []
## 救援背囊用过的休息点
var rescue_nodes: Array[int] = []


static func of(run: RunState) -> PackBagModule:
	return run.module(ID) as PackBagModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	_link(run.travel, &"moved", _on_moved)
	_link(run, &"stepped", _on_stepped)     # 走完了才掉：这时脚下已经是新地点的地面
	_link(run.events, &"search_closed", _on_search_closed)
	_link(run.events, &"shop_opened", _on_shop_opened)
	_link(run.events, &"rested", _on_rested)
	_link(run.events, &"battle_finished", _on_battle_finished)
	_link(run.board, &"changed", _on_board_changed)


static func _link(from: Object, sig: StringName, to: Callable) -> void:
	if from != null and not from.is_connected(sig, to):
		from.connect(sig, to)


static func _unlink(from: Object, sig: StringName, to: Callable) -> void:
	if from != null and from.is_connected(sig, to):
		from.disconnect(sig, to)


func to_dict() -> Dictionary:
	return {"uses": uses.duplicate(), "pair_steps": pair_steps.duplicate(), "deeds": deeds.duplicate(), "rescue_nodes": rescue_nodes.duplicate()}


func restore(d: Dictionary) -> void:
	uses = _ints(d.get("uses", {}))
	pair_steps = _ints(d.get("pair_steps", {}))
	deeds.clear()
	for k in d.get("deeds", []):
		if DEEDS.has(String(k)):
			deeds.append(String(k))
	rescue_nodes.clear()
	for n in d.get("rescue_nodes", []):
		rescue_nodes.append(int(n))


static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[String(k)] = int(d[k])
	return out


#region 状态
## 棋盘上这一种里档位最高的那只（同档 uid 小的）；没带 = null
func active(kind: String) -> ItemInstance:
	var best: ItemInstance = null
	if _run == null or _run.board == null:
		return null
	for raw in _run.board.bags():
		var bag := raw as ItemInstance
		if PackBags.kind_of(bag.def) != kind or PackBags.tier_of(bag.def).is_empty():
			continue
		if best == null or bag.def.rarity > best.def.rarity or (bag.def.rarity == best.def.rarity and bag.uid < best.uid):
			best = bag
	return best


func uses_left(bag: ItemInstance) -> int:
	return maxi(0, int(PackBags.tier_of(bag.def).get("uses", 0)) - int(uses.get(PackBags.kind_of(bag.def), 0)))


## 现在办不了的原因（文案键；空 = 能办）
func why(bag: ItemInstance) -> String:
	if paused or _run == null or bag == null or not _run.board.has_item(bag.uid):
		return "field.off"
	match PackBags.kind_of(bag.def):
		PackBags.ALCHEMY:
			if uses_left(bag) <= 0:
				return "field.used"
			var pairs := brews(bag)
			if pairs.is_empty():
				return "pack.alchemy_none"
			return "" if pairs.any(func(p: Dictionary) -> bool: return int(p["left"]) <= 0) else "field.walk"
		PackBags.SACK:
			return "" if not fold_groups(bag).is_empty() else ("pack.sack_full" if parcel(bag) != null else "pack.sack_none")
		PackBags.RESCUE:
			return rescue_why(bag)
	return "field.off"


## 该亮记号的包
func ready_uids() -> Array[int]:
	var out: Array[int] = []
	if paused:
		return out
	for kind in [PackBags.ALCHEMY, PackBags.SACK, PackBags.RESCUE]:
		var bag := active(kind)
		if bag != null and why(bag) == "":
			out.append(bag.uid)
	return out


## 这只包现在能选的几件事：[{"label", "run": Callable}]
func choices(bag: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if paused or _run == null or bag == null or not _run.board.has_item(bag.uid):
		return out
	match PackBags.kind_of(bag.def):
		PackBags.ALCHEMY:
			for p in brews(bag) if uses_left(bag) > 0 else []:
				if int(p["left"]) <= 0:
					out.append({"label": UiText.t("pack.alchemy_act") % [_name(int(p["a"])), _name(int(p["b"])), Names.of(p["output"])], "run": brew.bind(bag, int(p["a"]), int(p["b"]))})
		PackBags.SACK:
			for g in fold_groups(bag):
				var first := _run.board.get_item(int(g["uids"][0]))
				var key := "pack.sack_more" if g["more"] else "pack.sack_fold"
				out.append({"label": UiText.t(key) % [(g["uids"] as Array).size(), Names.of(first.def)], "run": fold.bind(bag, g["uids"])})
			var held := parcel(bag)
			if held != null and unfold_why(held) == "":
				out.append({"label": UiText.t("pack.sack_unfold") % Names.of(held.def), "run": unfold.bind(held)})
		PackBags.RESCUE:
			if why(bag) == "":
				for it in PackBags.meals(_run.board, bag):
					for meal in ([PackBags.RATION, PackBags.SOUP] if PackBags.tier_of(bag.def)["soup"] else [PackBags.RATION]):
						out.append({"label": UiText.t("pack.rescue_act") % [Names.of(it.def), Names.of(_run.items.get_def(meal))], "run": donate.bind(bag, it.uid, meal)})
	return out


## 悬停多写的话：差什么、能办了、日志袋看到的出口
func tip_line(inst: ItemInstance) -> String:
	if _run == null or paused or inst == null or not _run.board.has_item(inst.uid):
		return ""
	if FoldedGoods.held(inst):
		return TipTone.tell(UiText.t("line.baled" if FoldedGoods.baled(inst) else "pack.folded"), FoldedGoods.baled(inst))
	match PackBags.kind_of(inst.def):
		"":
			return ""
		PackBags.JOURNAL:
			return "\n".join(journal_lines(inst))
	var w := why(inst)
	if w == "":
		return UiText.t("field.ready")
	if w == "field.walk":
		return UiText.t(w) % (brews(inst).map(func(p: Dictionary) -> int: return int(p["left"])).min() as int)
	return TipTone.tell(UiText.t(w), w == "pack.sack_full")


func _name(uid: int) -> String:
	return Names.of(_run.board.get_item(uid).def)


## 能动用的：没被店里、行商的货占着
func _free(it: ItemInstance) -> bool:
	return not ShopSession.blocks(_run, it.uid) and not _run._merchant_owns(it.uid)


## BAG-PACK-04：井口袋的洞边挨着的东西不够了，悬着的那件走到这里掉在地上
func _drop_loose() -> void:
	if _run == null or _run.board == null:
		return
	for it in OddBags.loose(_run.board):
		if _run.board.keeps(it.uid) or not _run.storage.can_admit(it.def):
			continue
		_run.board.remove(it.uid)
		_run.storage.admit(it)
		said.emit(UiText.t("tip.odd_well_fell") % Names.of_item(it))


func _on_stepped(_node: int, reason: StringName) -> void:
	if reason != &"wait":
		_drop_loose()


func _on_moved(intent: MoveIntent, _first: bool) -> void:
	if paused or _run == null or intent == null or intent.kind != MoveIntent.STEP or not _run.travel.last_fresh:
		return
	var bag := active(PackBags.ALCHEMY)
	var now := {}
	if bag != null and uses_left(bag) > 0:
		for p in brews(bag):
			now[_pair_key(p)] = int(pair_steps.get(_pair_key(p), 0)) + 1
	pair_steps = now
#endregion


#region 炼金背囊
static func _pair_key(p: Dictionary) -> String:
	return "%d:%d" % [int(p["a"]), int(p["b"])]


## 袋里挨着、合得成的每一对：[{"a", "b", "output": 成品定义, "left": 还差几步}]
func brews(bag: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var crafting := CraftingModule.of(_run)
	if crafting == null:
		return out
	for pair in PackBags.neighbours(_run.board, bag):
		var a := _run.board.get_item(int(pair[0]))
		var b := _run.board.get_item(int(pair[1]))
		if not _free(a) or not _free(b):
			continue
		var seen := crafting.preview(a, b)
		if seen.is_empty() or String(seen["resolution"]["status"]) != FusionResolve.READY:
			continue
		var p := {"a": a.uid, "b": b.uid, "output": seen["output"]}
		p["left"] = maxi(0, int(PackBags.tier_of(bag.def)["steps"]) - int(pair_steps.get(_pair_key(p), 0)))
		out.append(p)
	return out


## 合：和拖放合成走同一个入口，成品落不下就不扣料、不算次数
func brew(bag: ItemInstance, a: int, b: int) -> bool:
	if why(bag) != "":
		return false
	for p in brews(bag):
		if int(p["a"]) != a or int(p["b"]) != b or int(p["left"]) > 0:
			continue
		if not bool(CraftingModule.of(_run).fuse(a, b, (p["output"] as ItemDef).id)["ok"]):
			return false
		uses[PackBags.ALCHEMY] = int(uses.get(PackBags.ALCHEMY, 0)) + 1
		pair_steps.erase(_pair_key(p))
		return true
	return false
#endregion


#region 无底袋
## 袋里折着的那一组；没有 = null
func parcel(bag: ItemInstance) -> ItemInstance:
	for uid in _run.board.contents_of(bag.uid):
		if FoldedGoods.held(_run.board.get_item(uid)) and not FoldedGoods.baled(_run.board.get_item(uid)):
			return _run.board.get_item(uid)
	return null


## 棋盘上随便哪儿折着的（一趟同时只能折一组）
func _any_parcel() -> ItemInstance:
	for raw in _run.board.items():
		if FoldedGoods.held(raw as ItemInstance) and not FoldedGoods.baled(raw as ItemInstance):
			return raw as ItemInstance
	return null


## 能折的几组：[{"uids", "more": 是不是往现有的那组里加}]。袋里的先折；袋里得有一格落脚
func fold_groups(bag: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cap := int(PackBags.tier_of(bag.def)["group"])
	var held := _any_parcel()
	if held != null and parcel(bag) != held:
		return out
	var inside := _run.board.contents_of(bag.uid)
	var goods: Array = _run.board.items().filter(func(it: ItemInstance) -> bool: return FoldedGoods.can_fold(it) and _free(it))
	goods.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.uid < b.uid if inside.has(a.uid) == inside.has(b.uid) else inside.has(a.uid))
	if held != null:
		var unit := preload("res://core/run/scavenger_bundle.gd").single(held, held.uid)
		var more: Array = goods.filter(func(it: ItemInstance) -> bool: return FoldedGoods.same(unit, it)).slice(0, maxi(0, cap - held.stack_count()))
		if not more.is_empty():
			out.append({"uids": more.map(func(it: ItemInstance) -> int: return it.uid), "more": true})
		return out
	var groups: Array[Array] = []
	for it: ItemInstance in goods:
		var found := false
		for g in groups:
			if FoldedGoods.same(g[0], it):
				g.append(it)
				found = true
				break
		if not found:
			groups.append([it])
	for g in groups:
		if g.size() < 2:
			continue
		var uids: Array = g.slice(0, cap).map(func(it: ItemInstance) -> int: return it.uid)
		if _foothold(bag, uids) != NOWHERE:
			out.append({"uids": uids, "more": false})
	return out


const NOWHERE := Vector2i(-1, -1)


## 折好的那一格落在哪：袋里空着的、或那几件自己让出来的第一格
func _foothold(bag: ItemInstance, uids: Array) -> Vector2i:
	for c in bag.cells():
		var uid := _run.board.cell_uid(bag.origin + c)
		if uid == GridInventory.EMPTY_UID or uids.has(uid):
			return bag.origin + c
	return NOWHERE


func fold(bag: ItemInstance, uids: Array) -> bool:
	if paused or not fold_groups(bag).any(func(g: Dictionary) -> bool: return g["uids"] == uids):
		return false
	var board := _run.board
	var held := parcel(bag)
	var spot := _foothold(bag, uids) if held == null else held.origin
	board.begin_batch()
	var taken: Array = uids.duplicate()
	if held == null:
		held = board.remove(int(taken.pop_front()))
		for uid in taken:
			board.remove(int(uid))
		FoldedGoods.fold(held, taken)
		held.state.erase(BoardVow.SPOT_KEY)     # 折成了一格，位置重新定
		board.place(held, spot)
	else:
		for uid in taken:
			board.remove(int(uid))
		FoldedGoods.fold(held, taken)
	board.end_batch()
	board.touch()
	return true


## 展不开的原因（空 = 展得开）
func unfold_why(held: ItemInstance) -> String:
	if paused or not FoldedGoods.held(held) or not _run.board.has_item(held.uid):
		return "field.off"
	var trial := _run.board.layout_copy()
	trial.remove(held.uid)
	for unit in _units(held):
		if not trial.try_add(unit, true):
			return "pack.sack_no_room"
	return ""


## 展开：每件都要在棋盘上有地方，差一件就都不动
func unfold(held: ItemInstance) -> bool:
	if unfold_why(held) != "":
		return false
	_run.board.begin_batch()
	_run.board.remove(held.uid)
	for unit in _units(held):
		_run.board.try_add(unit, true)
	_run.board.end_batch()
	return true


static func _units(held: ItemInstance) -> Array[ItemInstance]:
	return preload("res://core/run/scavenger_bundle.gd").unpack(held)


## 折着的东西不在无底袋里了（换了包、挪到别的包）：散开，棋盘上放不下的落在地上
func _on_board_changed() -> void:
	if not paused and (_loose() != null or not _lones().is_empty()):
		settle.call_deferred()     # 换包中途也会报改动：等这一下摆完再看


func _loose() -> ItemInstance:
	var held := _any_parcel()
	if held == null:
		return null
	var bag := _run.board.get_item(_run.board.bag_of(held.uid))
	return held if bag == null or PackBags.kind_of(bag.def) != PackBags.SACK else null


## 折着的被用到只剩一件：不用再折着了
func _lones() -> Array:
	return _run.board.items().filter(func(i: ItemInstance) -> bool: return FoldedGoods.held(i) and i.stack_count() < 2)


## CHK-1225-180：手上正拿着东西的那个拖拽层（没有 = null）。空出来的格子是给手上那件留的，等放下再展开
static func _hand() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	for d in tree.get_nodes_in_group(&"drag_layers") if tree != null else []:
		if bool(d.call(&"is_dragging")):
			return d
	return null


func _on_put_down(_uid: int, _dropped: bool) -> void:
	settle.call_deferred()


func settle() -> void:
	if _run == null or _run.board == null or paused:
		return
	var lones := _lones()
	var hand := _hand() if not lones.is_empty() else null
	if hand != null and not hand.is_connected(&"drag_finished", _on_put_down):
		hand.connect(&"drag_finished", _on_put_down, CONNECT_ONE_SHOT)
	for lone: ItemInstance in lones if hand == null else []:
		unfold(lone)     # CHK-1225-108：摆得下就自己展开；摆不下先折着，腾出地方再展
	var held := _loose()
	if held == null:
		return
	_run.board.begin_batch()
	_run.board.remove(held.uid)
	for unit in _units(held):
		if not _run.board.try_add(unit, true):
			_run.storage.admit(unit)
	_run.board.end_batch()
#endregion


#region 探险日志袋
func _note(deed: String) -> void:
	if not paused and not deeds.has(deed) and active(PackBags.JOURNAL) != null:
		deeds.append(deed)


func _on_search_closed(_node: MapNode, _haul: GridInventory, reason: StringName) -> void:
	if reason in [&"left", &"exhausted"]:
		_note("search")


func _on_shop_opened(_node: MapNode, session: ShopSession) -> void:
	if session != null:
		_link(session, &"dealt", _on_dealt)


func _on_dealt(got: Array, _gave: Array, _paid: int, _change: int) -> void:
	if not got.is_empty():
		_note("shop")


func _on_rested(_node: MapNode, _restored: int) -> void:
	_note("rest")


func _on_battle_finished(node: MapNode, _result: BattleResult, won: bool) -> void:
	if won and NodeEvents.effective_type(node) != &"core":
		_note("battle")


## 记了几类事就看到第几层（两类起），不超过这只包的档
func journal_level(bag: ItemInstance) -> int:
	return clampi(deeds.size() - 1, 0, int(PackBags.tier_of(bag.def).get("level", 0)))


## 已知、没关、走得到的出口：[{"id", "steps", "cost": 倒计时要走多少, "fee"}]，近的在前
func exits() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	var cost := _costs()
	for id_ in _run.map.node_ids():
		var node := _run.map.get_node(id_)
		if NodeEvents.effective_type(node) == &"extract" and _run.intel_visible(id_) and dist.has(id_) and not _run.hooks.extract_closed(node):
			out.append({"id": id_, "steps": int(dist[id_]), "cost": int(cost.get(id_, 0)), "fee": PaidExtracts.fee_of(node)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["steps"]) < int(b["steps"]) if a["steps"] != b["steps"] else int(a["id"]) < int(b["id"]))
	return out


## 花得少的在前；一样多时步子少的在前（只免前几步的，步子也是钱）
static func _nearer(a: WalkAhead, b: WalkAhead) -> bool:
	return _spend(a) < _spend(b) or (_spend(a) == _spend(b) and a.gone < b.gone)


static func _spend(walk: WalkAhead) -> int:
	return walk.countdown() if walk.countdown() >= 0 else walk.actions()


## 从脚下到每个点最省的倒计时（按现在的负重和免费步算，见 [WalkAhead]）
func _costs() -> Dictionary:
	var travel := _run.travel
	var best := {travel.current_id: WalkAhead.from(travel, _run)}
	var done := {}
	while true:
		var at := -1
		for k: int in best:
			if not done.has(k) and (at < 0 or _nearer(best[k], best[at])):
				at = k
		if at < 0:
			break
		done[at] = true
		for next in _run.map.neighbors(at):
			var intent := MapNavigator.resolve_step(_run.map, at, next)
			if intent == null or done.has(next):
				continue
			var walk: WalkAhead = (best[at] as WalkAhead).copy()
			walk.step(intent)
			if not best.has(next) or _nearer(walk, best[next]):
				best[next] = walk
	var out := {}
	for k: int in best:
		out[k] = _spend(best[k])
	return out


func journal_lines(bag: ItemInstance) -> PackedStringArray:
	var out := PackedStringArray()
	var done := DEEDS.filter(func(k: String) -> bool: return deeds.has(k)).map(func(k: String) -> String: return UiText.t("pack.deed_%s" % k))
	out.append(UiText.t("pack.journal_done") % UiText.t("pack.sep").join(done) if not done.is_empty() else UiText.t("pack.journal_empty"))
	var level := journal_level(bag)
	if level < 1:
		return out
	var all := exits()
	if all.is_empty():
		out.append(UiText.t("pack.no_exit"))
		return out
	var here := _run.travel.current_id
	if level == 1:
		out.append(UiText.t("pack.exit_near") % [FieldBagModule.direction_of(_run, here, int(all[0]["id"])), int(all[0]["steps"])])
		return out
	var cheapest: int = all.map(func(e: Dictionary) -> int: return int(e["cost"])).min()
	for e in all:
		var line := UiText.t("pack.exit_row") % [FieldBagModule.direction_of(_run, here, int(e["id"])), int(e["steps"]), int(e["cost"])]
		if int(e["cost"]) > cheapest:
			line += UiText.t("pack.exit_more") % (int(e["cost"]) - cheapest)
		if level >= 3:
			line += UiText.t("pack.exit_fee") % int(e["fee"]) if int(e["fee"]) > 0 else UiText.t("pack.exit_free")
		out.append(line)
	return out
#endregion


#region 救援背囊
func rescue_why(bag: ItemInstance) -> String:
	if uses_left(bag) <= 0:
		return "field.used"
	var pair := PackBags.meals(_run.board, bag)
	if pair.is_empty() or not pair.all(_free):
		return "pack.rescue_layout"
	if not Roast.at_fire(_run):
		return "pack.rescue_where"
	if rescue_nodes.has(_run.travel.current_id):
		return "pack.rescue_elsewhere"
	var food := FoodModule.of(_run)
	return "" if food != null and not food.paused else "field.off"


## 分一份给伤员，换来的餐食当场吃掉
func donate(bag: ItemInstance, uid: int, meal: StringName) -> bool:
	if why(bag) != "" or not PackBags.meals(_run.board, bag).any(func(it: ItemInstance) -> bool: return it.uid == uid):
		return false
	if meal != PackBags.RATION and not (meal == PackBags.SOUP and bool(PackBags.tier_of(bag.def)["soup"])):
		return false
	uses[PackBags.RESCUE] = int(uses.get(PackBags.RESCUE, 0)) + 1
	rescue_nodes.append(_run.travel.current_id)
	_run.board.remove(uid)
	FoodModule.of(_run).serve(_run.items.get_def(meal))
	return true
#endregion


func dispose() -> void:
	if _run != null:
		_unlink(_run.travel, &"moved", _on_moved)
		_unlink(_run, &"stepped", _on_stepped)
		_unlink(_run.events, &"search_closed", _on_search_closed)
		_unlink(_run.events, &"shop_opened", _on_shop_opened)
		_unlink(_run.events, &"rested", _on_rested)
		_unlink(_run.events, &"battle_finished", _on_battle_finished)
		_unlink(_run.board, &"changed", _on_board_changed)
	super()
