## MOD-591：独立画布。先铺一层固定底色，再照给定次序用真实绘制入口（注入的绘制脚本的 draw_shape）画区块。
## 只画区块，不画路与节点 —— 和完整地图视图对照时，差出来的就是图标与路线盖住的部分。
class_name Mod591Canvas
extends Control

var zs = null
var shapes: Array = []
var bg := Color.BLACK
var light := false
var reverse := false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), bg)
	if zs == null:
		return
	var list := shapes.duplicate()
	if reverse:
		list.reverse()
	for s in list:
		zs.draw_shape(self, s, light)
