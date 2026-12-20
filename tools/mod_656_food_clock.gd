## MOD-656 独立工具：godot --headless --script res://tools/mod_656_food_clock.gd
## 跑一遍审计并打印 JSON；退出码 0 = 通过，1 = 搭建失败或出现无法解释的偏差
extends SceneTree

const Suite := preload("res://tests/run/test_mod_656_food_clock.gd")


var _finished := false


func _initialize() -> void:
	var sink := func(r: Dictionary) -> void:
		print(JSON.stringify(r, "  "))
	var rep: Dictionary = Suite.collect(sink)
	_finished = true
	quit(0 if bool(rep.get("ok", false)) else 1)


func _process(_delta: float) -> bool:
	# 初始化因脚本异常中断时避免无头进程挂起。
	if not _finished:
		quit(2)
	return true
