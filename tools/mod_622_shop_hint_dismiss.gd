## MOD-622 工具：店内首访提示「只撤这一条」与回地图重排 —— 真实游戏屏、真实引擎输入；每个场景同一起点跑两遍：原样 / 隔离副本（Mod622Hint）。
## 两条自然路线：A = 自由模式种子 1、「进攻」出装、起点 2 → 1 → 8 → 21 商店；B = 自由模式种子 12、默认出装、起点 1 → 11 商店。
## 场景：Esc、点 ×、B、方向键与确认、无效键、成交、干等到超时；并发：紧急告警 / 普通告示 × 显示中 / 排队中；离店再回同一家（首访不重发）。
##     godot --headless --path . --script res://tools/mod_622_shop_hint_dismiss.gd -- --out <md>
## 逐帧矩形（动效开 / 关，真实帧）：-- --frames <md>；截图（真渲染）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script … -- --shots <目录>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const ROUTES := {
	"A": {"seed": 1, "entry": 2, "preset": "preset_offense", "about": "种子 1、进攻出装、起点 2 → 1 → 8 → 21 商店"},
	"B": {"seed": 12, "entry": 1, "preset": "", "about": "种子 12、默认出装、起点 1 → 11 商店"},
}
## 场景 → [说明, 进店前推几句（[字, 要紧]）, 店里的步骤]
const SCENES := {
	"esc": ["进店 Esc 离店", [], [["key", KEY_ESCAPE]]],
	"close": ["进店点右上角 × 离店", [], [["close"]]],
	"bag": ["进店按 B，再 Esc 离店", [], [["key", KEY_B], ["key", KEY_ESCAPE]]],
	"arrows": ["进店按 → ↓ 再按 Enter，再 Esc 离店", [], [["key", KEY_RIGHT], ["key", KEY_DOWN], ["key", KEY_ENTER], ["key", KEY_ESCAPE]]],
	"invalid": ["进店按 J（店里不接的键），再 Esc 离店", [], [["key", KEY_J], ["key", KEY_ESCAPE]]],
	"deal": ["进店双击货物上秤、点【成交】，再 Esc 离店", [], [["good"], ["deal"], ["key", KEY_ESCAPE]]],
	"idle": ["进店什么都不做，干等 61 秒（提示本来停 60 秒），再 Esc 离店", [], [["wait", 61.0], ["key", KEY_ESCAPE]]],
	"urgent_shown": ["进店后来一句紧急告警（和提示同时挂着），按 J、再 Esc 离店", [], [["post", "构造告警：猎手逼近", true], ["key", KEY_J], ["key", KEY_ESCAPE]]],
	"normal_shown": ["进店后来一句普通告示（和提示同时挂着），按 → 再 Esc 离店", [], [["post", "构造告示：拾到一枚铜币", false], ["key", KEY_RIGHT], ["key", KEY_ESCAPE]]],
	"urgent_queued": ["进店前两句紧急告警挂满两卷（提示排队），立刻 Esc 离店", [["构造告警：猎手逼近", true], ["构造告警：倒计时将尽", true]], [["key", KEY_ESCAPE]]],
	"normal_queued": ["进店前两句普通告示挂满两卷（提示排队），按 J 再按 →、再 Esc 离店", [["构造告示：拾到一枚铜币", false], ["构造告示：背包整理好了", false]], [["key", KEY_J], ["key", KEY_RIGHT], ["key", KEY_ESCAPE]]],
	"reenter": ["Esc 离店，往前走一步再回同一家店（首访不重发），再 Esc", [], [["key", KEY_ESCAPE], ["back"], ["key", KEY_ESCAPE]]],
}

var out_path := ""
var frames_path := ""
var shots := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--frames" and i + 1 < args.size():
			frames_path = args[i + 1]
		if args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
	_go.call_deferred()


static func make_game(r: Window) -> Callable:
	if DisplayServer.get_name() == "headless":
		r.size = Vector2i(1600, 900)     # headless 窗口默认 64×64，点击要按窗口坐标换算，先把窗口设成一档正常分辨率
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


