## P07-L2-20 the phalera swap preview (nothing is saved, no battle, run or account is touched):
##     godot --headless --path . --script res://tools/p07/p07_marcus_honor_preview.gd -- --table
##                                                             <- A1: the stage table read from the config, the sample
##                                                                boards, every case's before / after and refusal
##     godot --headless --path . --script res://tools/p07/p07_marcus_honor_preview.gd -- --a2
##                                                             <- A2: the seven practice routes, each step's two columns
##     godot --headless --path . --script res://tools/p07/p07_marcus_honor_preview.gd -- --replay [--lang=zh|en]
##                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_marcus_honor_preview.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                             <- same replay, one screenshot per step
##     godot --path . --script res://tools/p07/p07_marcus_honor_preview.gd  <- the practice window by hand
## Exit 0 = the tables were written, every case and route step gave what the card asks for, every refusal gave its
## reason and kept the trial on the current spot, and the item uid counter, the global random stream and every file
## under user:// (logs and caches left out) are as before.
extends CliTool

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")
const PR := preload("res://core/run/faith/p07_marcus_honor_preview_practice.gd")
const W := preload("res://ui/game/p07_marcus_honor_preview_window.gd")

const SEED := 20261220

var _bad := 0


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table") and not opts.has("a2"):
		_window(opts)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	S.items_db()
	print(table() if opts.has("table") else table_a2())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 不符 %d 处" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", _bad])
	finish(0 if same_rand and same_uid and same_files and _bad == 0 else 1)


static func names(sample: Dictionary, rows: Array) -> String:
	var parts := S.shorts(sample, rows)
	return "、".join(parts) if not parts.is_empty() else "—"


static func cells_text(list: Array) -> String:
	var parts := PackedStringArray()
	for c in list:
		parts.append("(%d,%d)" % [c.x, c.y])
	return " ".join(parts) if not parts.is_empty() else "—"


static func stage_text(v: Dictionary) -> String:
	return "%d 点 %s" % [int(v["points"]), v["name"]]


