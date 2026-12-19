## MOD-448：只读探针扳机。订阅受伤前事件，被求值时记一笔（当前包标签、同步层数、挨打方、原值、普通队列长度），总是命中。
class_name Mod448Probe
extends Trigger

## 共享账本
var book: Array = []


func subscribed_events() -> Array[StringName]:
	return [BattleEvent.BEFORE_DAMAGE] as Array[StringName]


func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	var b := ctx.battle
	var p := b.current_damage()
	book.append({"at": "probe", "seq": event.seq, "tag": p.origin if p != null else "", "depth": Mod448Stack.depth(b),
		"victim": p.victim_side() if p != null else -1, "raw": p.raw if p != null else -1, "queue": b.pending()})
	return true
