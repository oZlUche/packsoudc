## MOD-641 工具：选牌窗词条说明在停留、点击固定、刷新换批、关闭重开、中英切换时的去向 —— 真实游戏屏：自由模式开局 → 地图 → 升一级弹普通选牌窗。
## 牌由宿主按种子抽；重选次数是布置（万神院才给）。每个场景同步走一串动作，逐步记牌面、说明窗、焦点、停留词、剩余重选、抽牌次数、选牌信号、副本对照；
## 另有「真实输入」一段：等真实帧排版后用视口鼠标扫出词的位置、真实停留 / 点击 / 点重选 / Esc，记命中控件与说明窗窗数。
## godot --headless --path . --script res://tools/mod_641_pick_term_pin.gd -- --out <md> [--only <场景>] [--scan]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 3
const ENTRY := 1
const REROLLS := 3

## 场景 → [说明, 步骤]。步骤里 "T" = 此刻第一张带词条的牌，"P" = 第一张不带词条的牌
const SCENES := {
	"hover_short_reroll": ["停留不够 0.25 秒就按【重选】，再停 0.3 秒", [["hover", "T", 0.1], ["reroll"], ["wait", 0.3]]],
	"hover_full_leave": ["停够 0.3 秒开说明窗，移出词", [["hover", "T", 0.3], ["leave", "T"]]],
	"pin_reroll": ["点词钉住，再按【重选】", [["click_term", "T"], ["reroll"], ["wait", 0.3]]],
	"pin_empty": ["点词钉住，点遮罩空处收起", [["click_term", "T"], ["empty"]]],
	"pin_esc": ["点词钉住，按 Esc 收起", [["click_term", "T"], ["esc"]]],
	"pin_other": ["点词钉住，直接点另一张不带词条的牌", [["click_term", "T"], ["click_card", "P"]]],
	"term_no_take": ["点词不取牌；Esc 收说明后再点同一张的普通文字", [["click_term", "T"], ["esc"], ["click_card", "T"]]],
	"close_reopen": ["点词钉住 → Esc 收说明 → Esc 收选牌窗 → 重开 → 停留开说明", [["click_term", "T"], ["esc"], ["esc"], ["reopen"], ["hover", "T", 0.3]]],
	"lang": ["收起 → 切英文 → 重开点词 → Esc → 收起 → 切回中文 → 重开", [["close"], ["lang", "en"], ["reopen"], ["click_term", "T"], ["esc"], ["close"], ["lang", "zh"], ["reopen"]]],
}
## 同种子对照：看说明（A）与不看（B）走到同一处选同一张
const WITH_TIPS := [["hover", "T", 0.3], ["click_term", "T"], ["empty"], ["close"], ["reopen"], ["click_term", "T"], ["reroll"], ["hover", "T", 0.3], ["leave", "T"], ["click_card", 0]]
const WITHOUT := [["reroll"], ["click_card", 0]]

var out_path := ""
var only := ""
var scan := false
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
		if args[i] == "--scan":
			scan = true
	_go.call_deferred()


static func make_game(r: Window) -> Callable:
	r.size = Vector2i(1600, 900)
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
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


#region 场景（测试与工具共用，同步）
static func open(mk: Callable, scene: String, sd: int = SEED) -> Mod641Run:
	var r := Mod641Run.open(mk, "mod641_%s" % scene, sd, ENTRY, REROLLS)
	r.level_up()
	return r


static func _idx(r: Mod641Run, at: Variant) -> int:
	if at is String:
		return r.first_with_term() if String(at) == "T" else r.first_plain()
	return int(at)


static func do_step(r: Mod641Run, st: Array) -> Dictionary:
	match String(st[0]):
		"hover":
			var i := _idx(r, st[1])
			return r.hover(i, r.term_of(i), float(st[2]))
		"wait":
			return r.wait(float(st[1]))
		"leave":
			return r.leave(_idx(r, st[1]))
		"click_term":
			var i := _idx(r, st[1])
			return r.click_term(i, r.term_of(i))
		"click_card":
			return r.click_card(_idx(r, st[1]))
		"reroll":
			return r.press_reroll()
		"empty":
			return r.click_empty()
		"esc":
			return r.esc()
		"close":
			return r.close_pick()
		"reopen":
			return r.reopen()
		"lang":
			return r.set_language(String(st[1]))
	return {}


static func run_steps(r: Mod641Run, steps: Array) -> Mod641Run:
	for st: Array in steps:
		do_step(r, st)
	return r


static func run_scene(mk: Callable, scene: String) -> Mod641Run:
	var r := open(mk, scene)
	run_steps(r, SCENES[scene][1])
	if UiText.lang != "zh":
		r.set_language("zh")
	return r


