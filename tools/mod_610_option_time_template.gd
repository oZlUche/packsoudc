## MOD-610 工具：营地物件与事件选项的完整耗时短语占位符 {pass_time_phrase}（独立副本）——旧模板照旧、草稿模板换写法，与宿主原文、实际按下对照。真实游戏屏。
## 表：godot --headless --path . --script res://tools/mod_610_option_time_template.gd -- --out <文件>
## 截图（要真渲染，不能 headless）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --script res://tools/mod_610_option_time_template.gd -- --shots <目录>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const A9 := &"ascension_9"
## 截图的窗口：常规与较窄
## 设置里的真实分辨率档：1600×900（16:9）与最窄的 1280×800（16:10，设计宽 1600 不再展宽）
const SIZES := [Vector2i(1600, 900), Vector2i(1280, 800)]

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


static func make_game(r: Window) -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		return game


## [[标题, 造法]…]
static func scenarios() -> Array:
	return [
		["休息营地 · 普通（篝火、触发后重画、灰帐篷、路标取消）", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, &"")],
		["休息营地 · 进阶九（篝火、触发后重画、灰帐篷、路标取消）", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, A9)],
		["帐篷 · 进阶九 · 取整前（布置起点）", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, A9, 0)],
		["帐篷 · 进阶九 · 取整多扣（布置起点）", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, A9, 1)],
		["序章休息点（自然无倒计时）", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, &"", -1, &"prologue")],
		["搜索点 · 进阶九（条件后果：开搜索）", func(mk: Callable) -> Mod610Run: return Mod610Run.search(mk, A9)],
		["担架 · 进阶九 · 耗时项", func(mk: Callable) -> Mod610Run: return Mod610Run.event(mk, A9, &"event_field_stretcher", "wait", 30)],
		["担架 · 进阶九 · 体力满（禁用原因）", func(mk: Callable) -> Mod610Run: return Mod610Run.event(mk, A9, &"event_field_stretcher", "grey")],
		["上油机关 · 进阶九 · 不碰机关（取消）", func(mk: Callable) -> Mod610Run: return Mod610Run.event(mk, A9, &"event_clock_oiler", "free")],
		["补给包 · 普通 · 耗时项", func(mk: Callable) -> Mod610Run: return Mod610Run.event(mk, &"", &"event_supply_bundle", "wait")],
		["帐篷两个无条件原地耗时 2 + 3（构造）", func(mk: Callable) -> Mod610Run: return Mod610Run.double_wait(mk, A9)],
		["倒计时暂停（构造，模块暂停）", func(mk: Callable) -> Mod610Run: return Mod610Run.no_countdown(mk)],
	]


## 截图的场景：[文件名, 标题, 造法, 截哪个]（piece:tent = 悬停帐篷；buttons = 事件按钮整屏）
static func shot_scenes() -> Array:
	return [
		["camp_round", "营地 · 进阶九 · 取整多扣 · 悬停帐篷", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, A9, 1), "piece:tent"],
		["camp_prologue", "序章营地 · 无倒计时 · 悬停篝火", func(mk: Callable) -> Mod610Run: return Mod610Run.camp(mk, &"", -1, &"prologue"), "piece:fire"],
		["camp_paused", "营地 · 倒计时暂停 · 悬停帐篷", func(mk: Callable) -> Mod610Run: return Mod610Run.no_countdown(mk), "piece:tent"],
		["camp_double", "营地 · 两个耗时 2 + 3 · 悬停帐篷", func(mk: Callable) -> Mod610Run: return Mod610Run.double_wait(mk, A9), "piece:tent"],
		["event_grey", "担架 · 体力满 · 按钮与禁用原因", func(mk: Callable) -> Mod610Run: return Mod610Run.event(mk, A9, &"event_field_stretcher", "grey"), "buttons"],
		["event_bundle", "补给包 · 按钮", func(mk: Callable) -> Mod610Run: return Mod610Run.event(mk, &"", &"event_supply_bundle", "wait"), "buttons"],
	]


func _go() -> void:
	if shots != "":
		await _shots()
		quit(0)
		return
	var mk := make_game(root)
	w("# MOD-610 耗时说明在真实选项模板中的替换和排版")
	w()
	w("真实游戏屏：自由模式（序章另列）、种子 7、关猎手、体力 9999。")
	w("- 「原文」= 宿主同一条路渲染的选项字。")
	w("- 「旧模板」= 原模板 + 上下文副本（多放一个 {pass_time_phrase}，旧键不动）：应与原文逐字相同。")
	w("- 「新写法」= 草稿模板（按标点分句，含 {pass_time_actions} 的那一句整句换成 {pass_time_phrase}）+ 同一上下文副本。短语 = 耗时（基础行动）· 倒计时（同一起点实扣）；暂停 / 无倒计时只写耗时。")
	w("- 「之后另算」= 条件后果，单列、不进短语。宽度：营地 = 悬停窗正文宽与字号折行；事件 = 选项按钮一行缩字号（最小 14），再放不下就裁。")
	for sc: Array in scenarios():
		var r: Mod610Run = (sc[1] as Callable).call(mk)
		_block(String(sc[0]), r)
		r.close()
		await process_frame
	_catalog(mk)
	await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func w(s: String = "") -> void:
	md.append(s)


