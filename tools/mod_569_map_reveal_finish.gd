## MOD-569 证据：开局第三页预览 → 入局转场 → 释放。
## 一、手动推帧（补间 1/60 s 一步，可复现）：环图与格阵 14 个情形 × 种子；二、真实帧：环图 / 格阵的自然结束与关闭动画各一次，看排版走帧后视角。
## 用法：godot --headless --path . --script res://tools/mod_569_map_reveal_finish.gd -- --out <文件> [--seeds 7,11]
extends SceneTree

const X := preload("res://core/run/mod_569/mod569_reveal.gd")
const T := preload("res://tests/ui/test_mod_569_map_reveal_finish.gd")

var out_path := ""
var seeds: Array = [7, 11]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--seeds" and i + 1 < args.size():
			seeds = Array(args[i + 1].split(",")).map(func(x: String) -> int: return int(x))
	_go.call_deferred()


func _go() -> void:
	UiTheme.install()
	root.size = Vector2i(1600, 1600)
	var was := GameDirector.fades_allowed
	GameDirector.fades_allowed = true
	var md: Array[String] = []
	md.append("# MOD-569 入局转场首帧与释放（工具 tools/mod_569_map_reveal_finish.gd 生成）")
	md.append("")
	md.append("环境：%s，%s，显示 %s；%s。窗口 1600×1600，预览 640×600。" % [Engine.get_version_info()["string"], OS.get_name(), DisplayServer.get_name(), X.visual_note(DisplayServer.get_name() != "headless")])
	md.append("")
	md.append("## 一、手动推帧（补间每步 1/60 s）")
	md.append("")
	md.append("| 情形 | 图 | 路径 | 种子 | 中心分离 px | 矩形洞 | 首帧复算不符 | 导演屏同首帧 | 第 0 帧叠层 | 释放帧 | _after_open | 跳过那下 | 释放时叠层 | 收掉 | 释放后点相邻点 | 视角离对准出生点 px | 站在出生点 | 判定 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var rows: Array = []
	var keep: Dictionary = {}
	for sd: int in seeds:
		for sc0: Dictionary in X.scenes():
			var sc := sc0.duplicate()
			sc["seed"] = sd
			sc["name"] = "%s_%d" % [sc0["name"], sd]
			var r := X.run_scene(sc, root, T.make_game(root), T.make_probe, T.set_size)
			rows.append(r)
			if String(sc0["name"]) == "ring_natural" and sd == int(seeds[0]):
				keep = r
			md.append(_row(r))
	var s := X.summary(rows)
	md.append("")
	md.append("合计 %d 个，判定通过 %d 个。%s" % [s["n"], s["ok"], ("不过：" + "；".join(s["bad"])) if not (s["bad"] as Array).is_empty() else ""])
	md.append("")
	md.append("「跳过那下」= 按下 + 松开推进视口后：按下后是否还在转场 / 点击是否穿透进视图（次数）/ 接收控件；按键跳过用 B（背包键）。「释放后点相邻点」= 释放并收掉叠层后在出生点相邻点上按下松开，视图发出的点击次数与所在帧。")
	if not keep.is_empty():
		md.append("")
		md.append("### %s 逐帧（每 6 帧一行）" % keep["name"])
		md.append("")
		md.append("| 帧 | 转场中 | 缩放 | 平移 | 节点前沿 | 装饰 | 纸半径 | 读数 | 叠层 | _after_open |")
		md.append("|---|---|---|---|---|---|---|---|---|---|")
		var fr: Array = keep["frames"]
		for i in fr.size():
			var x: Dictionary = fr[i]
			if i % 6 != 0 and i != fr.size() - 1 and not (i > 0 and bool(fr[i - 1]["revealing"]) != bool(x["revealing"])):
				continue
			md.append("| %d | %s | %.3f | (%.1f, %.1f) | %s | %.2f | %s | %.2f | %s | %d |" % [x["f"], "是" if x["revealing"] else "否", x["zoom"], (x["pan"] as Vector2).x, (x["pan"] as Vector2).y,
				"全" if is_inf(float(x["front"])) else "%.2f" % float(x["front"]), x["deco"], "撤" if float(x["paper"]) < 0.0 else "%.0f" % float(x["paper"]), x["hud"], ",".join(x["over"]) if not (x["over"] as Array).is_empty() else "—", x["after"]])
	md.append("")
	md.append("## 二、真实帧（不手动推补间，等进程帧；看排版走帧后的视角）")
	md.append("")
	md.append("| 情形 | 释放用了几帧 / 毫秒 | 释放时视角离对准出生点 px | 再走 10 帧后 px | 释放时叠层 | _after_open |")
	md.append("|---|---|---|---|---|---|")
	for sc: Dictionary in [{"name": "real_ring_natural", "map": "ring", "path": "natural"}, {"name": "real_ring_off", "map": "ring", "path": "off"},
			{"name": "real_lattice_natural", "map": "lattice", "path": "natural"}, {"name": "real_lattice_off", "map": "lattice", "path": "off"}]:
		md.append(await _real(sc))
	GameDirector.fades_allowed = was
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	print("\n".join(md))
	quit(0)


func _row(r: Dictionary) -> String:
	var v := X.verdict(r)
	var mine: Dictionary = r.get("mine", {})
	var sk := "—"
	if r.has("skip"):
		var k: Dictionary = r["skip"]
		sk = "%s / %d / %s" % ["仍在" if k["revealing_after_down"] else "已释放", int(k["through"]), k["receiver"]]
	var op := "—"
	if r.has("operable"):
		op = "%d 次 · 第 %d 帧" % [int((r["operable"] as Dictionary)["through"]), int(r.get("operable_f", -1))]
	return "| %s | %s | %s | %d | %s | %s | %s | %s | %s | %d | %d | %s | %s | %s | %s | %.1f | %s | %s |" % [r["name"], r["map"], r["path"], int(r.get("seed", 0)),
		"%.1f" % float(mine["split"]) if not mine.is_empty() else "—", ("是" if bool(mine["rect"]) else "否") if not mine.is_empty() else "—",
		str((r.get("first_bad", []) as Array).size()) if r.has("first_bad") else "—", "是" if bool(r.get("host_same", false)) else "否",
		",".join(r["host_over0"]) if not (r.get("host_over0", []) as Array).is_empty() else "—", int(r.get("release_f", -1)), int(r.get("after_n", -1)), sk,
		",".join(r["over_at_release"]) if not (r.get("over_at_release", []) as Array).is_empty() else "—", ",".join(r.get("cleared", [])) if not (r.get("cleared", []) as Array).is_empty() else "—",
		op, float(r.get("focus_gap", -1.0)), "是" if bool(r.get("at_spawn", false)) else "否", ("过" + ("（注：%s）" % "；".join(v["notes"]) if not (v["notes"] as Array).is_empty() else "")) if v["ok"] else "；".join(v["bad"])]


## 真实帧：导演造的地图屏（不换记数屏），只看转场状态、视角与叠层
func _real(sc: Dictionary) -> String:
	var g: Object = T.make_game(root).call("m569r_" + String(sc["name"]))
	var fl: GameFlow = g.get("flow")
	fl.settings.ui_fades = String(sc["path"]) != "off"
	var setup: Object = g.call("base")
	setup.call("show_page", 2)
	if String(sc["map"]) == "lattice":
		var chs: Array = setup.get("_chapters")
		for i in chs.size():
			if (chs[i] as ChapterDef).id == X.HOURGLASS:
				setup.call("choose_chapter", i)
				setup.call("choose_scale", &"medium")
	setup.call("set_run_seed", 7)
	var pv: Control = setup.call("preview")
	pv.size = Vector2(640, 600)
	pv.call("finish")
	var ids: Array = pv.call("entry_ids")
	setup.call("pick_spawn", int(ids[-1]))
	pv.call("finish")
	if setup.has_method("close_hint"):
		setup.call("close_hint")
	setup.call("depart")
	if fl.screen == GameFlow.Screen.EVENT and bool(fl.last_payload.get("briefing", false)):
		fl.close_briefing()
	var m: Object = g.call("base")
	var t0 := Time.get_ticks_msec()
	var n := 0
	while bool(m.call("revealing")) and n < 600:
		await process_frame
		n += 1
	var ms := Time.get_ticks_msec() - t0
	var v: Object = m.get("_view")
	var sp := int(v.get("current_id"))
	var gap0 := (v.get("pan") as Vector2).distance_to(v.call("focus_pan", sp))
	var d := X.new()
	d.map = m
	d.view = v
	var over0 := d.overlays()
	for i in 10:
		await process_frame
	var gap1 := (v.get("pan") as Vector2).distance_to(v.call("focus_pan", sp))
	var line := "| %s | %d / %d | %.1f | %.1f | %s | — |" % [sc["name"], n, ms, gap0, gap1, ",".join(over0) if not over0.is_empty() else "—"]
	g.call("queue_free")
	await process_frame
	return line
