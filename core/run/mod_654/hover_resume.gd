extends RefCounted

# 悬停状态复刻：只读查询，不改地图、不抢焦点、不点击
var immediate: bool = false
var enabled: bool = true
var target: int = -1
var rebuilds: int = 0

var _trail: Array = []
var _was_blocked: bool = false
var _waiting: bool = false


func sample(blocked: bool, motion: bool, point: Vector2, hit: Callable, route: Callable) -> Dictionary:
	if not enabled:
		_reset()
		_was_blocked = true    # 重新启用时按解除阻塞处理
		return _out()
	if blocked:
		_reset()
		_was_blocked = true    # 阻塞期间不调用任何回调
		return _out()
	var check: bool = motion
	if _was_blocked:
		_was_blocked = false
		_reset()               # 解除阻塞：遗忘缓存目标
		_waiting = not immediate
		check = immediate or motion
	if _waiting:
		if not motion:
			return _out()      # 延迟模式：等待第一次有效鼠标移动（同位置也算）
		_waiting = false
		check = true
	if not check:
		return _out()
	if not hit.is_valid():
		_reset()
		return _out()
	var r: Variant = hit.call(point)
	var id: int = int(r) if r is int else -1
	if id == target:
		return _out()          # 目标未变：不重复重建
	target = id
	_trail = []
	if id >= 0:
		rebuilds += 1
		if route.is_valid():
			var path: Variant = route.call(id)
			if path is Array:
				_trail = (path as Array).duplicate()
	return _out()


func _reset() -> void:
	target = -1
	_trail = []


func _out() -> Dictionary:
	return {"target": target, "trail": _trail.duplicate(), "rebuilds": rebuilds}
