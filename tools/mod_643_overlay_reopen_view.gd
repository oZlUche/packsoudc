## MOD-643 工具：顶层叠层开着时 N（重开这个点）与 1（缩放 1 倍并聚焦）的归属 —— 真实游戏屏，两条真实进店路径（种子 1、种子 12），
## 种子 9 的休息点（没用完离开、站着按 N 重开），以及「这个点没什么可重开」的对照。经视口 push_input 实按 N、1（按下 / 长按重复 / 松开），
## 原样与隔离副本（Mod643Guard）各跑一遍，逐下记屏、顶层与实例、藏着的叠层、店屏块数、会话、秤、钱、镜头与设置缩放、提示行、焦点、待办。
## godot --headless --path . --script res://tools/mod_643_overlay_reopen_view.gd -- --out <md> [--only 场景]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEEN := "shop_first_visit"

const ROUTES := {
	"A": {"seed": 1, "entry": 2, "preset": "preset_offense", "about": "种子 1、进攻出装、起点 2 → 1 → 8 → 21 商店"},
	"B": {"seed": 12, "entry": 1, "preset": "", "about": "种子 12、默认出装、起点 1 → 11 商店"},
	"R": {"seed": 9, "entry": 1, "preset": "", "about": "种子 9、默认出装、起点 1 → 最近的休息点"},
}

## 场景：[路线, 说明]
const SCENES := {
	"n_shop": ["A", "店里按 N → 按住 N（3 下长按重复）→ 只松开 N → Esc 离店 → 地图上按 N（这个点没什么可重开）"],
	"one_shop": ["A", "进店前镜头摆歪（缩放 0.6、平移）→ 店里按 1 → 按住 1 → Esc 离店 → 地图上按 1"],
	"scale_n": ["B", "店里双击一件货上秤 → 按 N → 按 1 → Esc 离店"],
	"esc_frame": ["B", "店里同一帧 Esc 再 N → 再进店 → 同一帧 N 再 Esc → 再进店 → 同一帧 Esc 再 1"],
	"reenter": ["A", "店里 Esc → 走到邻点再回同一家店 → 按 N → 按 1 → Esc"],
	"direct": ["B", "店里直接调地图 reopen() → 直接调流程 reopen_node() → 秤上放一件再 reopen() → Esc"],
	"wheel": ["A", "店里手动放大一格（滚轮那一路 zoom_at，直接调）→ Esc 离店 → 地图上再放大一格 → 按 1"],
	"rest": ["R", "进休息点 → Esc（点路标，没用完）→ 地图上按 N（重开营地）→ 营地按住 1（长按重复）→ 营地按 1（选第一项）→ 营地再按 1 → Esc → 地图上按 N"],
	"nothing": ["B", "出生点上镜头摆歪 → 按 N（没什么可重开）→ 按住 N → 按 1 → 直接调 reopen()"],
}

var out_path := ""
var only := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
	_go.call_deferred()


static func make_game(root_: Window) -> Callable:
	root_.size = Vector2i(1600, 900)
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
		if not game.flow.meta.coach_seen.has(SEEN):
			game.flow.meta.coach_seen.append(SEEN)
		return game


