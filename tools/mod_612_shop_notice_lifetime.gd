## MOD-612 工具：商店头一回提示从店里到地图的来源、挂载、排队与消退 —— 真实游戏屏，店里用真实引擎输入。
## 两条自然路线：A = 自由模式种子 1、挑「进攻」出装、起点 2 → 1 → 8 → 21 商店；B = 自由模式种子 12、默认出装、起点 1 → 11 商店。
## 每条走：从未进店 / 进店 Esc 走 / 点 × 走 / 成交 / 放上秤再 Esc / 进店立刻按 B / 店里干等 / 回地图开暂停 / 存档退出再继续（重发）。
## 等待段：真实时间（--real，按帧等到收卷或预算到）或快进（测试同款，直接喂告示层 step）。--shots 目录 = 同帧截图（要 xvfb）。
##     godot --headless --path . --script res://tools/mod_612_shop_notice_lifetime.gd -- --out <文件> [--real] [--shots <目录>]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const ROUTES := [
	{"name": "A", "seed": 1, "entry": 2, "preset": "preset_offense", "about": "种子 1、进攻出装、起点 2 → 1 → 8 → 21 商店"},
	{"name": "B", "seed": 12, "entry": 1, "preset": "", "about": "种子 12、默认出装、起点 1 → 11 商店"},
]
const SCENES := ["never", "esc", "close", "deal", "cancel", "bag", "wait", "pause", "reload"]
## 等待预算（秒）：提示本来停 60 秒
const BUDGET := 75.0

var out_path := ""
var real := false
var shots := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
		if args[i] == "--real":
			real = true
	_go.call_deferred()


## 造一个游戏屏（讲解都记成看过 —— 讲解层会挡点击；商店头一回的提示不算讲解，开局时 Mod612Run 清掉它的记号）
static func make_game(r: Window) -> Callable:
	return func(prefix: String, keep: bool) -> Object:
		var p := Support.paths(prefix)
		if not keep:
			Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		var dir := DirAccess.open(CoachOverlay.DIR)
		if dir != null:
			for f in dir.get_files():
				if f.ends_with(".json") and not game.flow.meta.coach_seen.has(f.get_basename()):
					game.flow.meta.coach_seen.append(f.get_basename())
		return game


static func open(mk: Callable, route: Dictionary, scene: String) -> Mod612Run:
	return Mod612Run.open(mk, "mod612_%s_%s" % [route["name"], scene], int(route["seed"]), int(route["entry"]), String(route["preset"]))


#region 场景：开局（同步）→ 一串步骤（工具每步之间等两个真实帧，测试同步跑）→ 等待段（工具真实时间 / 测试快进）→ 收尾
## 返回 {"run", "steps": [[方法名, 参数...]], "res"}；步骤方法在 Mod612Run 上，"wait" / "reload" 由运行器处理
static func plan(mk: Callable, route: Dictionary, scene: String) -> Dictionary:
	var r := open(mk, route, scene)
	var res := {}
	var st: Array = []
	if r.run == null:
		return {"run": r, "steps": st, "res": {"why": "no_run"}}
	if scene == "never":
		st = [["wander", 3], ["sample", "没进店，往前走了几步"], ["level_up"], ["sample", "普通升级弹出"]]
		return {"run": r, "steps": st, "res": res}
	var e := r.enter_shop()
	res["enter"] = e
	if not bool(e["ok"]):
		return {"run": r, "steps": st, "res": res}
	var s0 := r.sample("进店")
	res["pushed"] = bool(s0["hint"])
	res["layer"] = String(s0["layer"])
	match scene:
		"esc":
			st = [["key", KEY_ESCAPE, "Esc 离店"], ["sample", "回到地图"], ["wander", 1], ["sample", "地图上走一步"], ["level_up"], ["sample", "普通升级弹出（选牌窗开着）"],
				["key", KEY_ESCAPE, "Esc 收起选牌"], ["click_level", "鼠标点等级格重开选牌"], ["sample", "选牌窗重开（排好版）"], ["wait"]]
		"close":
			st = [["click_close", "鼠标点右上角 ×"], ["sample", "回到地图"]]
		"deal":
			st = [["click_good", "双击货物上秤"], ["click_deal", "鼠标点【成交】"], ["key", KEY_ESCAPE, "Esc 离店"]]
		"cancel":
			st = [["click_good", "双击货物上秤"], ["key", KEY_ESCAPE, "Esc 离店（桌上的各回各家）"]]
		"bag":
			st = [["key", KEY_B, "进店立刻按 B"], ["key", KEY_B, "再按 B"], ["key", KEY_ESCAPE, "Esc 离店"], ["sample", "回到地图"], ["wait"]]
		"wait":
			st = [["wait"], ["key", KEY_ESCAPE, "等完了 Esc 离店"]]
		"pause":
			st = [["key", KEY_ESCAPE, "Esc 离店"], ["collapse_pick"], ["key", KEY_ESCAPE, "地图上 Esc 开暂停"], ["key", KEY_ESCAPE, "Esc 关暂停"]]
		"reload":
			st = [["key", KEY_ESCAPE, "Esc 离店"], ["mark_shop"], ["wander", 1], ["back_to_shop", "同一局回到这家店（不重启）"], ["key", KEY_ESCAPE, "Esc 离店"], ["reload"],
				["wander", 1], ["back_to_shop", "重启后（新的游戏屏读盘、继续）回到这家店"], ["key", KEY_ESCAPE, "Esc 离店"]]
	return {"run": r, "steps": st, "res": res}


