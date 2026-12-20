## MOD-627 选择出生点后提示残留与地图输入（只读走查：存档、局外、设置都写在 user://mod627_tmp，走完删掉；不改正式入口）：
##     godot --headless --path . --script res://tools/mod_627_spawn_notice.gd -- --table
##     xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_627_spawn_notice.gd -- --table --shots <目录>
## 真实开局（自由模式第三页）到第一步，逐动作记：按下 / 松开落在哪、屏、阶段、遮罩、转场、位置与步数、叠层、告示卷（出处、挂着 / 排队、剩几秒）。
## 情形：开局屏未选 / 点空白 / 点旗 / 重复点 / 方法调用 / 手柄确认 / 出发（交代）/ 首步；人手节奏；交代已看过的快手；英文；窄窗；动效开；
## 地图上挑出生点（点了不是出生点、重选、重复点、方法调用两次）；首步立刻开叠层；不带东西；两条路的副本（成功后只撤出生提示）。
## 退出 0 = 两个副本：成功后出生提示为零、另压的那句还在、没多走一步、出生点没被重挑；且 user:// 顶层文件不变、临时目录删净。
extends CliTool

const SEED := 20266270
const WAIT := 2
const TMP := "user://mod627_tmp"

var _files0: Array = []
var _uid0 := 0
var _shots := ""
var _real := false
var _plans: Array = []
var _plan: Dictionary = {}
var _steps: Array = []
var _w: Mod627Walk = null
var _wait := 0
var _phase := 0
var _results: Array = []
var _vars := {}
var _settle := 0
var _clears := 0


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_uid0 = ItemInstance._next_uid
	_real = DisplayServer.get_name() != "headless"
	var args := OS.get_cmdline_user_args()
	var at := args.find("--shots")
	if at >= 0 and at + 1 < args.size() and _real:
		_shots = args[at + 1]
		DirAccess.make_dir_recursive_absolute(_shots)
	_plans = plans()


## 每个情形：名、语言、动效、窗口、交代看过没、副本、步骤 [方法, 参数, 之后等几帧]
static func plans() -> Array:
	var setup_walk := [["to_setup_map", [true], 3], ["shot", ["setup_arrive"]], ["click_flag", ["BLANK"]], ["press_depart", []],
		["click_flag", ["E0"]], ["shot", ["setup_picked"]], ["click_flag", ["E0"]], ["call_setup_pick", ["E0"]], ["key_pick", []],
		["press_depart", [], 2], ["ack_briefing", [], 3], ["look", ["到地图两帧后"]], ["shot", ["map_arrive"]],
		["clear", []], ["shot", ["map_clear"]], ["click_node", ["NB"], 2], ["look", ["首步后"]], ["shot", ["first_step"]]]
	var human := [["to_setup_map", [true], 3], ["advance", [1.2, "看第三页"]], ["click_flag", ["E0"]], ["advance", [0.6, "挪到出发键"]],
		["press_depart", [], 2], ["advance", [2.0, "读交代"]], ["ack_briefing", [], 3], ["clear", []], ["advance", [0.5, "看地图"]],
		["click_node", ["NB"], 2], ["look", ["首步后"]]]
	var quick := [["to_setup_map", [true], 3], ["advance", [0.8, "看第三页"]], ["click_flag", ["E0"]], ["advance", [0.4, "挪到出发键"]],
		["press_depart", [], 3], ["look", ["到地图"]], ["clear", []], ["advance", [0.5, "看地图"]], ["click_node", ["NB"], 2], ["look", ["首步后"]],
		["advance", [5.0, "再等五秒"]]]
	var motion_quick := [["to_setup_map", [true], 3], ["advance", [0.8, "看第三页"]], ["click_flag", ["E0"]], ["advance", [0.4, "挪到出发键"]],
		["press_depart", [], 1], ["look", ["到地图"]], ["click_node", ["NB"], 1], ["wait_reveal", []], ["look", ["转场走完"]],
		["clear", []], ["click_node", ["NB"], 2], ["look", ["首步后"]]]
	var map_pick := [["begin_unpicked", [SEED], 3], ["look", ["直开到地图"]], ["shot", ["mappick_arrive"]], ["click_node", ["ME0"]], ["clear", []], ["click_node", ["NONENTRY"]],
		["shot", ["mappick_wrong"]], ["click_node", ["ME0"], 2], ["click_node", ["ME0"], 2], ["call_map_pick", ["ME0"]], ["call_map_pick", ["ME0"]],
		["look", ["挑好之后"]], ["shot", ["mappick_done"]], ["click_node", ["NB"], 2], ["look", ["首步后"]]]
	var motion_map := [["begin_unpicked", [SEED], 1], ["look", ["直开到地图"]], ["click_node", ["ME0"], 1], ["wait_reveal", []],
		["look", ["转场走完"]], ["clear", []], ["click_node", ["NONENTRY"]], ["click_node", ["ME1"], 2], ["click_node", ["NB"], 2], ["look", ["首步后"]]]
	var overlay := [["to_setup_map", [true], 3], ["click_flag", ["E1"]], ["press_depart", [], 3], ["look", ["到地图"]],
		["click_node", ["NB"], 3], ["clear", []], ["click_node", ["NB"], 3], ["look", ["首步开了叠层"]]]
	var copy_setup := [["to_setup_map", [true], 3], ["push_other", ["MOD627 另一句", true]], ["advance", [0.8, "看第三页"]],
		["click_flag", ["BLANK"]], ["click_flag", ["E0"]], ["click_flag", ["E0"]], ["press_depart", [], 3], ["look", ["到地图"]],
		["clear", []], ["click_node", ["NB"], 2], ["look", ["首步后"]], ["check", []]]
	var copy_map := [["begin_unpicked", [SEED], 3], ["push_other", ["MOD627 另一句", true]], ["clear", []], ["click_node", ["NONENTRY"]],
		["click_node", ["ME0"], 2], ["call_map_pick", ["ME0"]], ["look", ["挑好之后"]], ["click_node", ["NB"], 2], ["look", ["首步后"]], ["check", []]]
	var bare := [["to_setup_map", [false], 3], ["click_flag", ["E0"]], ["press_depart", [], 3], ["look", ["到地图"]], ["clear", []], ["look", ["收完挡路的"]]]
	return [
		{"name": "A 中文·开局走到首步（不走时间 = 工具路径）", "lang": "zh", "steps": setup_walk, "shots": true},
		{"name": "B 中文·人手节奏（交代头一回）", "lang": "zh", "steps": human},
		{"name": "C 中文·交代看过·快手", "lang": "zh", "seen": true, "steps": quick},
		{"name": "D 英文·开局走到首步（不走时间）", "lang": "en", "steps": setup_walk, "shots": true},
		{"name": "E 窄窗 1280×720·交代看过·快手", "lang": "zh", "seen": true, "size": Vector2i(1280, 720), "steps": [["to_setup_map", [true], 3], ["shot", ["narrow_setup"]]] + quick.slice(1), "shots": true},
		{"name": "F 动效开·交代看过·快手", "lang": "zh", "seen": true, "motion": true, "steps": motion_quick},
		{"name": "G 地图上挑出生点（直开一局）", "lang": "zh", "steps": map_pick, "shots": true},
		{"name": "H 动效开·地图上挑出生点", "lang": "zh", "motion": true, "steps": motion_map},
		{"name": "I 首步立刻开叠层", "lang": "zh", "seen": true, "steps": overlay},
		{"name": "J 副本·开局路径（成功后只撤出生提示）", "lang": "zh", "seen": true, "retract": true, "steps": copy_setup},
		{"name": "K 副本·地图路径（成功后只撤出生提示）", "lang": "zh", "retract": true, "steps": copy_map},
		{"name": "L 不带东西出发", "lang": "zh", "seen": true, "steps": bare},
	]


