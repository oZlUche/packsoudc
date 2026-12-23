extends SceneTree
## MOD-561 真实计时与镜头：godot --headless --path . -s res://tools/mod_561_walk_pointer.gd -- --case=NAME [--off]
## NAME = plain / no_anim / stop（第一步途中右键）/ stop_same（右键后立刻再点同一终点）/ stop_other（右键后立刻点另一终点）/
## hold_right（连走途中按住左键再点右键）/ left_stop（连走途中左键再点）/ follow（连走时按住左键，镜头跟随补间挪动后松开）。
## 所有点击都由视口投递鼠标按下 / 松开；等连走结束、再多等 3 秒（旧计时器早过期）后核。打印一行 M561 {...}；坏参数退出 2。

const T := preload("res://tests/ui/test_mod_561_walk_pointer.gd")
const NAMES: Array[String] = ["plain", "no_anim", "stop", "stop_same", "stop_other", "hold_right", "left_stop", "follow"]

var _name := ""
var _raw := {}


func _initialize() -> void:
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			_raw = {Mod561Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and NAMES.has(kv[1]):
			_name = kv[1]
		else:
			ok = false
	if not ok or _name == "":
		print("M561 bad_arg")
		quit(2)
		return
	UiTheme.install()
	_go.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _go() -> void:
	var env := T.setup(root, "mod561tool", _name != "no_anim", _raw)
	await process_frame
	var v = env.view
	var ch: Array = env.chain
	var l: Mod561Log = env.log
	if _name == "follow":
		v.zoom_at(v.to_screen(v.positions()[env.start]), 3.0)     # 放大：每一步都跑出镜头中间那块，镜头跟着补间
		await process_frame
	var c0: int = env.run.travel.clock.total
	var end_pan := Vector2.ZERO
	var goal: int = ch[-1]
	if _name == "follow":
		for id in ch:     # 放大后还在安全区里的最远一个
			if v.safe_rect().has_point(v.to_screen(v.positions()[id])):
				goal = id
	T.click(env, goal)
	T.snap(env, "click_end")
	match _name:
		"stop":
			await _wait(0.3)
			T.right(env, T.screen_of(env, env.start))
			T.snap(env, "right")
		"stop_same":
			await _wait(0.3)
			T.right(env, T.screen_of(env, env.start))
			T.snap(env, "right")
			T.click(env, ch[-1])
			T.snap(env, "reclick_same")
		"stop_other":
			await _wait(0.3)
			T.right(env, T.screen_of(env, env.start))
			T.snap(env, "right")
			T.click(env, ch[2])
			T.snap(env, "click_other")
		"hold_right":
			await _wait(0.3)
			var at := T.screen_of(env, ch[-1])
			T.left_down(env, at)
			T.right(env, at)
			T.left_up(env, at)
			T.snap(env, "hold_right")
		"left_stop":
			await _wait(0.3)
			T.click(env, ch[-1])
			T.snap(env, "left_again")
		"follow":
			await _wait(0.1)
			var at := T.screen_of(env, env.start)     # 按住起点（连走途中左键 = 停）
			var pan0: Vector2 = v.pan
			T.left_down(env, at)
			var held := 0.0
			while held < 1.2 and (v.pan as Vector2).distance_to(pan0) < 40.0:
				await process_frame
				held += 1.0 / 60.0
			T.left_up(env, at)
			end_pan = (v.pan as Vector2) - pan0
			T.snap(env, "release")
	var waited := 0.0
	while (env.map.walking() or v.settling()) and waited < 15.0:
		await _wait(0.25)
		waited += 0.25
	T.snap(env, "walk_over")
	await _wait(3.0)
	T.snap(env, "after_3s")
	var out := {"case": _name, "start": env.start, "chain": ch, "at": env.run.travel.current_id, "spent": env.run.travel.clock.total - c0,
		"queue": Array(env.map._walk), "summary": l.summary()}
	if l.on:
		out.steps = l.steps()
		out.rows = l.rows
	if _name == "follow":
		out.goal = goal
		out.pan_moved = [snappedf(end_pan.x, 0.1), snappedf(end_pan.y, 0.1)]
	print("M561 ", JSON.stringify(out))
	T.teardown(env)
	await process_frame
	quit(0)
