## MOD-580 证据：走图中镜头的自动跟随、空格锁定与手动接管。真实游戏屏（自由模式、标准出装、开局缩放 2 倍）。
## 表 1 = 手动推帧（测试同一套情形，按种子）；表 2 = 真实帧（不手推，等引擎走帧；按键走 Input）；
## 表 3 = 真实失焦（--focus，需有显示：xvfb-run 下开第二个系统窗口抢焦点）。
## 用法：godot --headless --path . --script res://tools/mod_580_map_follow_control.gd -- --out <文件> [--seeds 7,11]
##       xvfb-run -a godot --path . --script res://tools/mod_580_map_follow_control.gd -- --focus --out <文件>
extends SceneTree

const X := preload("res://core/run/mod_580/mod580_follow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"

var out_path := ""
var seeds: Array = [7, 11]
var focus_mode := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--seeds" and i + 1 < args.size():
			seeds = Array(args[i + 1].split(",")).map(func(x: String) -> int: return int(x))
		if args[i] == "--focus":
			focus_mode = true
	_go.call_deferred()


func make_game() -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		root.add_child(game)
		Support.pass_tutorials(game.flow)
		game.flow.player_baseline = CombatantBaseline.with_hp(10000.0)
		return game


func _go() -> void:
	UiTheme.install()
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1600, 1600)
	var md: Array[String] = []
	md.append("# MOD-580 走图中的镜头（工具 tools/mod_580_map_follow_control.gd 生成）")
	md.append("")
	md.append("环境：%s，%s，显示 %s，视口 %s。章节 free_mode（教学关），出装 standard，开局取第一个入口、缩放 2 倍（围着安全区中心，玩家滚轮同一入口）。" % [
		Engine.get_version_info()["string"], OS.get_name(), DisplayServer.get_name(), str(root.size)])
	md.append("走一步 = MapScreen.step（→ flow.step_to → _on_moved：hop_from + follow_current）；空格 = Input.parse_input_event + flush（窗口 → 地图屏 _unhandled_key_input）；拖图 = 视口 push_input（→ MapView._gui_input）。")
	md.append("目标点：能走的邻点，事件点放后（事件页夹具点不完）；打完仗升级弹的选牌由夹具收起（测试安排）。「摆镜头」= 平移让目标点落在跟随带某处（测试安排，不缩放）。")
	md.append("")
	if focus_mode:
		md.append_array(await _focus_real())
	else:
		md.append_array(_manual())
		md.append("")
		md.append_array(await _real())
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	print("\n".join(md))
	quit(0)


#region 表 1：手动推帧
func _manual() -> Array[String]:
	var md: Array[String] = []
	md.append("## 表 1 · 手动推帧（每帧先 MapView._process，再推镜头补间；1/60 秒一帧）")
	md.append("")
	md.append("| 种子 | 情形 | 目标（类型） | 摆在（视图 x） | 跟随带 x | 走后补间（帧，秒） | 跳（帧） | 站定后棋子在带内 | 锁住且在跳：帧 / 其中补间在推 / 最远偏离（补间推 · 没推） | 其它 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|")
	var detail: Array[String] = []
	for sd: int in seeds:
		for n in X.scenes():
			var r := X.run_scene(String(n), make_game(), sd)
			Support.cleanup("m580_" + String(n))
			var rows: Array = r.get("rows", [])
			var b: Rect2 = r.get("band", Rect2())
			var tw := X.tween_span(rows)
			var hp := X.hop_span(rows)
			var ls := X.lock_stats(rows)
			md.append("| %d | %s | %s（%s） | %s | %.2f～%.2f | %s | %s | %s | %d / %d / %.1f · %.1f | %s |" % [sd, n, r.get("target", -1), r.get("type", ""),
				_x(r.get("placed", null)), b.position.x, b.end.x, _span(tw), _span(hp, false), "是" if bool(r["end"]["in_band"]) else "否",
				ls["hop"], ls["tween"], ls["worst_tween"], ls["worst_free"], _extra(r)])
			if sd == int(seeds[0]) and ["hold", "press_mid", "release_mid", "interrupt_skip", "paper"].has(n):
				detail.append("")
				detail.append("### 种子 %d · %s 逐帧（每 6 帧一行，事件帧都列）" % [sd, n])
				detail.append("")
				detail.append("事件：" + "；".join((r.get("events", []) as Array).map(func(e: Dictionary) -> String: return "帧 %d %s%s" % [e["f"], e["kind"], _ev(e)])))
				detail.append("")
				detail.append("| 帧 | 秒 | 时点 | 锁 | 空格 | 补间 | 跳 | 棋子（视图） | 带内 | 平移 | 锁住该在 | 偏离 |")
				detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
				var ev_f := {}
				for e: Dictionary in r.get("events", []):
					ev_f[int(e["f"])] = true
				for x: Dictionary in rows:
					var fx := int(x["f"])
					if fx % 6 != 0 and not ev_f.has(fx) and not ev_f.has(fx - 1):
						continue
					detail.append("| %d | %.3f | %s | %s | %s | %s | %s | %s | %s | %s | %s | %.1f |" % [fx, x["t"], x["tag"], _yn(x["lock"]), _yn(x["space"]), _yn(x["following"]),
						_yn(x["hopping"]), _v(x["pawn"]), _yn(x["in_band"]), _v(x["pan"]), _v(x["want"]), x["off"]])
	md.append("")
	md.append("同一路线开 / 不开动画（种子各自，每步取 id 最小的能走邻点，事件点放后；每步站定、看完叠层）：")
	md.append("")
	md.append("| 种子 | 动画 | 路线 | 每步后时钟 | 每步付 | 新到达次数 | 每步帧数 | 每步起了跟随补间 | 末了棋子在带内 |")
	md.append("|---|---|---|---|---|---|---|---|---|")
	for sd: int in seeds:
		for a: bool in [true, false]:
			var rt := X.route(make_game(), sd, a)
			Support.cleanup("m580_route_" + ("a" if a else "b"))
			md.append("| %d | %s | %s | %s | %s | %d | %s | %s | %s |" % [sd, _yn(a), str(rt["path"]), str(rt["clocks"]), str(rt["paid"]), rt["arrivals"], str(rt["frames"]),
				str((rt["follows"] as Array).map(func(b: bool) -> String: return _yn(b))), _yn(rt["in_band"])])
	md.append_array(detail)
	return md


