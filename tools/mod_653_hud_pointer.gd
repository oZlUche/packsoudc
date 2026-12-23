## MOD-653：顶栏底板、读数和地图间的鼠标事件归属 —— 真实游戏屏实按，原入口与副本（Mod653Gate）对照。
## godot --headless --path . -s res://tools/mod_653_hud_pointer.gd -- [--out 路径.md] [--only s28] [--envs zh_wide,en_narrow]
## 截图（真渲染）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 -s res://tools/mod_653_hud_pointer.gd -- --shots <目录>
## 每一种按法都从开局另开一局（同种子同起点），一行记：窗口真实 / 逻辑尺寸、按下与松开的逻辑坐标、指针下的控件、压着栏上哪一块、
## 视图发出的信号、副本判定、走了几步、花了多少、菜单 / 背包开没开
extends SceneTree

const SCENES := {
	"s28": {"sd": 28, "entry": 1, "target": 9, "what": "种子 28 起点 1：邻点 9 在顶栏石面里"},
	"s22": {"sd": 22, "entry": 2, "target": 1, "what": "种子 22 起点 2：邻点 1 在顶栏石面正中"},
}
const ENVS := {
	"zh_wide": {"lang": "zh", "size": Vector2i(1600, 1000)},
	"en_wide": {"lang": "en", "size": Vector2i(1600, 1000)},
	"zh_narrow": {"lang": "zh", "size": Vector2i(1280, 720)},
	"en_narrow": {"lang": "en", "size": Vector2i(1280, 720)},
}
const CASES := ["栏下邻点中心", "不接鼠标的读数", "接鼠标的读数（悬停）", "左端圆钮", "下沿内", "下沿外", "栏内按下、移到栏外松开", "栏外按下、移进栏内松开", "栏藏起来再按邻点", "摆读数拖一件再回地图点", "栏外邻点正常点击"]

var md: Array[String] = []
var only := ""
var envs: Array = []
var shots := ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := ""
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
		if args[i] == "--envs" and i + 1 < args.size():
			envs = Array(args[i + 1].split(","))
		if args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
	_go.call_deferred(out)