## 开局走到店门口前一步（停在地图上），按场景先推几句
static func approach(mk: Callable, route: String, scene: String, copy: bool) -> Dictionary:
	var rt: Dictionary = ROUTES[route]
	var r := Mod622Run.open(mk, "mod622_%s_%s_%s" % [route, scene, "c" if copy else "o"], int(rt["seed"]), int(rt["entry"]), String(rt["preset"]), copy)
	if r.run == null:
		return {"run": r, "ok": false}
	if scene == "deal":
		r.run.wallet.earn(500, &"mod622")     # 构造：两条路线开局钱都是 0，秤上的货买不起（【成交】灰着），先给 500
		r.notes.append("构造：钱包 +500")
	var way := r.route_to(&"shop")
	for i in way.size() - 1:
		r.go(way[i])
	for p: Array in SCENES[scene][1]:
		r.post(String(p[0]), bool(p[1]))
	return {"run": r, "ok": not way.is_empty(), "shop": way[-1] if not way.is_empty() else -1}


## 鼠标场景：店屏的版要等真实帧排好（同步驱动量到的 × / 货物位置不对），这几个只在工具里按真实帧跑
const MOUSE := ["close", "deal"]


## 一个场景同步跑完（测试用；鼠标场景不在这里）：进店、店里的步骤、离店后的地图状态
static func run_scene(mk: Callable, route: String, scene: String, copy: bool) -> Dictionary:
	var a := approach(mk, route, scene, copy)
	var r: Mod622Run = a["run"]
	var res := {"route": route, "scene": scene, "copy": copy, "ok": bool(a["ok"])}
	if not bool(a["ok"]):
		r.close()
		return res
	res["enter"] = r.enter_at(a["shop"])
	res["at_enter"] = r.sample("进店")
	for st: Array in SCENES[scene][2]:
		_step(r, st, res, a["shop"])
	return finish(r, res)


## 真实帧跑（工具）：进店后、每一步之间各等两个真实帧
func run_live(mk: Callable, route: String, scene: String, copy: bool) -> Dictionary:
	var a := approach(mk, route, scene, copy)
	var r: Mod622Run = a["run"]
	var res := {"route": route, "scene": scene, "copy": copy, "ok": bool(a["ok"]), "live": true}
	if not bool(a["ok"]):
		r.close()
		return res
	res["enter"] = r.enter_at(a["shop"])
	await process_frame
	await process_frame
	res["at_enter"] = r.sample("进店")
	for st: Array in SCENES[scene][2]:
		_step(r, st, res, a["shop"])
		await process_frame
		await process_frame
	return finish(r, res)


static func _step(r: Mod622Run, st: Array, res: Dictionary, shop: int) -> void:
	match String(st[0]):
		"key":
			r.key(st[1], "")
		"close":
			r.click(r.close_pos(), "点 ×")
		"good":
			var g := r.good_pos()
			res["good"] = g
			if not g.is_empty():
				r.double_good(int(g["uid"]), "双击货物（棋盘信号）")
		"deal":
			r.click(r.deal_pos(), "点成交")
		"wait":
			res["waited"] = r.fast_forward(float(st[1]), 1.0, "干等")
		"post":
			res["posted"] = r.post(String(st[1]), bool(st[2]))
		"back":
			var w := r.wander(1)
			res["wander"] = w.size()
			res["back"] = r.enter_at(shop)


static func finish(r: Mod622Run, res: Dictionary) -> Dictionary:
	res["end"] = r.sample("离店后")
	res["fast"] = r.fast_forward(1.0, 1.0, "地图上再走 1 秒")
	res["inputs"] = r.inputs.duplicate(true)
	res["trail"] = r.trail.duplicate(true)
	res["counts"] = r.counts.duplicate()
	res["token"] = r.token_view()
	res["history"] = history_of(r)
	res["seen"] = r.flow.meta.coach_seen.has(Mod622Run.SEEN)
	res["dial"] = dial_check(r)
	r.close()
	return res


## 最近记录里每一句出现几次（同一句紧挨着只记一次；告警不重 = 1 次）
static func history_of(r: Mod622Run) -> Dictionary:
	var out := {}
	var lay := r.layer()
	if lay == null:
		return out
	for h: Dictionary in lay.call("history"):
		var t := String(h["text"])
		out[t] = int(out.get(t, 0)) + 1
	return out


