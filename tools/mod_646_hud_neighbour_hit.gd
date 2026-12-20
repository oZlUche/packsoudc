## MOD-646 工具：顶栏遮住首步邻点时的实际可点击范围 —— 真实游戏屏，按种子 / 起点 / 窗口 / 语言开局，逐个首步邻点看鼠标真正落在哪、实按走没走。
## godot --headless --path . --script res://tools/mod_646_hud_neighbour_hit.gd -- --out <md> [--scan] [--only 场景]
## 截图（要真渲染）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --script res://tools/mod_646_hud_neighbour_hit.gd -- --shots <目录>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SIZES := [Vector2i(1600, 1000), Vector2i(1280, 720)]
## 场景：种子、起点、窗口（真实尺寸）、语言
const SCENES := {
	"s11_zh": {"sd": 11, "entry": 1, "size": Vector2i(1600, 1000), "lang": "zh", "what": "种子 11 起点 1：五个邻点，倒计时盖住 10、经验条盖住 11、2 在视口上沿外，9 / 18 在安全区"},
	"s11_en": {"sd": 11, "entry": 1, "size": Vector2i(1600, 1000), "lang": "en", "what": "同上，英文"},
	"s11_zh_narrow": {"sd": 11, "entry": 1, "size": Vector2i(1280, 720), "lang": "zh", "what": "同上，窄窗 1280×720"},
	"s11_en_narrow": {"sd": 11, "entry": 1, "size": Vector2i(1280, 720), "lang": "en", "what": "同上，窄窗英文"},
	"s28": {"sd": 28, "entry": 1, "size": Vector2i(1600, 1000), "lang": "zh", "what": "种子 28 起点 1：9 在顶栏那一条里、经验条盖住 10、8 在视口上沿外"},
	"s19": {"sd": 19, "entry": 2, "size": Vector2i(1600, 1000), "lang": "zh", "what": "种子 19 起点 2：等级读数盖住 10、1 在视口上沿外"},
	"s22_bar": {"sd": 22, "entry": 2, "size": Vector2i(1600, 1000), "lang": "zh", "what": "种子 22 起点 2：1 在顶栏那一条正中（y 31）"},
	"s9_below": {"sd": 9, "entry": 4, "size": Vector2i(1600, 1000), "lang": "zh", "what": "种子 9 起点 4：5 在视口下沿外"},
}

var out_path := ""
var only := ""
var scan := false
var shots := ""
var md: Array[String] = []
var copy_only := false


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
		if args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
		if args[i] == "--copy":
			copy_only = true
		if args[i] == "--scan":
			scan = true
	_go.call_deferred()


static func make_game(root_: Window) -> Callable:
	return func(prefix: String, keep: bool) -> Object:
		var p := Support.paths(prefix)
		if not keep:
			Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		root_.add_child(game)
		Support.pass_tutorials(game.flow)
		var dir := DirAccess.open(CoachOverlay.DIR)
		if dir != null:
			for f in dir.get_files():
				if f.ends_with(".json") and not game.flow.meta.coach_seen.has(f.get_basename()):
					game.flow.meta.coach_seen.append(f.get_basename())
		return game


func _scan() -> void:
	var mk := make_game(root)
	md.append("| 种子 | 起点 | 窗口 | 邻点 | ok / 顶栏那条 / 底栏那条 / 读数盖 / 屏外小棋子 / 教程 / 出视口 | 逐个 |")
	md.append("|---|---|---|---|---|---|")
	for sd in range(1, 41):
		for sz: Vector2i in SIZES:
			var r := Mod646Run.open(mk, "mod646_scan", sd, -1, sz, "zh", false)
			if r.run == null:
				continue
			var entries: Array = r.run.map.entry_ids.duplicate()
			r.close()
			for e in entries:
				r = Mod646Run.open(mk, "mod646_scan", sd, int(e), sz, "zh", false)
				var st := r.state()
				var t: Dictionary = st["tally"]
				var parts: Array[String] = []
				for row: Dictionary in st["rows"]:
					parts.append("%d %s@(%d,%d) %s" % [row["id"], row["kind"], int(row["at"].x), int(row["at"].y), row["hit"]])
				if int(t["ok"]) < (st["rows"] as Array).size():
					md.append("| %d | %d | %dx%d | %d | %s | %s |" % [sd, r.here(), sz.x, sz.y, (st["rows"] as Array).size(), _tally_text(t), "；".join(parts)])
				r.close()
				await process_frame


