## MOD-625 工具：搜索遭遇打赢之后 —— 真实游戏屏，自由模式种子 9 起点 1（出生在点 4），点 6 第二次搜自然遇幼年焰狼。
## 直接迎战获胜、逃跑失败后开战获胜、逃跑成功三条自然路线（逃跑成败只由走法决定：5→4→5 逃掉，5→4→5→4→5 没逃掉），
## 沿 _after_battle 跟到「再搜 / 走」，真实按再搜或走；旧的战前屏「开战」、旧的「有人来了」按钮再按一次。
## 布置单列：搜索上限摆到遇敌那一次（搜满）、逃跑失败扣体力与负面 buff、体力摆到正好扣光。不含存读档。
## godot --headless --path . --script res://tools/mod_625_search_win_resume.gd -- --out <md> [--shots <目录>]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const NODE := 6
## 「下一搜新物品」另一条自然路线：种子 3 起点 1，点 18 第一次搜翻到东西、第二次遇霜蟾、第三次翻到东西（扫描 +E+）。
## 种子 9 的点 6（+EE）与点 14（EE+）打赢后的下一搜都是遇敌
const NEXT := {"seed": 3, "node": 18}
const KIT := ["battle_axe", "chain_mail"]
## 工具可用 --kit 换背包布置、--only 只跑一个场景（探路用）
static var kit_override: Array = []

const NATURAL := ["win_again", "win_leave", "win_next", "flee_fail_win", "flee_ok"]
const BUILT := ["exhausted_win", "flee_cost_win", "flee_drain"]
const ABOUT := {
	"win_again": "直接迎战获胜：「有人来了」→ 迎战 → 战前屏开战 → 战利品屏收起 →「再搜 / 走」；旧「开战」、旧「迎战」各再按一次；真实再搜（第三次搜又遇上）→ 迎战获胜 → 回的是「搜完了」；旧「开战」、旧「再搜一次」再按；走",
	"win_next": "种子 3 点 18：第一次搜翻到东西、第二次遇敌 → 迎战获胜 → 真实再搜（第三次，翻到东西、也是最后一次）→ 关屏 → 旧「开战」、旧「再搜一次」再按 → 走",
	"win_leave": "直接迎战获胜后在「再搜 / 走」上直接走",
	"flee_fail_win": "5 → 4 → 5 → 4 → 5 再到点 6：逃跑没逃掉（自由模式规则失败扣 0、无 buff）→ 结果页继续 → 战前屏开战获胜 → 旧「开战」、旧「逃跑」再按 → 走",
	"flee_ok": "5 → 4 → 5 再到点 6：逃跑逃掉（会话 slipped、点用过）；旧「迎战」「逃跑」按钮再按",
	"exhausted_win": "布置：点 6 写 search_max = 2（遇敌那一次就是最后一次）→ 迎战获胜 → 回到的是「搜完了」→ 走",
	"flee_cost_win": "布置：逃跑成功率 0、失败扣 3 体力、背「虚弱」→ 逃跑没逃掉 → 结果页继续 → 天平不求饶 → 开战获胜 → 走",
	"flee_drain": "布置：同上，遇敌时体力摆到 3 → 逃跑没逃掉 → 天平不求饶、体力扣光 → 整局结束；旧「逃跑」再按；再走流程入口 start_battle（不是真实按钮）",
}

