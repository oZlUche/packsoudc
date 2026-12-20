## MOD-634 工具：商店开着时地图背包与镜头快捷键的输入归属 —— 真实游戏屏，两条真实进店路径（种子 1、种子 12），
## 经视口 push_input 实按 B、空格、全图键与 Esc；原样与隔离副本（Mod634Guard）各跑一遍，逐下记屏、顶层、焦点、背包窗归属、镜头、秤盘、余额与信号次数。
## godot --headless --path . --script res://tools/mod_634_shop_map_key_routing.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEEN := "shop_first_visit"

const ROUTES := {
	"A": {"seed": 1, "entry": 2, "preset": "preset_offense", "about": "种子 1、进攻出装、起点 2 → 1 → 8 → 21 商店"},
	"B": {"seed": 12, "entry": 1, "preset": "", "about": "种子 12、默认出装、起点 1 → 11 商店"},
}

const SCENES := {
	"b": "店里按 B 两下 → Esc 离店 → 地图上按 B 两下",
	"space": "店里按住空格（3 下长按重复）→ 松开 → 再按住 → 按着 Esc 离店 → 回图后松开 → 地图上按一下空格",
	"fit": "店里按全图键 → Esc 离店 → 地图上按全图键",
	"esc_frame": "店里同一帧 Esc 再 B（离店当帧）→ 回图首帧再按 B",
	"grey": "店里双击一件货上秤（钱不够，成交灰）→ 按灰着的成交 → B → 空格 → 全图键 → Esc → 地图上 B",
	"popup": "首访提示挂着（存档位当没进过店）进店 → B → Esc → 地图上 B",
	"reenter": "店里 B → Esc → 走到邻点再回同一家店 → B → Esc → 地图上 B",
}

var out_path := ""
var shots := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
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
		return game


## 全图键（改键表里 map_fit 的第一个）
static func fit_key() -> int:
	var ks: Array = InputKeys.keys_of(InputKeys.MAP_FIT)
	return int(ks[0]) if not ks.is_empty() else KEY_F


#region 场景（测试与工具共用）
static func run_scene(mk: Callable, route: String, scene: String, copy: bool, p_cfg: Dictionary = {}, p_flush: bool = true) -> Mod634Run:
	var rt: Dictionary = ROUTES[route]
	var f := fit_key()
	var r := Mod634Run.open(mk, "mod634_%s_%s_%s" % [route, scene, "c" if copy else "o"], int(rt["seed"]), int(rt["entry"]), String(rt["preset"]), copy, f, p_cfg)
	if r.run == null:
		return r
	r.auto_flush = p_flush
	if scene == "popup":
		r.flow.meta.coach_seen.erase(SEEN)
		r.notes.append("布置：头一回进店的记号清掉（首访提示会挂上）")
	else:
		if not r.flow.meta.coach_seen.has(SEEN):
			r.flow.meta.coach_seen.append(SEEN)
	if not r.enter_shop():
		r.notes.append("没进成店")
		return r
	r.rows.append({"label": "进店", "before": {}, "after": r.state()})
	match scene:
		"b":
			r.press(KEY_B, "店里 B")
			r.press(KEY_B, "店里再 B")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(KEY_B, "地图 B")
			r.press(KEY_B, "地图再 B")
		"space":
			r.hold(KEY_SPACE, 3, "店里按住空格 + 3 下重复")
			r.release(KEY_SPACE, "店里松开空格")
			r.hold(KEY_SPACE, 0, "店里再按住空格")
			r.press(KEY_ESCAPE, "按着空格 Esc 离店")
			r.release(KEY_SPACE, "回图后松开空格")
			r.press(KEY_SPACE, "地图按一下空格")
		"fit":
			r.press(f, "店里全图键")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(f, "地图全图键")
		"esc_frame":
			r.esc_then(KEY_B, "同一帧 Esc 再 B")
			r.press(KEY_B, "回图首帧再 B")
		"grey":
			r.good_to_scale("双击一件货上秤")
			r.grey_deal("按灰着的成交")
			r.press(KEY_B, "成交灰后 B")
			r.press(KEY_SPACE, "成交灰后空格")
			r.press(f, "成交灰后全图键")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(KEY_B, "地图 B")
		"popup":
			r.press(KEY_B, "首访提示挂着按 B")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(KEY_B, "地图 B")
		"reenter":
			r.press(KEY_B, "店里 B")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.close_map_bag()
			r.reenter()
			r.rows.append({"label": "重入", "before": {}, "after": r.state()})
			r.press(KEY_B, "重入后店里 B")
			r.press(KEY_ESCAPE, "Esc 离店")
			r.press(KEY_B, "地图 B")
	return r