## 地图上每一卷与日晷下凸（顶端栏 overhang 那一条）有没有压：卷顶 y 与下凸底 y
static func dial_check(r: Mod622Run) -> Dictionary:
	var out := {"screen": r.screen_name(), "rows": []}
	if int(r.flow.screen) != GameFlow.Screen.MAP:
		return out
	var hh: Object = r.map().get("_hud_host")
	var dial := float(hh.call("overhang")) if hh != null else 0.0
	out["dial_bottom"] = dial
	var col: Variant = r.layer().get("_col")
	out["top"] = (col as Control).offset_top if col is Control else 0.0
	out["clear"] = float(out["top"]) >= dial
	for l: Dictionary in r.layer().get("_lines"):
		var s: Object = l.get("scroll")
		(out["rows"] as Array).append({"text": String(s.get("text")), "left": snappedf(float(l["left"]), 0.01), "urgent": bool(l["urgent"])})
	return out


func _go() -> void:
	if shots != "":
		await _shots()
		quit()
		return
	if frames_path != "":
		await _frames_table()
		quit()
		return
	var mk := make_game(root)
	md.append("# MOD-622 店内首访提示只撤这一条、回地图重排（真实游戏屏、真实引擎输入）")
	md.append("")
	md.append("每个场景同一起点跑两遍：「原」= 宿主原样；「副」= 隔离副本（进店前后比告示层每一份认出这一次推的提示，首个有效操作 / 离店只撤这一份，回地图按日晷边界重排）。")
	md.append("")
	md.append("| 路线 | 场景 | 遍 | 推了 | 各下输入（有效？变了什么 → 撤） | 凭据去向 | 离店后地图上的卷（剩余秒） | 卷顶 / 日晷底 | 记录（提示 / 构造句） | 重排 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|")
	for route in ROUTES:
		for scene in SCENES:
			for copy in [false, true]:
				var res: Dictionary = {}
				if scene in MOUSE:
					res = await run_live(mk, route, scene, copy)
				else:
					res = run_scene(mk, route, scene, copy)
				await process_frame
				md.append(_row(res))
	md.append("")
	md.append("宿主读点：")
	for hp in Mod622Run.HOST_POINTS:
		md.append("- %s：%s" % [hp["at"], hp["use"]])
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	print("MOD622 done")
	quit()


static func _row(res: Dictionary) -> String:
	if not bool(res.get("ok", false)):
		return "| %s | %s | %s | 没走到店 | | | | | | |" % [res["route"], res["scene"], "副" if bool(res["copy"]) else "原"]
	var ins: Array[String] = []
	for i: Dictionary in res["inputs"]:
		ins.append("%s：%s%s%s" % [String(i["label"]).trim_suffix(" · "), "有效" if bool(i["valid"]) else "无效", ("（" + ",".join(i["changed"]) + "）") if not (i["changed"] as Array).is_empty() else "", (" → 撤 " + String(i["dropped"])) if String(i["dropped"]) != "" else ""])
	var tr_list: Array[String] = []
	for t: Dictionary in res["trail"]:
		tr_list.append("%s:%s" % [t["what"], t["where"]])
	var d: Dictionary = res["dial"]
	var rows: Array[String] = []
	for l: Dictionary in d.get("rows", []):
		rows.append("%s%s（%.1f）" % ["【急】" if bool(l["urgent"]) else "", String(l["text"]).left(12), float(l["left"])])
	var hist: Array[String] = []
	for k in res["history"]:
		if String(k).begins_with("构造") or k == UiText.t("shop.first_visit"):
			hist.append("%s×%d" % ["提示" if k == UiText.t("shop.first_visit") else String(k).trim_prefix("构造告警：").trim_prefix("构造告示："), int(res["history"][k])])
	return "| %s | %s | %s | %s | %s | %s | %s | %s / %s | %s | %d |" % [res["route"], res["scene"], "副" if bool(res["copy"]) else "原", String(res["token"].get("where", "")) if not res["token"].is_empty() else "—",
		"；".join(ins), " → ".join(tr_list), "；".join(rows) if not rows.is_empty() else "（空）", str(d.get("top", "-")), str(d.get("dial_bottom", "-")), "，".join(hist), int(res["counts"]["reflow"])]