## 同步跑一步（测试与工具共用）；"wait" 在测试里快进，"reload" 换游戏屏。返回换过的 run
static func do_step(mk: Callable, r: Mod612Run, step: Array, res: Dictionary) -> Mod612Run:
	var m := String(step[0])
	match m:
		"wait":
			res["waited"] = r.fast_forward(BUDGET)
		"reload":
			return reload(mk, r, res)
		"collapse_pick":
			if r.map().get("_level_pick") != null:
				r.key(KEY_ESCAPE, "Esc 收起选牌（进店那一步升级弹的）")
		"mark_shop":
			res["shop_id"] = r.here()
		"back_to_shop":
			var b := r.go(int(res.get("shop_id", -1)), GameFlow.Screen.SHOP)
			r.sample(String(step[1]))
			res[String(step[1])] = b
		"click_level":
			r.click(r.level_pos(), String(step[1]))
		"click_close":
			r.click(r.close_pos(), String(step[1]))
		"click_deal":
			r.click(r.deal_pos(), String(step[1]))
		"click_good":
			var g := r.good_pos()
			res["good"] = g
			if not g.is_empty():
				r.click(g["pos"], String(step[1]), true)
		_:
			var ret: Variant = r.callv(m, step.slice(1))
			if m == "level_up":
				res["level"] = ret
	return r


## 存档退出（暂停菜单「存档并回主菜单」同一入口）→ 关掉游戏屏 → 新造一个读盘 → 继续
static func reload(mk: Callable, r: Mod612Run, res: Dictionary) -> Mod612Run:
	res["meta_file_before"] = meta_has_seen(r)
	r.flow.save_and_quit()
	r.close()
	var r2 := Mod612Run.new()
	r2.make = mk
	r2.prefix = r.prefix
	r2.rows = r.rows
	r2.notes = r.notes
	r2.path = r.path
	r2.game = mk.call(r.prefix, true)
	r2.flow = r2.game.get("flow")
	r2.game.get_script().set("fades_allowed", false)
	res["seen_after_restart"] = r2.flow.meta.coach_seen.has(Mod612Run.SEEN)
	res["continued"] = r2.flow.continue_run()
	r2.run = r2.flow.run
	r2.rows.append({"label": "—— 存档退出、重造游戏屏读盘、继续 ——"})
	if r2.run != null:
		r2.run.set_module_enabled(&"hunters", false)
		r2.settle()
	return r2


## 局外存档文件里有没有记上「进过店」（读盘，不用内存那份）
static func meta_has_seen(r: Mod612Run) -> bool:
	var p: String = r.game.get("meta_path")
	if not FileAccess.file_exists(p):
		return false
	var f := FileAccess.open(p, FileAccess.READ)
	var text := f.get_as_text()
	f.close()
	return text.contains(Mod612Run.SEEN)


static func second_half(r: Mod612Run, res: Dictionary) -> void:
	r.sample("收尾")
	res["summary"] = summary(r)


## 测试用：一场整个同步跑完
static func run_scene(mk: Callable, route: Dictionary, scene: String) -> Dictionary:
	var h := plan(mk, route, scene)
	var r: Mod612Run = h["run"]
	var res: Dictionary = h["res"]
	var skip := false
	for step: Array in h["steps"]:
		if String(step[0]) == "click_level":
			skip = true     # 同步跑没有真实帧：刚收起的选牌遮罩还没走，点会落在它上面（工具里每步之间等真实帧，照点）
			res["skipped"] = "click_level"
			continue
		if skip and String(step[0]) == "sample":
			skip = false
			continue
		r = do_step(mk, r, step, res)
	second_half(r, res)
	return {"run": r, "res": res}