var out_path := ""
var shots := ""
var only := ""
var scan_to := 0
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		elif args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
		elif args[i] == "--kit" and i + 1 < args.size():
			kit_override = Array(args[i + 1].split(","))
		elif args[i] == "--scan" and i + 1 < args.size():
			scan_to = int(args[i + 1])
		elif args[i] == "--only" and i + 1 < args.size():
			only = args[i + 1]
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
## 返回 {"run", "steps": [[名, 参数...]], "res"}；"shot" 步只在工具里截图
static func plan(mk: Callable, scene: String, tag: String = "") -> Dictionary:
	var nx := scene == "win_next"
	var r := Mod625Run.open(mk, "mod625_%s%s" % [scene, tag], int(NEXT["seed"]) if nx else SEED, ENTRY)
	r.target = int(NEXT["node"]) if nx else NODE
	var st: Array = []
	match scene:
		"flee_ok":
			st.append(["walks", [5, 4, 5]])
		"flee_fail_win":
			st.append(["walks", [5, 4, 5, 4, 5]])
		"exhausted_win":
			st.append(["search_max", 2])
		"flee_cost_win", "flee_drain":
			st.append(["flee_rule", 0.0, 3, "weakened"])
	if scene != "flee_ok":
		st.append(["arm"])
	st.append(["walk"])
	st.append(["search"])
	st.append(["shot", "met"])
	st.append(["keep_event"])
	if scene == "flee_drain":
		st.append(["vitality", 3])
	if scene.begins_with("flee"):
		st.append(["flee"])
		st.append(["shot", "fled"])
		st.append(["go_on"])
		st.append(["shot", "after_flee"])
		st.append(["refuse"])
		if scene == "flee_ok":
			st.append(["old_option", "StartBattle"])
			st.append(["old_option", "FleeEncounter"])
			st.append(["shot", "end"])
			return {"run": r, "steps": st, "res": {"scene": scene}}
		if scene == "flee_drain":
			st.append(["shot", "end"])
			st.append(["old_option", "FleeEncounter"])
			st.append(["flow_fight"])
			return {"run": r, "steps": st, "res": {"scene": scene}}
	else:
		st.append(["choose_fight"])
	_win(st, "")
	st.append(["old_fight"])
	st.append(["old_option", "FleeEncounter" if scene.begins_with("flee") else "StartBattle"])
	match scene:
		"win_again":
			# 自然：第三次搜又遇上；再打一场，回来的是「搜完了」
			st.append(["keep_again"])
			st.append(["again"])
			st.append(["shot", "met2"])
			st.append(["keep_event"])
			st.append(["choose_fight"])
			_win(st, "2")
			st.append(["old_fight"])
			st.append(["old_again"])
			st.append(["leave"])
		"win_next":
			st.append(["keep_again"])
			st.append(["again"])
			st.append(["shot", "next"])
			st.append(["close"])
			st.append(["old_fight"])
			st.append(["old_again"])
			st.append(["leave"])
		"exhausted_win":
			st.append(["leave"])
		_:
			st.append(["leave"])
	st.append(["view"])
	st.append(["shot", "end"])
	return {"run": r, "steps": st, "res": {"scene": scene}}


static func _win(st: Array, n: String) -> void:
	st.append(["shot", "prebattle" + n])
	st.append(["keep_prebattle"])
	st.append(["fight"])
	st.append(["shot", "loot" + n])
	st.append(["view"])
	st.append(["shot", "again" + n])


static func do_step(r: Mod625Run, step: Array, res: Dictionary) -> void:
	match String(step[0]):
		"walks":
			for to in step[1]:
				r.walk_to(int(to))
				r.settle()
			res["walks"] = step[1]
		"search_max":
			r.set_search_max(int(step[1]))
		"flee_rule":
			r.set_flee(float(step[1]), int(step[2]), String(step[3]))
		"arm":
			res["kit"] = r.arm(kit_override if not kit_override.is_empty() else KIT)
		"vitality":
			r.set_vitality(int(step[1]))
		"walk":
			res["walk"] = r.walk_to(r.target)
		"search":
			res["met"] = r.search_until_encounter("搜")
			var s := r.run.events.current_search
			res["met_at"] = s.searches_done if s != null else -1
			res["enemy"] = String(s.encounter.get("enemy", "")) if s != null else ""
			res["session"] = s.get_instance_id() if s != null else 0
		"keep_event":
			res["old_screen"] = r.overlay()
			res["old_buttons"] = r.option_buttons()
			res["old_kinds"] = {"StartBattle": r.option_of("StartBattle"), "FleeEncounter": r.option_of("FleeEncounter")}
		"choose_fight":
			r.record("迎战", "press_option", func() -> Variant: return r.press_kind("StartBattle"))
		"flee":
			r.record("逃跑", "press_option", func() -> Variant: return r.press_kind("FleeEncounter"))
		"keep_prebattle":
			res["old_prebattle"] = r.prebattle()
		"fight":
			r.record("开战", "press_fight", func() -> Variant: return r.press_fight())
		"go_on":
			r.record("结果页「继续」", "press_option", func() -> Variant: return r.press_option(0))
		"refuse":
			if int(r.flow.screen) == GameFlow.Screen.RANSOM:
				r.record("天平「不求饶」", "press_refuse", func() -> Variant: return r.press_refuse())
		"view":
			r.record("看完叠层", "view_overlays", func() -> Variant: return r.view_overlays())
		"old_fight":
			var ob: Variant = res.get("old_prebattle")
			var alive := ob != null and is_instance_valid(ob)
			var live: Object = null
			if alive:
				live = ob
			r.record("旧战前屏「开战」再按" + ("" if alive else "（战前屏已释放 → 流程入口 start_battle）"), "old_fight", func() -> Variant:
				return r.press_fight(live) if live != null else r.flow.start_battle())
		"old_option":
			var kind := String(step[1])
			var i := int((res.get("old_kinds", {}) as Dictionary).get(kind, -1))
			var bs: Array = res.get("old_buttons", [])
			var label: String = {"StartBattle": "迎战", "FleeEncounter": "逃跑"}[kind]
			var alive := i >= 0 and i < bs.size() and is_instance_valid(bs[i])
			var btn: Button = null
			if alive:
				btn = bs[i]
			var live := btn != null and btn.is_visible_in_tree() and not btn.is_queued_for_deletion() and not _dead(btn)
			r.record("旧「%s」按钮再按%s" % [label, "" if live else ("（按钮不在屏上）" if alive else "（按钮已释放）")], "old_option", func() -> Variant:
				if not live:
					return "gone"
				btn.pressed.emit()
				return "pressed")
		"again":
			r.record("再搜", "press_option", func() -> Variant: return r.press_kind("OpenSearch"))
		"keep_again":
			var bs := r.option_buttons()
			var i := r.option_of("OpenSearch")
			res["old_again"] = bs[i] if i >= 0 and i < bs.size() else null
		"old_again":
			var ob: Variant = res.get("old_again")
			var btn: Button = null
			if ob != null and is_instance_valid(ob):
				btn = ob
			var live := btn != null and btn.is_visible_in_tree() and not btn.is_queued_for_deletion() and not _dead(btn)
			r.record("旧「再搜一次」按钮再按%s" % ("" if live else ("（按钮不在屏上）" if btn != null else "（按钮已释放）")), "old_option", func() -> Variant:
				if not live:
					return "gone"
				btn.pressed.emit()
				return "pressed")
		"flow_fight":
			r.record("流程入口 start_battle（不是真实按钮）", "flow_start_battle", func() -> Variant: return r.flow.start_battle())
		"close":
			r.record("关搜索屏", "close_search", func() -> Variant: return r.close_screen())
		"leave":
			r.record("走", "press_option", func() -> Variant: return r.press_leave())
		"shot":
			pass


