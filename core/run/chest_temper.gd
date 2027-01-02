## CHEST-01 三种特别的箱子（docs/plans/2026-12-24-pawn-and-chests.md 第二节）。普通宝箱里有一部分换成下面三种之一：
##
## - 拴着铃的：一开铃就响 —— 最近的猎手知道你在哪；没有猎手时一半概率先打一场。先用 1 件布类材料缠住就不响。多出 1 件
## - 有夹层的：拿走上层以后还有一层，看得见两件的轮廓，再花 2 点行动钟撬开
## - 秤盘箱：不用按锁，放上去的东西总重够数就开，放上去的留在里面。每件的下限高一档
##
## 是哪种生成地图时就定，和稀有度各用各的随机数，所以没换的箱子和原来一样。写在 `node.content.chest` 里（跟着图存）：
## {temper 哪种, muffled 缠住了, rung 响过了, lower 夹层里的两件, pried 撬开了, paid 秤盘够数了}
class_name ChestTemper
extends RefCounted

const KEY := "temper"
const BELL := &"bell_chest"
const TWIN := &"twin_chest"
const SCALE := &"scale_chest"
const ALL: Array[StringName] = [BELL, TWIN, SCALE]


static func of(node: MapNode) -> StringName:
	return StringName(String(ChestPlacer.chest_of(node).get(KEY, "")))


## 掷这只箱子换成哪种；没换返回空。[param rarity] 是神话的不换成秤盘箱（重量没有那一档，下限也没处再高）
static func roll(node: MapNode, rules: ChestRules, rarity: int) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:chest_temper" % node.content_seed)
	if rng.randf() >= rules.temper_share:
		return &""
	var pool: Array[StringName] = ALL.duplicate()
	if rarity >= rules.scale_weights.size():
		pool.erase(SCALE)
	return pool[rng.randi_range(0, pool.size() - 1)]


## 改这个点的宝箱（整份换新的，不动别处拿着的那一份）
static func put(node: MapNode, key: String, value: Variant) -> void:
	var chest := ChestPlacer.chest_of(node).duplicate()
	chest[key] = value
	node.content[ChestPlacer.KEY] = chest


static func flag(node: MapNode, key: String) -> bool:
	return bool(ChestPlacer.chest_of(node).get(key, false))


## 站着的、走过的点隔壁看得出是哪种
static func seen(graph: MapGraph, node: MapNode, at: int) -> bool:
	if graph == null or node == null or of(node) == &"" or NodeEvents.effective_type(node) != &"chest":
		return false
	if node.id == at or node.is_visited():
		return true
	for id in graph.neighbors(node.id):
		if id == at or graph.get_node(id).is_visited():
			return true
	return false


#region 拴着铃的
## 开它会不会响
static func will_ring(node: MapNode) -> bool:
	return of(node) == BELL and not flag(node, "muffled") and not flag(node, "rung")


## 缠铃用哪一件：背包里的布类材料，挑最不值钱的；没有 = null
static func cloth(run: RunState) -> ItemInstance:
	var best: ItemInstance = null
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if inst.def.material != "cloth" or not inst.def.tags.has(&"material") or refusal(run, inst) != "":
			continue
		if best == null or ItemValue.of(inst.def) < ItemValue.of(best.def):
			best = inst
	return best


static func muffle(run: RunState, node: MapNode) -> bool:
	if not will_ring(node) or not _here(run, node):
		return false
	var inst := cloth(run)
	if inst == null or preload("res://core/run/scavenger_bundle.gd").take_one(run.board, inst.uid) == null:
		return false
	put(node, "muffled", true)
	return true
#endregion


#region 有夹层的
## 夹层里的两件（上层开了才有）
static func lower(node: MapNode) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ChestPlacer.chest_of(node).get("lower", []):
		out.append(StringName(String(id)))
	return out


## 上层开过，夹层还没撬
static func lower_waiting(node: MapNode) -> bool:
	return not lower(node).is_empty() and not flag(node, "pried")


## 撬开夹层：先花行动钟，时间用完就是行动失败，东西也拿不到
static func pry(run: RunState, node: MapNode) -> bool:
	if not _here(run, node) or not lower_waiting(node) or run.events.current_search != null:
		return false
	run.travel.wait(run.events.chest_rules().pry_cost, &"chest")
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.evaluate_status()
	return true if run.is_over() else run.events.open_lower(node)
#endregion


#region 秤盘箱
## 要放多重
static func needs(node: MapNode, rules: ChestRules) -> int:
	return rules.scale_weights[clampi(ChestPlacer.rarity_of(node), 0, rules.scale_weights.size() - 1)]


## 背包里每件在秤盘上多重（uid → 重量）：和悬浮窗脚注秤砣旁那个数同一套算法（成摞、词条、减重都算）。
## 别直接读 [member ItemDef.weight]：那里写 0 是「按格数和材质算」，不是没有重量
static func weights(run: RunState) -> Dictionary:
	var out := {}
	var rules := run.buff_context().weight_pct
	var cuts: Dictionary = run.haul_frame()["cuts"]
	for inst: ItemInstance in run.board.items():
		out[inst.uid] = maxi(0, GardenerCards.shown_weight(inst, run.board, rules) - int(cuts.get(inst.uid, 0)))
	return out


## 这一件为什么放不上去；空串 = 能。任务物品、借来的、绑定的不收，装着东西的包先倒空
static func refusal(run: RunState, inst: ItemInstance) -> String:
	var why := EscapeBag.item_refusal(run, inst)
	if why == "" and not run.board.contents_of(inst.uid).is_empty():
		why = "x_full"
	return why


static func total(run: RunState, uids: Array[int]) -> int:
	var sum := 0
	var each := weights(run)
	for uid in uids:
		sum += int(each.get(uid, 0))
	return sum


## 放上 [param uids]，够数就开：放上去的留在里面。不够、有一件放不上去 = false，什么都不动
static func pay(run: RunState, node: MapNode, uids: Array[int]) -> bool:
	if not _here(run, node) or of(node) != SCALE or not ChestPlacer.waiting(node) or run.events.current_search != null:
		return false
	var seen_uids := {}
	for uid in uids:
		var inst := run.board.get_item(uid)
		if inst == null or seen_uids.has(uid) or refusal(run, inst) != "":
			return false
		seen_uids[uid] = true
	if total(run, uids) < needs(node, run.events.chest_rules()):
		return false
	for uid in uids:
		run.board.remove(uid)
	put(node, "paid", true)
	return run.events.open_chest(node)
#endregion


static func _here(run: RunState, node: MapNode) -> bool:
	return run != null and not run.is_over() and node != null and run.travel != null and run.travel.current_id == node.id
