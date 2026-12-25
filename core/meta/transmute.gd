## 炼金「转换」（后勤「炼金」页，和炼化并排）：放进作物或晶石，每件随机变成同一类、同稀有度的另一种，付万物之尘。纯逻辑，存盘由 [GameFlow] 做。
##
## 反复转换赚不到（[method fee]）：每件收的尘不低于这一转平均多出来的价值，所以不管转几次、转到哪一种停手，价值减去花掉的尘平均都不会变多；
## 尘本身又只能拿等值以上的东西炼出来（[method Alchemy.loss]）。另有保底：至少收它价值的 [constant MIN_PCT]%
class_name Transmute
extends RefCounted

const CROP := &"crop"
const CRYSTAL := &"crystal"
const MIN_PCT := 20
## 不能转的原因（字表键 `transmute.why_<原因>`）
const WHY_KIND := "kind"
const WHY_LOCKED := "locked"
const WHY_NEEDED := "needed"
const WHY_CHANGED := "changed"
const WHY_ALONE := "alone"


## 这种道具算哪一类；空 = 转不了
static func kind_of(def: ItemDef) -> StringName:
	if def == null or def.is_unique() or def.is_blessed() or def.is_commission() or def.is_ticket() or def.is_token() or def.is_sealed() \
			or def.has_tag(&"treasure") or def.has_tag(&"no_random_source"):
		return &""
	if def.has_tag(Nursery.PLANTABLE):
		return CROP
	return CRYSTAL if def.has_tag(&"crystal") else &""


## 能转的道具按类、稀有度分好组（组里按编号排）：道具表只翻这一遍。同一次要问好几件时先算好它，传给下面几个的 [param sorted]。
## 给了 [param meta] 就只算苗圃现在种得了的作物
static func groups(items: ItemDatabase, meta: MetaState = null) -> Dictionary:
	var out := {}
	if items == null:
		return out
	for id in items.ids():
		var d := items.get_def(id)
		var kind := kind_of(d)
		if kind != &"" and (meta == null or kind != CROP or Nursery.why_not_seed(meta, d) == ""):
			(out.get_or_add([kind, d.rarity], []) as Array).append(d)
	for list: Array in out.values():
		list.sort_custom(func(a: ItemDef, b: ItemDef) -> bool: return String(a.id) < String(b.id))
	return out


## 能变成的几种：同一类、同稀有度、不是它自己，按编号排
static func pool(def: ItemDef, items: ItemDatabase, meta: MetaState = null, sorted: Dictionary = {}) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	var kind := kind_of(def)
	if kind == &"" or items == null:
		return out
	var from := sorted if not sorted.is_empty() else groups(items, meta)
	for d: ItemDef in from.get([kind, def.rarity], []):
		if d.id != def.id:
			out.append(d)
	return out


## 转一件收几点尘：它价值的 [constant MIN_PCT]%，和「平均多出来的价值」（变便宜的按 0 算）里大的那个，向上取整
static func fee(def: ItemDef, to: Array[ItemDef]) -> int:
	if to.is_empty():
		return 0
	var own := ItemValue.of(def)
	var more := 0
	for d in to:
		more += maxi(0, ItemValue.of(d) - own)
	return maxi(1, maxi(ceili(own * MIN_PCT / 100.0), ceili(float(more) / to.size())))


## 仓库里这一件能不能转：空串 = 能。[param hand_in] = [method Alchemy.hand_in_uids] 算好的
static func why_not(meta: MetaState, inst: ItemInstance, items: ItemDatabase, hand_in: Dictionary = {}, sorted: Dictionary = {}) -> String:
	if inst == null or kind_of(inst.def) == &"":
		return WHY_KIND
	if inst.is_locked_by_player():
		return WHY_LOCKED
	if inst.stack_count() > 1 or ItemValue.of_instance(inst) != ItemValue.of(inst.def):
		return WHY_CHANGED     # 碎了的、提炼过的：换成新的一件就把这些抹掉了
	if hand_in.has(inst.uid):
		return WHY_NEEDED
	return WHY_ALONE if pool(inst.def, items, meta, sorted).is_empty() else ""


## 主仓库和食材仓库里现在能转的，按道具种类归拢：id → [ItemInstance]
static func stock(meta: MetaState, items: ItemDatabase, sorted: Dictionary = {}) -> Dictionary:
	var out := {}
	var all := sorted if not sorted.is_empty() else groups(items, meta)
	var hand_in := Alchemy.hand_in_uids(meta)
	for it: ItemInstance in meta.warehouse.items() + (meta.canteen.store.items() if meta.canteen_open() else []):
		if why_not(meta, it, items, hand_in, all) == "":
			(out.get_or_add(it.def.id, []) as Array).append(it)
	return out


static func cost(meta: MetaState, uids: Array, items: ItemDatabase, sorted: Dictionary = {}) -> int:
	var n := 0
	var all := sorted if not sorted.is_empty() else groups(items, meta)
	for inst in _picks(meta, uids, items, all):
		n += fee(inst.def, pool(inst.def, items, meta, all))
	return n


## 转换：付尘、逐件掷。尘不够就整笔不做。晶石剩的次数跟过去，不会转一下就满。返回换来的几件（空 = 没做）
static func run(meta: MetaState, uids: Array, items: ItemDatabase, rng: RandomNumberGenerator) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var all := groups(items, meta)
	var price := cost(meta, uids, items, all)
	var picks := _picks(meta, uids, items, all)
	if picks.is_empty() or price > meta.dust:
		return out
	meta.dust -= price
	var pantry: GridInventory = meta.canteen.store
	meta.warehouse.begin_batch()
	pantry.begin_batch()
	for inst in picks:
		var to := pool(inst.def, items, meta, all)
		var got := ItemInstance.create(to[rng.randi_range(0, to.size() - 1)], 0)
		if got.def.wear != null and inst.def.wear != null:
			got.state[WearProfile.CHARGES_KEY] = clampi(ceili(float(inst.charges()) * got.def.wear.max_charges / inst.def.wear.max_charges), 1, got.def.wear.max_charges)
		got.uid = meta.allocate_uid()
		var in_pantry := pantry.has_item(inst.uid)
		if in_pantry:
			pantry.remove(inst.uid)
		else:
			meta.warehouse.remove(inst.uid)
		if not (in_pantry and pantry.try_add(got, true)) and not meta.warehouse.try_add(got, true) and meta.warehouse.rescue(got) < 0:
			meta.reward_pending.append(got)     # 哪都放不下：腾出地方再进
		meta.light_codex(got.def)
		out.append(got)
	pantry.end_batch()
	meta.warehouse.end_batch()
	meta.changed.emit()
	return out


static func _picks(meta: MetaState, uids: Array, items: ItemDatabase, sorted: Dictionary) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var hand_in := Alchemy.hand_in_uids(meta)
	for uid in uids:
		var inst := meta.warehouse.get_item(int(uid))
		if inst == null and meta.canteen_open():
			inst = meta.canteen.store.get_item(int(uid))
		if inst != null and not out.has(inst) and why_not(meta, inst, items, hand_in, sorted) == "":
			out.append(inst)
	return out
