## MOD-626 工具：连走按真实行动时钟逐步推进侵蚀带 —— 真实游戏屏，自由模式、进阶九、种子 7、出生点 1（链 1 → 9 → 16 → 26，侵蚀带 0 / 1 / 2 / 3，最终档 4）。
## 每个场景：布置（单列在 adjust）→ 地图屏真实悬停（中英 ×2）与本卡逐步表 → 点击连走，逐步记推进、深度、侵蚀命中、体力与金币；
## 同一场景在另一局里不预览直接走，对照走后的状态。
## godot --headless --path . --script res://tools/mod_626_walk_erosion_tick.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"

const SCENES := ["tick_before", "tick_same", "tick_after", "shallow_deep", "final", "vit_first", "cd_first", "exhausted"]
const ABOUT := {
	"tick_before": "推进前一拍：1 → 9 → 16 → 26，侵蚀档 2，推进点 = 第 1 步落脚那一拍 −1（已过点，第 1 步扣行动时推进，结算在后）",
	"tick_same": "推进同拍：同一条路，推进点 = 第 1 步落脚那一拍",
	"tick_after": "推进后一拍：同一条路，推进点 = 第 1 步落脚那一拍 +1（第 2 步才推进）",
	"shallow_deep": "浅转深：先走到 26（侵蚀未开始），再 26 → 16 → 9 → 1，侵蚀档 2，第 1 步同拍推进（深度 1 / 2 / 3）",
	"final": "最终档：1 → 9 → 16 → 26，侵蚀档 3，第 1 步同拍推进到最终档 4；临时打开「仅终局」扣金币",
	"vit_first": "体力先到：先走到 26，再 26 → 16 → 9 → 1，侵蚀档 2，第 1 步同拍推进，体力摆到逐步第 2 步扣光",
	"cd_first": "倒计时先到：先走到 26，再 26 → 16 → 9 → 1，侵蚀档 2，第 1 步同拍推进，行动时钟拨到第 2 步倒计时归零",
	"exhausted": "合格道具耗尽：先走到 26，再 26 → 16 → 9 → 1，侵蚀档 3（不推进），只有一件差 1 层的道具",
}

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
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


#region 场景（测试与工具共用）
static func _p(a: Array) -> Array[int]:
	var o: Array[int] = []
	for x in a:
		o.append(int(x))
	return o


## 先走到 26（侵蚀未开始），再布 26 → 16 → 9 → 1
static func _back(r: Mod626Run, res: Dictionary, eroded: int) -> void:
	r.lay(_p([9, 16, 26]), -1)
	res["pre"].append(r.go("setup", false))
	r.lay(_p([16, 9, 1]), eroded)


static func lay_scene(r: Mod626Run, scene: String, res: Dictionary) -> void:
	match scene:
		"tick_before", "tick_same", "tick_after":
			r.lay(_p([9, 16, 26]), 2)
			r.push_at(1, {"tick_before": -1, "tick_same": 0, "tick_after": 1}[scene])
			r.arm([0, 0])
		"shallow_deep":
			_back(r, res, 2)
			r.push_at(1, 0)
			r.arm([0, 0])
		"final":
			r.lay(_p([9, 16, 26]), 3)
			r.push_at(1, 0)
			r.arm([0, 0])
			r.open_drain(100)
		"vit_first":
			_back(r, res, 2)
			r.push_at(1, 0)
			r.arm([0, 0])
			r.vit_at(2)
		"cd_first":
			_back(r, res, 2)
			r.push_at(1, 0)
			r.arm([0, 0])
			r.cd_at(2)
		"exhausted":
			_back(r, res, 3)
			r.arm([2])


static func run_scene(mk: Callable, scene: String, preview: bool = true) -> Dictionary:
	var r := Mod626Run.open(mk, "mod626_%s_%s" % [scene, "p" if preview else "n"], 1)
	var res := {"name": scene, "pre": []}
	lay_scene(r, scene, res)
	res["adjust"] = r.adjust.duplicate()
	if preview:
		var before := r.snap()
		res["look_off"] = Mod626Run.look(Mod626Config.from({Mod626Config.KEY: false}), r.run, r.line)
		res["look_bad"] = Mod626Run.look(Mod626Config.from({Mod626Config.KEY: "on"}), r.run, r.line)
		var keep := r.line.duplicate()
		res["seen"] = steps_seen(r)
		r.line = _p(keep)
		res["look_same"] = str(r.snap()) == str(before)
	res["op"] = r.go(scene, preview)
	res["notes"] = r.notes.duplicate()
	r.close()
	return res


## 逐步可见：悬停路上每个点（前缀）的原浮窗与本卡逐步一行
static func steps_seen(r: Mod626Run) -> Array:
	var out: Array = []
	var keep := r.line.duplicate()
	for i in keep.size():
		var pre := _p(keep.slice(0, i + 1))
		var lk := Mod626Run.look(Mod626Config.from({}), r.run, pre)
		out.append({"k": i + 1, "id": keep[i], "band": r.band_of(keep[i]), "host_zh": r.hover(keep[i], "zh"), "host_en": r.hover(keep[i], "en"),
			"zh": (lk["rows_zh"] as Array)[i], "en": (lk["rows_en"] as Array)[i], "sum_zh": lk["zh"], "sum_en": lk["en"]})
	return out