## 一个场景：开局读数 → 顶栏空处 → 被挡的邻点中心 → （各自重开）顶栏下那个的中心、被挡那个没遮的边缘、安全区那个的中心 → 拖图 → 缩小 → 存档重开 → （重开）副本调视野后再按
static func run_scene(mk: Callable, scene: String, copy: bool, p_cfg: Dictionary = {}) -> Mod646Run:
	var sc: Dictionary = SCENES[scene]
	var r := Mod646Run.open(mk, "mod646_" + scene, int(sc["sd"]), int(sc["entry"]), sc["size"], String(sc["lang"]), copy, p_cfg)
	if r.run == null:
		return r
	var b := r.state()
	r._row("开局", "look", b)
	var first: Array = b["rows"]
	if copy:
		_copy_part(r)
		return r
	r.click(r.bar_spot(), "顶栏空处")
	_hover_case(r, first)
	for row: Dictionary in first:
		if [Mod646Reach.HUD, Mod646Reach.TUTORIAL, Mod646Reach.INDICATOR].has(String(row["kind"])):
			r.click(row["at"], "按 %d 中心（%s）" % [row["id"], row["hit"]], int(row["id"]))
	for kind in [Mod646Reach.UNDER_BAR, Mod646Reach.BELOW, Mod646Reach.OK]:
		for row: Dictionary in first:
			if String(row["kind"]) == kind:
				r.restart()
				r.click(row["at"], "按 %d 中心（%s）" % [row["id"], kind], int(row["id"]))
				break
	for row: Dictionary in first:
		var ip: Variant = r.indicator_point(int(row["id"]))
		if ip is Vector2:
			r.restart()
			r.click(ip, "按 %d 压着屏外小棋子的那块" % row["id"], int(row["id"]))
			break
	var edged := false
	for row: Dictionary in first:
		if String(row["kind"]) == Mod646Reach.HUD and not edged:
			r.restart()
			var e: Variant = r.edge_point(int(row["id"]))
			if e is Vector2:
				r.click(e, "按 %d 没遮的边缘" % row["id"], int(row["id"]))
				edged = true
			else:
				r._row("按 %d 没遮的边缘：整个圆都被挡" % row["id"], "none", r.state())
	var dragged := false
	for row: Dictionary in first:
		if String(row["kind"]) == Mod646Reach.OK:
			continue
		r.restart()
		var to: Vector2 = r.safe_vp().get_center() - (row["at"] as Vector2)
		r.drag(r.empty_spot(), to, "拖图把 %d 挪到安全区正中" % row["id"], int(row["id"]))
		dragged = true
	if not dragged:
		r.restart()
		r.drag(r.empty_spot(), Vector2(0, 140), "往下拖图")
	r.zoom(0.8, "缩小一档")
	r.do_reopen("存档重开")
	r.restart()
	_copy_part(r)
	return r


## 鼠标先停在挡着某邻点的读数上（叫出它的悬浮窗），再看别的邻点落到哪：悬浮窗是临时的第二层遮挡
static func _hover_case(r: Mod646Run, first: Array) -> void:
	for h: Dictionary in first:
		if String(h["kind"]) != Mod646Reach.HUD:
			continue
		for o: Dictionary in first:
			if o["id"] == h["id"]:
				continue
			var b := r.state()
			r.park()
			r.hit_at(h["at"])
			var c := r.hit_at(o["at"])
			r._row("悬停 %d 上的读数后量 %d" % [h["id"], o["id"]], "hover", b, {"at": o["at"], "hit": Mod646Run.name_of(c), "hit_map": c == r.view()})
			r.park()
		return