#region 逐帧矩形（真实帧，动效开 / 关）
## 离店那一刻起 84 帧，每帧记每一卷的屏上矩形与日晷下凸
func _frames_table() -> void:
	var mk := make_game(root)
	var lines: Array[String] = ["# MOD-622 离店后逐帧矩形（真实帧）", "", "| 动效 | 遍 | 帧 | 屏 | 卷（字：矩形） | 卷顶 | 日晷底 | 压住日晷 |", "|---|---|---|---|---|---|---|---|"]
	for motion in [false, true]:
		for copy in [false, true]:
			var a := approach(mk, "B", "urgent_shown", copy)
			var r: Mod622Run = a["run"]
			r.layer().set("motion", motion)     # 只开告示卷自己的开 / 收动效（换屏淡入淡出照旧关着：开着时同步进店那几步按不到店里）
			r.enter_at(a["shop"])
			r.post("构造告警：猎手逼近", true)
			lines.append("| %s | %s | 进店推告警后 | %s | %s | | | |" % ["开" if motion else "关", "副" if copy else "原", r.screen_name(), str(Mod622Hint.state(r.layer()))])
			for i in 4:
				await process_frame
			r.key(KEY_ESCAPE, "Esc 离店")
			for f in 84:
				await process_frame
				var hh: Object = r.map().get("_hud_host") if int(r.flow.screen) == GameFlow.Screen.MAP else null
				var dial := float(hh.call("overhang")) if hh != null else 0.0
				var parts: Array[String] = []
				var hit := false
				for l: Dictionary in r.layer().get("_lines"):
					var s: Control = l.get("scroll")
					var rc := s.get_global_rect()
					parts.append("%s：%d,%d %dx%d" % [String(s.get("text")).left(8), int(rc.position.x), int(rc.position.y), int(rc.size.x), int(rc.size.y)])
					if dial > 0.0 and rc.position.y < dial and rc.size.y > 0.0:
						hit = true
				if f < 12 or f % 6 == 0:
					var col: Control = r.layer().get("_col")
					lines.append("| %s | %s | %d | %s | %s | %d | %d | %s |" % ["开" if motion else "关", "副" if copy else "原", f, r.screen_name(), "；".join(parts), int(col.offset_top), int(dial), "是" if hit else "否"])
			r.close()
			await process_frame
	var fa := FileAccess.open(frames_path, FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()
#endregion


#region 截图
const SIZES := [Vector2i(1280, 720), Vector2i(1600, 900)]


func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	var mk := make_game(root)
	var lines: Array[String] = ["# MOD-622 截图", "", "| 窗口 | 语言 | 遍 | 时刻 | 文件 |", "|---|---|---|---|---|"]
	for sz: Vector2i in SIZES:
		for lang in ["zh", "en"]:
			for copy in [false, true]:
				var a := approach(mk, "B", "urgent_shown", copy)
				var r: Mod622Run = a["run"]
				r.flow.settings.resolution = sz
				r.flow.settings.window_mode = WindowSetup.WINDOWED
				r.flow.settings.language = lang
				UiText.apply(r.flow.settings)
				WindowSetup.apply(r.flow.settings, root)
				await _wait(6)
				r.enter_at(a["shop"])
				r.post("构造告警：猎手逼近" if lang == "zh" else "Test alert: hunter close", true)
				await _wait(8)
				var tag := "%dx%d_%s_%s" % [sz.x, sz.y, lang, "copy" if copy else "orig"]
				root.get_texture().get_image().save_png("%s/shop_%s.png" % [shots, tag])
				lines.append("| %dx%d | %s | %s | 店里（提示 + 告警） | shop_%s.png |" % [sz.x, sz.y, lang, "副" if copy else "原", tag])
				r.key(KEY_ESCAPE, "Esc 离店")
				await _wait(8)
				root.get_texture().get_image().save_png("%s/map_%s.png" % [shots, tag])
				lines.append("| %dx%d | %s | %s | Esc 回地图 | map_%s.png |" % [sz.x, sz.y, lang, "副" if copy else "原", tag])
				r.flow.settings.language = "zh"
				UiText.apply(r.flow.settings)
				r.close()
				await _wait(2)
	var fa := FileAccess.open(shots + "/shots.md", FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()


func _wait(n: int) -> void:
	for i in n:
		await process_frame
#endregion
