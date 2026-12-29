## 后果（ROLE-EVENT-01-BRUTUS）：几件重武器里挑一件。同一个 [member key] 的几个选项抽的是同一组，互不重样，抽好就冻结（[EventRewards]）。
## 候选是基础重量够 [member min_weight] 的武器；只能打造的也算，红武、劣化版和还没解锁的不算
class_name GiveHeavyItem
extends GivePickItem

@export var min_weight: int = 25
## 稀有度 → 抽到这一档的机会；没写的档不出。先抽档，再在档里等机会抽一件
@export var odds: Dictionary = {}


func draw(ctx: EventContext) -> Array[StringName]:
	var out: Array[StringName] = []
	if ctx.items == null or ctx.node == null:
		return out
	var tiers := candidates(ctx.items)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:heavy:%s" % [ctx.node.content_seed, key])
	for i in slot + 1:
		var ranks := tiers.keys().filter(func(r: int) -> bool: return not (tiers[r] as Array).is_empty())
		var share: Array[float] = []
		share.assign(ranks.map(func(r: int) -> float: return float(odds[str(r)])))
		var at := MapRng.pick_index(share, rng)
		if at < 0:
			return out
		var left: Array = tiers[ranks[at]]
		var id: StringName = left.pop_at(rng.randi_range(0, left.size() - 1))
		if i == slot:
			out.append(id)
	return out


## 稀有度 → 这一档的候选
func candidates(items: ItemDatabase) -> Dictionary:
	var out := {}
	for rank in 6:
		if odds.has(str(rank)):
			out[rank] = []
	var ids := items.ids(true)
	Ids.sort(ids)
	for id: StringName in ids:
		var d := items.get_def(id)
		if out.has(d.rarity) and d.has_tag(&"weapon") and ItemWeight.of(d) >= min_weight and not (d.is_unique() or d.is_lesser() or items.is_locked(id)):
			(out[d.rarity] as Array).append(id)
	return out


func describe() -> String:
	return "%d 重以上的武器里挑的第 %d 件" % [min_weight, slot + 1]
