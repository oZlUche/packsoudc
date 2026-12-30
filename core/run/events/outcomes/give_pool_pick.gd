## 后果（ROLE-EVENT-01-MARCUS）：从一张奖励池（[RewardPool]）里摆出几件，挑一件。同一个 [member key] 的几个选项抽的是同一组，
## 互不重样（按池里的权重，抽过的不放回），抽好就冻结（[EventRewards]）
class_name GivePoolPick
extends GivePickItem

## 从哪张池里抽。不写在 [member pool] 里：那一项是有放回地抽
@export var from_pool: StringName = &""


func draw(ctx: EventContext) -> Array[StringName]:
	var out: Array[StringName] = []
	var table: RewardPool = ctx.reward_pools.get(from_pool, null)
	if ctx.items == null or ctx.node == null or table == null:
		return out
	var odds := table.probabilities(ctx.items, ctx.chapter, ctx.depth, ctx.difficulty_level)
	var ids := odds.keys()
	Ids.sort(ids)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:pool_pick:%s" % [ctx.node.content_seed, key])
	for i in slot + 1:
		var id := MapRng.pick_weighted(odds, rng, ids)
		if id == &"":
			return out
		ids.erase(id)
		if i == slot:
			out.append(id)
	return out


func describe() -> String:
	return "从 %s 摆出几件，挑第 %d 件" % [from_pool, slot + 1]
