extends SceneTree
## MOD-553 真实计时：godot --headless --path . -s res://tools/mod_553_walk_interruption.gd -- --case=NAME [--off]
## NAME = plain（有动画走完）/ no_anim / stop（第一步后停走）/ retarget（停走后立刻再点同一终点）/ pause / bag / refused（第三步的路断了）。
## 真实游戏场景，等真实计时器到期（等连走结束、再多等 3 秒，旧计时器早过期了）后再核位置；打印一行 M553 {...}：时间线、终点、移动次数与实扣；坏参数退出 2。

const T := preload("res://tests/ui/test_mod_553_walk_interruption.gd")
const NAMES: Array[String] = ["plain", "no_anim", "stop", "retarget", "pause", "bag", "refused"]

var _name := ""
var _raw := {}


func _initialize() -> void:
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			_raw = {Mod553Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and NAMES.has(kv[1]):
			_name = kv[1]
		else:
			ok = false
	if not ok or _name == "":
		print("M553 bad_arg")
		quit(2)
		return
	UiTheme.install()
	_go.call_deferred()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _go() -> void:
	var env := T.setup(root, "mod553tool", _name != "no_anim")
	await process_frame
	var l := Mod553Log.watch(env.run.travel, _raw)
	var ch: Array = env.chain
	var c0: int = env.run.travel.clock.total
	env.map.walk_to(ch[-1])
	l.mark("walk_to", Array(env.map._walk), env.map.walking())
	match _name:
		"stop":
			env.map.stop_walk()
			l.mark("stop", Array(env.map._walk), env.map.walking())
		"retarget":
			env.map.stop_walk()
			env.map.walk_to(ch[-1])
			l.mark("retarget", Array(env.map._walk), env.map.walking())
		"pause":
			env.map.toggle_pause()
			l.mark("pause_open", Array(env.map._walk), env.map.walking())
		"bag":
			env.map.toggle_bag()
			l.mark("bag_open", Array(env.map._walk), env.map.walking())
		"refused":
			env.run.map.remove_edge(env.run.map.edge_between(ch[1], ch[2]))
	var waited := 0.0
	while env.map.walking() and waited < 12.0:
		await _wait(0.25)
		waited += 0.25
	l.mark("walk_over", Array(env.map._walk), env.map.walking())
	await _wait(3.0)
	l.mark("after_3s", Array(env.map._walk), env.map.walking())
	match _name:
		"pause":
			env.map.toggle_pause()
		"bag":
			env.map.toggle_bag()
	await _wait(1.0)
	var end := l.mark("end", Array(env.map._walk), env.map.walking())
	var moved: Array = l.rows.filter(func(r): return r.ev == "moved")
	var out := {"case": _name, "own": "on" if l.on else "off", "start": env.start, "chain": ch,
		"at": env.run.travel.current_id, "spent": env.run.travel.clock.total - c0}
	if l.on:
		out.rows = l.rows
		out.moves = moved.size()
		out.gaps = []
		for i in range(1, moved.size()):
			(out.gaps as Array).append(int(moved[i].ms) - int(moved[i - 1].ms))
		out.end = end
	T.teardown(env, l)
	await process_frame
	print("M553 ", JSON.stringify(out))
	quit(0)