## 一场的结论：提示推过几次（新出现计一次）、离店那一刻还在不在、地图上挂了多久、谁收的、有没有压住等级格 / 倒计时 / 选牌窗
static func summary(r: Mod612Run) -> Dictionary:
	var pushes := 0
	var was := false
	var on_map := false
	var map_first := -1.0
	var map_last := -1.0
	var gone_by := ""
	var cover := {}
	var tops: Array[float] = []
	for row in r.rows:
		if not row.has("hint"):
			was = false
			continue
		var h := bool(row["hint"])
		if h and not was:
			pushes += 1
		if was and not h and gone_by == "":
			gone_by = String(row["label"])
		was = h
		if h and String(row["screen"]) == "map":
			on_map = true
			if map_first < 0.0:
				map_first = float(row["t"])
			map_last = float(row["t"])
			if not tops.has(float(row["top"])):
				tops.append(float(row["top"]))
			for k in ([] if row.has("input") else (row["cover"] as Dictionary).keys()):     # 刚按下那一刻新开的窗还没排版，不算
				cover[k] = maxf(float(cover.get(k, 0.0)), float(row["cover"][k]))
	return {"pushes": pushes, "on_map": on_map, "map_span": (map_last - map_first) if on_map else 0.0, "gone_by": gone_by, "cover": cover, "tops": tops}
#endregion


func _go() -> void:
	var mk := make_game(root)
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	md.append("# MOD-612 商店头一回提示：来源、挂载、排队与消退")
	md.append("")
	md.append("真实游戏屏（导演 + 全局告示层），店里的点、双击、按键都经视口 push_input 走引擎。等待段：%s。" % ("真实时间（按帧等，每 0.5 秒记一笔）" if real else "快进（直接喂告示层 step，每秒记一笔）"))
	md.append("")
	md.append("发出方表：")
	for k in Mod612Notice.SENDERS:
		var sd: Dictionary = Mod612Notice.SENDERS[k]
		md.append("- `%s`：%s，%s，停 %.0f 秒；收：%s" % [k, sd["by"], sd["via"], float(sd["sec"]), sd["clear"]])
	md.append("")
	var table: Array[String] = ["| 路线 | 场景 | 推了几次 | 回地图还挂着 | 地图上挂了（秒） | 谁收的 | 卷顶 | 压等级格 / 倒计时 / 选牌窗（像素²） |", "|---|---|---|---|---|---|---|---|"]
	for route: Dictionary in ROUTES:
		md.append("## 路线 %s：%s" % [route["name"], route["about"]])
		md.append("")
		for scene: String in SCENES:
			var h := plan(mk, route, scene)
			var r: Mod612Run = h["run"]
			var res: Dictionary = h["res"]
			for step: Array in h["steps"]:
				if String(step[0]) == "wait":
					if shots != "":
						await _shot(r, "%s_%s_before_wait" % [route["name"], scene])
					if real:
						res["waited"] = await r.watch_real(BUDGET)
					else:
						res["waited"] = r.fast_forward(BUDGET)
				else:
					r = do_step(mk, r, step, res)
				for k in 2:
					await process_frame     # 真实帧：queue_free 的遮罩真的走掉，告示层按真实时间走
			second_half(r, res)
			if shots != "":
				await _shot(r, "%s_%s_end" % [route["name"], scene])
			_write_scene(route, scene, r, res)
			var sm: Dictionary = res["summary"]
			var cv: Dictionary = sm["cover"]
			table.append("| %s | %s | %d | %s | %.1f | %s | %s | %.0f / %.0f / %.0f |" % [route["name"], scene, int(sm["pushes"]), _yn(bool(sm["on_map"])), float(sm["map_span"]),
				String(sm["gone_by"]) if String(sm["gone_by"]) != "" else "—", str(sm["tops"]), float(cv.get("level", 0.0)), float(cv.get("countdown", 0.0)), float(cv.get("level_pick", 0.0))])
			r.close()
			await process_frame
	md.insert(9, "\n".join(table) + "\n")
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(md) + "\n")
		f.close()
	quit()


func _shot(r: Mod612Run, name: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])
	r.sample("截图 " + name)


