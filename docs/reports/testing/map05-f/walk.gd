extends SceneTree
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var E = load("res://tests/run/test_events_303.gd")
	var M4 = load("res://tests/run/test_map04_events.gd")
	var c = E._content("frozen_ford")
	for eid in [&"event_ford_ferry", &"event_ford_hearth", &"event_ford_line"]:
		var s = M4._at(c, eid)
		for inst in s.storage.items().duplicate(): s.storage.remove(inst.uid)
		for i in 3: print(eid, " | ", M4._label(s, i), " | ", M4._label(s, i, "en"), " | ", s.events.option_state(i))
	quit()
