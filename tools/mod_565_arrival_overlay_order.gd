## MOD-565 证据：godot --headless --path . --script res://tools/mod_565_arrival_overlay_order.gd -- --out <md> [--type event] [--from N]
extends SceneTree

const X := preload("res://core/run/mod_565/mod565_order.gd")
const GAME := "res://ui/game/game.tscn"


static func _list(a: Array) -> String:
	return " ".join(a.map(func(x: Variant) -> String: return str(x))) if not a.is_empty() else "—"


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var out := ""
	var type := &"event"
	var from := 1
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--type" and i + 1 < args.size():
			type = StringName(args[i + 1])
		if args[i] == "--from" and i + 1 < args.size():
			from = int(args[i + 1])
	var c := X.content()
	var info := X.find_seed(c, type, from)
	var host := root
	var n := [0]
	var make := func() -> Object:
		n[0] += 1
		var g = load(GAME).instantiate()
		g.save_path = "user://mod565_%d_run.json" % n[0]
		g.meta_path = "user://mod565_%d_meta.json" % n[0]
		g.settings_path = "user://mod565_%d_settings.json" % n[0]
		host.add_child(g)
		return g
	var anim := func(want: bool) -> void: GameDirector.fades_allowed = want
	var L: PackedStringArray = []
	L.append("# MOD-565 抵达动画结束前暂缓的事件界面（工具 tools/mod_565_arrival_overlay_order.gd 生成）")
	L.append("")
	L.append("free_mode（教程关）根种子 %d，出生点 %d，旁边 %s 点 %d。真实游戏场景（ui/game/game.tscn），帧 = 固定 1/60 s 手动推地图视图与导演的 _process；「注入」= 测试直接发的信号或改的字段，「真实」= 玩家能做的动作。" % [int(info["seed"]), int(info["entry"]), type, int(info["next"])])
	for sc: Dictionary in X.scenes():
		var r: Dictionary = X.run_scene(sc, make, anim, c, info)
		L.append("")
		L.append("## %s（换屏动画%s）" % [r["name"], "开" if bool(r["anim"]) else "关"])
		L.append("")
		L.append("操作：%s。" % " → ".join((r["ops"] as Array).map(func(o: Dictionary) -> String: return "第 %d 帧 %s（%s）" % [int(o["f"]), o["text"], o["kind"]])))
		L.append("")
		L.append("| 帧 | 事件 |")
		L.append("|---|---|")
		for e: Dictionary in r["trace"]:
			var what := ""
			match String(e["kind"]):
				"请求":
					what = "请求 %s 点 %d → %s" % [X.screen_name(int(e["screen"])), int(e["node"]), ("挂起 %s 点 %d" % [X.screen_name(int(e["held"][0])), int(e["held"][1])]) if not (e["held"] as Array).is_empty() else "不挂起"]
				"落地":
					what = "落地信号（此时挂起 %s）" % ("有" if not (e["held"] as Array).is_empty() else "无")
				"打开":
					what = "打开 %s 点 %d（新实例）" % [X.screen_name(int(e["screen"])), int(e["node"])]
				"操作":
					what = "%s（%s）" % [e["text"], e["src"]]
			L.append("| %d | %s |" % [int(e["f"]), what])
		L.append("")
		L.append("逐帧状态变化：")
		L.append("")
		L.append("| 帧 | 挂起 | 叠层 | 棋子未站定 | 选牌开着 | 落地信号上的释放回调 |")
		L.append("|---|---|---|---|---|---|")
		var prev := ""
		for row: Dictionary in r["frames"]:
			var key := "%s|%d|%s|%s|%d" % [str(row["held"]), int(row["overlay"]), str(row["settling"]), str(row["pick"]), int(row["links"])]
			if key == prev:
				continue
			prev = key
			L.append("| %d | %s | %s | %s | %s | %d |" % [int(row["f"]), ("%s 点 %d" % [X.screen_name(int(row["held"][0])), int(row["held"][1])]) if not (row["held"] as Array).is_empty() else "—",
				X.screen_name(int(row["overlay"])) if int(row["overlay"]) >= 0 else "—", "是" if bool(row["settling"]) else "否", "是" if bool(row["pick"]) else "否", int(row["links"])])
		L.append("")
		L.append("汇总：请求 %d 次（挂起 %s）；落地信号 %d 次；开始挂起第 %d 帧、挂起结束（开屏或被清空）第 %d 帧；打开 %s；释放回调最多 %d 条；结束时流程屏 %s，事件还挂着 %s。" % [
			int(r["requests"]), _list(r["req_held"]), int(r["settled"]), int(r["first_held"]), int(r["released"]),
			_list(r["opened"]), int(r["max_links"]), r["flow_screen"], "是" if bool(r["pending_event"]) else "否"])
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0)