static func _extra(r: Dictionary) -> String:
	var out: Array = []
	if r.has("natural"):
		var nat: Dictionary = r["natural"]
		out.append("原纸：%d 点里被纸边夹的 %d、离中心最远 %s（带半宽半高 %s），夹到带外 %d 个；构造后摆在带内 %s、focus_pan 与当前差 %.1f" % [nat["nodes"], nat["clamped"], _v(nat["worst"]),
			_v(nat["half"]), (nat["outside"] as Array).size(), _yn(r.get("placed_in_band", false)), float(r.get("focus_gap", 0.0))])
	var names := {"drag_empty": "空处拖", "drag_node": "邻点上拖", "nudge_node": "邻点上小挪", "drag": "补间中拖", "drag_held": "按住空格拖（不松鼠标）"}
	for k: String in names:
		if r.has(k) and not (r[k] as Dictionary).is_empty():
			var d: Dictionary = r[k]
			var what: String = names[k]
			out.append("%s：挪 %s → 平移 %s、%s" % [what, _v(d["delta"]), _v(d["pan_moved"]), "走了一步" if bool(d["stepped"]) else "没走"])
	if r.has("pan_next_frame"):
		out.append("拖完同帧平移 %s，下一帧 %s（锁住摆回）" % [_v(r["pan_after_drag"]), _v(r["pan_next_frame"])])
	if r.has("after_out"):
		out.append("模拟失焦后：锁 %s、空格仍按着 %s" % [_yn(r["after_out"]["lock"]), _yn(r["after_out"]["space"])])
	return "；".join(out) if not out.is_empty() else "—"
#endregion


#region 表 2：真实帧
func _real() -> Array[String]:
	var md: Array[String] = []
	md.append("## 表 2 · 真实帧（不手推：每帧 await process_frame 后读；引擎自己推 _process 与补间、地图屏导演照常跑）")
	md.append("")
	md.append("| 种子 | 情形 | 走后补间（帧） | 跳（帧） | 锁住且在跳：帧 / 其中补间在推 / 最远偏离（补间推 · 没推） | 站定时棋子在带内 | 说明 |")
	md.append("|---|---|---|---|---|---|---|")
	for sd: int in seeds:
		for n in ["out", "hold", "press_mid", "release_mid", "interrupt_skip"]:
			var p := X.open(make_game(), "m580_real_" + n, sd)
			var tg := p.target()
			p.place_band(tg, 1.0)
			var say := ""
			match n:
				"out":
					p.step(tg)
				"hold":
					p.key_space(true)
					await _wait(p, 30)
					p.step(tg)
				"press_mid":
					p.step(tg)
					await _wait(p, 12)
					p.key_space(true)
				"release_mid":
					p.key_space(true)
					await _wait(p, 30)
					p.step(tg)
					await _wait(p, int(float(p.view.call("_hop_total")) * 30.0))
					p.key_space(false)
				"interrupt_skip":
					p.step(tg)
					await _wait(p, 5)
					p.view.call("finish_hop")
					say = "第 5 帧跳直接到头"
			var guard := 0
			while (p.hopping() or p.following()) and guard < 300:
				guard += 1
				await _wait(p, 1)
			var end := p.sample("站定")
			if Input.is_key_pressed(KEY_SPACE):
				p.key_space(false)
			var ls := X.lock_stats(p.rows)
			md.append("| %d | %s | %s | %s | %d / %d / %.1f · %.1f | %s | %s |" % [sd, n, _span(X.tween_span(p.rows), false), _span(X.hop_span(p.rows), false),
				ls["hop"], ls["tween"], ls["worst_tween"], ls["worst_free"], _yn(end["in_band"]), say if say != "" else "—"])
			p.close()
			await process_frame
			Support.cleanup("m580_real_" + n)
	return md


