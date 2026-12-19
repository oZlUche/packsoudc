## MOD-442：只读探针扳机。只订阅一种通用事件，被派发时记一笔（序号、编号、深度）；
## 深度没到 [member depth] 才命中（命中后由 [Mod442Emit] 追加下一层）。
class_name Mod442Probe
extends Trigger

const PING := &"m442_ping"

## 共享账本
var book: Array = []
@export var depth: int = 1


func subscribed_events() -> Array[StringName]:
	return [PING] as Array[StringName]


func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	var d := int(event.payload.get("d", 0))
	book.append({"seq": event.seq, "id": String(event.payload.get("id", "")), "d": d, "t": ctx.battle.now})
	return d < depth