#region 场景（测试与工具共用）
static func run_scene(mk: Callable, scene: String, copy: bool, p_cfg: Dictionary = {}) -> Mod643Run:
	var rt: Dictionary = ROUTES[String(SCENES[scene][0])]
	var r := Mod643Run.open(mk, "mod643_%s_%s" % [scene, "c" if copy else "o"], int(rt["seed"]), int(rt["entry"]), String(rt["preset"]), copy, p_cfg)
	if r.run == null:
		return r
	match scene:
		"rest":
			if not r.enter(&"rest"):
				r.notes.append("没走到休息点")
				return r
			r.rows.append({"label": "进休息点", "kind": "enter", "before": {}, "after": r.state()})
			r.press(KEY_ESCAPE, "Esc（点路标）")
			r.press(KEY_N, "地图按 N")
			r.hold(KEY_1, 3, "营地按住 1（3 下重复）")
			r.press(KEY_1, "营地按 1")
			r.press(KEY_1, "营地再按 1")
			r.press(KEY_ESCAPE, "Esc")
			r.press(KEY_N, "地图按 N")
			return r
		"nothing":
			r.skew_view(0.6, Vector2(140, -90))
			r.rows.append({"label": "镜头摆歪", "kind": "setup", "before": {}, "after": r.state()})
			r.press(KEY_N, "地图按 N")
			r.hold(KEY_N, 3, "按住 N（3 下重复）")
			r.press(KEY_1, "地图按 1")
			r.direct_reopen("直接调 reopen()")
			return r
	if scene == "one_shop":
		r.skew_view(0.6, Vector2(140, -90))
	if not r.enter_shop():
		r.notes.append("没进成店")
		return r
	r.rows.append({"label": "进店", "kind": "enter", "before": {}, "after": r.state()})
	match scene:
		"n_shop":
			r.press(KEY_N, "店里 N")
			r.hold(KEY_N, 3, "店里按住 N（3 下重复）")
			r.release(KEY_N, "店里只松开 N")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(KEY_N, "地图 N")
		"one_shop":
			r.press(KEY_1, "店里 1")
			r.hold(KEY_1, 3, "店里按住 1（3 下重复）")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(KEY_1, "地图 1")
		"scale_n":
			r.good_to_scale("双击一件货上秤")
			r.press(KEY_N, "秤上有货按 N")
			r.press(KEY_1, "秤上有货按 1")
			r.press(KEY_ESCAPE, "Esc 离店")
		"esc_frame":
			r.esc_then(KEY_N, "同一帧 Esc 再 N")
			r.reenter()
			r.rows.append({"label": "再进店", "kind": "enter", "before": {}, "after": r.state()})
			r.then_esc(KEY_N, "同一帧 N 再 Esc")
			r.reenter()
			r.rows.append({"label": "再进店", "kind": "enter", "before": {}, "after": r.state()})
			r.esc_then(KEY_1, "同一帧 Esc 再 1")
		"reenter":
			r.press(KEY_ESCAPE, "Esc 离店")
			r.reenter()
			r.rows.append({"label": "重入", "kind": "enter", "before": {}, "after": r.state()})
			r.press(KEY_N, "重入后店里 N")
			r.press(KEY_1, "重入后店里 1")
			r.press(KEY_ESCAPE, "Esc 离店")
		"direct":
			r.direct_reopen("店里直接调 reopen()")
			r.direct_flow_reopen("店里直接调 reopen_node()")
			r.good_to_scale("双击一件货上秤")
			r.direct_reopen("秤上有货直接调 reopen()")
			r.press(KEY_ESCAPE, "Esc 离店")
		"wheel":
			r.zoom_step("店里手动放大一格（zoom_at）")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.zoom_step("地图手动放大一格（zoom_at）")
			r.press(KEY_1, "地图 1")
	return r


## 判读：顶层归叠层时按下 N / 1（真实按键）底下地图有没有动；全程店屏最多几块、会话 / 秤 / 钱有没有变；地图归自己时 N / 1 照常
static func judge(r: Mod643Run) -> Dictionary:
	var leaks: Array[String] = []
	var map_ok := true
	var max_shops := 0
	var money_same := true
	var scale_kept := true
	var top_legal := true
	for row: Dictionary in r.rows:
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		max_shops = maxi(max_shops, int(a["shops"]))
		if b.is_empty():
			continue
		var kind := String(row["kind"])
		var lab := String(row["label"])
		var top := String(b["owner"])
		var keyed := ["press", "hold"].has(kind) and (lab.contains("N") or lab.contains("1"))
		if keyed and top != "map" and top != "-":
			if int(a["counts"]["made"]) != int(b["counts"]["made"]):
				leaks.append("%s：顶层被重造 %s → %s" % [lab, b["overlay"], a["overlay"]])
			if float(a["zoom"]) != float(b["zoom"]) or float(a["saved_zoom"]) != float(b["saved_zoom"]):
				leaks.append("%s：底下缩放 %.3f → %.3f（设置 %.3f → %.3f）" % [lab, float(b["zoom"]), float(a["zoom"]), float(b["saved_zoom"]), float(a["saved_zoom"])])
			if String(a["say"]) != String(b["say"]):
				leaks.append("%s：地图提示行变了" % lab)
		if keyed and top == "map" and lab.contains("1") and not lab.contains("N"):
			map_ok = map_ok and is_equal_approx(float(a["zoom"]), 1.0) and is_equal_approx(float(a["saved_zoom"]), 1.0)
		if ["press", "hold", "direct"].has(kind) and String(b["screen"]) == "shop" and String(a["screen"]) == "shop":
			money_same = money_same and int(a["wallet"]) == int(b["wallet"]) and int(a["purse"]) == int(b["purse"]) and int(a["counts"]["dealt"]) == int(b["counts"]["dealt"])
			scale_kept = scale_kept and String(a["scale"]) == String(b["scale"]) and int(a["session"]) == int(b["session"])
		if kind == "press" and lab.begins_with("营地按 1") and String(b["todo"]).find("used_rest") < 0:
			top_legal = top_legal and String(a["todo"]).find("used_rest") >= 0
		if kind == "hold" and lab.begins_with("营地按住 1"):
			top_legal = top_legal and String(a["todo"]).find("used_rest") >= 0
	return {"leaks": leaks, "map_ok": map_ok, "max_shops": max_shops, "money_same": money_same, "scale_kept": scale_kept, "top_legal": top_legal}