## 等 [param n] 个真实帧，每帧读一行（帧号自己数）
func _wait(p: Mod580Follow, n: int) -> void:
	for i in n:
		await process_frame
		p.f += 1
		p.t += get_root().get_process_delta_time()
		p.sample("")
#endregion


#region 表 3：真实失焦
func _focus_real() -> Array[String]:
	var md: Array[String] = []
	md.append("## 表 3 · 真实失焦（系统窗口：主窗口按住空格时开第二个系统窗口并抢焦点，再还回来）")
	md.append("")
	if DisplayServer.get_name() == "headless":
		md.append("没有显示（headless），未覆盖。")
		return md
	root.gui_embed_subwindows = false
	var p := X.open(make_game(), "m580_focus", int(seeds[0]))
	await _wait(p, 10)
	p.key_space(true)
	await _wait(p, 10)
	var rows: Array = []
	rows.append(["按住空格", root.has_focus(), Input.is_key_pressed(KEY_SPACE), bool(p.view.get("lock_on_player"))])
	var w := Window.new()
	w.size = Vector2i(200, 120)
	w.title = "focus"
	root.add_child(w)
	w.popup()
	w.grab_focus()
	DisplayServer.window_move_to_foreground(w.get_window_id())
	await _wait(p, 20)
	rows.append(["第二个窗口抢焦点后 20 帧", root.has_focus(), Input.is_key_pressed(KEY_SPACE), bool(p.view.get("lock_on_player"))])
	var tg := p.target()
	p.place_band(tg, 1.0)
	p.step(tg)
	var guard := 0
	while (p.hopping() or p.following()) and guard < 300:
		guard += 1
		await _wait(p, 1)
	rows.append(["失焦中走一步、站定", root.has_focus(), Input.is_key_pressed(KEY_SPACE), bool(p.view.get("lock_on_player"))])
	w.queue_free()
	root.grab_focus()
	DisplayServer.window_move_to_foreground(root.get_window_id())
	await _wait(p, 20)
	rows.append(["关掉第二个窗口、主窗口拿回焦点后 20 帧", root.has_focus(), Input.is_key_pressed(KEY_SPACE), bool(p.view.get("lock_on_player"))])
	md.append("| 时点 | 主窗口有焦点 | 引擎认为空格按着 | 镜头锁住 |")
	md.append("|---|---|---|---|")
	for r: Array in rows:
		md.append("| %s | %s | %s | %s |" % [r[0], _yn(r[1]), _yn(r[2]), _yn(r[3])])
	md.append("")
	md.append("锁住且在跳：%s" % str(X.lock_stats(p.rows)))
	if Input.is_key_pressed(KEY_SPACE):
		p.key_space(false)
	p.close()
	return md
#endregion


static func _span(s: Array, secs: bool = true) -> String:
	if int(s[0]) < 0:
		return "无"
	return "%d～%d（%.2f 秒）" % [s[0], s[1], float(int(s[1]) - int(s[0]) + 1) / 60.0] if secs else "%d～%d" % [s[0], s[1]]


static func _x(v: Variant) -> String:
	return "—" if v == null else "%.2f" % (v as Vector2).x


static func _v(v: Variant) -> String:
	if v is Vector2:
		return "(%.1f, %.1f)" % [(v as Vector2).x, (v as Vector2).y]
	return str(v)


static func _yn(b: Variant) -> String:
	return "是" if bool(b) else "否"


static func _ev(e: Dictionary) -> String:
	var out: Array = []
	for k in ["to", "lock", "space", "following", "pan_moved", "hop", "stepped"]:
		if e.has(k):
			out.append("%s=%s" % [k, _v(e[k]) if not (e[k] is float) else "%.2f" % float(e[k])])
	return "（%s）" % "，".join(out) if not out.is_empty() else ""