## 测试用：一场同步跑完
static func run_scene(mk: Callable, scene: String, tag: String = "") -> Dictionary:
	var h := plan(mk, scene, tag)
	var r: Mod625Run = h["run"]
	var res: Dictionary = h["res"]
	for step: Array in h["steps"]:
		do_step(r, step, res)
	res["summary"] = summary(r)
	return {"run": r, "res": res}


static func summary(r: Mod625Run) -> Dictionary:
	var closes: Array[String] = []
	var vit: Array[String] = []
	for s: Dictionary in r.heard:
		if String(s["sig"]) == "search_closed" and int(s["node"]) == r.target:
			closes.append(String(s["reason"]))
		elif String(s["sig"]) == "vitality" and int(s["delta"]) != 0:
			vit.append("%+d %s" % [int(s["delta"]), String(s["reason"])])
	var end := r.snap()
	return {
		"pending": Mod625Run.count(r.heard, "battle_pending"), "finished": Mod625Run.count(r.heard, "battle_finished"),
		"won": r.heard.filter(func(s: Dictionary) -> bool: return String(s["sig"]) == "battle_finished" and bool(s["won"])).size(),
		"loot": Mod625Run.count(r.heard, "loot_ready"), "shown": Mod625Run.count(r.heard, "search_shown"),
		"opened": Mod625Run.count(r.heard, "search_opened"), "defeated": Mod625Run.count(r.heard, "defeated"),
		"closes": closes, "vit_moves": vit, "closed": end["closed"], "total": end["total"], "visited": end["visited"],
		"session_left": end["session"], "screen": end["screen"], "over": end["over"], "buffs": end["buffs"], "vit": end["vit"],
		"places": r.places(), "finds": r.finds.duplicate(), "drops": r.drops.duplicate(), "nexts": r.nexts.duplicate(),
	}


## 两轮隔离重放：同一场景两局，按顺序比每一下的前后读数（会话实例号除外）与信号，回第一个差异（没有 = 空）
static func replay(mk: Callable, scene: String) -> String:
	var a := run_scene(mk, scene, "_a")
	var b := run_scene(mk, scene, "_b")
	var la := _flat(a["run"])
	var lb := _flat(b["run"])
	(a["run"] as Mod625Run).close()
	(b["run"] as Mod625Run).close()
	for i in maxi(la.size(), lb.size()):
		var x: String = la[i] if i < la.size() else "<无>"
		var y: String = lb[i] if i < lb.size() else "<无>"
		if x != y:
			return "第 %d 行：%s 对 %s" % [i, x, y]
	return ""


