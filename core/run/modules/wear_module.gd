## 道具耐久（148，作者定）：每场战斗结束，这一场**真的供给了**的道具（站在法杖受益格上的魔晶石，[member CombatantSpec.fed_uids]）
## 剩余次数 −1，不低于 0；没点亮的不耗（没用就不坏）。归零 = 破碎：编译器不再让它供给、卖价打折（[WearProfile]）。
## 蛮神 3 级的秒杀不算打了一场，不扣。
## 208：归零且定义写了 [member WearProfile.broken_into] 的，就地换成那件（碎晶），装载格空出来；原点放不下（不会）进地上。
##
## 101 的插件模型：只订阅 [signal NodeEvents.battle_finished]，次数记在实例上（[member ItemInstance.state]），自己不存东西
class_name WearModule
extends RunModule

const ID := &"wear"

## 这一场用掉了几件的耐久：{uid: 剩几次}
signal worn(left: Dictionary)



static func of(run: RunState) -> WearModule:
	return run.module(ID) as WearModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null or run.events == null:
		return
	_run = run
	if not run.events.battle_finished.is_connected(_on_battle_finished):
		run.events.battle_finished.connect(_on_battle_finished)


func _on_battle_finished(_node: MapNode, result: BattleResult, _won: bool) -> void:
	if paused or not _run.item_on(Mod08ItemKeys.WEAR):
		return     # MOD-10：磨损关 = 能供能的照常供能，不扣耐久、不破碎；零耐久仍不能供能
	var last: Dictionary = _run.events.last_battle
	if bool(last.get("smite", false)):
		return
	var spec := last.get("player", null) as CombatantSpec
	if spec == null or _run.board == null:
		return
	for uid in Brews.drunk(spec) + Charms.burnt(spec):     # BREW-01：喝掉的酒水没了；CHARM-01：贴上的纸符烧了
		if _run.board.get_item(uid) != null:
			_run.board.remove(uid)
	var left := {}
	var kept := ArrowTrick.kept(result, 0)     # ARROW-01：牵线箭收回来了
	for uid in spec.fed_uids:
		if kept.has(uid):
			continue
		var inst := _run.board.get_item(uid)
		if inst == null or inst.def == null or inst.def.wear == null:
			continue
		var bag := ItemWeight.bag_def_of(inst, _run.board)
		if bag != null and bag.bag_wear_free:
			continue     # 209：符文囊里的晶石不耗耐久
		if bag != null and bag.bag_wear_save_chance > 0.0 and _save_roll(last, inst.uid) < bag.bag_wear_save_chance:
			continue     # 刻符布袋：按概率不耗
		left[uid] = inst.spend_charge(1)
	if left.is_empty():
		return
	for uid in left:
		if int(left[uid]) == 0:
			var inst := _run.board.get_item(uid)
			if inst != null and inst.def.wear.vanish_when_empty:
				_run.board.remove(uid)     # 279：射空的箭捆没了
			else:
				shatter(_run.board, inst, _run.items, _run.storage)
	_run.board.changed.emit()     # 名字前缀变了：棋盘重画
	worn.emit(left)


## 刻符布袋的那一掷：同一局、同一场、同一颗晶石结果固定（种子 = 局种子 + 战斗节点 + 路程 + uid）
func _save_roll(last: Dictionary, uid: int) -> float:
	var steps := _run.travel.clock.total if _run.travel != null and _run.travel.clock != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:wear_save:%s:%d:%d" % [_run.run_seed, str(last.get("node", "")), steps, uid])
	return rng.randf()


## 208：把破碎的 [param inst] 换成 [member WearProfile.broken_into]（占原点那一格、朝向 0）。原地换件不算「置入」：
## 不发 [signal GridInventory.placed]，信力不记、「最后置入」的先后照旧。原点放不下就进 [param ground]。
## 返回换上的实例；不该换（没碎、没写换成什么、找不到定义）返回 null、原件不动
static func shatter(board: GridInventory, inst: ItemInstance, items: ItemDatabase, ground: ItemStash = null) -> ItemInstance:
	if board == null or inst == null or inst.def == null or inst.def.wear == null or items == null:
		return null
	if not inst.is_broken() or inst.def.wear.broken_into == &"":
		return null
	var to := items.get_def(inst.def.wear.broken_into)
	if to == null:
		return null
	var at := inst.origin
	var seq := inst.placed_seq
	if board.remove(inst.uid) == null:
		return null
	var shard := ItemInstance.create(to, 0)
	CraftingModule.carry_basis(shard, [inst])     # 319
	ItemErosion.carry(shard, [inst])     # 320 A9：碎片接着层数
	shard.container_id = board.id
	shard.placed_seq = seq
	if board.place(shard, at, 0):
		return shard
	if ground != null and ground.insert(shard):
		return shard
	board.put_back(inst, at, inst.rotation)     # 哪都放不下：原件放回去，什么都不换
	return null
