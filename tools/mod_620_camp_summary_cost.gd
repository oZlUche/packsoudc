## MOD-620 工具：营地 CampPiece → RestSummary 真实渲染这一路上的汇总、悬停与点下去的实扣 —— 真实游戏屏，自由模式种子 9 起点 1。
## 每个场景走到最近的休息点（普通难度是点 5），同一起点读汇总 / 悬停 / 本卡独立副本（Mod620Cost），再点一件造物比行动点、倒计时、体力和信号次数。
## 进阶取整、没有倒计时、暂停是构造情况（行动钟补点 / 章节副本 / 模块开关），单列。
## godot --headless --path . --script res://tools/mod_620_camp_summary_cost.gd -- --out <md>
## 截图（要真渲染）：xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_620_camp_summary_cost.gd -- --shots <目录>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const PREFIX := "mod620tool"
const SIZES := [Vector2i(1280, 720), Vector2i(1600, 900)]

## 场景：id → [说明, 难度, 体力（-1 = 上限减 1，-2 = 上限）, 构造, 点哪件]
const SCENES := {
	"fire": ["普通：体力差 1，点篝火", &"", -1, "", &"fire"],
	"tent": ["普通：体力差 1，点帐篷（原文写回 2）", &"", -1, "", &"tent"],
	"tent_low": ["普通：体力 0，点帐篷（回满 2）", &"", 0, "", &"tent"],
	"full": ["满体力：点篝火", &"", -2, "", &"fire"],
	"a7_fire": ["构造 · 进阶 7 取整：营地里累计行动点补到个位 9，点篝火", &"ascension_7", -1, "a7", &"fire"],
	"a7_tent": ["构造 · 进阶 7 取整：同上，点帐篷", &"ascension_7", -1, "a7", &"tent"],
	"a7_plain": ["进阶 7 不补点（个位不是 9），点篝火", &"ascension_7", -1, "", &"fire"],
	"nocd": ["构造 · 没有倒计时（章节副本步数上限 0），点篝火", &"", -1, "nocd", &"fire"],
	"pause": ["构造 · 倒计时模块暂停，点帐篷", &"", -1, "pause", &"tent"],
}
const FLOWS := ["used", "stale", "reopen", "reload", "reload_en", "live_en", "live_en_used", "reload_after"]
const FLOW_ABOUT := {
	"used": "点篝火后再看：两件都用过（同一份），汇总写原因、悬停写原因，再点帐篷",
	"stale": "点篝火前留住旧营地屏，点完在旧屏上再点帐篷、篝火；新屏上再点篝火（重复点）",
	"reopen": "收起背包原地重画：用前、用后各一次，比汇总、悬停、行数和汇总面板个数",
	"reload": "用前存档退出、读盘继续：比汇总、悬停，再点篝火比实扣",
	"reload_en": "用前设置语言改英文后读盘：比英文汇总、悬停和副本，再点帐篷",
	"live_en": "局内直接切英文（营地原地重画）再切回中文：比汇总、悬停",
	"live_en_used": "点篝火后局内切英文、再切回中文：造物行跟着换，歇完那一行（额外告示）还是不是旧语言",
	"reload_after": "点篝火后存档退出、读盘继续：停在哪一屏、行动点 / 体力有没有再变",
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


static func make_game(root_: Node) -> Callable:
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


## 开局走到休息点、按场景摆好
static func arrive(mk: Callable, diff: StringName, vit: int, construct: String) -> Mod620Run:
	var r := Mod620Run.open(mk, PREFIX, SEED, ENTRY, &"free_mode", diff)
	if r.run == null:
		return r
	var vm := r.run.vitality.maximum
	r.run.vitality.current = vm - 1 if vit == -1 else (vm if vit == -2 else vit)
	r.to_rest()
	if construct == "a7":
		r.pre_round(9)
	elif construct == "nocd":
		r.no_countdown()
	elif construct == "pause":
		r.pause_countdown()
	return r


## 一个场景：点之前的汇总 / 悬停 / 副本，点下去的实扣，对照
static func scene(mk: Callable, id: String) -> Dictionary:
	var sc: Array = SCENES[id]
	var r := arrive(mk, sc[1], int(sc[2]), String(sc[3]))
	var row := {"id": id, "about": sc[0], "notes": r.notes.duplicate(), "at": r.here(), "camp": r.camp() != null}
	if r.camp() == null:
		r.close()
		return row
	var p: StringName = sc[4]
	row["look"] = r.look_all()
	row["click"] = r.click(p)
	row["piece"] = String(p)
	row["notes"] = r.notes.duplicate()
	row["judge"] = judge(row["look"], p, row["click"])
	r.close()
	return row


## 对照：汇总行 = 悬停效果；原文写的扣时 / 回体力 vs 副本 vs 点下去
static func judge(look: Dictionary, p: StringName, c: Dictionary) -> Dictionary:
	var e: Dictionary = look[String(p)]
	var q: Dictionary = e["plan"]
	var cm: Dictionary = e["cmp"]
	var cd: Dictionary = q["cd"]
	var sum_lines: Array = String(look["summary"]["text"]).split("\n")
	var shown := String(e["state"]["effect"])
	var hv := String(e["hover"])
	var line_ok := false
	for s in sum_lines:
		if String(s).ends_with(" · " + shown):
			line_ok = true
	return {
		"summary_has_effect": line_ok,
		"hover_has_effect": hv.contains(shown),
		"plan_cd_vs_click": (int(cd["cost"]) if bool(cd["has"]) else 0) == int(c["d_left"]),
		"plan_vit_vs_click": int(q["vit"]["real"]) == int(c["d_vit"]),
		"label_cd_vs_click": int(cm["shown_cd"]) == int(c["d_left"]),
		"label_vit_vs_click": int(cm["shown_vit"]) == int(c["d_vit"]),
		"actions_vs_clock": int(q["actions"]) == int(c["d_clock"]),
		"heard_once": int(c["d_heard"]["rested"]) == 1 and int(c["d_heard"]["resolved"]) == 1 and int(c["d_heard"]["event_waited"]) == 1,
	}


## 流程类：同一局上前后比
static func flow_row(mk: Callable, id: String) -> Dictionary:
	var r := arrive(mk, &"", -1, "")
	var row := {"id": id, "about": FLOW_ABOUT[id], "camp": r.camp() != null}
	if r.camp() == null:
		r.close()
		return row
	var before := r.look_all()
	row["before"] = _brief(before)
	match id:
		"used":
			row["click_fire"] = _c(r.click(&"fire"))
			var after := r.look_all()
			row["after"] = _brief(after)
			row["fire_state"] = after["fire"]["state"]
			row["tent_state"] = after["tent"]["state"]
			row["tent_mine"] = after["tent"]["mine"]
			row["click_tent"] = _c(r.click(&"tent"))
		"stale":
			var old := r.camp()
			row["click_fire"] = _c(r.click(&"fire"))
			row["new_screen"] = r.camp() != old
			row["stale_tent"] = _c(r.click_stale(old, &"tent"))
			row["stale_fire"] = _c(r.click_stale(old, &"fire"))
			row["again_fire"] = _c(r.click(&"fire"))
		"reopen":
			r.reopen_bag()
			row["reopen_before"] = _brief(r.look_all())
			row["click_fire"] = _c(r.click(&"fire"))
			row["used"] = _brief(r.look_all())
			r.reopen_bag()
			row["reopen_after"] = _brief(r.look_all())
		"reload":
			r.reload()
			row["reloaded"] = _brief(r.look_all())
			row["screen"] = r.screen_name()
			row["click_fire"] = _c(r.click(&"fire"))
		"reload_en":
			r.reload("en")
			var en := r.look_all("en")
			row["reloaded"] = _brief(en)
			row["tent_mine"] = en["tent"]["mine"] if en.has("tent") else ""
			row["click_tent"] = _c(r.click(&"tent"))
			r.flow.settings.language = "zh"
			UiText.apply(r.flow.settings)
		"live_en":
			r.set_language("en")
			row["en"] = _brief(r.look_all("en"))
			r.set_language("zh")
			row["zh_back"] = _brief(r.look_all())
		"live_en_used":
			row["click_fire"] = _c(r.click(&"fire"))
			row["used"] = _brief(r.look_all())
			r.set_language("en")
			row["en"] = _brief(r.look_all("en"))
			r.set_language("zh")
			row["zh_back"] = _brief(r.look_all())
		"reload_after":
			row["click_fire"] = _c(r.click(&"fire"))
			var s0 := r.snap()
			r.reload()
			var s1 := r.snap()
			row["screen"] = r.screen_name()
			row["camp_after"] = r.camp() != null
			row["d_clock"] = int(s1["clock"]) - int(s0["clock"])
			row["d_vit"] = int(s1["vit"]) - int(s0["vit"])
			row["d_left"] = int(s0["left"]) - int(s1["left"])
	row["notes"] = r.notes.duplicate()
	r.close()
	return row


static func _brief(l: Dictionary) -> Dictionary:
	var out := {"summary": String(l["summary"].get("text", "")), "count": int(l["summary"].get("count", 0)), "lang": String(l["lang"])}
	for p in ["fire", "tent"]:
		if l.has(p):
			out[p + "_hover"] = String(l[p]["hover"])
			out[p + "_enabled"] = bool(l[p]["state"]["enabled"])
			out[p + "_mine"] = String(l[p]["mine"])
	return out


static func _c(c: Dictionary) -> Dictionary:
	return {"ok": c["ok"], "d_clock": c["d_clock"], "d_left": c["d_left"], "d_vit": c["d_vit"], "d_heard": c["d_heard"]}


func _go() -> void:
	if shots != "":
		await _shots()
		quit()
		return
	var mk := make_game(root)
	md.append("# MOD-620 营地汇总、悬停与实扣（真实游戏屏，自由模式种子 %d 起点 %d）" % [SEED, ENTRY])
	md.append("")
	md.append("「原文」= 汇总 / 造物效果按模板写的扣时、回体力；「副本」= 本卡独立副本（Mod620Cost）同一起点算的；「点下」= 真点下去行动钟、倒计时、体力的变化。")
	md.append("")
	md.append("| 场景 | 造物 | 汇总这一行 | 悬停 | 原文 扣 / 回 | 副本 扣 / 回 | 点下 行动 / 扣 / 回 | 信号 歇 / 结 / 等 | 本卡一行 |")
	md.append("|---|---|---|---|---|---|---|---|---|")
	var bad := 0
	for id in SCENES:
		var row := scene(mk, id)
		await process_frame
		if not bool(row["camp"]):
			md.append("| %s | — | 没到营地 %s | | | | | | |" % [id, str(row["notes"])])
			bad += 1
			continue
		var p := String(row["piece"])
		var e: Dictionary = row["look"][p]
		var q: Dictionary = e["plan"]
		var c: Dictionary = row["click"]
		var line := ""
		for s in String(row["look"]["summary"]["text"]).split("\n"):
			if String(s).begins_with(UiText.t("camp." + p)):
				line = s
		var qcd: Dictionary = q["cd"]
		md.append("| %s | %s | %s | %s | %d / %d | %s / %d | %d / %d / %d | %d / %d / %d | %s |" % [id, p, line, String(e["hover"]).replace("\n", " / "),
			int(e["cmp"]["shown_cd"]), int(e["cmp"]["shown_vit"]),
			("暂停 0" if bool(qcd["paused"]) else str(qcd["cost"])) if bool(qcd["has"]) else "无", int(q["vit"]["real"]),
			int(c["d_clock"]), int(c["d_left"]), int(c["d_vit"]),
			int(c["d_heard"]["rested"]), int(c["d_heard"]["resolved"]), int(c["d_heard"]["event_waited"]), String(e["mine"])])
	md.append("")
	md.append("## 对照")
	md.append("")
	md.append("| 场景 | 说明 | 汇总=悬停效果 | 副本扣=点下 | 副本回=点下 | 原文扣=点下 | 原文回=点下 | 行动=行动钟 | 信号各一次 | 布置 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|")
	for id in SCENES:
		var row := scene(mk, id)
		await process_frame
		if not row.has("judge"):
			continue
		var j: Dictionary = row["judge"]
		md.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [id, row["about"], _yn(j["summary_has_effect"] and j["hover_has_effect"]), _yn(j["plan_cd_vs_click"]),
			_yn(j["plan_vit_vs_click"]), _yn(j["label_cd_vs_click"]), _yn(j["label_vit_vs_click"]), _yn(j["actions_vs_clock"]), _yn(j["heard_once"]), "；".join(row["notes"])])
	md.append("")
	md.append("## 同一局前后")
	md.append("")
	for id in FLOWS:
		var row := flow_row(mk, id)
		await process_frame
		md.append("### %s：%s" % [id, row["about"]])
		md.append("")
		md.append("```")
		for k in row:
			if k in ["id", "about"]:
				continue
			md.append("%s: %s" % [k, JSON.stringify(row[k])])
		md.append("```")
		md.append("")
	md.append("宿主读点：")
	for hp in Mod620Run.HOST_POINTS:
		md.append("- %s：%s" % [hp["at"], hp["use"]])
	Support.cleanup(PREFIX)
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	print("MOD620 bad %d" % bad)
	quit()