## 全部带原地耗时的正式选项模板：草稿换了没、换掉哪一句、换后中英
func _catalog(mk: Callable) -> void:
	var r := Mod610Run.open(mk, "m610_catalog", &"")
	w()
	w("## 全部带原地耗时的选项模板（草稿换写法，只读）")
	w()
	w("| 事件 | 第几项 | 耗时 | 原模板（中） | 草稿（中） | 草稿（英） | 换了 | 句里另有占位符 |")
	w("|---|---|---|---|---|---|---|---|")
	var ids: Array = r.run.events.event_defs.keys()
	ids.sort()
	var n := 0
	var changed := 0
	for id in ids:
		var def: EventDef = r.run.events.event_defs[id]
		for i in def.options.size():
			var opt := def.options[i] as EventOption
			var p := Mod610Phrase.parts(opt)
			if int(p["base"]) <= 0:
				continue
			var dz := Mod610Phrase.draft(opt.label_for("zh"))
			var de := Mod610Phrase.draft(opt.label_for("en"))
			n += 1
			if bool(dz["changed"]) and bool(de["changed"]):
				changed += 1
			w("| %s | %d | %d | %s | %s | %s | %s | %s |" % [id, i, int(p["base"]), _c(opt.label_for("zh")), _c(dz["template"]), _c(de["template"]),
				_yn(bool(dz["changed"]) and bool(de["changed"])), _yn(bool(dz["other"]) or bool(de["other"]))])
	w()
	w("- 合计 %d 项带原地耗时，中英都换上的 %d 项" % [n, changed])
	r.close()


func _block(title: String, r: Mod610Run) -> void:
	w()
	w("## " + title)
	w()
	for n in r.notes:
		w("- " + n)
	for lk: Dictionary in r.looks:
		_look(lk)
	var hv := 0
	var hv_ok := 0
	for c: Dictionary in r.checks:
		match String(c["kind"]):
			"hover":
				hv += 1
				if bool(c["still"]) and bool(c["same_text"]):
					hv_ok += 1
			"lang":
				w("- 按设置切语言（%s）：英文重画后屏上字 = 英文原文 %s（%d 项）；切回中文 = 中文原文 %s（%d 项）；不扣时 %s" % [c["stage"], _yn(bool(c["en_is_orig"])), int(c["en_rows"]),
					_yn(bool(c["zh_is_orig"])), int(c["zh_rows"]), _yn(bool(c["still"]))])
			"reopen":
				w("- 原地重开（%s）：说明不变 %s；不扣时 %s" % [c["stage"], _yn(bool(c["same"])), _yn(bool(c["still"]))])
	if hv > 0:
		w("- 悬停（每项 3 次）：%d / %d 项字不变且不扣时" % [hv_ok, hv])
	for op: Dictionary in r.ops:
		_op(op)


func _look(lk: Dictionary) -> void:
	var sn: Dictionary = lk["snap"]
	w()
	w("### %s（累计行动 %d，倒计时已扣 %s）" % [lk["stage"], int(sn["clock"]), str(sn["spent"]) if int(sn["spent"]) >= 0 else "无倒计时"])
	w()
	w("| 选项 | 能选 | 原文（中） | 旧模板 = 原文 | 新写法（中） | 新写法（英） | 毛病 | 宽度（新写法中 / 英） |")
	w("|---|---|---|---|---|---|---|---|")
	for d: Dictionary in lk["rows"]:
		var bad: Array = (d["defects_zh"] as Array) + (d["defects_en"] as Array)
		w("| %s | %s | %s | %s | %s | %s | %s | %s / %s |" % [d["key"], "是" if bool(d["enabled"]) else "否：" + String(d["why"]), _c(d["orig_zh"]),
			_yn(bool(d["old_same_zh"]) and bool(d["old_same_en"])), _c(d["copy_zh"]), _c(d["copy_en"]), ", ".join(bad) if not bad.is_empty() else "无",
			_fit(d["fit_copy_zh"]), _fit(d["fit_copy_en"])])
	for h: Dictionary in lk["hidden"]:
		w("- 未出按钮：第 %d 项「%s」（耗时 %d；%s）" % [int(h["i"]), String(h["label"]), int(h["base"]), String(h["why"]) if String(h["why"]) != "" else "同一件造物上另一个选项"])
	for d: Dictionary in lk["rows"]:
		if bool(d["conditional"]):
			w("- 条件后果（单列）：%s「%s」→ %s / %s" % [d["key"], d["visible"], d["line_zh"], d["line_en"]])


