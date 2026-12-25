## STACK-01 叠放工艺：背包里两件东西能共用一两格，被压在下面的那件按露出来的面积折减。
##
## 谁压着谁记在上面那件的实例状态 [constant KEY] 里（下面那件的 uid），共用的格由 [GridInventory] 记着：
## 格子表上写的是上面那件，所以邻接、点击、提示都只看见上面的。战斗里的折减在编译最后一步算（[method compile_into]），
## 每次都从原值乘一次，换层、存读都不会越乘越小。
class_name BoardStack
extends RefCounted

const KEY := "over"
const MAX_LEVEL := 4
## 几格起能被遮两格
const WIDE := 6

## 叠不上的原因（文案键 `stack.why_<…>`）
const X_NONE := "none"         ## 下面没有东西，照普通摆放
const X_LEVEL := "level"       ## 还没研究
const X_QUOTA := "quota"       ## 全盘额度不够
const X_LOWER := "lower"       ## 下面那件有特殊能力，不能垫底
const X_SMALL := "small"       ## 只有一格的不能垫底
const X_CAP := "cap"           ## 下面那件遮不了这么多
const X_WHOLE := "whole"       ## 多格的上层得留至少一格在外面
const X_THIRD := "third"       ## 最多两层，也不能同时参加两组
const X_MANY := "many"         ## 两件一起压只许都是单格
const X_PAIR := "pair"         ## 上面压着两件，不能换层
const X_BAG := "bag"           ## 得在同一只普通包里
const X_SHUT := "shut"         ## 这张图不能新叠（船身会歪）
const X_SPOT := "spot"         ## 地形放不下、压着两件以上、压着不能动的

## 能按面积折减的属性。物品基础值里有别的，就不能垫底
const SCALED: Array[StringName] = [BattleStats.DAMAGE, BattleStats.BLOCK, BattleStats.BLOCK_RANGED, BattleStats.MAX_ARMOR, BattleStats.MAX_HP, BattleStats.MAX_STAMINA,
	BattleStats.MAX_MANA, BattleStats.REGEN_HP, BattleStats.REGEN_STAMINA]
## 遮不遮都一样的属性：几秒一下、付多少耐力不因为被压住而变
const KEPT: Array[StringName] = [BattleStats.COOLDOWN, BattleStats.STAMINA_COST]
## 不影响能不能垫底的定义字段：名字、图、价钱、重量、耐久这类。别的字段只要写了东西就算特殊能力，以后新加的字段也一样
const PLAIN_FIELDS: Array[String] = ["id", "display_name", "display_names", "description", "descriptions", "shape", "rarity", "value", "weight", "stackable", "tags",
	"material", "combat", "wild", "wild_applies", "wear", "primary_stat", "requires_unlock", "crystal_family", "dormant_keeps_combat", "eat_trait", "eat_steps",
	"eat_axes", "eat_road", "enchant", "adjacency"]


#region 规矩
## 这一级全盘能共用几格
static func quota_for(level: int) -> int:
	return clampi(level, 0, MAX_LEVEL)


## 占 [param area] 格的下层最多被遮几格
static func cap_of(area: int) -> int:
	return 0 if area < 2 else (1 if area < WIDE else 2)


## 这件能不能垫在下面：普通东西，战斗里只有伤害、格挡、护甲、回复这类能按比例算的
static func lower_ok(inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or inst.def.is_bag or not _plain_def(inst.def) or TrophyItems.is_trophy(inst.def):
		return false
	return not inst.is_pinned() and not inst.is_stone() and not inst.is_staked() and Forge.enchant_of(inst).is_empty() and inst.def.growth == null \
		and (inst.def.combat == null or _plain_combat(inst.def.combat))


## 盘上有没有能叠的两件：一件垫得了底（两格起），另有一件挪得动的
static func any_pair(board: GridInventory) -> bool:
	var loose := board.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag and not i.is_anchored())
	return loose.size() > 1 and loose.any(func(i: ItemInstance) -> bool: return i.def.cells_rotated(0).size() > 1 and lower_ok(i))