func _write_scene(route: Dictionary, scene: String, r: Mod612Run, res: Dictionary) -> void:
	md.append("### %s · %s" % [route["name"], scene])
	md.append("")
	for n in r.notes:
		md.append("- " + n)
	if r.collapsed > 0:
		md.append("- 途中升级弹的普通选牌先收起 %d 次（Esc 同一入口）再走" % r.collapsed)
	if res.has("enter"):
		var e: Dictionary = res["enter"]
		md.append("- 进店：%s（路 %s）；推的层 %s" % [_yn(bool(e.get("ok", false))), str(e.get("way", [])), String(res.get("layer", ""))])
	if res.has("good") and not (res["good"] as Dictionary).is_empty():
		md.append("- 货：uid %d %s" % [int(res["good"]["uid"]), String(res["good"]["id"])])
	if res.has("level"):
		md.append("- 普通升级：弹出 %s（等级 %s，质变 %s）" % [_yn(bool(res["level"].get("ok", false))), str(res["level"].get("level", "")), str(res["level"].get("qual", ""))])
	if res.has("waited"):
		var w: Dictionary = res["waited"]
		md.append("- 等待段：走了 %.1f 秒，收卷于 %.1f 秒（-1 = 预算内没收）" % [float(w["went"]), float(w["gone_at"])])
	if scene == "reload":
		md.append("- 退出前局外存档文件里记上了「进过店」%s；重启后读盘记着 %s；继续 %s" % [_yn(bool(res.get("meta_file_before", false))), _yn(bool(res.get("seen_after_restart", false))), _yn(bool(res.get("continued", false)))])
	md.append("")
	var rr := r.rows.duplicate()
	rr.reverse()
	for row in rr:
		if row.has("hint") and bool(row["hint"]) and String(row["screen"]) == "map" and bool(row.get("level_pick", false)) and not row.has("input") and not String(row["label"]).begins_with("按下前"):
			md.append("- 矩形（%s）：提示卷 %s；等级格 %s；倒计时 %s；选牌窗 %s；日晷下凸到 y=%.0f" % [row["label"], _r(row["hint_rect"]), _r(row["boxes"].get("level", Rect2())),
				_r(row["boxes"].get("countdown", Rect2())), _r(row["boxes"].get("level_pick", Rect2())), (row["boxes"].get("dial_bottom", Rect2()) as Rect2).size.y])
			break
	md.append("| 时刻 | t（秒） | 屏 | 叠层 | 选牌窗 | 提示 | 还剩 | 卷顶 | 店屏标记 | 记号 | 输入 → 落到 | 压等级格 / 倒计时 / 选牌窗 | 其他告示 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for row in r.rows:
		if not row.has("hint"):
			md.append("| %s | | | | | | | | | | | | |" % String(row.get("label", "")))
			continue
		if String(row["label"]).begins_with("按下前"):
			continue
		var inp := ""
		if row.has("input"):
			var i: Dictionary = row["input"]
			inp = ("%s %s" % [i["kind"], i.get("key", "")]) if String(i["kind"]) == "key" else ("%s → %s" % [i["kind"], String(i.get("to_class", ""))])
		var others: Array[String] = []
		for l: Dictionary in row["lines"]:
			if String(l["key"]) != Mod612Run.HINT:
				others.append("%s%s" % [String(l["key"]) if String(l["key"]) != "" else String(l["text"]).left(12), "（急）" if bool(l["urgent"]) else ""])
		var cv: Dictionary = row["cover"]
		md.append("| %s | %.2f | %s | %s | %s | %s | %s | %.0f | %s | %s | %s | %s | %s |" % [row["label"], float(row["t"]), row["screen"], row["overlay"], _yn(bool(row.get("level_pick", false))), _yn(bool(row["hint"])),
			("%.1f" % float(row["hint_left"])) if float(row["hint_left"]) >= 0.0 else "—", float(row["top"]), _yn(bool(row["hint_up"])), _yn(bool(row["seen"])), inp,
			("%.0f / %.0f / %.0f" % [float(cv.get("level", 0.0)), float(cv.get("countdown", 0.0)), float(cv.get("level_pick", 0.0))]) if not cv.is_empty() else "—", "、".join(others)])
	md.append("")


static func _r(x: Variant) -> String:
	var q: Rect2 = x if x is Rect2 else Rect2()
	return "(%.0f,%.0f %.0f×%.0f)" % [q.position.x, q.position.y, q.size.x, q.size.y]


static func _yn(b: bool) -> String:
	return "是" if b else "否"