## 预览与不预览各走一次，走后对照
static func pair(mk: Callable, scene: String) -> Dictionary:
	var a := run_scene(mk, scene, true)
	var b := run_scene(mk, scene, false)
	var oa: Dictionary = a["op"]
	var ob: Dictionary = b["op"]
	a["contrast"] = {"field": str(oa["field1"]) == str(ob["field1"]), "save": oa["after"]["save"] == ob["after"]["save"], "rng": oa["after"]["rng"] == ob["after"]["rng"],
		"steps": int(oa["steps"]) == int(ob["steps"]), "hits": int(oa["hits"]) == int(ob["hits"]), "phase": String(oa["phase"]) == String(ob["phase"]), "log": str(oa["log"]) == str(ob["log"]),
		"save_diff": Mod626Run.save_diff(String(oa["after_text"]), String(ob["after_text"]))}
	return a
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-626 连走按行动时钟推进侵蚀带（真实地图屏）")
	md.append("")
	md.append("自由模式、进阶九、种子 7、出生点 1；关猎手。悬停 = 地图屏 `_on_node_hovered` 的原浮窗；走 = `walk_to` + `_walk_next`。每步行动 1 点；侵蚀推进间隔 12，最终档 4。")
	md.append("")
	for scene in SCENES:
		var h := pair(mk, scene)
		await process_frame
		_scene_md(h)
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()


func _scene_md(h: Dictionary) -> void:
	var op: Dictionary = h["op"]
	var q: Dictionary = op["plan"]
	md.append("## %s" % h["name"])
	md.append("")
	md.append(String(ABOUT[h["name"]]))
	md.append("")
	md.append("人工调整：")
	for n in h["adjust"]:
		md.append("- %s" % n)
	for n in h["notes"]:
		md.append("- （记）%s" % n)
	for p: Dictionary in h["pre"]:
		md.append("- （先走）%s：%d 步，侵蚀 %d 次" % [str(p["path"]), p["steps"], p["hits"]])
	md.append("")
	md.append("| 步 | 点 | 行动 | 有效行动点 | 推进前推进点 | 推进 | 时刻 | 已侵蚀档 | 下一推进点 | 深度（逐步 / 冻结） | 侵蚀道具（逐步 / 冻结） | 体力 | 金币 | 道具余层 | 状态 | 差 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in q["rows"]:
		var st: Array = r["stops"]
		md.append("| %d | %d | %d | %d | %d | %d | %s%s | %d → %d | %s | %s | %s | %d | %d | %d%s | %s | %s |" % [r["k"], r["id"], r["acts"], r["eff"], r["next_before"], r["pushes"], r["timing"],
			"" if int(r["lag"]) == 0 else "（%d 拍）" % int(r["lag"]), r["bands_before"], r["bands"], str(r["next_after"]) if int(r["next_after"]) >= 0 else "无（最终档）",
			", ".join(st.map(func(x: Dictionary) -> String: return "%d / %d" % [x["depth"], x["depth_frozen"]])),
			", ".join(st.map(func(x: Dictionary) -> String: return "%d / %d" % [x["hit"], x["hit_frozen"]])), r["vit"], r["money"], r["left_layers"], "，耗尽" if bool(r["exhausted"]) else "",
			r["status"], ", ".join(st.map(func(x: Dictionary) -> String: return {"false": "误报", "miss": "漏报"}.get(String(x["diff"]), "—")))])
	md.append("")
	md.append("| 步 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） |")
	md.append("|---|---|---|---|---|")
	for x: Dictionary in h["seen"]:
		md.append("| %d | %s | %s | %s | %s |" % [x["k"], _flat(x["host_zh"]), _flat(x["host_en"]), x["zh"], x["en"]])
	md.append("")
	md.append("- 判：停在第 %d 步（%s），冻结起始档停在第 %d 步（%s）；逐步一定 %d、可能 %d → **%s**；冻结一定 %d → %s；误报 %d、漏报 %d；剩余层数 %s（合计 %d）" % [q["stop"], q["why"], q["frozen_stop"], q["frozen_why"],
		q["sure"], q["maybe"], q["verdict"], q["frozen_sure"], q["frozen_verdict"], q["false_hits"], q["miss_hits"], str(q["lefts"]), q["cap"]])
	md.append("- 一行：%s / %s" % [op["look"]["zh"], op["look"]["en"]])
	md.append("- 开关关：%s；写坏：%s" % [JSON.stringify(h["look_off"]), JSON.stringify(h["look_bad"])])
	md.append("- 反复预览：判两次相同 %s，悬停两次相同 %s，存档不变 %s，随机流不变 %s，侵蚀档与推进点不变 %s，逐步悬停后局面不变 %s" % [op["plan_same"], op["hover_same"], op["save_same"], op["rng_same"], op["field_same"], h["look_same"]])
	md.append("- 实走：走了 %s，%d 步，侵蚀道具 %d 次，毁 %d 件，阶段 %s；侵蚀档 %d、推进点 %d、体力 %d、金币 %d" % [op["went"], op["steps"], op["hits"], op["lost"], op["phase"],
		op["field1"]["bands"], op["field1"]["next_at"], op["field1"]["vit"], op["field1"]["money"]])
	md.append("- 逐步核：%s" % ", ".join((op["per"] as Array).map(func(x: Dictionary) -> String: return "第%d步@%d 档%d/%d 点%d/%d 中%d/%d %s" % [x["k"], x["node"], x["bands"], x["want_bands"], x["next_at"], x["want_next"], x["hits"], x["want_sure"], "对" if bool(x["ok"]) else "不对"])))
	md.append("- 对得上：档 %s、推进点 %s、命中 %s、停点 %s、判 %s" % [op["bands_ok"], op["next_ok"], op["hits_ok"], op["stop_ok"], op["verdict_ok"]])
	md.append("- 不预览对照：%s" % JSON.stringify(h["contrast"]))
	md.append("- 记录：%s" % JSON.stringify(op["log"]))
	md.append("")


static func _flat(s: String) -> String:
	var r := RegEx.create_from_string("\\[/?[^\\]]*\\]")
	return r.sub(s, "", true).replace("\n", " / ").replace("|", "/")