static func _plain_def(def: ItemDef) -> bool:
	if def.adjacency != null and (def.adjacency.has_grant() or def.adjacency.has_load() or def.adjacency.has_feed() or not def.adjacency.receive_cells.is_empty()):
		return false
	var blank := _blank_def()
	for p in def.get_script().get_script_property_list():
		var key := String(p["name"])
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE == 0 or PLAIN_FIELDS.has(key):
			continue
		if def.get(key) != blank.get(key):
			return false
	return true


static var _blank: ItemDef = null


static func _blank_def() -> ItemDef:
	if _blank == null:
		_blank = ItemDef.new()
	return _blank


static func _plain_combat(c: CombatProfile) -> bool:
	if c.power_mult != 1.0:
		return false
	for key in c.base_stats:
		if not SCALED.has(StringName(key)) and not KEPT.has(StringName(key)):
			return false
	for r in c.rules:
		for e in r.effects:
			if not scales(e):
				return false
	return true


## 这个效果能不能按比例折减：打出自己的伤害，或者写死的回复、护甲
static func scales(e: CombatEffect) -> bool:
	if e is DealDamage:
		var d := e as DealDamage
		return d.percent == 0 and not d.per_stack and d.per_target_stack == &"" and d.stack_bonus_of == &"" and not d.pure and not d.penetration and d.pierce_block_every == 0 and d.damage_stat in [BattleStats.DAMAGE, &""]
	if e is GainArmor:
		return true
	return e is ChangeResource and (e as ChangeResource).amount > 0.0 and (e as ChangeResource).amount_stat == &""


## 一组合不合规矩（空 = 合）。[param uppers] 每项 [code][实例, 占的格（盘上坐标）][/code]。[param free] = 全盘还剩几格额度
static func group_why(board: GridInventory, lower: ItemInstance, lower_cells: Array[Vector2i], uppers: Array, free: int) -> String:
	if lower_cells.size() < 2:
		return X_SMALL
	if not lower_ok(lower):
		return X_LOWER
	var bag := _one_bag(board, lower_cells)
	if bag == null:
		return X_BAG
	var hid := {}
	for u in uppers:
		var cells: Array[Vector2i] = u[1]
		var here := 0
		for c in cells:
			if lower_cells.has(c):
				if hid.has(c):
					return X_THIRD
				hid[c] = true
				here += 1
		if here == 0:
			return X_SPOT
		if cells.size() > 1 and here == cells.size():
			return X_WHOLE
		if uppers.size() > 1 and cells.size() > 1:
			return X_MANY
		if _one_bag(board, cells) != bag:
			return X_BAG
	if hid.size() > cap_of(lower_cells.size()):
		return X_CAP
	return X_QUOTA if hid.size() > free else ""


## 这些格都在同一只能叠的普通包里就是那只包，否则 null。折过角、装了配重扣或衬板、长着根须的包都不算
static func _one_bag(board: GridInventory, cells: Array[Vector2i]) -> ItemInstance:
	var bag: ItemInstance = null
	for c in cells:
		var b := board.get_item(board.bag_at(c))
		if b == null or (bag != null and b != bag):
			return null
		bag = b
	if bag == null or not BagFold.plain_def(bag.def) or bag.is_pinned() or FungusBag.is_fungus(bag) or bag.state.has(BagFold.KEY) or bag.state.has(BagTune.KEY) or bag.state.has(BagFold.PATCH_KEY):
		return null
	for c in board.root_cells():
		if board.bag_at(c) == bag.uid:
			return null
	return bag
#endregion


