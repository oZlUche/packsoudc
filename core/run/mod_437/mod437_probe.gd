## MOD-437：只读探针扳机。只订阅一种事件，可限定出手道具；被派发求值时记一笔：
## 事件序号、名字、标签、主人、顺序、出生序号、是否已不在主人规则表里（同一轮里已被移除）。
## 同一序号的第一笔另记派发起始名单两份：宿主索引 subscribers_of 与独立按两侧规则表展开（我方 → 对方，各方按登记顺序）。
## 哨兵（[member sentinel]）只记不命中，保证每条事件都有起始名单。
class_name Mod437Probe
extends Trigger

@export var on: StringName = &""
@export var tag: String = ""
## 只听这件道具的出手（0 = 不限）
@export var only_uid: int = 0
@export var sentinel: bool = false

## 共享账本：{calls: [...], rosters: {seq: {...}}}
var book: Dictionary = {}


func subscribed_events() -> Array[StringName]:
	return [on] as Array[StringName]


static func tag_of(rt: RuleRuntime) -> String:
	if rt.rule != null and rt.rule.trigger is Mod437Probe:
		return (rt.rule.trigger as Mod437Probe).tag
	return "other"


static func expand(ctx: BattleContext, n: StringName) -> Array:
	var out: Array = []
	for side in ctx.sides:
		for r in (side as CombatantRuntime).rules:
			var rt := r as RuleRuntime
			if rt.rule != null and rt.rule.trigger != null and rt.rule.trigger.subscribed_events().has(n):
				out.append([tag_of(rt), rt.born])
	return out


func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	var b := ctx.battle
	var rosters: Dictionary = book.get_or_add("rosters", {})
	if not rosters.has(event.seq):
		rosters[event.seq] = {"seq": event.seq, "name": String(event.name), "t": b.now, "uid": event.get_int(&"uid"),
			"index": b.subscribers_of(event.name).map(func(r: RuleRuntime) -> Array: return [tag_of(r), r.born]),
			"expand": expand(b, event.name)}
	(book.get_or_add("calls", []) as Array).append({"seq": event.seq, "name": String(event.name), "tag": tag, "side": ctx.owner.side,
		"order": ctx.runtime.order, "born": ctx.runtime.born, "ghost": not ctx.owner.rules.has(ctx.runtime)})
	if sentinel:
		return false
	return only_uid == 0 or event.get_int(&"uid") == only_uid