## 店屏在顶层的那几下：地图有没有被动（背包窗、镜头）
static func shop_leaks(r: Mod634Run) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in r.rows:
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		if b.is_empty() or String(b.get("screen", "")) != "shop":
			continue
		if String(row["label"]).contains("Esc") or String(row["label"]).contains("离店当帧") or String(row["label"]).begins_with("同一帧"):
			continue
		if bool(a["map_bag"]["open"]) != bool(b["map_bag"]["open"]):
			out.append("%s：地图背包 %s → %s" % [row["label"], "开" if b["map_bag"]["open"] else "关", "开" if a["map_bag"]["open"] else "关"])
		if JSON.stringify(a["cam"]) != JSON.stringify(b["cam"]):
			out.append("%s：镜头 %s → %s" % [row["label"], JSON.stringify(b["cam"]), JSON.stringify(a["cam"])])
	return out


## 判读：店里有没有漏到地图；Esc 照常离店；店里秤盘 / 余额没被按键改；回图后最后一下 B 让背包开（一次生效）；最后不留锁定
static func judge(r: Mod634Run, scene: String) -> Dictionary:
	var leaks := shop_leaks(r)
	var left := false
	var store_same := true
	for row: Dictionary in r.rows:
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		if b.is_empty():
			continue
		if String(row["label"]).contains("Esc") and String(b["screen"]) == "shop" and String(a["screen"]) == "map":
			left = true
		var keyed := String(b["screen"]) == "shop" and String(a["screen"]) == "shop" and not String(row["label"]).contains("货") and not String(row["label"]).contains("成交")
		if keyed and (String(a["scale"]) != String(b["scale"]) or int(a["wallet"]) != int(b["wallet"]) or int(a["counts"]["dealt"]) != int(b["counts"]["dealt"])):
			store_same = false
	var last: Dictionary = r.rows[-1]["after"] if not r.rows.is_empty() else {}
	var map_b_ok := true
	if scene in ["b", "esc_frame", "grey", "popup", "reenter"]:
		var first_map_b := {}
		for row: Dictionary in r.rows:
			if not (row["before"] as Dictionary).is_empty() and String(row["before"]["screen"]) == "map" and String(row["label"]).ends_with("B"):
				first_map_b = row
				break
		map_b_ok = not first_map_b.is_empty() and not bool(first_map_b["before"]["map_bag"]["open"]) and bool(first_map_b["after"]["map_bag"]["open"])
	if scene == "esc_frame":
		var e: Dictionary = r.rows[1] if r.rows.size() > 1 else {}
		map_b_ok = not e.is_empty() and String(e["after"]["screen"]) == "map"
	var lock_ok := last.is_empty() or not bool(last.get("cam", {}).get("lock", false)) or scene == "space"
	if scene == "space":
		var rel: Dictionary = r.rows[5]["after"] if r.rows.size() > 5 else {}
		lock_ok = not rel.is_empty() and not bool(rel["cam"]["lock"])
	return {"leaks": leaks, "left": left, "store_same": store_same, "map_b_once": map_b_ok, "lock_ok": lock_ok, "closed": int(last.get("counts", {}).get("closed", 0)),
		"blocked": int(last.get("blocked", 0)), "bag_open": int(last.get("counts", {}).get("bag_open", 0))}
#endregion


