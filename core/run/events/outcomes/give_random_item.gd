## 后果：按搜索规则抽一件（稀有度随深度与危险上偏，6.2），可以给稀有度上限
class_name GiveRandomItem
extends EventOutcome

## -1 = 不限
@export var rarity_cap: int = -1
@export var count: int = 1
## MAP05-F：至少这个稀有度（-1 = 不限）；走搜索的保底抽
@export var rarity_floor: int = -1


func apply(ctx: EventContext) -> void:
	if ctx.rules == null or ctx.rules.search == null or ctx.items == null or ctx.rng == null:
		return
	var floors: Array[int] = []
	if rarity_floor >= 0:
		for i in maxi(0, count):
			floors.append(rarity_floor)
	var got: Array[StringName] = []
	# 一次搜索抽几件是随机的，不够 count 就接着抽
	for tries in 1 + maxi(0, count):
		if got.size() >= count and tries > 0:
			break
		var more := SearchSession.draw_items(ctx.rules.search, ctx.items, ctx.depth, ctx.node.danger if ctx.node != null else 0, ctx.rng, rarity_cap,
			floors, ctx.node.produce if ctx.node != null else {})     # 267 B
		if rarity_floor >= 0:
			more = more.filter(func(id: StringName) -> bool: return ctx.items.get_def(id).rarity >= rarity_floor)
		got.append_array(more)
	for i in mini(maxi(0, count), got.size()):
		ctx.items_given.append(got[i])


func describe() -> String:
	return "随机给 %d 件%s%s" % [count, "（稀有度 ≤ %d）" % rarity_cap if rarity_cap >= 0 else "", "（稀有度 ≥ %d）" % rarity_floor if rarity_floor >= 0 else ""]
