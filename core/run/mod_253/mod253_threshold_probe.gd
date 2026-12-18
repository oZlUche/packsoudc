## MOD-253：资源阈值扳机的旁听件。照抄原扳机的全部设定，判定仍交给 [method OnResourceBelow.matches]（只调一次），
## 调之前当场读同一份资源、算同一个阈值，连同判定结果交给 [Mod253ThresholdLedger] 记一行。不改判定、不发事件。
class_name Mod253ThresholdProbe
extends OnResourceBelow

## 记到哪本账（弱引用：账持有规则副本，副本再强引用账就成环）
var _ledger_ref: WeakRef = null
## 挂在哪条规则实例上
var _rt_ref: WeakRef = null
## 原来那个扳机：摘下时还原用，内部日志里的类名也写它的
var original: OnResourceBelow = null


static func wrap(src: OnResourceBelow, ledger: Object, rt: RuleRuntime) -> Mod253ThresholdProbe:
	var p := Mod253ThresholdProbe.new()
	p.resource_key = src.resource_key
	p.percent = src.percent
	p.absolute = src.absolute
	p.on_self = src.on_self
	p.direction = src.direction
	p.full = src.full
	p.original = src
	p._ledger_ref = weakref(ledger)
	p._rt_ref = weakref(rt)
	return p


func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	var ok := super.matches(ctx, event)
	var ledger: Object = _ledger_ref.get_ref() if _ledger_ref != null else null
	var rt: RuleRuntime = _rt_ref.get_ref() if _rt_ref != null else null
	if ledger == null or rt == null or event.get_name(&"key") != resource_key:
		return ok
	var who := ctx.side_of(on_self)
	var cur := who.resources.current(resource_key)
	var top := who.resources.maximum(resource_key)
	var threshold := top if full else StatMath.from_float(absolute)
	if not full and percent > 0:
		threshold = StatMath.mul(top, StatMath.from_percent(percent))
	ledger.call(&"note", rt, event, ctx.event_on(event, on_self), who.side, cur, top, threshold, ok)
	return ok
