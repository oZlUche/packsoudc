extends SceneTree
## MOD-554 真实帧：godot --headless --path . -s res://tools/mod_554_ground_warn_move.gd -- --case=NAME [--off]
## NAME = empty / stack / other_node / adjacent / multi / unreachable_never / never_cancel / never_go / repeat。
## 真实游戏场景（种子 7，标准行装，设置在隔离目录），每一下之间过真实帧；打印一行 M554 {...}：
## 独立地面清单、弹窗那一行的数字、点了之后在哪、实扣行动点、物品去向与设置偏好；坏参数退出 2。

const T := preload("res://tests/ui/test_mod_554_ground_warn.gd")
const G := preload("res://core/run/mod_554/mod554_ground.gd")
const NAMES: Array[String] = ["empty", "stack", "other_node", "adjacent", "multi", "unreachable_never", "never_cancel", "never_go", "repeat"]

var _name := ""
var _raw := {}


func _initialize() -> void:
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			_raw = {Mod554Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and NAMES.has(kv[1]):
			_name = kv[1]
		else:
			ok = false
	if not ok or _name == "":
		print("M554 bad_arg")
		quit(2)
		return
	UiTheme.install()
	_go.call_deferred()


func _frames(n := 2) -> void:
	for i in n:
		await process_frame


func _shot(env: Dictionary) -> Dictionary:
	var p := T.popup(env)
	return {"open": p.open, "ints": p.ints}


func _press(b: BaseButton) -> void:
	if b != null:
		b.pressed.emit()


func _go() -> void:
	var env := T.setup(root, "mod554tool", _name != "unreachable_never")
	await _frames()
	var run: RunState = env.run
	var uids: Array = []
	match _name:
		"stack":
			uids.append(T.drop(env, &"earth_crystal", 3))
			uids.append(T.drop(env, &"bandage"))
		"empty":
			pass
		_:
			uids.append(T.drop(env, &"bandage"))
	var a: int = run.travel.available_moves()[0]
	var c0: int = run.travel.clock.total
	var out := {"case": _name, "start": env.start, "a": a}
	out.ground = G.ground(run, _raw)
	var steps: Array = []
	match _name:
		"empty", "stack", "adjacent":
			env.map._on_node_pressed(a, MOUSE_BUTTON_LEFT, false)
			await _frames()
			steps.append({"do": "click_a", "popup": _shot(env), "at": run.travel.current_id})
			_press(T.popup(env).go)
			await _frames()
			steps.append({"do": "go", "at": run.travel.current_id, "warn_open": env.map.ground_warn_open()})
		"other_node":
			env.map.step(a)
			await _frames()
			var nb: Array = Array(run.travel.available_moves()).filter(func(x): return x != env.start)
			var to: int = nb[0] if not nb.is_empty() else env.start
			env.map._on_node_pressed(to, MOUSE_BUTTON_LEFT, false)
			await _frames()
			steps.append({"do": "step_a_then_click", "to": to, "popup": _shot(env), "at": run.travel.current_id, "due": env.map.ground_warn_due()})
		"multi":
			var b := -1
			for nb in MapNavigator.available_moves(run.map, a):
				if nb != env.start and not run.travel.available_moves().has(nb):
					b = nb
					break
			out.b = b
			out.path = Array(env.map.walk_path(b))
			env.map._on_node_pressed(b, MOUSE_BUTTON_LEFT, false)
			await _frames()
			steps.append({"do": "click_b", "popup": _shot(env), "at": run.travel.current_id})
			_press(T.popup(env).go)
			var waited := 0
			while env.map.walking() and waited < 200:
				await _frames(1)
				waited += 1
			await _frames()
			steps.append({"do": "go", "at": run.travel.current_id, "history_tail": Array(run.travel.history).slice(-3), "frames": waited})
		"unreachable_never":
			var far := T._far(env)
			out.far = far
			env.map._on_node_pressed(far, MOUSE_BUTTON_LEFT, false)
			await _frames()
			var p := T.popup(env)
			steps.append({"do": "click_far", "popup": _shot(env), "at": run.travel.current_id})
			if p.never != null:
				(p.never as BaseButton).button_pressed = true
			_press(p.go)
			await _frames()
			steps.append({"do": "never_go", "at": run.travel.current_id, "spent": run.travel.clock.total - c0, "pref": env.flow.settings.leave_ground_warn, "file_pref": GameSettings.load_from(env.settings).leave_ground_warn})
		"never_cancel", "never_go":
			env.map._on_node_pressed(a, MOUSE_BUTTON_LEFT, false)
			await _frames()
			var p := T.popup(env)
			steps.append({"do": "click_a", "popup": _shot(env)})
			if p.never != null:
				(p.never as BaseButton).button_pressed = true
			_press(p.stay if _name == "never_cancel" else p.go)
			await _frames()
			steps.append({"do": "stay" if _name == "never_cancel" else "go", "at": run.travel.current_id, "pref": env.flow.settings.leave_ground_warn, "file_pref": GameSettings.load_from(env.settings).leave_ground_warn})
			if _name == "never_cancel":
				env.map._on_node_pressed(a, MOUSE_BUTTON_LEFT, false)
				await _frames()
				steps.append({"do": "click_again", "popup": _shot(env)})
		"repeat":
			for i in 3:
				env.map._on_node_pressed(a, MOUSE_BUTTON_LEFT, false)
			await _frames()
			steps.append({"do": "click_x3", "popups": env.game.find_children("GroundWarn*", "", true, false).size(), "at": run.travel.current_id})
			_press(T.popup(env).stay)
			env.map.open_ground_warn(a)
			steps.append({"do": "stay_then_reopen_same_frame", "confirm": env.map.confirm_open(), "warn_open": env.map.ground_warn_open(), "name": String(env.map._confirm.name)})
			await _frames()
			steps.append({"do": "after_frames", "warn_open": env.map.ground_warn_open(), "name": String(env.map._confirm.name)})
			env.map.cancel_extract()
	out.steps = steps
	out.at = run.travel.current_id
	out.spent = run.travel.clock.total - c0
	out.where = G.where(run, uids)
	print("M554 ", JSON.stringify(out))
	T.teardown(env)
	await _frames()
	quit(0)