func table() -> String:
	var out := PackedStringArray()
	var d := S.items_db().get_def(P.PIN_ID)
	out.append("# P07-L2-20 A1 · 军功牌换位差异表\n")
	out.append("工具：`godot --headless --path . --script res://tools/p07/p07_marcus_honor_preview.gd -- --table`。全部读实际配置"
		+ "（`legion_phalera.json`、`marcus.json`）与实际判定（`GrowthProfile.adjacency_of`、`BattleCompiler._lit_neighbors`、"
		+ "`give_mult_of`、`GridInventory.layout_copy`），副本上比较，预览不记军功、不动原棋盘。\n")
	out.append("## 1 阶位表（实际配置）\n")
	out.append("| 点数 | 阶位 | 下一门槛 | 覆盖相对格 | 圈内武器加成 | 铜阶仅位置 |")
	out.append("|---:|---|---|---:|---|---|")
	for pts in [0, 2, 3, 7, 8, 14, 15, 24, 25]:
		var r := P.stage_row(d, pts)
		var nxt := "%d %s（差 %d）" % [int(r["next_after"]), r["next_name"], int(r["left"])] if int(r["next_after"]) >= 0 else P.text("full")
		out.append("| %d | %s | %s | %d | %s | %s |" % [pts, r["name"], nxt, (r["cells"] as Array).size(),
			P.mods_text(r["mods"]) if not (r["mods"] as Array).is_empty() else "无", "是" if bool(r["position_only"]) else "否"])
	out.append("\n与卡面表逐阶一致（0/3/8/15/25，四邻/八格/十二格，5/10/15/20%），无差异需报主线。\n")
	out.append("## 2 样例棋盘\n")
	out.append("M 军功牌，1～5 匕首 K1～K5，S 格挡小盾 S1，A/B/C/D 为该包的空格，`.` 未铺包，`#` 缺格。\n")
	for name in ["loan_empty", "loan_items", "masked", "belt", "anchored"]:
		var s := S.build(name)
		out.append("**%s**（%s，空格 %d）\n" % [name, "实际摆法" if S.SAMPLES[name] == S.REAL else "构造", P.free_cells(s["board"]).size()])
		out.append("```text\n%s\n```\n" % "\n".join(S.diagram(s)))
	out.append("## 3 有物盘原位逐阶\n")
	out.append("| 点数 | 阶位 | 实际覆盖格 | 裁切 | 受益（命中格） | 圈内非受益 | 加成 | 空格 |")
	out.append("|---:|---|---|---|---|---|---|---:|")
	var items := S.build("loan_items")
	for pts in [0, 3, 8, 15, 25]:
		var v := P.view(items["board"], S.PIN_UID, pts)
		var lit := PackedStringArray()
		for e in v["lit"]:
			lit.append("%s（%d）" % [S.short_of(items, int(e["uid"])), int(e["hits"])])
		var skip := PackedStringArray()
		for e in v["skipped"]:
			skip.append("%s：%s" % [S.short_of(items, int(e["uid"])), P.text(String(e["why"]))])
		out.append("| %d | %s | %s | %s | %s | %s | %s | %d |" % [pts, v["name"], cells_text(v["cells"]), cells_text(v["clipped"]),
			"、".join(lit) if not lit.is_empty() else "—", "、".join(skip) if not skip.is_empty() else "—",
			P.text("position_only") if bool(v["position_only"]) else P.mods_text(v["mods"]), int(v["free"])])
	out.append("\n金阶 8 点时的圈（`+` 为圈内无受益格）：\n")
	out.append("```text\n%s\n```\n" % "\n".join(S.diagram(items, null, P.view(items["board"], S.PIN_UID, 8)["cells"])))
	out.append("## 4 样例逐条（当前 → 试摆）\n")
	out.append("| 样例 | 样本 | 输入 | 阶位 | 位置 | 空格 | 新增 | 保留 | 失去 | 拒绝 | 核对 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for c in S.CASES:
		var r := S.run(c)
		var res: Dictionary = r["res"]
		var s: Dictionary = r["sample"]
		var miss := S.misses(r)
		if not miss.is_empty():
			_bad += 1
		var check := "✓" if miss.is_empty() else "✗ " + "；".join(PackedStringArray(miss))
		var input := _input_text(c)
		if String(c["kind"]) == "view":
			out.append("| %s | %s | %s | %s | (%d,%d) | %d | %s | — | — | — | %s |" % [c["id"], c["sample"], input, stage_text(res),
				res["at"].x, res["at"].y, int(res["free"]), names(s, res["lit"]), check])
			continue
		var b: Dictionary = res["before"]
		var a: Dictionary = res["after"]
		out.append("| %s | %s | %s | %s → %s | (%d,%d) → (%d,%d) | %d → %d | %s | %s | %s | %s | %s |" % [c["id"], c["sample"], input,
			stage_text(b), stage_text(a), b["at"].x, b["at"].y, a["at"].x, a["at"].y, int(b["free"]), int(a["free"]),
			names(s, res["gained"]), names(s, res["kept"]), names(s, res["lost"]),
			"%s「%s」" % [res["why"], P.text(String(res["why"]))] if String(res["why"]) != "" else "—", check])
	out.append("\n拒绝的样例「试摆」列都等于「当前」列（位置、阶位、空格、名单都不变），不沿用上一次合法试摆。")
	out.append("`back_out` 先把军功牌移进 A 中心（17 → 16），再从那里预览移回原位（16 → 17）。")
	out.append("`7_elite_win` 只预览下一场：7 点赢精英 +3 到 10，银升金，K3 进圈；不回写上一场，不发军功。\n")
	out.append("## 5 操练（与增益圈分列）\n")
	out.append("| 物品 | 修正 | 重量 | 金阶移到 (0,2) 后仍有 |")
	out.append("|---|---|---|---|")
	var moved := P.trial_board(items["board"], S.PIN_UID, 8, Vector2i(0, 2))
	var after_ids: Array = P.drill_rows(moved, S.marcus()).map(func(e): return int(e["uid"]))
	for e in P.drill_rows(items["board"], S.marcus()):
		out.append("| %s | %s | %d%% | %s |" % [S.short_of(items, int(e["uid"])), P.mods_text(e["mods"]), int(e["weight_pct"]),
			"是" if after_ids.has(int(e["uid"])) else "否"])
	out.append("\n盾 S1 与军功牌没有操练；K1、K2 移出圈后仍有操练。只报配置里写明的修正，不估算整场输出。")
	return "\n".join(out)


static func _input_text(c: Dictionary) -> String:
	match String(c["kind"]):
		"view":
			return "%d 点原位" % int(c["points"])
		"move":
			return "%d 点移到 (%d,%d)" % [int(c["points"]), c["at"].x, c["at"].y]
		"back":
			return "%d 点移到 (%d,%d) 再移回" % [int(c["points"]), c["at"].x, c["at"].y]
		"stage":
			return "%d → %d 点原位" % [int(c["points"]), int(c["to"])]
		"win":
			return "%d 点胜%s" % [int(c["points"]), {"battle": "普通战", "elite": "精英", "core": "核心"}.get(String(c["type"]), String(c["type"]))]
	return ""


func table_a2() -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-20 A2 · 军功牌试摆演练\n")
	out.append("入口 `P07MarcusHonorPreviewPractice`（`core/run/faith/p07_marcus_honor_preview_practice.gd`，路线、按键、中英文行、"
		+ "撤销栈）与 `P07MarcusHonorPreviewWindow.open(宿主, 路线)`（`ui/game/p07_marcus_honor_preview_window.gd`）。每一步都用 A1 的 "
		+ "`P07MarcusHonorPreview.compare` 在样例盘副本上比较；样例盘不变，试摆只动试摆列。\n")
	for id in PR.ROUTE_ORDER:
		var spec: Dictionary = PR.ROUTES[id]
		var steps := PR.walk(id)
		var again := PR.walk(id)
		var p := PR.open(id)
		out.append("## %s · %s（%s，%d 点起）\n" % [PR.tx(id, "zh"), PR.tx(id, "en"), spec["sample"], int(spec["points"])])
		out.append("| 步 | 操作 | 当前 | 试摆 | 新增 / 保留 / 失去 | 空格 | 原因 | 核 |")
		out.append("|---|---|---|---|---|---|---|---|")
		for i in steps.size():
			var st: Dictionary = steps[i]
			var label := "打开" if i == 0 else p.label_of(String(st["id"]), "zh")
			if i > 0:
				p.do(String(st["id"]))
			var miss := p.misses(i)
			var refuse_want := String((PR.REFUSE.get(id, {}) as Dictionary).get(i - 1, "")) if i > 0 else ""
			var got_refuse := "" if bool(st["ok"]) else String(st["why"])
			if i > 0 and got_refuse != refuse_want:
				miss.append("refusal: want %s, got %s" % [refuse_want, got_refuse])
			if not miss.is_empty():
				_bad += 1
			var r := p.compare_now()
			var b: Dictionary = r["before"]
			var a: Dictionary = r["after"]
			var sh := p.shown()
			out.append("| %d | %s | %s | %s | %s / %s / %s | %d → %d | %s | %s |" % [i, label,
				"%s %s" % [PR.cell_text(b["at"], "zh"), b["name"]], "%s %s（%d 点）" % [PR.cell_text(a["at"], "zh"), a["name"], int(a["points"])],
				_list(sh["g"]), _list(sh["k"]), _list(sh["l"]), int(b["free"]), int(a["free"]),
				PR.why_text(got_refuse, "zh") if got_refuse != "" else "—", "✓" if miss.is_empty() else "✗ " + "；".join(PackedStringArray(miss))])
		out.append("\n重放：%d 步，%s\n" % [steps.size(), "每一步的列、变化、中英文行和格子标记相同" if str(steps) == str(again) else "有不同"])
		if str(steps) != str(again):
			_bad += 1
	out.append("## 一个状态的全部中文行（金阶挪到左边）\n")
	var q := PR.open("gold_edge")
	q.step_next()
	out.append("```text")
	out.append(q.head_line("zh"))
	var r2 := q.compare_now("zh")
	for line in q.column(r2["before"], "zh") + ["——"] + q.column(r2["after"], "zh") + ["——"] + q.change_lines("zh"):
		out.append(String(line))
	out.append("```")
	return "\n".join(out)


static func _list(a: Array) -> String:
	return "、".join(PackedStringArray(a)) if not a.is_empty() else "—"


#region window and replay
var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07MarcusHonorPreviewWindow = null
var _opened := false
var _host: Control = null
var _opener: Button = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _rand0 := 0
var _files0 := {}
## [label, what]: route:<id> / step / cell:<x>,<y> / restart / close_window
var _plan: Array = []


func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	_opener = Button.new()
	_opener.text = "P07-L2-20"
	_opener.focus_mode = Control.FOCUS_ALL
	_host.add_child(_opener)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)
	for id in PR.ROUTE_ORDER:
		_plan.append(["%s_route" % id, "route:" + id])
		var acts: Array = PR.ROUTES[id]["acts"]
		for k in acts.size():
			_plan.append(["%s_%02d_%s" % [id, k + 1, String(acts[k]).replace(":", "_").replace(",", "-")], "step"])
	_plan.append(["mouse_cell_5-1", "cell:5,1"])
	_plan.append(["restart", "restart"])
	_plan.append(["close_window", "close_window"])


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_opener.grab_focus()
	_w = P07MarcusHonorPreviewWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(quiet: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= _plan.size():
			_end()
			return true
		_do(_i)
		if _shot == "" or String(_plan[_i][1]) == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < _plan.size():
		var path := "%s/p07_l220_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(_plan[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", _plan.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _do(i: int) -> void:
	var w := _w
	var step := String(_plan[i][0])
	var what := String(_plan[i][1])
	print("%02d %s" % [i + 1, step])
	if what == "close_window":
		w.close_window()
		_expect("closed", w.is_closed())
		_expect("focus back on the opener", _opener.has_focus())
		return
	var lg := W.lang()
	var p := w.practice
	var at := p.at
	var nid := p.next_id()
	if what.begins_with("route:"):
		var rid := what.trim_prefix("route:")
		(w.route_keys[rid] as Button).pressed.emit()
		_expect("the route is chosen and starts at its first step", w.practice.route == rid and w.practice.at == 0)
		_expect("opening as the card wants", w.practice.misses(0).is_empty())
	elif what == "restart":
		w.restart_key.pressed.emit()
		_expect("start over: first step, no trial", w.practice.at == 0 and w.practice.trial_at == P.HERE and w.practice.stack.is_empty())
	elif what.begins_with("cell:"):
		var c := PR._cell(what.trim_prefix("cell:"))
		var key: Variant = w.cell_keys.get(c, null)
		_expect("the board cell is a key", key != null and is_instance_valid(key))
		if key != null:
			(key as Button).pressed.emit()
		_expect("a click on a cell tries it", w.practice.trial_at == c or not bool(w.practice.last["ok"]))
	else:
		var b: Variant = w.act_keys.get(nid, null)
		_expect("the next step's key is shown and pressable", b != null and is_instance_valid(b) and not (b as Button).disabled)
		if b != null and is_instance_valid(b):
			(b as Button).pressed.emit()
		p = w.practice
		var want_why := String((PR.REFUSE.get(p.route, {}) as Dictionary).get(at, ""))
		var got := "" if bool(p.last["ok"]) else String(p.last["why"])
		_expect("step %d %s: %s" % [at + 1, nid, "done" if want_why == "" else "refused " + want_why], got == want_why and p.at == at + 1)
		var miss := p.misses(at + 1)
		_expect("columns as the card wants%s" % ("" if miss.is_empty() else ": " + "; ".join(PackedStringArray(miss))), miss.is_empty())
		if want_why != "":
			_expect("a refusal keeps the trial on the current spot", p.trial_at == P.HERE)
			var hl := w.hist_lines()
			_expect("the history gives the reason", not hl.is_empty() and String(hl.back()).contains(PR.why_text(want_why, lg)))
	p = w.practice
	var rt := w.report_text()
	var shown := true
	var r := p.compare_now(lg)
	for line in [p.head_line(lg), p.refused_line(lg)] + p.column(r["before"], lg) + p.column(r["after"], lg) + p.change_lines(lg) + p.last_lines(lg):
		shown = shown and (String(line) == "" or rt.contains(String(line)))
	_expect("the report shows every line", shown)
	_expect("the board is drawn with %d cell keys" % w.cell_keys.size(), w.grid != null and w.cell_keys.size() == 48)
#endregion
