## HOUR-ITEM-01（擒纵叉）：「每出手 N 次」—— 听出手的规则（`on_item_fired`），只数那件**自己主动**的出手，攒够 N 次放一回。
##
## 连带、附魔、额外、调用带出来的出手不算（看出手事件里的发动类型，[constant RuleEngine.KIND_AUTO]）。
## 计数记在这条规则自己的状态里：同一把武器上下各贴一枚擒纵叉，是两条规则，各数各的。
## 和 [ChargeCost] 的区别：那个在消耗层，附加规则（邻接给邻居挂的）不许有消耗，所以这里放在频率层
class_name EveryNthFire
extends Cadence

const KEY := &"nth_fired"

@export var n: int = 3


## 时机对上就数一下（只数主动出手），够数才放行
func on_chance(ctx: RuleContext, _now: int) -> void:
	if _own_fire(ctx):
		ctx.state()[KEY] = int(ctx.state().get(KEY, 0)) + 1


func can_fire(ctx: RuleContext, _now: int) -> bool:
	return _own_fire(ctx) and int(ctx.state().get(KEY, 0)) >= maxi(1, n)


func commit(ctx: RuleContext, _now: int) -> void:
	ctx.state()[KEY] = 0


static func _own_fire(ctx: RuleContext) -> bool:
	var ev := ctx.event
	return ev != null and ev.name == BattleEvent.ITEM_FIRED and String(ev.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO)


## 悬浮窗那半句：「每出手 3 次」
func describe() -> String:
	return UiText.t("gloss.every_nth_fire") % maxi(1, n)