#region 现在怎么叠着
## 这件压着谁（没压着 = null）
static func lower_of(board: GridInventory, uid: int) -> ItemInstance:
	var it := board.get_item(uid) if board != null else null
	if it == null or not it.state.has(KEY):
		return null
	var low := int(it.state[KEY])
	return board.get_item(low) if board.shared_cells(low).any(func(c: Vector2i) -> bool: return board.cell_uid(c) == uid) else null


## 压在这件上面的几件，uid 升序
static func uppers_of(board: GridInventory, uid: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if board == null:
		return out
	for c in board.shared_cells(uid):
		var it := board.get_item(board.cell_uid(c))
		if it != null and not out.has(it):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 这件参加着叠放
static func in_stack(board: GridInventory, uid: int) -> bool:
	return board != null and (not board.shared_cells(uid).is_empty() or lower_of(board, uid) != null)


## 这只包里有没有叠着的（折角、配重、衬板和叠放一只包只能选一样）
static func in_bag(board: GridInventory, bag: ItemInstance) -> bool:
	return board != null and bag != null and board.contents_of(bag.uid).any(func(uid: int) -> bool: return in_stack(board, uid))


## 这件还剩几成：[露出来几格, 一共几格]；没被压 = 两个数一样
static func shown(board: GridInventory, uid: int) -> Vector2i:
	var it := board.get_item(uid) if board != null else null
	if it == null or it.def == null or it.def.shape == null:
		return Vector2i.ONE
	var area := it.def.cell_count()
	return Vector2i(area - board.shared_cells(uid).size(), area)
#endregion


#region 摆
## 把 [param inst]（不在盘上，或就在盘上、正要挪）摆到这里算叠放的话行不行（空 = 行）。[param low_out] 收下面那件
static func why(board: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int, low_out: Array = []) -> String:
	if board == null or inst == null or inst.def == null or board.acts_as_bag(inst.def) or not board.terrain_allows(inst.def, origin, rot) or inst.is_pinned() \
			or TrophyItems.is_trophy(inst.def):     # TROPHY-01：大件不叠
		return X_SPOT
	var cells := _at(inst.def, origin, rot)
	var low: ItemInstance = null
	for c in cells:
		var uid := board.cell_uid(c)
		var under := board.under_uid(c)
		if uid == inst.uid:
			uid = under     # 自己原来压着的格，当自己不在
			under = GridInventory.EMPTY_UID
		if uid == GridInventory.EMPTY_UID:
			continue
		if under != GridInventory.EMPTY_UID and under != inst.uid:
			return X_THIRD
		var it := board.get_item(uid)
		if it == null or (low != null and it != low):
			return X_SPOT
		low = it
	if low == null:
		return X_NONE
	low_out.append(low)
	if board.stack_quota <= 0:
		return X_LEVEL
	if board.stack_shut and int(inst.state.get(KEY, 0)) != low.uid:     # 原来就压着它的照样能放回去、挪一挪
		return X_SHUT
	var mine := lower_of(board, low.uid)
	if (mine != null and mine != inst) or uppers_of(board, inst.uid).any(func(u: ItemInstance) -> bool: return u != low):
		return X_THIRD
	var uppers := [[inst, cells]]
	var held := board.shared_count() - board.shared_cells(inst.uid).size()
	for u in uppers_of(board, low.uid):
		held -= _hides(board, low, u)
		if u != inst:
			uppers.append([u, _at(u.def, u.origin, u.rotation)])
	var from := lower_of(board, inst.uid)
	if from != null and from != low:
		held -= _hides(board, from, inst)
	return group_why(board, low, _at(low.def, low.origin, low.rotation), uppers, board.stack_quota - held)


## 摆一件；[param top] = 记着它叠在别人上面，先照叠放摆
static func put(board: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int, top: bool) -> bool:
	if not top:
		return board.place(inst, origin, rot)
	var was := board.stack_mode
	var shut := board.stack_shut
	board.stack_mode = true
	board.stack_shut = false
	var ok := board.place(inst, origin, rot)
	board.stack_mode = was
	board.stack_shut = shut
	return ok


## 叠上去之后：[下面那件露出几格, 全盘共用几格]。先用 [method why] 问过
static func after(board: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int, low: ItemInstance) -> Array[int]:
	var here := 0
	var under := _at(low.def, low.origin, low.rotation)
	for c in _at(inst.def, origin, rot):
		here += 1 if under.has(c) else 0
	return [low.def.cell_count() - board.shared_cells(low.uid).size() - here, board.shared_count() + here]


static func _hides(board: GridInventory, low: ItemInstance, up: ItemInstance) -> int:
	return board.shared_cells(low.uid).filter(func(c: Vector2i) -> bool: return board.cell_uid(c) == up.uid).size()


## 放回原处用：[param inst] 落在这里会不会和记着的那几件重新叠上（上面的回到下面那件上，或下面的回到上面几件底下）。
## [param inst] 不在盘上
static func rejoins(board: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int) -> bool:
	if board.stack_quota <= 0 or inst.def == null or not board.terrain_allows(inst.def, origin, rot):
		return false
	var cells := _at(inst.def, origin, rot)
	var over := {}
	for c in cells:
		var uid := board.cell_uid(c)
		if uid == GridInventory.EMPTY_UID:
			continue
		if board.under_uid(c) != GridInventory.EMPTY_UID or board.get_item(uid) == null:
			return false
		over[uid] = true
	if over.is_empty():
		return false
	if over.size() == 1 and int(inst.state.get(KEY, 0)) == int(over.keys()[0]):
		return board.returning or why(board, inst, origin, rot) == ""
	var uppers := []
	for uid: int in over:
		var u := board.get_item(uid)
		if int(u.state.get(KEY, 0)) != inst.uid or in_stack(board, uid):
			return false
		uppers.append([u, _at(u.def, u.origin, u.rotation)])
	return board.returning or group_why(board, inst, cells, uppers, board.stack_quota - board.shared_count()) == ""


## 原地换成另一件的头一步：把 [param inst] 拿下来，记着它在哪、压着谁、谁压着它。
## 接着 [method land] 摆上新的，摆不上就 [method undo_lift]；三步包在同一次 begin_batch / end_batch 里
static func lift(board: GridInventory, inst: ItemInstance) -> Dictionary:
	var low := lower_of(board, inst.uid)
	var home := {"inst": inst, "at": inst.origin, "rot": inst.rotation, "low": low.uid if low != null else 0,
		"ups": uppers_of(board, inst.uid), "order": board.order_snapshot()}
	board.remove(inst.uid)
	return home


## 把 [param fresh] 摆到 [method lift] 让出来的地方：先照 [param spots]（每项 [原点, 朝向]，空 = 原位原朝向），原来怎么叠还怎么叠；
## 都不行就另找空处。返回摆上没有
static func land(board: GridInventory, home: Dictionary, fresh: ItemInstance, spots: Array = []) -> bool:
	for u: ItemInstance in home["ups"]:
		u.state[KEY] = fresh.uid
	if int(home["low"]) != 0:
		fresh.state[KEY] = int(home["low"])
	else:
		fresh.state.erase(KEY)
	for s: Array in (spots if not spots.is_empty() else [[home["at"], home["rot"]]]):
		if board.place(fresh, s[0], int(s[1])):
			return true
	for u: ItemInstance in home["ups"]:
		u.state[KEY] = (home["inst"] as ItemInstance).uid
	fresh.state.erase(KEY)
	return board.try_add(fresh, true)


## 新的没摆上：原来那件放回原处，先后也照旧
static func undo_lift(board: GridInventory, home: Dictionary) -> void:
	var inst: ItemInstance = home["inst"]
	inst.container_id = board.id
	board.put_back(inst, home["at"], int(home["rot"]))
	board.restore_order(home["order"])


## 同一件原地变成 [param to]、摆在 [param at]，叠着的还叠不叠得住（没叠着 = 行）
static func stays(board: GridInventory, inst: ItemInstance, to: ItemDef, at: Vector2i, rot: int) -> bool:
	if not in_stack(board, inst.uid):
		return true
	var trial := board.layout_copy()
	var copy := trial.remove(inst.uid)
	copy.def = to
	return trial.place(copy, at, rot)


## 上下对换：只有一件上层、换过来仍合规矩才换。返回换成没有
static func swap(board: GridInventory, uid: int) -> bool:
	if swap_why(board, uid) != "":
		return false
	var pair := _pair(board, uid)
	board.begin_batch()
	var spots := []
	for it: ItemInstance in pair:
		spots.append([it.origin, it.rotation])
		board.remove(it.uid)
		it.container_id = board.id     # 原地换层，不算重新置入
	pair[0].state[KEY] = pair[1].uid
	pair[1].state.erase(KEY)
	var ok := board.place(pair[1], spots[1][0], spots[1][1]) and board.place(pair[0], spots[0][0], spots[0][1])
	board.end_batch()
	return ok


static func swap_why(board: GridInventory, uid: int) -> String:
	var pair := _pair(board, uid)
	if pair.is_empty():
		return X_NONE if not in_stack(board, uid) else X_PAIR
	var low: ItemInstance = pair[0]
	var up: ItemInstance = pair[1]
	return group_why(board, up, _at(up.def, up.origin, up.rotation), [[low, _at(low.def, low.origin, low.rotation)]], board.stack_quota - board.shared_count() + _hides(board, low, up))


## [下面那件, 上面那件]；不是一对一 = 空
static func _pair(board: GridInventory, uid: int) -> Array[ItemInstance]:
	var low := lower_of(board, uid)
	if low == null:
		low = board.get_item(uid) if board != null else null
	var ups := uppers_of(board, low.uid) if low != null else ([] as Array[ItemInstance])
	if ups.size() != 1:
		return []
	return [low, ups[0]]


## 摆法变完之后对一遍：已经不压着了的，记号擦掉。下面那件暂时不在这块棋盘上的留着，放回原处还是它垫着
static func sync(c: ItemContainer) -> void:
	var g := c as GridInventory
	for it: ItemInstance in c.items():
		if it.state.has(KEY) and (g == null or g.stack_quota <= 0 or (lower_of(g, it.uid) == null and g.has_item(int(it.state[KEY])))):
			it.state.erase(KEY)


static func _at(def: ItemDef, origin: Vector2i, rot: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in def.cells_rotated(rot):
		out.append(origin + c)
	return out
#endregion


#region 战斗
## 编译的最后：被压着的每一件，能折减的数按露出来的面积乘一次。耐力消耗、冷却、次数都不动
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null or board.shared_count() == 0:
		return
	for it: CompiledItem in spec.items:
		var part := shown(board, it.source_uid)
		if part.x == part.y:
			continue
		for key in it.stats.keys():
			if SCALED.has(StringName(key)):
				it.stats.ensure(StringName(key)).cut(part.x, part.y)
		it.rules = scale_rules(it.rules, float(part.x) / part.y)


## 规则里写死的伤害、护甲、回复 ×[param share]（改副本）。[param damage_only] = 只动伤害
static func scale_rules(rules: Array[AbilityRule], share: float, damage_only := false) -> Array[AbilityRule]:
	var out: Array[AbilityRule] = []
	for r in rules:
		var copy := r.duplicate(false) as AbilityRule
		var fx: Array[CombatEffect] = []
		for e in r.effects:
			if scales(e) and float(e.get("amount")) > 0.0 and (not damage_only or e is DealDamage):
				e = e.duplicate(false) as CombatEffect
				e.set("amount", float(e.get("amount")) * share)
			fx.append(e)
		copy.effects = fx
		out.append(copy)
	return out
#endregion
