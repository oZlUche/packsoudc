## MOD-448：普通事件探针。听探针效果入队的普通事件，排空时记一笔（标签、此刻同步层数），从不命中。
class_name Mod448Note
extends Trigger

var book: Array = []


func subscribed_events() -> Array[StringName]:
	return [Mod448Nest.NOTE] as Array[StringName]


func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	book.append({"at": "note", "tag": String(event.payload.get("tag", "")), "depth": Mod448Stack.depth(ctx.battle)})
	return false