static func _flat(r: Mod625Run) -> Array[String]:
	var out: Array[String] = []
	for row: Dictionary in r.book:
		var a: Dictionary = (row["before"] as Dictionary).duplicate()
		var b: Dictionary = (row["after"] as Dictionary).duplicate()
		for d in [a, b]:
			d.erase("session_id")
		var hs: Array = []
		for s: Dictionary in row["heard"]:
			var c := s.duplicate()
			c.erase("session")
			hs.append(c)
		out.append("%s|%s|%s|%s|%s" % [row["stage"], str(row["ret"]), JSON.stringify(a), JSON.stringify(b), JSON.stringify(hs)])
	return out
#endregion


func _go() -> void:
	root.size = Vector2i(1600, 900)
	var mk := make_game(root)
	if scan_to > 0:
		await _scan(mk)
		return
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	md.append("# MOD-625 搜索遭遇打赢后接着搜")
	md.append("")
	md.append("真实游戏屏（导演 + 叠层）。事件选项按事件屏上真实的墨线按钮（pressed），战前屏「开战」走屏上 start_battle，叠层收起走 flow.hide_overlay（战利品屏收起时没拿的落地）。每步之间等两个真实帧。")
	md.append("编号三类：遭遇前搜索屏亮出来的 = 本次搜索收获；loot_ready 的战利品箱 = 战斗掉落；打赢后再搜亮出来的 = 下一搜新物品。")
	md.append("")
	var tables := {}
	for group in [["自然输入", NATURAL], ["布置", BUILT]]:
		var tb: Array[String] = ["### %s" % group[0], "",
			"| 场景 | 遇敌（第几次搜） | 挂起 / 结束（赢） / 掉落 | 搜索屏亮 / 会话开 | 会话结束原因 | 总账（closed / total） | 点用过 | 体力变动 | buff | 收获在哪 | 掉落在哪 | 下一搜在哪 | 末屏 |",
			"|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
		for scene: String in group[1]:
			if only != "" and scene != only:
				continue
			print("scene ", scene, " ", Time.get_ticks_msec())
			var h := plan(mk, scene)
			var r: Mod625Run = h["run"]
			var res: Dictionary = h["res"]
			for step: Array in h["steps"]:
				if String(step[0]) == "shot":
					if shots != "":
						await _shot("%s_%s" % [scene, String(step[1])])
					continue
				do_step(r, step, res)
				for k in 2:
					await process_frame
			res["summary"] = summary(r)
			var sm: Dictionary = res["summary"]
			var met_txt := ("%s（%d）" % [String(res.get("enemy", "")), int(res.get("met_at", -1))]) if bool(res.get("met", false)) else "未遇敌"
			tb.append("| %s | %s | %d / %d（%d） / %d | %d / %d | %s | %d / %d | %s | %s | %s | %s | %s | %s | %s%s |" % [scene, met_txt,
				int(sm["pending"]), int(sm["finished"]), int(sm["won"]), int(sm["loot"]), int(sm["shown"]), int(sm["opened"]),
				_join(sm["closes"]), int(sm["closed"]), int(sm["total"]), _yn(bool(sm["visited"])), _join(sm["vit_moves"]), _join(sm["buffs"]),
				_places(sm["places"]["finds"]), _places(sm["places"]["drops"]), _places(sm["places"]["nexts"]), sm["screen"], "（局结束）" if bool(sm["over"]) else ""])
			_write_scene(scene, r, res)
			r.close()
			await process_frame
		tb.append("")
		tables[group[0]] = "\n".join(tb)
	md.insert(5, String(tables["自然输入"]) + "\n" + String(tables["布置"]))
	md.append("## 两轮隔离重放")
	md.append("")
	md.append("| 场景 | 第一个差异 |")
	md.append("|---|---|")
	for scene: String in NATURAL + BUILT:
		if only != "":
			break
		var diff := replay(mk, scene)
		md.append("| %s | %s |" % [scene, diff if diff != "" else "无"])
		await process_frame
	md.append("")
	_save()
	quit()


## 扫描：种子 1..scan_to、起点 1，各搜索点一路搜到上限的样子（开局那一刻的探索度）；只列遇敌后还有一次翻到东西的点
func _scan(mk: Callable) -> void:
	md.append("# MOD-625 扫描：自由模式种子 1–%d、起点 1，搜索点一路搜到上限（E 遇敌、+ 翻到东西、0 空手）" % scan_to)
	md.append("")
	md.append("在点的副本上按宿主同一套随机数现算（_rng_for(search) / ambush:k / _enemy_for），遇敌后照宿主 resume 接着搜；开局那一刻的探索度（真走过去时步数与总账会变，以实跑为准）。")
	md.append("")
	md.append("| 种子 | 起点 | 点 | 样子 | 敌人 | 路 |")
	md.append("|---|---|---|---|---|---|")
	for sd in range(1, scan_to + 1):
		var r := Mod625Run.open(mk, "mod625_scan", sd, ENTRY)
		if r.run != null:
			for row in r.scan():
				var pat := String(row["pattern"])
				var e := pat.find("E")
				if e >= 0 and pat.find("+", e) > e:
					md.append("| %d | %d | %d | %s | %s | %d |" % [sd, r.here(), int(row["node"]), pat, ", ".join(row["enemies"]), int(row["dist"])])
		r.close()
		await process_frame
	_save()
	quit()


func _save() -> void:
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(md) + "\n")
		f.close()


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [shots, name])


