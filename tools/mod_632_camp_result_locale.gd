## MOD-632 工具：营地休息 / 祷告结果从结算到冒字、顶部汇总与重绘 —— 真实游戏屏，自由模式种子 9、起点 1，信仰选自然，走到最近的休息点。
## 四种结果（体力未满、截断、满值、祷告经验）× 五条路（先用后换语、先换语后用、主菜单切语往返、收包重绘、离开再入），
## 每一步记画面（冒字、浮字、汇总）、数据（体力、行动钟、经验、交接、份额）与信号次数，副本（Mod632Result）按消息键 + 当次参数重绘对照。
## godot --headless --path . --script res://tools/mod_632_camp_result_locale.gd -- --out <md>
## 截图（要真渲染）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_632_camp_result_locale.gd -- --shots <目录>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const PREFIX := "mod632tool"

## 结果：id → [说明, 用哪份]
const CASES := {
	"partial": ["体力未满：体力摆到 0，点帐篷（回完还没满）", &"tent"],
	"clip": ["截断：体力摆到上限减 1，点帐篷（写的回数大于 1）", &"tent"],
	"full": ["满值：体力满，点篝火（实回 0）", &"fire"],
	"pray": ["祷告经验：按真实选项祷告", &"pray"],
}
const FLOWS := ["use_live", "live_use", "use_menu", "bag", "reenter"]
const FLOW_ABOUT := {
	"use_live": "先用后换语：中文用 → 局内直切英文 → 切回中文（构造：游戏只在主菜单切）",
	"live_use": "先换语后用：局内直切英文 → 用 → 切回中文",
	"use_menu": "中英往返（主菜单）：中文用 → 存档退出、主菜单切英文、继续 → 再切回中文",
	"bag": "收包重绘：用 → 收包原地重画 → 构造体力 −3 后再收包重画 → 同一结果再交一次副本",
	"reenter": "离开再入：用 → 点路标回地图、走到邻点再走回 → 局内直切英文",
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


#region 场景（测试与工具共用）
## 开局走到休息点、按结果摆好体力（语言先回中文）
static func arrive(mk: Callable, case: String) -> Mod632Run:
	var r := Mod632Run.open(mk, PREFIX, SEED, ENTRY)
	if r.run == null:
		return r
	r.flow.settings.language = "zh"
	UiText.apply(r.flow.settings)
	r.to_rest()
	var vm := r.run.vitality.maximum
	match case:
		"partial":
			r.set_vit(0, "体力未满")
		"clip":
			r.set_vit(vm - 1, "截断")
		"full":
			r.set_vit(vm, "满值")
		"pray":
			r.set_vit(vm - 1, "祷告")
	r.reopen_bag()     # 体力改了，营地按真实路径重画一次（造物条件 / 汇总跟上）
	return r


static func run_flow(mk: Callable, case: String, flow_id: String) -> Mod632Run:
	var r := arrive(mk, case)
	if r.camp() == null:
		return r
	var p: StringName = CASES[case][1]
	r.observe("arrive", "到休息点")
	match flow_id:
		"use_live":
			r.use(p)
			r.observe("used", "中文用 %s" % p)
			r.live_lang("en")
			r.observe("live_en", "局内直切英文")
			r.live_lang("zh")
			r.observe("live_zh", "切回中文")
		"live_use":
			r.live_lang("en")
			r.observe("live_en", "局内直切英文")
			r.use(p)
			r.observe("used", "英文用 %s" % p)
			r.live_lang("zh")
			r.observe("live_zh", "切回中文")
		"use_menu":
			r.use(p)
			r.observe("used", "中文用 %s" % p)
			r.menu_lang("en")
			r.observe("menu_en", "主菜单切英文后继续")
			r.menu_lang("zh")
			r.observe("menu_zh", "主菜单切回中文后继续")
		"bag":
			var u := r.use(p)
			r.observe("used", "用 %s" % p)
			r.reopen_bag()
			r.observe("bag", "收包原地重画")
			r.run.vitality.current = maxi(0, r.run.vitality.current - 3)
			r.adjust.append("构造：体力 −3、最低 0（看历史数值会不会跟着当前体力漂）")
			r.reopen_bag()
			r.observe("bag_drift", "体力 −3 后收包重画")
			r.resend(u["rec"])
			r.observe("resend", "同一结果再交一次副本")
		"reenter":
			r.use(p)
			r.observe("used", "用 %s" % p)
			r.leave_and_back()
			r.observe("reenter", "点路标回地图、走到邻点再走回")
			r.live_lang("en")
			r.observe("reenter_en", "再入后局内直切英文")
			r.live_lang("zh")
	r.flow.settings.language = "zh"
	UiText.apply(r.flow.settings)
	return r


## 一条路的判读：副本每步都是当前语言、数值等于用的那一刻；非使用的步不再扣时、不再回体力、不再发信号；汇总只一块
static func judge(r: Mod632Run) -> Dictionary:
	var rec_first := {}
	var copy_ok := true
	var no_repeat := true
	var one_panel := true
	var one_notice := true
	var host_verdicts: Array[String] = []
	for row: Dictionary in r.rows:
		var rec: Dictionary = row["rec"]
		if not rec.is_empty():
			if rec_first.is_empty():
				rec_first = rec
			if JSON.stringify(rec["args"]) != JSON.stringify(rec_first["args"]):
				copy_ok = false
			var lang := String(row["snap"]["lang"])
			if String(row["cmp"]["mine"]) != Mod632Result.render(rec_first, lang):
				copy_ok = false
		if not String(row["tag"]).begins_with("used") and row["tag"] != "arrive":
			var dh: Dictionary = row["d_heard"]
			# 再入那一步本身要走路：行动钟和途中点的结算是走路的，不算这份结果；回体力 / 升级仍不许
			var walk: bool = row["tag"] == "reenter"
			if (not walk and (int(row["d_clock"]) != 0 or int(dh.get("resolved", 0)) != 0)) or int(dh.get("rested", 0)) != 0 or int(dh.get("level", 0)) != 0:
				no_repeat = false
			if bool(row["floating"]):
				one_notice = false
			if row["tag"] != "bag_drift" and int(row["d_vit"]) != 0:
				no_repeat = false
		if int(row["summary_count"]) > 1:
			one_panel = false
		host_verdicts.append("%s:%s" % [row["tag"], row["cmp"]["verdict"]])
	return {"copy_ok": copy_ok and not rec_first.is_empty(), "no_repeat": no_repeat, "one_panel": one_panel, "one_notice": one_notice, "copies": r.copy.order.size(), "dup": r.copy.dup.size(),
		"host": host_verdicts, "rec": rec_first}
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-632 营地使用结果在切语与重绘后的数值和文字")
	md.append("")
	md.append("真实游戏屏：自由模式种子 %d、起点 %d，信仰自然，走到最近的休息点。宿主那一行 = 营地屏 `rest_note()`（_note_text，冒字和汇总共用的成品文字）；副本 = `Mod632Result.render(记录, 当前语言)`。" % [SEED, ENTRY])
	md.append("")
	md.append("判读：`same` 宿主与副本一致；`old_lang` 宿主还是另一种语言；`host_lost` 宿主没这一行了（副本还有）；`drift` 宿主文字和副本对不上；`no_record` 还没用。")
	md.append("")
	var summary_rows: Array[String] = ["| 结果 | 路 | 副本 | 无重复消耗 | 浮字只一次 | 汇总一块 | 记录（情况 参数 写的回数） | 宿主每步 |", "|---|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	for case: String in CASES:
		for fid: String in FLOWS:
			var r := run_flow(mk, case, fid)
			var j := judge(r) if r.camp() != null or not r.rows.is_empty() else {}
			if j.is_empty():
				summary_rows.append("| %s | %s | 没到营地 | | | | | |" % [case, fid])
				r.close()
				continue
			var rec: Dictionary = j["rec"]
			summary_rows.append("| %s | %s | %s | %s | %s | %s | %s %s %d | %s |" % [case, fid, "OK" if j["copy_ok"] else "FAIL", "OK" if j["no_repeat"] else "FAIL", "OK" if j["one_notice"] else "FAIL",
				"OK" if j["one_panel"] else "FAIL", String(rec.get("case", "")), JSON.stringify(rec.get("args", [])), int(rec.get("asked", -1)), " ".join(j["host"])])
			detail.append("### %s · %s" % [case, fid])
			detail.append("")
			detail.append("%s；%s。布置：%s" % [CASES[case][0], FLOW_ABOUT[fid], "；".join(r.adjust)])
			detail.append("")
			detail.append("| 步 | 语言 | 屏 | 宿主那一行 | 浮字 | 在汇总里 | 副本 | 判读 | 体力 | 体力变化 | 行动变化 | 经验 | 祷告次 | 信号变化（休息/结算/升级） | 汇总块 |")
			detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
			for row: Dictionary in r.rows:
				var s: Dictionary = row["snap"]
				var dh: Dictionary = row["d_heard"]
				detail.append("| %s | %s | %s | %s | %s | %s | %s | %s | %d/%d | %d | %d | %.1f | %d | %d/%d/%d | %d |" % [row["action"], s["lang"], s["screen"], _cell(row["host"]), "有" if row["floating"] else "无",
					"是" if row["in_summary"] else "否", _cell(row["cmp"]["mine"]), row["cmp"]["verdict"], int(s["vit"]), int(s["vmax"]), int(row["d_vit"]), int(row["d_clock"]), float(s["xp"]), int(s["prayers"]),
					int(dh.get("rested", 0)), int(dh.get("resolved", 0)), int(dh.get("level", 0)), int(row["summary_count"])])
			detail.append("")
			r.close()
			await _frames(2)
	md.append("## 总表")
	md.append("")
	md.append_array(summary_rows)
	md.append("")
	md.append("## 逐步")
	md.append("")
	md.append_array(detail)
	md.append("## 隔离重放")
	md.append("")
	var a := run_flow(mk, "partial", "use_live")
	var ja := judge(a)
	var ta := JSON.stringify(a.rows.map(func(x): return [x["host"], x["cmp"]["mine"], x["snap"]["vit"], x["snap"]["clock"]]))
	a.close()
	await _frames(2)
	var b := run_flow(mk, "partial", "use_live")
	var tb := JSON.stringify(b.rows.map(func(x): return [x["host"], x["cmp"]["mine"], x["snap"]["vit"], x["snap"]["clock"]]))
	b.close()
	md.append("体力未满 · 先用后换语两轮：%s（副本 %s）" % ["same" if ta == tb else "differ", "OK" if ja["copy_ok"] else "FAIL"])
	md.append("")
	Support.cleanup(PREFIX)
	if shots != "":
		await _shots(mk)
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	else:
		print(text)
	quit(0)


static func _cell(s: Variant) -> String:
	var t := String(s).replace("|", "/").replace("\n", " / ")
	return t if t != "" else "—"


## 截图：每种结果走「先用后换语」和「收包 / 再入」，每步截宿主原样，再把副本那一行换上去截一张
func _shots(mk: Callable) -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	var lines: Array[String] = ["# MOD-632 截图（1600x900）", "", "| 图 | 步 | 语言 | 宿主那一行 | 副本 |", "|---|---|---|---|---|"]
	for case: String in CASES:
		for fid: String in ["use_live", "reenter"]:
			var r := arrive(mk, case)
			if r.camp() == null:
				r.close()
				continue
			var p: StringName = CASES[case][1]
			var steps := [["used", func(): r.use(p)], ["live_en", func(): r.live_lang("en")], ["live_zh", func(): r.live_lang("zh")]] if fid == "use_live" \
				else [["used", func(): r.use(p)], ["reenter", func(): r.leave_and_back()], ["reenter_en", func(): r.live_lang("en")]]
			for st: Array in steps:
				(st[1] as Callable).call()
				await _frames(6)
				var row := r.observe(String(st[0]))
				var base := "%s/%s_%s_%s" % [shots, case, fid, st[0]]
				root.get_texture().get_image().save_png(base + "_orig.png")
				r.show_copy()
				await _frames(4)
				root.get_texture().get_image().save_png(base + "_copy.png")
				lines.append("| %s | %s | %s | %s | %s |" % [base.get_file(), st[0], UiText.lang, _cell(row["host"]), _cell(row["cmp"]["mine"])])
			r.flow.settings.language = "zh"
			UiText.apply(r.flow.settings)
			r.close()
			await _frames(2)
	Support.cleanup(PREFIX)
	var fa := FileAccess.open(shots + "/shots.md", FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