## 副本调视野（原样只记计划不动镜头）：开局先看一次（有安全区里的邻点 = 不动）；再往上拖图拖到安全区里一个邻点都不剩，再看一次（全挡 = 副本平移）；调完有安全区里的邻点就按一下
static func _copy_part(r: Mod646Run) -> void:
	r.copy_adjust("开局副本看视野")
	var p0: Dictionary = r.plans[-1]
	var st := r.state()
	var low := -INF
	for row: Dictionary in st["rows"]:
		if String(row["kind"]) != Mod646Reach.OFF:
			low = maxf(low, (row["at"] as Vector2).y)
	var safe: Rect2 = st["safe"]
	r.drag(r.empty_spot(), Vector2(0, -(low - safe.position.y) - 40.0), "往上拖到全挡")
	r.copy_adjust("全挡后副本调视野")
	var p: Dictionary = r.plans[-1]
	var after: Dictionary = r.rows[-1]["after"]
	for row: Dictionary in after["rows"]:
		if String(row["kind"]) == Mod646Reach.OK:
			r.click(row["at"], "调后按 %d" % row["id"], int(row["id"]))
			break
	r.notes.append("副本对照：开局要调 %s（%s）；拖到全挡后要调 %s，平移 %s" % [_yn(p0.get("need", false)), p0.get("why", ""), _yn(p.get("need", false)), p.get("delta", Vector2.ZERO)])


## 判：顶栏 / 被挡的中心 / 拖 / 缩 / 重开 = 不走；点到地图上的点 = 恰好一步到那个点；开局点不到的邻点拖图后各自进得了安全区（要拖图不算死局）
static func judge(r: Mod646Run) -> Dictionary:
	var out := {"bar_still": true, "blocked_still": true, "one_step": true, "view_still": true, "rows": []}
	var first: Dictionary = r.rows[0]["after"]["tally"] if not r.rows.is_empty() else {}
	var all_blocked := not first.is_empty() and int(first[Mod646Reach.OK]) == 0
	var want: Array = []
	var got: Array = []
	for row: Dictionary in r.rows:
		var label := String(row["label"])
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		var moved := int(a["steps"]) - int(b["steps"])
		var line := {"label": label, "moved": moved, "here": [b["here"], a["here"]]}
		match String(row["kind"]):
			"click":
				line["hit"] = row["hit"]
				if label == "顶栏空处":
					out["bar_still"] = out["bar_still"] and moved == 0 and a["here"] == b["here"]
				elif not bool(row["hit_map"]) or bool(row.get("indicator", false)):
					out["blocked_still"] = out["blocked_still"] and moved == 0
				else:
					out["one_step"] = out["one_step"] and moved == 1 and int(a["here"]) == int(row["target"])
			"drag", "zoom", "reopen":
				if label == "往上拖到全挡":
					out["dragged_blocked"] = int((a["tally"] as Dictionary)[Mod646Reach.OK]) == 0
				out["view_still"] = out["view_still"] and moved == 0
				var tid := int(row.get("target", -1))
				if tid >= 0:
					want.append(tid)
					for nb: Dictionary in a["rows"]:
						if int(nb["id"]) == tid and String(nb["kind"]) == Mod646Reach.OK:
							got.append(tid)
			"copy":
				if label == "全挡后副本调视野" and int((a["tally"] as Dictionary)[Mod646Reach.OK]) > 0:
					out["copy_opened"] = true
		(out["rows"] as Array).append(line)
	out["all_blocked"] = all_blocked
	out["want"] = want
	out["got"] = got
	out["not_dead"] = want.size() == got.size()
	return out


static func _tally_text(t: Dictionary) -> String:
	return "%d / %d / %d / %d / %d / %d / %d" % [t[Mod646Reach.OK], t[Mod646Reach.UNDER_BAR], t[Mod646Reach.BELOW], t[Mod646Reach.HUD], t[Mod646Reach.INDICATOR], t[Mod646Reach.TUTORIAL], t[Mod646Reach.OFF]]


static func _rows_text(rows: Array) -> String:
	var parts: Array[String] = []
	for row: Dictionary in rows:
		parts.append("%d %s (%d,%d) → %s" % [row["id"], row["kind"], int(row["at"].x), int(row["at"].y), row["hit"]])
	return "；".join(parts)