func _op(op: Dictionary) -> void:
	var row: Dictionary = op["row"]
	var c: Dictionary = row["cost"]
	var dd: Dictionary = op["diff"]
	var j: Dictionary = op["judge"]
	w()
	w("- **按下 %s**（%s）：新写法「%s」/「%s」；同一起点 spent_at %s，预览 %s（一致 %s）；重复读一致 %s" % [op["name"], op["tag"], row["copy_zh"], row["copy_en"],
		_cd(int(c["countdown"])), _cd(int(c["preview_cd"])), _yn(bool(c["agree"])), _yn(bool(op["repeat_same"]))])
	w("  - 实际 行动 %+d、%s、体力 %+d、事件结算 %+d、营地已用份 %+d；宿主接了 %s" % [int(dd["clock"]), _cd(int(dd["countdown"])), int(dd["vit"]), int(dd["resolved"]), int(dd["rest_used"]),
		_yn(bool(op["took"]))])
	if bool(j["refused"]):
		w("  - 禁用：点了宿主不接，什么都没动 %s" % _yn(bool(j["actions_ok"])))
		return
	w("  - 行动 = 基础耗时 %s；倒计时 = spent_at %s；预览 = 实际 %s；新写法的数 = 实际 中 %s / 英 %s；原文的数 = 实际 中 %s / 英 %s" % [_yn(bool(j["actions_ok"])), _yn(bool(j["countdown_ok"])),
		_yn(bool(j["preview_ok"])), _yn(bool(j["copy_ok_zh"])), _yn(bool(j["copy_ok_en"])), _yn(bool(j["orig_ok_zh"])), _yn(bool(j["orig_ok_en"]))])


## 截图：每个场景 × 两种窗口 × 中英（按设置切），先截原样，再把新写法放到真控件上截一张
func _shots() -> void:
	Mod610Run.no_take = true
	DirAccess.make_dir_recursive_absolute(shots)
	var mk := make_game(root)
	var lines: Array[String] = ["# MOD-610 截图", ""]
	for sz: Vector2i in SIZES:
		for sc: Array in shot_scenes():
			var r: Mod610Run = (sc[2] as Callable).call(mk)
			if r.flow.settings == null:
				r.flow.settings = GameSettings.new()
			r.flow.settings.resolution = sz     # 走设置的分辨率档，与设置屏同一入口
			r.flow.settings.window_mode = WindowSetup.WINDOWED
			WindowSetup.apply(r.flow.settings, root)
			await _frames(6)
			for lang in ["zh", "en"]:
				r.set_language(lang)
				await _frames(4)
				var rows := r.visible_options()
				var target := String(sc[3])
				var picked: Array[Dictionary] = []
				for o in rows:
					if target == "buttons" and String(o["key"]).begins_with("button:"):
						picked.append(o)
					elif String(o["key"]) == target:
						picked.append(o)
				var copies: Array[String] = []
				for o in picked:
					if target != "buttons":
						r.show_copy(o, String(o["text"]))     # 先悬停原样
				await _frames(3)
				var base := "%s/%s_%dx%d_%s" % [shots, sc[0], sz.x, sz.y, lang]
				root.get_texture().get_image().save_png(base + "_orig.png")
				for o in picked:
					var d := r.describe(o)
					copies.append(String(d["copy_" + lang]))
					r.show_copy(o, String(d["copy_" + lang]))
				await _frames(3)
				root.get_texture().get_image().save_png(base + "_copy.png")
				lines.append("- %s · %dx%d · %s：%s" % [sc[1], sz.x, sz.y, lang, " / ".join(copies)])
				r.reopen()
			r.set_language("zh")
			r.close()
			await _frames(2)
	var fa := FileAccess.open(shots + "/shots.md", FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


static func _fit(f: Dictionary) -> String:
	if f.is_empty():
		return "—"
	match String(f["kind"]):
		"tip": return "%d 行（宽 %d，%d 号）" % [int(f["lines"]), int(f["width"]), int(f["px"])]
		"button": return "一行 %d 号（字宽 %d / 可用 %d）%s" % [int(f["px"]), int(f["w"]), int(f["width"]), "，裁" if bool(f["clipped"]) else ""]
	return "%d 号" % int(f["px"])


static func _c(s: Variant) -> String:
	return String(s).replace("|", "/").replace("\n", " / ") if String(s) != "" else "—"


static func _cd(n: int) -> String:
	return "倒计时 −%d" % n if n >= 0 else "无倒计时"


static func _yn(b: bool) -> String:
	return "是" if b else "否"