func tick(_delta: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _plan.is_empty():
		if _plans.is_empty():
			_end()
			return false
		_plan = _plans.pop_front()
		var sz: Vector2i = _plan.get("size", Vector2i(1600, 1000))
		root.size = sz
		if _real:
			DisplayServer.window_set_size(sz)
		_w = Mod627Walk.new().start(root, String(_plan["lang"]), bool(_plan.get("motion", false)))
		_w.retract = bool(_plan.get("retract", false))
		_steps = (_plan["steps"] as Array).duplicate()
		_vars = {}
		_clears = 0
		_phase = 0
		_wait = WAIT
		return false
	if _phase == 0:
		_phase = 1
		_w.prepare(bool(_plan.get("motion", false)), bool(_plan.get("seen", false)))
		_wait = WAIT
		return false
	if _steps.is_empty():
		_results.append({"name": _plan["name"], "rows": _w.rows.duplicate(), "check": _vars.get("check", {})})
		_w.finish()
		_w = null
		_plan = {}
		_wait = WAIT
		return false
	var st: Array = _steps.pop_front()
	var m: String = st[0]
	if m == "click_node" and _w.settling() and not _w.revealing() and _settle < 600:
		_steps.push_front(st)     # 镜头还在跟棋子：等它停了再点（人也是看清了才点）
		_settle += 1
		return false
	_settle = 0
	var args: Array = []
	for a in st[1]:
		args.append(_arg(a))
	if m == "shot":
		_shot(String(args[0]))
	elif m == "wait_reveal":
		if _w.revealing():
			_steps.push_front(st)
			return false
	elif m == "clear":
		_clears += 1
		if _clears < 20 and _w.clear_one():
			_steps.push_front(["clear", [], 3])
		elif int(st[1][0] if not (st[1] as Array).is_empty() else 0) < 2:
			_steps.push_front(["clear", [int(st[1][0] if not (st[1] as Array).is_empty() else 0) + 1], 3])     # 纸条是延一帧才出的：再看两回
	elif m == "check":
		_vars["check"] = _check()
	elif m == "push_other":
		_w.push_other(String(args[0]), bool(args[1]))
		_vars["other"] = String(args[0])
	else:
		if m == "click_node" and args.size() == 1 and String(_vars.get("nb_note", "")) != "":
			args.append(_vars["nb_note"])
		_vars.erase("nb_note")
		_w.callv(m, args)
		if m in ["click_flag", "call_setup_pick", "key_pick"] and _w.base() != null and _w.base().screen == GameFlow.Screen.SETUP:
			_vars["spawn"] = int(_w.base().spawn_id)
	if not _vars.has("spawn_map") and _w.flow.run != null and _w.flow.run.phase == RunState.Phase.ON_MAP and _w._steps() == 0:
		_vars["spawn_map"] = _w._cur()     # 站上出生点、还没走：记下挑的是哪个
	_wait = int(st[2]) if st.size() > 2 else 0
	return false


## 步骤里的记号 → 真值（开局预览的旗、地图出生点、邻点、不是出生点的点、偏好开屏的邻点）
func _arg(a):
	if not (a is String):
		return a
	match String(a):
		"BLANK":
			return -1
		"E0":
			return int(_w.entries()[0])
		"E1":
			var es: Array = _w.entries()
			return int(es[1 if es.size() > 1 else 0])
		"ME0":
			return int(_w.entry_ids_on_map()[0])
		"ME1":
			var e: Array = _w.entry_ids_on_map()
			return int(e[1 if e.size() > 1 else 0])
		"NONENTRY":
			return _w.non_entry()
		"NB":
			var id := _w.first_step()
			_vars["nb_note"] = "邻点 %d 个、窗内被盖 %d 个" % [_w.neighbors().size(), _w.covered_nb]
			return id
	return a


## 副本核对：出生提示 0 句、另压的那句还在（挂着或排队）、只走了一步、站的还是挑的那个出生点的邻点
func _check() -> Dictionary:
	var snap := Mod627Notices.snapshot(_w.layer())
	var spawn_left := 0
	var other := false
	for s in snap:
		if Mod627Notices.is_spawn(String(s["text"])):
			spawn_left += 1
		if String(s["text"]) == String(_vars.get("other", "")):
			other = true
	var rs := _w.flow.run
	var start: int = int(_vars.get("spawn_map", -1))
	var one_step: bool = rs != null and _w._steps() == 1
	var near: bool = rs != null and start >= 0 and rs.map.neighbors(start).has(_w._cur())
	var ok := spawn_left == 0 and other and one_step and near and _w.retracted > 0
	return {"ok": ok, "spawn_left": spawn_left, "other": other, "one_step": one_step, "near_spawn": near, "retracted": _w.retracted}


func _shot(stem: String) -> void:
	if _shots == "" or not bool(_plan.get("shots", false)):
		return
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(_shots.path_join("%s_%s.jpg" % [String(_plan["lang"]), stem]), 0.85)


func _end() -> void:
	var all_ok := true
	var lines: PackedStringArray = []
	for r in _results:
		lines.append("### " + String(r["name"]))
		lines.append("")
		lines.append("| 时刻 | 动作 | 按下 | 松开 | 成 | 屏 | 阶段 | 遮罩 | 转场 | 位置 | 步数 | 叠层 | 告示卷 | 备注 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row in r["rows"]:
			lines.append("| %.1f | %s | %s | %s | %s | %s%s | %s | %s | %s | %d | %d | %s | %s | %s |" % [float(row["t"]), row["act"], row["press"], row["release"],
				"是" if bool(row["ok"]) else "否", row["screen"], "" if String(row["flow"]) in ["SETUP", "MAP"] else "（%s）" % row["flow"], row["phase"], row["mask"],
				"走着" if bool(row["reveal"]) else "—", int(row["at"]), int(row["steps"]), row["overlay"] if String(row["overlay"]) != "" else "—",
				Mod627Notices.text_of(row["notices"]), row["note"]])
		var c: Dictionary = r["check"]
		if not c.is_empty():
			lines.append("")
			lines.append("核对：出生提示剩 %d 句、另一句%s、走了一步%s、站在挑的出生点旁%s、副本撤了 %d 句 → %s" % [int(c["spawn_left"]),
				"还在" if bool(c["other"]) else "没了", "是" if bool(c["one_step"]) else "否", "是" if bool(c["near_spawn"]) else "否",
				int(c["retracted"]), "过" if bool(c["ok"]) else "不过"])
			all_ok = all_ok and bool(c["ok"])
		lines.append("")
	var iso := _files() == _files0 and not DirAccess.dir_exists_absolute(TMP)
	lines.append("隔离：user:// 顶层文件%s、临时目录%s。" % ["没变" if _files() == _files0 else "变了", "删净" if not DirAccess.dir_exists_absolute(TMP) else "还在"])
	ItemInstance._next_uid = _uid0
	if OS.get_cmdline_user_args().has("--table"):
		print("\n".join(lines))
	print("MOD627 %s" % ("OK" if all_ok and iso else "FAIL"))
	finish(0 if all_ok and iso else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.sort()
	return out