func _write_scene(scene: String, r: Mod625Run, res: Dictionary) -> void:
	md.append("## %s：%s" % [scene, ABOUT[scene]])
	md.append("")
	for n in r.notes:
		md.append("- " + n)
	if res.has("walks"):
		md.append("- 先走 %s" % str(res["walks"]))
	if res.has("walk"):
		md.append("- 走到点 %d：%s（路 %s）" % [r.target, _yn(bool(res["walk"].get("ok", false))), str(res["walk"].get("way", []))])
	var sm: Dictionary = res["summary"]
	md.append("- 编号：本次搜索收获 %s；战斗掉落 %s；下一搜新物品 %s" % [str(sm["finds"]), str(sm["drops"]), str(sm["nexts"])])
	md.append("")
	md.append("| 步 | 做法 | 返回 | 屏 前 → 后 | 按钮（后） | 待战 | 会话（同一个 / 开着 / 搜过 / 上限） | 搜索次数 变化 / 总账 | 体力 后（变化） | buff 新增 | 收获箱 | 战利品箱 | 新落地 | 点用过 | 信号 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for row: Dictionary in r.book:
		var d: Dictionary = row["delta"]
		var a: Dictionary = row["before"]
		var b: Dictionary = row["after"]
		var sigs: Array[String] = []
		for s: Dictionary in row["heard"]:
			var extra := ""
			match String(s["sig"]):
				"search_closed":
					extra = "(%s)" % s["reason"]
				"battle_finished":
					extra = "(赢)" if bool(s["won"]) else "(输)"
				"battle_pending":
					extra = "(%s)" % s["enemy"]
				"search_shown", "loot_ready":
					extra = "(%s)" % str(s["new"])
				"vitality":
					extra = "(%+d %s)" % [int(s["delta"]), s["reason"]]
				"event_pending":
					extra = "(%s)" % s["event"]
				"option_chosen":
					extra = "(%s)" % s["label"]
				"defeated":
					extra = "(%s)" % s["reason"]
			sigs.append(String(s["sig"]) + extra)
		md.append("| %s | %s | %s | %s → %s | %s | %s | %s / %s / %d / %d | %+d / %d→%d | %d（%+d） | %s | %s | %s | %s | %s | %s |" % [row["stage"], row["how"], _cell(row["ret"]),
			a["screen"], b["screen"], _join(b["buttons"]), String(b["battle_enemy"]) if bool(b["battle"]) else "—",
			_yn(bool(d["session_same"])), _yn(bool(b["active"])), int(b["done"]), int(b["max"]), int(d["done"]), int(a["total"]), int(b["total"]),
			int(b["vit"]), int(d["vit"]), _join(d["buffs_in"]), str(b["haul"]), str(b["loot"]), str(d["new_ground"]), d["visited"], _join(sigs)])
	md.append("")


static func _cell(v: Variant) -> String:
	if v is Array:
		return "、".join(v) if not (v as Array).is_empty() else "—"
	return str(v)


static func _join(a: Array) -> String:
	return "、".join(a) if not a.is_empty() else "—"


static func _places(m: Dictionary) -> String:
	if m.is_empty():
		return "—"
	var parts: Array[String] = []
	for k in m:
		var w := String(m[k])
		parts.append("%d %s" % [int(k), ("点 %s 地上" % w.substr(5)) if w.begins_with("node:") else {"ground": "地上", "bag": "包里", "haul": "收获箱", "loot": "战利品箱", "gone": "消失"}[w]])
	return "、".join(parts)


static func _yn(b: bool) -> String:
	return "是" if b else "否"


## 按钮或它的上层已排队释放（同步驱动里还没到帧末）：玩家点不到
static func _dead(n: Node) -> bool:
	var at: Node = n
	while at != null:
		if at.is_queued_for_deletion():
			return true
		at = at.get_parent()
	return false