static func _yn(b: bool) -> String:
	return "是" if b else "否"


## 截图：每个情况 × 两档窗口 × 中英，先截原样，再把本卡一行放到真汇总控件上截一张；另记汇总面板的行数、可滚多少
const SHOT_CASES := [
	["a7", "进阶取整", &"ascension_7", -1, "a7", false],
	["nocd", "没有倒计时", &"", -1, "nocd", false],
	["pause", "暂停", &"", -1, "pause", false],
	["used", "已用份额", &"", -1, "", true],
	["full", "满体力", &"", -2, "", false],
]


func _shots() -> void:
	DirAccess.make_dir_recursive_absolute(shots)
	var mk := make_game(root)
	var lines: Array[String] = ["# MOD-620 截图", "", "| 情况 | 窗口 | 语言 | 原文汇总 | 本卡 | 原文行数 | 面板高 | 可滚 |", "|---|---|---|---|---|---|---|---|"]
	for sz: Vector2i in SIZES:
		for sc: Array in SHOT_CASES:
			var r := arrive(mk, sc[2], int(sc[3]), String(sc[4]))
			if r.camp() == null:
				lines.append("| %s | %dx%d | — | 没到营地 | | | | |" % [sc[1], sz.x, sz.y])
				r.close()
				continue
			if r.flow.settings == null:
				r.flow.settings = GameSettings.new()
			r.flow.settings.resolution = sz
			r.flow.settings.window_mode = WindowSetup.WINDOWED
			WindowSetup.apply(r.flow.settings, root)
			if bool(sc[5]):
				r.click(&"fire")
			await _frames(6)
			for lang in ["zh", "en"]:
				r.set_language(lang)
				await _frames(6)
				var l := r.look_all(lang)
				var s := r.summary()
				var base := "%s/%s_%dx%d_%s" % [shots, sc[0], sz.x, sz.y, lang]
				root.get_texture().get_image().save_png(base + "_orig.png")
				var mine: Array = []
				for p in ["fire", "tent"]:
					if l.has(p):
						mine.append(String(l[p]["mine"]))
				r.show_copy(mine)
				await _frames(4)
				var s2 := r.summary()
				root.get_texture().get_image().save_png(base + "_copy.png")
				lines.append("| %s | %dx%d | %s | %s | %s | %d → %d | %d | %d → %d |" % [sc[1], sz.x, sz.y, lang, String(s["text"]).replace("\n", " / "), " / ".join(mine),
					int(s["lines"]), int(s2["lines"]), int(s["panel_h"]), int(s["scroll_max"]), int(s2["scroll_max"])])
			r.set_language("zh")
			r.close()
			await _frames(2)
	Support.cleanup(PREFIX)
	var fa := FileAccess.open(shots + "/shots.md", FileAccess.WRITE)
	fa.store_string("\n".join(lines) + "\n")
	fa.close()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
