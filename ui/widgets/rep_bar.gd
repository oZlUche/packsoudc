## 一方的声望条（委托稿第四轮）：按这一方最后一档归一，过了就填满；每一档门槛一道细刻度，到了的亮
class_name RepBar
extends Control

const GROOVE := Color("17140f")
const FILL := Color("c9a04e")
const LIT_TICK := Color("ffe39a")
const TICK := Color("6d6658")

var part := 0.0
## 各档门槛在条上的位置（0–1，最后一档不画）
var ticks: Array[float] = []


func setup(book: CommissionBook, f: FactionDef, box: Vector2) -> void:
	custom_minimum_size = box
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var last := 1
	for n in Commissions.nodes_of(f):
		last = maxi(last, int(n.get("rep", 0)))
	part = clampf(float(book.rep_of(f.id)) / float(last), 0.0, 1.0)
	for n in Commissions.nodes_of(f):
		var at := float(int(n.get("rep", 0))) / float(last)
		if at > 0.0 and at < 1.0 and not ticks.has(at):
			ticks.append(at)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROOVE)
	draw_rect(Rect2(2.0, 2.0, (size.x - 4.0) * part, size.y - 4.0), FILL)
	for at in ticks:
		draw_rect(Rect2(floorf(2.0 + (size.x - 4.0) * at) - 1.0, 0.0, 2.0, size.y), LIT_TICK if at <= part else TICK)