## 同种子对照：A 看说明、B 不看；返回 {a, b, same}
static func same_seed(mk: Callable) -> Dictionary:
	var a := open(mk, "same_a")
	run_steps(a, WITH_TIPS)
	var b := open(mk, "same_b")
	run_steps(b, WITHOUT)
	var ra := {"picked": a.picked.duplicate(), "draws": a.lv.draws, "rerolls_left": a.lv.rerolls_left(), "level": a.lv.level(), "pending": a.lv.pending(), "taken": a.lv.taken.duplicate()}
	var rb := {"picked": b.picked.duplicate(), "draws": b.lv.draws, "rerolls_left": b.lv.rerolls_left(), "level": b.lv.level(), "pending": b.lv.pending(), "taken": b.lv.taken.duplicate()}
	var sig_a: Array[String] = []
	for row: Dictionary in a.rows:
		if String(row["kind"]) == "reroll":
			sig_a.append(String(row["after"]["sig"]))
	var sig_b: Array[String] = []
	for row: Dictionary in b.rows:
		if String(row["kind"]) == "reroll":
			sig_b.append(String(row["after"]["sig"]))
	var first_a := String(a.rows[0]["before"]["sig"]) if not a.rows.is_empty() else ""
	var first_b := String(b.rows[0]["before"]["sig"]) if not b.rows.is_empty() else ""
	var out := {"a": ra, "b": rb, "sig_a": sig_a, "sig_b": sig_b, "first_a": first_a, "first_b": first_b, "rows_a": a.rows.size(),
		"same": JSON.stringify(ra) == JSON.stringify(rb) and sig_a == sig_b and first_a == first_b}
	a.close()
	b.close()
	return out


## 判读：点词不取牌、旧说明不指向新牌、关说明不扣重选
static func judge(r: Mod641Run) -> Dictionary:
	var term_no_pick := true
	var stale := 0
	var close_free := true
	var windows_max := 0
	for row: Dictionary in r.rows:
		var bf: Dictionary = row["before"]
		var af: Dictionary = row["after"]
		windows_max = maxi(windows_max, int(af["tip"]["windows"]))
		if String(row["kind"]) == "click_term":
			term_no_pick = term_no_pick and int(af["picked"]) == int(bf["picked"])
		if ["card_gone", "card_changed", "term_gone", "term_mismatch"].has(String(af["check"]["why"])):
			stale += 1
		if ["empty", "esc", "leave", "close", "reopen", "lang", "wait", "hover"].has(String(row["kind"])):
			close_free = close_free and int(af["rerolls_left"]) == int(bf["rerolls_left"]) and int(af["draws"]) == int(bf["draws"])
	return {"term_no_pick": term_no_pick, "stale": stale, "close_free": close_free, "windows_max": windows_max}
#endregion


#region 真实输入（等帧排版）
func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _move(vp: Viewport, at: Vector2) -> void:
	var w := vp.get_final_transform() * at
	var mv := InputEventMouseMotion.new()
	mv.position = w
	mv.global_position = w
	vp.push_input(mv)


func _click(vp: Viewport, at: Vector2) -> String:
	_move(vp, at)
	var hov := vp.gui_get_hovered_control()
	var w := vp.get_final_transform() * at
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = w
		b.global_position = w
		if down:
			b.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(b)
	return str(hov.name) if hov != null else ""


## 在第 i 张牌的说明区扫鼠标，找宿主认作停在词上的点（面板 _hover_term 变成非空）
func _find_term(r: Mod641Run, i: int) -> Vector2:
	var b := r.body(i)
	if b == null:
		return Vector2(-1, -1)
	var rect := b.get_global_rect()
	var vp := r.viewport()
	var y := rect.position.y + 4.0
	while y < rect.end.y:
		var x := rect.position.x + 2.0
		while x < rect.end.x:
			_move(vp, Vector2(x, y))
			if String(r.panel().get("_hover_term")) != "":
				return Vector2(x, y)
			x += 5.0
		y += 4.0
	return Vector2(-1, -1)


func _live_row(r: Mod641Run, label: String, hit: String) -> Dictionary:
	var s := r.snap()
	return {"label": label, "hit": hit, "windows": int(s["tip"]["windows"]), "pinned": bool(s["tip"]["pinned"]), "term": s["tip"]["term"], "sig": s["sig"],
		"rerolls_left": s["rerolls_left"], "picked": s["picked"], "open": s["open"], "check": s["check"]["why"], "hover_term": s["hover_term"]}