func _go() -> void:
	var mk := make_game(root)
	if shots != "":
		await _shots(mk)
		quit(0)
		return
	md.append("# MOD-634 商店开着时地图背包与镜头快捷键的输入归属")
	md.append("")
	md.append("真实游戏屏，经视口 push_input 实按。原样 = 宿主怎么走就怎么记；副本 = 游戏根最后挂 `Mod634Guard`，店屏在顶层时只拦 B / 空格 / 全图键（%s）/ N / 1 的按下与长按重复，松开放过。" % OS.get_keycode_string(fit_key()))
	md.append("")
	for rid: String in ROUTES:
		md.append("- 路线 %s：%s" % [rid, ROUTES[rid]["about"]])
	md.append("")
	var tbl: Array[String] = ["| 路线 | 场景 | 版本 | 店里漏到地图 | Esc 离店 | 秤盘余额不被按键改 | 回图 B 一次生效 | 不留锁定 | 关店次数 | 副本拦下 | 地图背包开过 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	for rid: String in ROUTES:
		for sc: String in SCENES:
			for copy in [false, true]:
				var r := run_scene(mk, rid, sc, copy)
				if r.rows.is_empty():
					tbl.append("| %s | %s | %s | 没进成店 | | | | | | | |" % [rid, sc, "副本" if copy else "原样"])
					r.close()
					continue
				var j := judge(r, sc)
				tbl.append("| %s | %s | %s | %s | %s | %s | %s | %s | %d | %d | %d |" % [rid, sc, "副本" if copy else "原样", "；".join(j["leaks"]) if not (j["leaks"] as Array).is_empty() else "无",
					"是" if j["left"] else "否", "是" if j["store_same"] else "否", "是" if j["map_b_once"] else "否", "是" if j["lock_ok"] else "否", j["closed"], j["blocked"], j["bag_open"]])
				detail.append("### %s · %s · %s" % [rid, sc, "副本" if copy else "原样"])
				detail.append("")
				detail.append("%s。%s" % [SCENES[sc], "；".join(r.notes)])
				detail.append("")
				detail.append("| 这一下 | 屏 | 顶层 | 地图弹层 | 焦点 | 地图背包（开/可见/连） | 店里那块背包 | 镜头（缩放/平移/锁） | 秤盘 | 余额 | 秤/成交/关店 | 副本拦下 |")
				detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
				for row: Dictionary in r.rows:
					var a: Dictionary = row["after"]
					var b: Dictionary = row["before"]
					var mb: Dictionary = a["map_bag"]
					var cam: Dictionary = a["cam"]
					detail.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %d | %d/%d/%d | %d |" % [row["label"], ("%s → %s" % [b["screen"], a["screen"]]) if not b.is_empty() else a["screen"], _cell(a["overlay"]), _cell(a["map_pop"]), _cell(a["focus"]),
						("开 #%d %s %s" % [int(mb["id"]) % 100000, "可见" if mb["visible"] else "被盖住", mb["board"]]) if mb["open"] else "关",
						("#%d %s" % [int(a["shop_inv"]["id"]) % 100000, a["shop_inv"]["board"]]) if not (a["shop_inv"] as Dictionary).is_empty() else "—",
						"%.2f / %s / %s" % [float(cam.get("zoom", 0)), cam.get("pan", ""), "锁" if cam.get("lock", false) else "—"], _cell(a["scale"]), int(a["wallet"]),
						int(a["counts"]["table"]), int(a["counts"]["dealt"]), int(a["counts"]["closed"]), int(a["blocked"])])
				detail.append("")
				r.close()
				await _frames(2)
	md.append("## B 键差异定位")
	md.append("")
	md.append("同步驱动不替引擎做帧末删除时（MOD-622 那一版），导演 queue_free 掉的旧屏一直挂在游戏根下、照收按键；真实帧里这些屏当帧末就删了。")
	md.append("")
	md.append("| 路线 | 驱动 | 进店后根下的屏（* = 已排删除） | 店里 B：地图背包 | 离店收起后地图 B：地图背包 |")
	md.append("|---|---|---|---|---|")
	for rid: String in ROUTES:
		var s0 := run_scene(mk, rid, "none", false, {}, false)
		var left := ", ".join(s0.screens())
		var b1 := s0.press(KEY_B, "店里 B")
		s0.press(KEY_ESCAPE, "Esc")
		s0.close_map_bag()
		var b2 := s0.press(KEY_B, "地图 B")
		md.append("| %s | 同步、不删 | %s | %s | %s |" % [rid, left, "开" if b1["after"]["map_bag"]["open"] else "没开", "开" if b2["after"]["map_bag"]["open"] else "没开"])
		s0.close()
		await _frames(2)
		var s1 := run_scene(mk, rid, "none", false, {}, false)
		await _frames(3)
		var left1 := ", ".join(s1.screens())
		s1._key(KEY_B, true)
		s1._key(KEY_B, false)
		await _frames(3)
		var o1: bool = s1.map().get("_bag") != null
		s1._key(KEY_ESCAPE, true)
		s1._key(KEY_ESCAPE, false)
		await _frames(3)
		s1.close_map_bag()
		await _frames(2)
		s1._key(KEY_B, true)
		s1._key(KEY_B, false)
		await _frames(3)
		var o2: bool = s1.map().get("_bag") != null
		md.append("| %s | 真实帧 | %s | %s | %s |" % [rid, left1, "开" if o1 else "没开", "开" if o2 else "没开"])
		s1.close()
		await _frames(2)
	md.append("")
	md.append("## 总表")
	md.append("")
	md.append_array(tbl)
	md.append("")
	md.append("## 逐下")
	md.append("")
	md.append_array(detail)
	Support.cleanup("mod634")
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


## 截图（要真渲染）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_634_shop_map_key_routing.gd -- --shots <目录>
## 两条路线 × 原样 / 副本：进店、店里 B、店里全图键后 Esc 回图的第一帧
func _shots(mk: Callable) -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	var lines: Array[String] = ["# MOD-634 截图（1600x900）", "", "| 图 | 地图背包 | 镜头缩放 |", "|---|---|---|"]
	for rid: String in ROUTES:
		for copy in [false, true]:
			var r := run_scene(mk, rid, "none", copy)
			var tag := "%s_%s" % [rid, "copy" if copy else "orig"]
			var steps := [["1_shop", Callable()], ["2_shop_b", func(): r.press(KEY_B, "店里 B")], ["3_shop_f", func(): r.press(fit_key(), "店里全图键")], ["4_map_after_esc", func(): r.press(KEY_ESCAPE, "Esc 离店")]]
			for st: Array in steps:
				if (st[1] as Callable).is_valid():
					(st[1] as Callable).call()
				await _frames(6)
				var s := r.state()
				var name := "%s_%s" % [tag, st[0]]
				root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])
				lines.append("| %s | %s | %.2f |" % [name, "开" if s["map_bag"]["open"] else "关", float(s["cam"].get("zoom", 0))])
			r.close()
			await _frames(2)
	Support.cleanup("mod634")
	var fa := FileAccess.open(shots + "/shots.md", FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()


static func _cell(s: Variant) -> String:
	var t := String(s).replace("|", "/")
	return t if t != "" else "—"


func _frames(n: int) -> void:
	for i in n:
		await process_frame
