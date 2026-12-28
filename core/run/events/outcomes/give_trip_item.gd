## 后果（ROLE-EVENT-01）：借走一件，只管这一趟 —— 按 [member weights] 抽一件，抽好就冻结（[EventRewards]）。
## 发出去的那件带着配发的记号（[method ItemInstance.is_issued]）：不能卖、不能押，走完收回
class_name GiveTripItem
extends GivePickItem

## 道具 id → 权重
@export var weights: Dictionary = {}


func draw(ctx: EventContext) -> Array[StringName]:
	var out: Array[StringName] = []
	if ctx.items == null or ctx.node == null:
		return out
	var ids := weights.keys().filter(func(id: Variant) -> bool: return ctx.items.get_def(StringName(String(id))) != null)
	Ids.sort(ids)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:trip:%s" % [ctx.node.content_seed, key])
	var odds: Array[float] = []
	odds.assign(ids.map(func(id: Variant) -> float: return float(weights[id])))
	var at := MapRng.pick_index(odds, rng)
	if at >= 0:
		out.append(StringName(String(ids[at])))
	return out


func apply(ctx: EventContext) -> void:
	super.apply(ctx)
	ctx.trip_items.append_array(EventRewards.ensure(ctx, self))


func describe() -> String:
	return "借一件，只管这一趟：%s" % "、".join(PackedStringArray(weights.keys()))