func live(mk: Callable) -> Array:
	var out: Array = []
	var r := open(mk, "live")
	await _frames(6)
	var vp := r.viewport()
	var i := r.first_with_term()
	var term := r.term_of(i)
	var at := _find_term(r, i)
	out.append(_live_row(r, "鼠标扫第 %d 张的说明区找词：%s" % [i + 1, "@%d,%d" % [int(at.x), int(at.y)] if at.x >= 0 else "headless 下富文本不报停在词上（词的停留 / 点击改发宿主信号，其余真实输入）"], ""))
	_move(vp, r.card(i).get_global_rect().get_center())
	r.body(i).meta_hover_started.emit("term:" + term)
	await create_timer(0.1).timeout
	out.append(_live_row(r, "停留（信号）后真实等 0.1 秒", ""))
	await create_timer(0.2).timeout
	out.append(_live_row(r, "再等 0.2 秒（满 0.25 秒）", ""))
	for how in ["esc", "empty", "reroll"]:
		_pin(r, i, term)
		await _frames(2)
		out.append(_live_row(r, "点词（信号）钉住", ""))
		var hit := ""
		match how:
			"esc":
				_esc(vp)
			"empty":
				r.body(i).meta_hover_ended.emit("")     # 鼠标离开词去点空处（headless 不报，按真实顺序补发）
				hit = _click(vp, Vector2(8, vp.get_visible_rect().size.y - 8))
			"reroll":
				r.body(i).meta_hover_ended.emit("")
				hit = _click(vp, (r.panel().get("_reroll") as Button).get_global_rect().get_center())
		await _frames(3)
		out.append(_live_row(r, {"esc": "钉住时真实 Esc（鼠标仍停在词上：宿主收窗后满 0.25 秒又开未钉的窗）", "empty": "钉住时真实点遮罩空处", "reroll": "钉住时真实点【重选】"}[how], hit))
	_move(vp, r.card(i).get_global_rect().get_center())
	await create_timer(0.3).timeout
	out.append(_live_row(r, "鼠标停在原处真实等 0.3 秒（这里已是新牌）", ""))
	_esc(vp)
	await _frames(3)
	out.append(_live_row(r, "真实 Esc（说明没钉：收选牌窗）", ""))
	map_reopen(r)
	await _frames(6)
	out.append(_live_row(r, "点经验值管那条路重开", ""))
	var hit2 := _click(vp, r.card(1).get_global_rect().get_center())
	await _frames(3)
	out.append(_live_row(r, "真实点第 2 张牌", hit2))
	r.close()
	await _frames(2)
	return out


func _pin(r: Mod641Run, i: int, term: String) -> void:
	var c := r.card(i) as Button
	var b := r.body(i)
	if c == null or b == null:
		return
	c.button_down.emit()
	b.meta_clicked.emit("term:" + term)
	c.pressed.emit()
	r.ref = Mod641Ref.ref_of(r.face(), c, term, r.lv.draws)


func _esc(vp: Viewport) -> void:
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_ESCAPE
		k.physical_keycode = KEY_ESCAPE
		k.pressed = down
		vp.push_input(k)


func map_reopen(r: Mod641Run) -> void:
	r.map().call("show_level_pick")
#endregion


