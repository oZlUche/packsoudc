## 248 独立对照。捕获时绑定具体待战字典，不能按相同节点号或内容比较。
extends RefCounted

var origin: WeakRef
var owner_run: WeakRef
var pending: Dictionary
var consumed := false


func _init(source: GameScreen) -> void:
	origin = weakref(source)
	owner_run = weakref(source.flow.run)
	pending = source.flow.run.events.pending_battle


func accept(game: GameDirector, check_screen := true, check_pending := true, detail: Callable = Callable()) -> bool:
	if consumed or not is_instance_valid(game) or game.flow == null:
		return false
	var run := game.flow.run
	var screen := game.overlay()
	if run == null or run.events == null or run.is_over() or run.events.pending_battle.is_empty():
		return false
	if screen == null or screen.screen != GameFlow.Screen.PREBATTLE or screen.is_queued_for_deletion():
		return false
	if check_screen and screen != origin.get_ref():
		return false
	if check_pending and (run != owner_run.get_ref() or not is_same(pending, run.events.pending_battle)):
		return false
	consumed = true
	var ok := game.flow.start_battle()
	if detail.is_valid():
		detail.call(ok)
	return ok
