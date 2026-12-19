## MOD-619 工具：亲近自然（NEAR_KEY）在秒杀、胜利、战败、战前返回后的去向 —— 真实游戏屏，自由模式种子 9 起点 1（出生在点 4）。
## 首访 5（休息）、6（搜索）攒临时生命上限；点 6 第二次搜自然遇幼年焰狼（野兽）；点 28 是普通战斗点（追踪者）。
## 每个场景记首访累计、战前屏属性签、实战开场生命上限、结算信号、下一次编译；有牌 / 无牌同起点对照，两轮隔离重放比首个差异。
## godot --headless --path . --script res://tools/mod_619_near_instant_outcome.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const SEARCH_NODE := 6
const FIGHT_NODE := 28
const NEXT_NODE := 26
## 布置：开局只有两只包，什么都打不赢；赢的那几场背包放一把战斧
const KIT := ["battle_axe"]

const SCENES := ["win", "win_nocard", "flee", "flee_fail", "talk", "loss", "loss_nocard", "terminal", "smite_direct", "brute", "trace_off"]
const ABOUT := {
	"win": "有牌：首访 5、6 攒两份 → 点 6 搜到遇敌 → 迎战 → 战前屏开战（背包放战斧，打赢）",
	"win_nocard": "无牌对照：同一起点、同一条路、同一场",
	"flee": "有牌：5 → 4 → 5（休息点来回）→ 6 搜到遇敌 →「有人来了」上逃跑（逃掉，战前返回）→ 再走到点 28 开战",
	"flee_fail": "有牌：5 → 4 → 5 → 4 → 5 → 6 搜到遇敌 → 逃跑（这一局没逃掉，照样进战前屏）→ 开战",
	"talk": "有牌 + 动物交谈：点 6 遇敌 → 迎战 → 战前屏「交谈」（跳过这一场）→ 去 15 再回 6（重访）→ 走到点 28 开战",
	"loss": "有牌：首访 5、6、15、23 攒四份 → 点 28 战前屏开战（打输，天平上不求饶）",
	"loss_nocard": "无牌对照：同一条路、同一场",
	"terminal": "有牌：同 loss，体力摆到 1（打输扣光，整局结束、无下一场）",
	"smite_direct": "有牌：点 28 战前屏看信仰按钮（没有秒杀），流程入口 smite(uses) 也不行；对照直接调 smite_pending_battle（空结果）→ 再走到点 26 开战",
	"brute": "蛮神 +「神罚」：同一条路（首访不攒）→ 点 28 战前屏按真实「神罚」秒杀；构造：god_state 先写一份 NEAR_KEY",
	"trace_off": "开关关（只记结果，不读编译与战前屏）：同 loss，比结果与随机状态",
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
static func run_scene(mk: Callable, scene: String, tag: String = "") -> Dictionary:
	var card := not scene.ends_with("nocard")
	var faith := &"brute" if scene == "brute" else &"nature"
	var extra: Array = [NatureCyclePerk.TALK] if scene == "talk" else []
	var r := Mod619Run.open(mk, "mod619_%s%s" % [scene, tag], SEED, ENTRY, card, faith, extra, scene != "trace_off")
	var res := {"name": scene, "start": r.snap(), "walks": []}
	match scene:
		"win", "win_nocard":
			r.arm(KIT)
			_to_search(r, res)
			res["pre_ok"] = r.to_prebattle()
			res["pre"] = r.snap()
			r.fight()
		"flee", "flee_fail":
			for to in ([5, 4, 5] if scene == "flee" else [5, 4, 5, 4, 5]):
				res["walks"].append(r.walk_to(to))
				r.settle()
				if to == 5:
					res["v5"] = res.get("v5", []) + [{"visited": r.run.map.get_node(5).is_visited(), "revisit_event": bool(r.run.map.get_node(5).content.get("revisit_event", false))}]
			_to_search(r, res)
			r.flee()
			if r.run.events.pending_battle.is_empty():
				res["walks"].append(r.walk_to(FIGHT_NODE))
			res["pre"] = r.snap()
			r.fight()
		"talk":
			r.arm(KIT)
			_to_search(r, res)
			res["pre_ok"] = r.to_prebattle()
			res["pre"] = r.snap()
			r.press(NatureCyclePerk.TALK_OPTION)
			res["v6"] = r.run.map.get_node(SEARCH_NODE).is_visited()
			res["walks"].append(r.walk_to(15))
			r.settle()
			res["walks"].append(r.walk_to(SEARCH_NODE))
			r.settle()
			res["walks"].append(r.walk_to(FIGHT_NODE))
			r.fight()
		"loss", "loss_nocard", "terminal", "trace_off":
			res["walks"].append(r.walk_to(FIGHT_NODE))
			if scene == "terminal":
				r.run.vitality.current = 1
				r.notes.append("布置：体力摆到 1")
			res["pre"] = r.snap()
			r.fight()
		"smite_direct":
			res["walks"].append(r.walk_to(FIGHT_NODE))
			res["pre"] = r.snap()
			r.press(SmitePerk.USES)
			r.direct_smite()
			res["walks"].append(r.walk_to(NEXT_NODE))
			res["pre2"] = r.snap()
			r.fight()
		"brute":
			res["walks"].append(r.walk_to(FIGHT_NODE))
			r.lv.god_state[NatureCyclePerk.NEAR_KEY] = 50.0
			r.notes.append("构造：god_state 写 NEAR_KEY = 50")
			res["pre"] = r.snap()
			r.press(SmitePerk.USES)
	res["end"] = r.snap()
	res["book"] = r.book.duplicate(true)
	res["heard"] = r.heard.duplicate(true)
	res["notes"] = r.notes.duplicate()
	r.close()
	return res


static func _to_search(r: Mod619Run, res: Dictionary) -> void:
	res["walks"].append(r.walk_to(SEARCH_NODE))
	res["search"] = r.search_until_encounter()


## 两轮隔离重放：同一场景两局，按顺序比每一下的前后读数与信号，回第一个差异（没有 = 空）
static func replay(mk: Callable, scene: String) -> Dictionary:
	var a := run_scene(mk, scene, "_a")
	var b := run_scene(mk, scene, "_b")
	var la := _flat(a)
	var lb := _flat(b)
	for i in maxi(la.size(), lb.size()):
		var x: String = la[i] if i < la.size() else "<无>"
		var y: String = lb[i] if i < lb.size() else "<无>"
		if x != y:
			return {"same": false, "at": i, "a": x, "b": y, "rows": la.size()}
	return {"same": true, "rows": la.size()}


static func _flat(h: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for w: Dictionary in h["walks"]:
		out.append(JSON.stringify(w))
	for row: Dictionary in h["book"]:
		out.append(JSON.stringify(row))
	out.append(JSON.stringify(h["end"]))
	return out


## 这一场景里结算信号那几行
static func finished(h: Dictionary) -> Array:
	return (h["heard"] as Array).filter(func(e: Dictionary) -> bool: return String(e["sig"]) in ["battle_finished", "battle_skipped"])
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-619 亲近自然在秒杀、胜利、战败与战前返回后的去向（真实游戏屏）")
	md.append("")
	md.append("自由模式种子 %d、起点 %d（出生在点 4），关猎手、体力抬满。首访非战斗点 +35 临时生命上限（牌上 hp）。" % [SEED, ENTRY])
	md.append("")
	var all := {}
	for scene in SCENES:
		var h := run_scene(mk, scene)
		all[scene] = h
		await process_frame
		_scene_md(h)
	md.append("## 两轮隔离重放")
	md.append("")
	md.append("| 场景 | 比了几行 | 一致 | 首个差异 |")
	md.append("|---|---|---|---|")
	for scene in SCENES:
		var rp := replay(mk, scene)
		await process_frame
		md.append("| %s | %d | %s | %s |" % [scene, rp["rows"], "是" if rp["same"] else "否", "" if rp["same"] else "第 %d 行：%s → %s" % [rp["at"], String(rp["a"]).left(200), String(rp["b"]).left(200)]])
	md.append("")
	var on: Dictionary = all["loss"]["end"]
	var off: Dictionary = all["trace_off"]["end"]
	md.append("开关关对照：loss 结束 %s；trace_off 结束 %s；结果一致 %s" % [JSON.stringify(_core(on)), JSON.stringify(_core(off)), str(_core(on) == _core(off))])
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()


static func _core(s: Dictionary) -> Dictionary:
	return {"at": s["at"], "phase": s["phase"], "near": s["near"], "vit": s["vit"], "rng": s["rng"]}


func _scene_md(h: Dictionary) -> void:
	md.append("## %s" % h["name"])
	md.append("")
	md.append(String(ABOUT[h["name"]]))
	md.append("")
	for n in h["notes"]:
		md.append("- %s" % n)
	for w: Dictionary in h["walks"]:
		var parts: Array[String] = []
		for s: Dictionary in w.get("steps", []):
			parts.append("%d(%s) %s→%s" % [s["to"], s["type"], s["near_before"], s["near_after"]])
		md.append("- 走：%s" % "，".join(parts))
	for k in ["v5", "v6"]:
		if h.has(k):
			md.append("- %s 走过状态：%s" % ["点 5" if k == "v5" else "点 6（交谈后）", JSON.stringify(h[k])])
	if h.has("search"):
		md.append("- 搜：%s" % JSON.stringify(h["search"]))
	for k in ["pre", "pre2"]:
		if h.has(k):
			var p: Dictionary = h[k]
			md.append("- 战前（%s）：NEAR_KEY %s，编译生命 %s，常驻加成 %s，战前屏生命签 %s" % [p["screen"], p["near"], p.get("compiled", {}).get("hp", "—"), p.get("compiled", {}).get("near_note", "—"),
				p.get("strip", {}).get("hp", "—")])
	md.append("")
	md.append("| 一下 | 结果 | NEAR_KEY 前 → 后 | 编译生命 前 → 后 | 体力 | 阶段 | 信号 |")
	md.append("|---|---|---|---|---|---|---|")
	for row: Dictionary in h["book"]:
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		var sig: Array[String] = []
		for e: Dictionary in row.get("heard", []):
			match String(e["sig"]):
				"battle_finished":
					sig.append("battle_finished(赢 %s, 空结果 %s, 秒杀 %s, 开场生命上限 %d, 当时 NEAR %s)" % [e["won"], e["final_empty"], e["smite"], e["start_hp"], e["near_seen"]])
				"battle_skipped":
					sig.append("battle_skipped(当时 NEAR %s)" % e["near"])
				"battle_pending":
					sig.append("battle_pending(%s)" % e["enemy"])
		var extra := ""
		if row.has("actions"):
			extra = " 按钮 %s" % str(row["actions"])
		md.append("| %s%s | %s | %s → %s | %s → %s | %s → %s | %s | %s |" % [row["how"], extra, row.get("ok", ""), b["near"], a["near"], b.get("compiled", {}).get("hp", "—"), a.get("compiled", {}).get("hp", "—"),
			b["vit"], a["vit"], a["phase"], "；".join(sig)])
	var e: Dictionary = h["end"]
	md.append("")
	md.append("- 结束：点 %s，%s，NEAR_KEY %s，下一次编译生命 %s（常驻加成 %s），随机流 %s" % [e["at"], e["phase"], e["near"], e.get("compiled", {}).get("hp", "—"), e.get("compiled", {}).get("near_note", "—"), e["rng"]])
	md.append("")