func _go() -> void:
	var mk := make_game(root)
	if scan:
		for sd in range(1, 41):
			var r := open(mk, "scan", sd)
			var s := r.snap()
			var t := r.first_with_term()
			var p := r.first_plain()
			print("SCAN %d sig=%s term=%d plain=%d" % [sd, s["sig"], t, p])
			r.close()
			await _frames(1)
		quit(0)
		return
	md.append("# MOD-641 选牌词条说明窗在刷新、换批、关闭重开、中英切换时的去向")
	md.append("")
	md.append("真实游戏屏：自由模式种子 %d、起点 %d，升一级弹普通选牌窗（宿主按种子抽牌）。布置：重选次数 %d（万神院才给）、关猎手。" % [SEED, ENTRY, REROLLS])
	md.append("同步动作按宿主信号顺序发：说明窗自己的 click_at 先跑（真实点击时它的 _input 先于界面输入），再牌 button_down → 富文本 meta_clicked → 牌 pressed。最后一段是真实输入（等帧排版，视口鼠标 / 按键）。")
	md.append("「T」= 此刻第一张带词条的牌，「P」= 第一张不带词条的牌。窗数 = 说明窗开着的窗（主窗 + 子窗）。")
	md.append("")
	var tbl: Array[String] = ["| 场景 | 点词不取牌 | 旧说明指向新牌（次） | 关说明不扣重选 / 不重抽 | 说明窗最多几扇 | 最后：选牌窗 / 说明窗 / 剩余重选 / 选了 |", "|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	for sc: String in SCENES:
		if only != "" and sc != only:
			continue
		var r := run_scene(mk, sc)
		var j := judge(r)
		var last: Dictionary = r.rows[r.rows.size() - 1]["after"] if not r.rows.is_empty() else {}
		tbl.append("| %s | %s | %d | %s | %d | %s / %s / %d / %s |" % [sc, _yn(j["term_no_pick"]), j["stale"], _yn(j["close_free"]), j["windows_max"],
			"开" if bool(last.get("open", false)) else "收", "开" if bool(last.get("tip", {}).get("showing", false)) else "收", int(last.get("rerolls_left", -1)), ",".join(r.picked) if not r.picked.is_empty() else "—"])
		detail.append("### %s" % sc)
		detail.append("")
		detail.append("%s。布置：%s" % [SCENES[sc][0], "；".join(r.adjust)])
		detail.append("")
		detail.append("| # | 动作 | 返回 | 牌面（前 → 后） | 说明窗 开/钉/词/窗数（后） | 语言 · 正文头 | 停留词 / 牌还在 | 焦点 | 剩余重选 | 抽牌次数 | 选牌信号 | 副本 |")
		detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row: Dictionary in r.rows:
			var bf: Dictionary = row["before"]
			var af: Dictionary = row["after"]
			var tp: Dictionary = af["tip"]
			detail.append("| %d | %s | %s | %s → %s | %s/%s/%s/%d | %s | %s / %s | %s | %d → %d | %d → %d | %d | %s |" % [row["k"], row["label"], str(row["ret"]), bf["sig"] if String(bf["sig"]) != "" else "—", af["sig"] if String(af["sig"]) != "" else "—",
				_yn(tp["showing"]), _yn(tp["pinned"]), tp["term"] if String(tp["term"]) != "" else "—", int(tp["windows"]), "%s · %s" % [af["lang"], String(tp["text"]).left(30).replace("\n", " ").replace("|", "/") if String(tp["text"]) != "" else "—"],
				af["hover_term"] if String(af["hover_term"]) != "" else "—", _yn(af["hover_live"]), af["focus"] if String(af["focus"]) != "" else "—",
				int(bf["rerolls_left"]), int(af["rerolls_left"]), int(bf["draws"]), int(af["draws"]), int(af["picked"]), String(af["check"]["why"]) if String(af["check"]["why"]) != "" else "有效"])
		detail.append("")
		r.close()
		await _frames(2)
	md.append("## 总表")
	md.append("")
	md.append_array(tbl)
	md.append("")
	if only == "":
		var ss := same_seed(mk)
		await _frames(2)
		md.append("## 同种子：看说明与不看")
		md.append("")
		md.append("A 走：%s。B 走：%s。" % [_steps_text(WITH_TIPS), _steps_text(WITHOUT)])
		md.append("")
		md.append("| | 首批 | 重选后 | 选了 | 抽牌次数 | 剩余重选 | 等级 / 欠选 |")
		md.append("|---|---|---|---|---|---|---|")
		md.append("| A | %s | %s | %s | %d | %d | %d / %d |" % [ss["first_a"], ";".join(ss["sig_a"]), ",".join(ss["a"]["picked"]), ss["a"]["draws"], ss["a"]["rerolls_left"], ss["a"]["level"], ss["a"]["pending"]])
		md.append("| B | %s | %s | %s | %d | %d | %d / %d |" % [ss["first_b"], ";".join(ss["sig_b"]), ",".join(ss["b"]["picked"]), ss["b"]["draws"], ss["b"]["rerolls_left"], ss["b"]["level"], ss["b"]["pending"]])
		md.append("")
		md.append("一致：%s" % _yn(ss["same"]))
		md.append("")
		var lv_rows: Array = await live(mk)
		md.append("## 真实输入（等帧排版）")
		md.append("")
		md.append("| 步 | 命中控件 | 说明窗窗数 | 钉住 | 词 | 牌面 | 剩余重选 | 选了 | 选牌窗 | 副本 |")
		md.append("|---|---|---|---|---|---|---|---|---|---|")
		for x: Dictionary in lv_rows:
			md.append("| %s | %s | %d | %s | %s | %s | %d | %d | %s | %s |" % [x["label"], x["hit"] if String(x["hit"]) != "" else "—", x["windows"], _yn(x["pinned"]), x["term"] if String(x["term"]) != "" else "—", x["sig"], x["rerolls_left"], x["picked"], "开" if bool(x["open"]) else "收", x["check"] if String(x["check"]) != "" else "有效"])
		md.append("")
	md.append("## 宿主入口")
	md.append("")
	for h: Dictionary in Mod641Run.HOST_POINTS:
		md.append("- `%s`：%s" % [h["at"], h["use"]])
	md.append("")
	md.append("## 逐步")
	md.append("")
	md.append_array(detail)
	Support.cleanup("mod641")
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


static func _steps_text(steps: Array) -> String:
	var parts: Array[String] = []
	for st: Array in steps:
		parts.append(" ".join(st.map(func(x: Variant) -> String: return str(x))))
	return " → ".join(parts)


static func _yn(v: Variant) -> String:
	return "是" if bool(v) else "否"