func _go(out: String) -> void:
	if shots != "":
		await _shots()
		quit(0)
		return
	md.append("| 场景 | 环境 | 窗口 | 按法 | 入口 | 按下 → 松开（逻辑坐标） | 指针下（按 / 松） | 栏上哪块（按 / 松） | 视图信号 | 副本判定 | 走步 / 花费 | 菜单 / 背包 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for sc in SCENES:
		if only != "" and sc != only:
			continue
		for env in ENVS:
			if not envs.is_empty() and not envs.has(env):
				continue
			for c in CASES:
				for cp in [false, true]:
					var r := case_row(root, sc, env, c, cp)
					md.append(_line(sc, env, c, cp, r))
	for l in md:
		print(l)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string("\n".join(md) + "\n")
		f.close()
	quit(0)


static func _line(sc: String, env: String, c: String, cp: bool, r: Dictionary) -> String:
	if r.has("skip"):
		return "| %s | %s | — | %s | %s | — | — | — | — | — | — | %s |" % [sc, env, c, "副本" if cp else "原入口", r["skip"]]
	return "| %s | %s | %s | %s | %s | %s → %s | %s / %s | %s / %s | %s | %s | %d / %d | %s |" % [sc, env, r["window"], c, "副本" if cp else "原入口",
		str((r["a"] as Vector2).round()), str((r["b"] as Vector2).round()), r["hit_a"], r["hit_b"], _p(r["part_a"]), _p(r["part_b"]),
		r["signals"] if r["signals"] != "" else "无", r["verdict"] if r["verdict"] != "" else "—", r["steps"], r["cost"], r["opened"]]


static func _p(s: String) -> String:
	return s if s != "" else "栏外"


## 一种按法：另开一局、按、记一行、关掉
static func case_row(p_root: Window, sc: String, env: String, c: String, cp: bool) -> Dictionary:
	var s: Dictionary = SCENES[sc]
	var e: Dictionary = ENVS[env]
	var w := Mod653Walk.open(p_root, "mod653_" + sc, int(s["sd"]), int(s["entry"]), e["size"], String(e["lang"]), cp)
	if w.run == null:
		w.close()
		return {"skip": "没开成局"}
	var r := act(w, c, int(s["target"]))
	if not r.has("skip"):
		r["window"] = w.window_text()
		r["opened"] = opened(w)
	w.close()
	return r


static func opened(w: Mod653Walk) -> String:
	var m = w.map()
	var out: Array[String] = []
	if m != null and bool(m.pause_open()):
		out.append("菜单开了")
	if m != null and m.get("_bag") != null:
		out.append("背包开了")
	if w.flow.screen != GameFlow.Screen.MAP:
		out.append("离开地图屏")
	return "、".join(out) if not out.is_empty() else "—"


## 栏外、视图能接的那个可走邻点（没有 = -1）
static func free_neighbour(w: Mod653Walk) -> int:
	for id in w.run.travel.available_moves():
		var at := w.node_at_screen(int(id))
		if w.bar.part_at(at) == "" and w.hit_at(at) == w.view() and w.root.get_visible_rect().has_point(at):
			return int(id)
	return -1


## 从 [param at] 往下找到栏看得见那块的下沿（第一个栏外的点的 y）
static func edge_y(w: Mod653Walk, at: Vector2) -> float:
	var y := at.y
	while y < 400.0 and w.bar.part_at(Vector2(at.x, y)) != "":
		y += 1.0
	return y


## 栏里的一件读数：[param hover] = 要接鼠标的（悬停开窗那种），否则不接鼠标的
static func reading(w: Mod653Walk, hover: bool) -> Variant:
	var h := w.hud()
	for id in h.widgets:
		var wd: HudWidget = h.widgets[id]
		if id == &"hud_bar" or not wd.is_visible_in_tree() or not wd.in_bar:
			continue
		var at := wd.get_global_rect().get_center()
		var hit := w.hit_at(at)
		if hover and hit != null and (hit == wd or wd.is_ancestor_of(hit)):
			return [String(id), at]
		if not hover and hit == w.view():
			return [String(id), at]
	return null


static func act(w: Mod653Walk, c: String, target: int) -> Dictionary:
	var tgt := w.node_at_screen(target)
	match c:
		"栏下邻点中心":
			return w.press(tgt, c)
		"不接鼠标的读数", "接鼠标的读数（悬停）":
			var rd = reading(w, c != "不接鼠标的读数")
			if rd == null:
				return {"skip": "栏里没有这种读数"}
			var r := w.press(rd[1], c)
			r["hit_a"] = "%s（%s）" % [r["hit_a"], rd[0]]
			return r
		"左端圆钮":
			return w.press(w.hud().rect_of(&"menu_end").get_center(), c)
		"下沿内":
			return w.press(Vector2(tgt.x, edge_y(w, tgt) - 3.0), c)
		"下沿外":
			return w.press(Vector2(tgt.x, edge_y(w, tgt) + 3.0), c)
		"栏内按下、移到栏外松开":
			var y := edge_y(w, tgt)
			return w.press(Vector2(tgt.x, y - 3.0), c, Vector2(tgt.x, y + 2.0))
		"栏外按下、移进栏内松开":
			var y2 := edge_y(w, tgt)
			return w.press(Vector2(tgt.x, y2 + 2.0), c, Vector2(tgt.x, y2 - 3.0))
		"栏藏起来再按邻点":
			var h := w.hud()
			h.toggle_shown(h.widget(&"hud_bar"))
			w.tick()
			return w.press(w.node_at_screen(target), c)
		"摆读数拖一件再回地图点":
			var rd2 = reading(w, false)
			if rd2 == null:
				rd2 = reading(w, true)
			var nb := free_neighbour(w)
			if rd2 == null or nb < 0:
				return {"skip": "没有可拖的读数或栏外邻点"}
			var h2 := w.hud()
			h2.set_editing(true)
			w.tick()
			var from: Vector2 = rd2[1]
			var e0 := str(h2.layout.entry_of(StringName(rd2[0])).get("anchor", ""))
			w.press(from, "摆读数：拖 %s" % rd2[0], from + Vector2(0, 140))
			var e1 := str(h2.layout.entry_of(StringName(rd2[0])).get("anchor", ""))
			h2.set_editing(false)
			w.tick()
			var r2 := w.press(w.node_at_screen(nb), c)
			r2["hit_a"] = "%s（%s 从 %s 拖到 %s，再点 %d）" % [r2["hit_a"], rd2[0], e0, e1, nb]
			var drag: Dictionary = w.rows[w.rows.size() - 2]
			r2["signals"] = "拖时：%s；点时：%s" % [drag["signals"] if drag["signals"] != "" else "无", r2["signals"] if r2["signals"] != "" else "无"]
			return r2
		"栏外邻点正常点击":
			var nb2 := free_neighbour(w)
			if nb2 < 0:
				return {"skip": "栏外没有能点的邻点"}
			var r3 := w.press(w.node_at_screen(nb2), c)
			r3["hit_a"] = "%s（邻点 %d）" % [r3["hit_a"], nb2]
			return r3
	return {"skip": "没有这种按法"}


## 真渲染截图：种子 28 中文宽窗与英文窄窗，原入口 / 副本按栏下邻点前后
func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	for env in ["zh_wide", "en_narrow"]:
		for cp in [false, true]:
			for sc in ["s28", "s22"]:
				var s: Dictionary = SCENES[sc]
				var e: Dictionary = ENVS[env]
				var w := Mod653Walk.open(root, "mod653_shot", int(s["sd"]), int(s["entry"]), e["size"], String(e["lang"]), cp)
				for i in 4:
					await process_frame
				var tag := "%s_%s_%s" % [sc, env, "copy" if cp else "orig"]
				_save(tag + "_0before")
				w.press(w.node_at_screen(int(s["target"])), "栏下邻点中心")
				for i in 6:
					await process_frame
				_save(tag + "_1after")
				w.close()
				await process_frame


func _save(tag: String) -> void:
	var img := root.get_texture().get_image()
	if img == null:
		return
	img.resize(960, int(960.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	img.save_jpg(shots.path_join(tag + ".jpg"), 0.85)
