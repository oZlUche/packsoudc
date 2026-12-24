## BAG-PACK-03 穿梭匣（[member ItemDef.pack] 的 `shuttle`）：左边一列放一件自己会出手的东西，右边四格放武器。
##
## 右边的武器自己到点出手时，左件冷却好了就跟着发动一次：付自己的消耗、重进自己的冷却。没好就错过，不攒着。带出来的那一下伤害更高（[constant HIT_PCT]）。
## 左件自己不再主动出手 —— 右边没有武器也一样。连带、追加、被调用的那几下都不带它，它也不能再带别的，所以不会递归。
## 横跨两边或露在匣外的两边都不算。左列放了两件时只认靠上的那件，另一件照常自己出手。
## 和机关师的机关匣各管各的：一件东西整件只在一只包里。
class_name ShuttleCase
extends RefCounted

## BAG-EVEN-02：左件被带出来的那一下，伤害高百分之几
const HIT_PCT := 60


## 这只匣子现在怎么接：{"left": uid（0 = 没有）, "right": [uid…]}。[param acts] 判断一件东西会不会自己出手
static func pairing(board: GridInventory, bag: ItemInstance, acts: Callable) -> Dictionary:
	var left := 0
	var top := 0
	var right: Array[int] = []
	for uid in board.contents_of(bag.uid):
		var it := board.get_item(uid)
		if it == null or it.def == null or it.is_benched() or not bool(acts.call(it)):
			continue
		var local := GridInventory.to_local(bag, it)
		var cells: Array = it.def.cells_rotated(int(local.rot)).map(func(c: Vector2i) -> Vector2i: return c + (local.origin as Vector2i))
		if cells.all(func(c: Vector2i) -> bool: return c.x == 0):
			var y: int = cells.map(func(c: Vector2i) -> int: return c.y).min()
			if left == 0 or y < top:
				left = uid
				top = y
		elif it.def.has_tag(&"weapon") and cells.all(func(c: Vector2i) -> bool: return c.x > 0):
			right.append(uid)
	right.sort()
	return {"left": left, "right": right}


## 悬浮窗、棋盘标记用：只看定义里有没有自己到点出手的规则
static func self_acting(it: ItemInstance) -> bool:
	var p := BattleCompiler.profile_of(it.def, false)
	return p != null and p.rules.any(func(r: AbilityRule) -> bool: return _acts(r))


static func _acts(r: AbilityRule) -> bool:
	return r != null and r.trigger != null and r.trigger.is_self_driven()


## 编译时接好：左件停掉自主，右边每把武器记着它
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	for bag in PackRules.bags(board, PackRules.SHUTTLE):
		var pair := pairing(board, bag, func(it: ItemInstance) -> bool:
			var part := spec.item_of(it.uid)
			return part != null and part.rules.any(func(r: AbilityRule) -> bool: return _acts(r)))
		var left := int(pair["left"])
		if left == 0:
			continue
		spec.item_of(left).stopped = true
		spec.shuttled.append(left)
		for uid: int in pair["right"]:
			spec.shuttle[uid] = left


## 开战：左件不排进时间轮，但冷却从这一刻起走
static func prime(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var seen := {}
	for uid: int in owner.shuttle.values():
		var rt := RuleEngine._own_rule(owner, uid)
		if rt != null and not seen.has(uid):
			seen[uid] = true
			rt.rule.cadence.next_time(RuleContext.create(ctx, owner, rt), ctx.now)


## 右边的武器 [param driver] 刚自己出过手：左件好了就发动一次。冷却先走、再看付不付得起，和自己出手时一样
static func pull(driver: RuleContext) -> bool:
	var owner := driver.owner
	var ctx := driver.battle
	var foe := driver.opponent()
	var rt := RuleEngine._own_rule(owner, int(owner.shuttle[driver.source_uid()]))
	if rt == null or not owner.is_alive() or foe == null or not foe.is_alive() or ItemHold.holds(owner, rt, ctx.now):
		return false
	var rc := RuleContext.create(ctx, owner, rt)
	rc.kind = RuleEngine.KIND_CALL
	if not rt.rule.cadence.can_fire(rc, ctx.now):
		return false
	rt.rule.cadence.commit(rc, ctx.now)
	return RuleEngine.call_uid(driver, rt.source_uid, 1.0 + HIT_PCT / 100.0)