#endregion


func _go() -> void:
	var mk := make_game(root)
	var summary: Array[String] = []
	for scene: String in SCENES:
		if only != "" and only != scene:
			continue
		for copy in [false, true]:
			var r := run_scene(mk, scene, copy)
			md.append("### %s · %s" % [scene, "副本" if copy else "原样"])
			md.append("")
			md.append(String(SCENES[scene][1]) + "。" + "；".join(r.notes))
			md.append("")
			md.append("| # | 动作 | 屏 / 顶层归属 | 顶层实例 | 店屏块数 | 会话 / 秤 | 钱（余额 / 钱袋） | 缩放 / 设置缩放 / 平移 | 提示行 | 待办 | 新造叠层 / 拦下 |")
			md.append("|---|---|---|---|---|---|---|---|---|---|---|")
			var k := 0
			for row: Dictionary in r.rows:
				k += 1
				var a: Dictionary = row["after"]
				var b: Dictionary = row["before"] if not (row["before"] as Dictionary).is_empty() else a
				md.append("| %d | %s%s | %s / %s → %s / %s | %s → %s | %d → %d | %d %s → %d %s | %d/%d → %d/%d | %.3f/%.3f %s → %.3f/%.3f %s | %s | %s → %s | %d → %d / %d |" % [k, row["label"], (" ＝ %s" % str(row["ret"])) if row.has("ret") else "",
					b["screen"], b["owner"], a["screen"], a["owner"], b["overlay"], a["overlay"], int(b["shops"]), int(a["shops"]),
					int(b["session"]), b["scale"], int(a["session"]), a["scale"], int(b["wallet"]), int(b["purse"]), int(a["wallet"]), int(a["purse"]),
					float(b["zoom"]), float(b["saved_zoom"]), b["pan"], float(a["zoom"]), float(a["saved_zoom"]), a["pan"], String(a["say"]).replace("|", "/"),
					b["todo"], a["todo"], int(b["counts"]["made"]), int(a["counts"]["made"]), int(a["blocked"])])
			md.append("")
			var j := judge(r)
			summary.append("| %s | %s | %s | %s | %d | %s | %s | %s | %d |" % [scene, "副本" if copy else "原样", "；".join(j["leaks"]) if not (j["leaks"] as Array).is_empty() else "无",
				_yn(j["map_ok"]), int(j["max_shops"]), _yn(j["money_same"]), _yn(j["scale_kept"]), _yn(j["top_legal"]), r.guard.blocked.size() if r.guard != null else 0])
			r.close()
			await process_frame
	var head: Array[String] = ["# MOD-643 顶层窗口打开时的节点重入与地图视角记忆", "",
		"真实游戏屏，按键全部经视口 push_input（按下 / 长按重复 / 松开分开推），每一下之后过 3 帧（同步驱动替引擎删掉排了删除的屏）。原样 = 宿主照旧；副本 = 隔离副本 Mod643Guard 挂在地图屏后面，顶层归叠层时拦 N / 1 的按下。",
		"顶层归属：map = 地图自己；- = 地图被盖死（营地、锻炉这类整屏，地图藏起、停掉，本来就收不到按键）；其余 = 叠层脚本名。", "",
		"## 总表", "",
		"| 场景 | 跑法 | 叠层在上时 N / 1 漏到地图 | 地图归自己时 1 = 缩放 1 倍并记设置 | 店屏最多几块 | 店里钱 / 成交不变 | 秤与会话不丢 | 营地数字键照常 | 副本拦下 |",
		"|---|---|---|---|---|---|---|---|---|"]
	head.append_array(summary)
	head.append("")
	head.append("## 宿主入口")
	head.append("")
	for p: Dictionary in Mod643Run.HOST_POINTS:
		head.append("- `%s`：%s" % [p["at"], p["use"]])
	head.append("")
	head.append("## 逐步")
	head.append("")
	head.append_array(md)
	var text := "\n".join(head)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	else:
		print(text)
	quit()


static func _yn(v: Variant) -> String:
	return "是" if bool(v) else "否"
