## MOD-439：只读探针。原样继承 ResourceCondition，宿主判定照用 super；每次检查记一笔独立判定、宿主结果、
## 主人、顺序、时刻与日志位置，并核这次检查没有改动任何资源。
class_name Mod439Probe
extends ResourceCondition

const B := preload("res://core/run/mod_439/mod439_bounds.gd")

## 共享账本
var book: Array = []


func can_pay(ctx: RuleContext) -> bool:
	var before := B.snap(ctx)
	var x := B.expect(ctx, self)
	x["host"] = super.can_pay(ctx)
	x["untouched"] = B.snap(ctx) == before
	var b := ctx.battle
	x["t"] = b.now
	x["side"] = ctx.owner.side
	x["order"] = ctx.runtime.order
	x["mark"] = b.trace.entries.size() if b.trace != null else 0
	book.append(x)
	return bool(x["host"])
