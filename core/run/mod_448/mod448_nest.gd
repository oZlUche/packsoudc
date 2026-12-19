## MOD-448：探针效果。改当前包（加固定值、按计划取消），再按计划同步派发一个内层包（挨打方换成对方），
## 回来后记下当前包是否复原、外层的改动是否被内层带走；另发一条普通事件入队，单独记队列。
class_name Mod448Nest
extends CombatEffect

var book: Array = []
## 嵌到第几层为止（根 = 1）
@export var levels: int = 1
## 哪几层取消自己这一包
var cancel_at: Array = []
## 普通事件名（入队，不同步）
const NOTE := &"m448_note"


func apply(ctx: RuleContext) -> void:
	var b := ctx.battle
	var p := b.current_damage()
	if p == null:
		return
	var level := p.origin.count(".") + 1
	p.add_flat(level * 1000)
	if cancel_at.has(level):
		p.cancel()
	b.emit(NOTE, p.victim_side(), {"tag": p.origin})
	if level >= levels:
		return
	var inner := DamagePacket.create(p.type, p.raw + 10000, b.opponent_of(p.victim))
	inner.origin = p.origin + ".1"
	b.dispatch_before_damage(inner)
	book.append({"at": "back", "tag": p.origin, "inner": inner.origin, "restored": b.current_damage() == p, "depth": Mod448Stack.depth(b),
		"flat": p.flat, "cancelled": p.cancelled, "raw": p.raw, "victim": p.victim_side(),
		"inner_flat": inner.flat, "inner_cancelled": inner.cancelled})


func describe() -> String:
	return ""
