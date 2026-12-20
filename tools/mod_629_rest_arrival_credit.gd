## MOD-629 工具：休息点未结事件与同点重复首访奖励 —— 真实游戏屏，自由模式种子 9、起点 1（出生在点 4，点 5 = 休息点，点 6 = 搜索点）。
## 每个场景：地图屏真实走路，事件屏按真实选项（「先回地图」/ 结清），逐次到达记 first_visit、visited、暂离标记、事件完成、奖励来源与增量、
## 行动、倒计时、提示、饱腹、信仰点、探索步与累计；副本按同一局同一地点只奖一次重算。
## godot --headless --path . --script res://tools/mod_629_rest_arrival_credit.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const REST := 5
const HOME := 4
const KIT := [&"battle_axe", &"chain_mail"]

const SCENES := ["shuttle", "settle_first", "other_node", "after_battle", "new_run", "no_card", "upgrade"]
const ABOUT := {
	"shuttle": "固定折返：4 → 5（「不算用掉」）→ 4 → 5（「不算用掉」）→ 4 → 5，最后在 5 休息 + 祷告结清",
	"settle_first": "先结清：4 → 5 休息 + 祷告（两份用掉才标走过）→ 4 → 5",
	"other_node": "异点：4 → 5（「不算用掉」）→ 4 → 6（搜索点）",
	"after_battle": "战后再入：4 → 5（「不算用掉」）→ 走去最近的战斗点开战 → 回到 5",
	"new_run": "新局同编号：4 → 5（「不算用掉」）；另开一局同种子同起点，4 → 5",
	"no_card": "无牌：不拿「亲近自然」，同固定折返",
	"upgrade": "升级：4 → 5（「不算用掉」），记进升级版，→ 4 → 5",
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
static func _shuttle(r: Mod629Run, times: int) -> void:
	for i in times:
		r.step(REST, "rest")
		r.leave()
		r.step(HOME, "home")
	r.step(REST, "rest")


static func run_scene(mk: Callable, scene: String) -> Dictionary:
	var r := Mod629Run.open(mk, "mod629_%s" % scene, SEED, ENTRY, scene != "no_card")
	var res := {"name": scene, "extra": {}}
	var rng0 := JSON.stringify(r.run.rng.to_dict())
	match scene:
		"shuttle", "no_card":
			_shuttle(r, 2)
			res["extra"]["rest_options"] = r.option_classes()
			res["extra"]["finished"] = r.finish_rest()
			res["extra"]["after_finish"] = r.node_state(REST)
		"settle_first":
			r.step(REST, "rest")
			res["extra"]["rest_options"] = r.option_classes()
			res["extra"]["finished"] = r.finish_rest()
			r.step(HOME, "home")
			r.step(REST, "rest")
			r.settle()
		"other_node":
			r.step(REST, "rest")
			r.leave()
			r.step(HOME, "home")
			var way := r.route_to_id(6)
			for i in way.size():
				r.step(way[i], "way" if i < way.size() - 1 else "search")
				if i < way.size() - 1:
					r.settle()
			res["extra"]["search_options"] = r.option_classes()
			r.settle()
		"after_battle":
			r.arm(KIT)
			r.step(REST, "rest")
			r.leave()
			var target := _nearest_battle(r)
			res["extra"]["battle"] = target
			var way := r.route_to_id(target, [&"shop", &"elite", &"core", &"extract", &"boss"])
			for i in way.size():
				r.step(way[i], "way" if i < way.size() - 1 else "battle")
				if i < way.size() - 1:
					r.settle()
			if r.choose("StartBattle") or int(r.flow.screen) == GameFlow.Screen.PREBATTLE:
				res["extra"]["fight"] = r.fight()
			var back := r.route_to_id(REST, [&"shop", &"elite", &"core", &"extract", &"boss"])
			for i in back.size():
				r.step(back[i], "way" if i < back.size() - 1 else "rest")
				if i < back.size() - 1:
					r.settle()
			res["extra"]["rest_options"] = r.option_classes()
			r.settle()
		"new_run":
			r.step(REST, "rest")
			r.leave()
			var r2 := Mod629Run.open(mk, "mod629_new_run_b", SEED, ENTRY, true)
			r2.step(REST, "rest")
			r2.settle()
			res["extra"]["same_node"] = r2.run.map.get_node(REST).id == REST and String(r2.node_state(REST)["type"]) == "rest"
			res["extra"]["run_ids"] = [r.run.run_id, r2.run.run_id]
			r.rows.append_array(r2.rows)
			r.adjust.append_array(r2.adjust.map(func(s: String) -> String: return "另一局：" + s))
			r2.close()
		"upgrade":
			r.step(REST, "rest")
			r.leave()
			r.upgrade()
			r.step(HOME, "home")
			r.step(REST, "rest")
			r.settle()
	res["rows"] = r.rows.duplicate(true)
	res["acts"] = r.acts.duplicate(true)
	res["adjust"] = r.adjust.duplicate()
	res["notes"] = r.notes.duplicate()
	var cfg_on := Mod629Run.look(Mod629Config.from({}), r.rows)
	res["look"] = cfg_on
	res["look_off"] = Mod629Run.look(Mod629Config.from({Mod629Config.KEY: false}), r.rows)
	res["look_bad"] = Mod629Run.look(Mod629Config.from({Mod629Config.KEY: "on"}), r.rows)
	var rng1 := JSON.stringify(r.run.rng.to_dict())
	var near1 := r.near()
	var again := Mod629Run.look(Mod629Config.from({}), r.rows)
	res["look_same"] = str(again) == str(cfg_on) and JSON.stringify(r.run.rng.to_dict()) == rng1 and is_equal_approx(r.near(), near1)
	res["rng_moved"] = rng0 != rng1
	res["near"] = near1
	r.close()
	return res


## 两轮隔离重放：同一场景另开两局各跑一次，去掉局号与随机流文本后逐行比，交首个差异
static func replay(mk: Callable, scene: String) -> Dictionary:
	var a := run_scene(mk, scene)
	var b := run_scene(mk, scene)
	var ra := _strip(a["rows"])
	var rb := _strip(b["rows"])
	var first := -1
	for i in maxi(ra.size(), rb.size()):
		if i >= ra.size() or i >= rb.size() or str(ra[i]) != str(rb[i]):
			first = i + 1
			break
	return {"same": first < 0 and str(_strip(a["acts"])) == str(_strip(b["acts"])), "first_diff": first, "rows": ra.size(), "near": [a["near"], b["near"]]}


static func _strip(rows: Array) -> Array:
	var out: Array = []
	for x: Dictionary in rows:
		var y := x.duplicate(true)
		y.erase("run")
		out.append(y)
	return out


static func _nearest_battle(r: Mod629Run) -> int:
	var best := -1
	var dist := 1 << 20
	for n in r.run.map.nodes.values():
		var nd := n as MapNode
		if NodeEvents.effective_type(nd) != &"battle" or nd.is_visited():
			continue
		var way := r.route_to_id(nd.id, [&"shop", &"elite", &"core", &"extract", &"boss"])
		if not way.is_empty() and way.size() < dist:
			dist = way.size()
			best = nd.id
	return best
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-629 休息点未结事件与同点重复首访奖励（真实地图屏）")
	md.append("")
	md.append("自由模式种子 %d、起点 %d（出生在点 %d，点 %d = 休息点）；万神院选自然；关猎手。走 = 地图屏 `step`；事件 = 事件屏真实选项。" % [SEED, ENTRY, HOME, REST])
	md.append("")
	for scene in SCENES:
		var h := run_scene(mk, scene)
		await process_frame
		_scene_md(h)
	md.append("## 两轮隔离重放")
	md.append("")
	for scene in ["shuttle", "after_battle"]:
		md.append("- %s：%s" % [scene, JSON.stringify(replay(mk, scene))])
		await process_frame
	md.append("")
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()


func _scene_md(h: Dictionary) -> void:
	md.append("## %s" % h["name"])
	md.append("")
	md.append(String(ABOUT[h["name"]]))
	md.append("")
	md.append("人工调整：")
	for n in h["adjust"]:
		md.append("- %s" % n)
	for n in h["notes"]:
		md.append("- （记）%s" % n)
	md.append("")
	var copy: Array = h["look"]["copy"]["rows"]
	md.append("| 次 | 局 | 点 | 类型 | 首访 | 走前 visited / 暂离 | 走后 visited / 暂离 | 事件完成 | 行动 | 倒计时（剩 / 扣） | 来源 | 增量 | 累计 | 副本 | 副本累计 | 提示 | 饱腹 | 信仰点 | 探索步 | 选项 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var rows: Array = h["rows"]
	for i in rows.size():
		var x: Dictionary = rows[i]
		var c: Dictionary = copy[i]
		var res := ", ".join((x["heard"] as Array).filter(func(e: Dictionary) -> bool: return String(e["sig"]) == "resolved").map(func(e: Dictionary) -> String: return String(e["outcome"])))
		md.append("| %d | %s | %d | %s | %s | %s / %s | %s / %s | %s | %d | %d / %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [x["k"], String(x["run"]).right(6), x["node"], x["before"]["type"], x["first_visit"],
			x["before"]["visited"], x["before"]["revisit"], x["after"]["visited"], x["after"]["revisit"], res if res != "" else "—", x["actions"], x["countdown"], x["countdown_spent"],
			x["source"] if String(x["source"]) != "" else "—", x["gain"], x["near_after"], "奖" if bool(c["copy_give"]) else String(c["copy_why"]) if String(c["copy_why"]) != "" else "—", c["copy_near"],
			_flat(String(x["hint"])) if String(x["hint"]) != "" else "—", str(x["satiety"]), str(x["faith"]), str(x["exploration"]), " / ".join(x["options"])])
	md.append("")
	md.append("| 次 | 本卡（中） | 本卡（英） |")
	md.append("|---|---|---|")
	for x: Dictionary in rows:
		md.append("| %d | %s | %s |" % [x["k"], x["zh"], x["en"]])
	md.append("")
	if not (h["acts"] as Array).is_empty():
		md.append("| 在第几次到达后 | 点 | 选项 | 行动 | 倒计时剩 | 体力 | 休息 / 神坛用掉 | 走过 / 暂离 | 屏 |")
		md.append("|---|---|---|---|---|---|---|---|---|")
		for a: Dictionary in h["acts"]:
			md.append("| %d | %d | %s | %d | %d | %s | %s / %s | %s / %s | %s |" % [a["after_row"], a["node"], _flat(String(a["option"])), a["actions"], a["countdown"], str(a["vit"]), a["used_rest"], a["used_altar"],
				a["state"]["visited"], a["state"]["revisit"], a["screen"]])
		md.append("")
	md.append("- 宿主累计 %s；副本（同一局同一地点只奖一次）累计 %s" % [str(h["near"]), str(h["look"]["copy"]["near"])])
	md.append("- 开关关：%s；写坏：%s；重算两次相同、随机流与累计不动 %s" % [JSON.stringify(h["look_off"]), JSON.stringify(h["look_bad"]), h["look_same"]])
	md.append("- 另记：%s" % JSON.stringify(h["extra"]))
	md.append("")


static func _flat(s: String) -> String:
	var r := RegEx.create_from_string("\\[/?[^\\]]*\\]")
	return r.sub(s, "", true).replace("\n", " / ").replace("|", "/")