func _report(scene: String, r: Mod646Run, copy: bool) -> void:
	md.append("### %s（%s）%s" % [scene, "副本" if copy else "原样", SCENES[scene]["what"]])
	md.append("")
	for n in r.notes:
		md.append("- " + n)
	md.append("")
	md.append("| 动作 | 落点 | 命中控件 | 走 | 所在 | 镜头 前 → 后 | 邻点 ok / 顶栏那条 / 底栏那条 / 读数盖 / 屏外小棋子 / 教程 / 出视口（后） | 邻点（后） |")
	md.append("|---|---|---|---|---|---|---|---|")
	for row: Dictionary in r.rows:
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		var at: Variant = row.get("at")
		md.append("| %s | %s | %s | %d | %d → %d | %.3f %s → %.3f %s | %s | %s |" % [row["label"], "(%d,%d)" % [int(at.x), int(at.y)] if at is Vector2 else "—",
			row.get("hit", "—"), int(a["steps"]) - int(b["steps"]), b["here"], a["here"], b["zoom"], b["pan"], a["zoom"], a["pan"], _tally_text(a["tally"]), _rows_text(a["rows"])])
	var j := judge(r)
	md.append("")
	md.append("判：顶栏不走 %s；被盖中心不走 %s；点到地图 = 恰好一步到那点 %s；拖 / 缩 / 重开不走 %s；开局安全区里一个都没有 %s；点不到的 %s 拖图后进安全区 %s（不是死局 %s）；拖到全挡 %s，副本调后有 %s" % [_yn(j["bar_still"]), _yn(j["blocked_still"]), _yn(j["one_step"]), _yn(j["view_still"]), _yn(j["all_blocked"]), j["want"], j["got"], _yn(j["not_dead"]), _yn(j.get("dragged_blocked", false)), _yn(j.get("copy_opened", false))])
	md.append("")


static func _yn(v: Variant) -> String:
	return "是" if bool(v) else "否"


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## 前后截图（xvfb 真渲染）：开局、按被盖住的中心后、拖图把它挪进安全区后、（重开）往上拖到全挡、副本调视野后
func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	var mk := make_game(root)
	for scene: String in ["s11_zh", "s11_en_narrow", "s28", "s19", "s22_bar"]:
		if only != "" and only != scene:
			continue
		var sc: Dictionary = SCENES[scene]
		var r := Mod646Run.open(mk, "mod646_shot", int(sc["sd"]), int(sc["entry"]), sc["size"], String(sc["lang"]), true)
		var base := shots.path_join(scene)
		await _snap(r, base + "_0open.png", 40)
		var first: Array = r.state()["rows"]
		var hid: Dictionary = {}
		for kind in [Mod646Reach.HUD, Mod646Reach.UNDER_BAR]:
			for row: Dictionary in first:
				if hid.is_empty() and String(row["kind"]) == kind:
					hid = row
		if not hid.is_empty():
			r.click(hid["at"], "按点不到的那个", int(hid["id"]))
			await _snap(r, base + "_1press.png", 4)
			r.drag(r.empty_spot(), r.safe_vp().get_center() - (hid["at"] as Vector2), "拖图挪进安全区", int(hid["id"]))
			await _snap(r, base + "_2drag.png", 4)
		r.close()
		r = Mod646Run.open(mk, "mod646_shot", int(sc["sd"]), int(sc["entry"]), sc["size"], String(sc["lang"]), true)
		await _frames(20)
		var st := r.state()
		var low := -INF
		for row: Dictionary in st["rows"]:
			if String(row["kind"]) != Mod646Reach.OFF:
				low = maxf(low, (row["at"] as Vector2).y)
		r.drag(r.empty_spot(), Vector2(0, -(low - (st["safe"] as Rect2).position.y) - 40.0), "往上拖到全挡")
		await _snap(r, base + "_3all_blocked.png", 4)
		r.copy_adjust("全挡后副本调视野")
		await _snap(r, base + "_4copy.png", 4)
		print("%s 点不到 %s；副本 %s" % [scene, hid.get("id", "—"), r.plans[-1]])
		r.close()
		root.size = Vector2i(1600, 1000)
		await _frames(2)


func _snap(r: Mod646Run, path: String, n: int) -> void:
	r.park()
	await _frames(n)
	root.get_texture().get_image().save_png(path)


func _go() -> void:
	root.size = Vector2i(1600, 1000)
	if scan:
		await _scan()
	elif shots != "":
		await _shots()
	else:
		var mk := make_game(root)
		for scene: String in SCENES:
			if only != "" and only != scene:
				continue
			for copy in ([true] if copy_only else [false, true]):
				var r := run_scene(mk, scene, copy)
				_report(scene, r, copy)
				r.close()
				root.size = Vector2i(1600, 1000)
				await process_frame
	var text := "\n".join(md)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	else:
		print(text)
	quit()
