## MOD-614 工具：搜索遭遇的交谈收尾 —— 真实游戏屏上走到搜索点，「搜 / 再搜一次」直到遇敌，「有人来了」上迎战停在战前屏，
## 同一起点分别交谈 / 开战 / 逃跑 / 重复提交 / 一亮就关屏后交谈 / 交谈后重进同点并开下一次搜索 / 战前屏存档退出再继续后交谈；
## 自然遇野兽（种子 9 点 6 第二次搜）与构造野兽（种子 9 点 14 原本遇人，内容写死野兽）分列。
## godot --headless --path . --script res://tools/mod_614_search_talk_settlement.gd -- --out <md> [--shots <目录>] [--scan <到第几个种子>]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"

## 自然：种子 9、起点 1，点 6（离起点 2 步）第二次搜遇 flame_wolf（beast）
const NAT := {"name": "自然", "seed": 9, "entry": 1, "node": 6}
## 构造：同一局点 14 第一次搜自然遇 smuggler（human）；构造场景把它的遭遇写死成野兽
const ALT := {"name": "点14", "seed": 9, "entry": 1, "node": 14}

const SCENES := ["talk", "fight", "flee", "double", "fast", "fast_leave", "revisit", "reload", "human", "built"]
const ABOUT := {
	"talk": "自然遇野兽：迎战 → 战前屏按「交谈」",
	"fight": "同一起点：迎战 → 战前屏按「开战」，打完回「再搜 / 走」就走",
	"flee": "同一起点：「有人来了」上选「逃跑」",
	"double": "同一起点：交谈后再按一次旧按钮、再走一次流程入口 smite(talk)",
	"fast": "同一起点：每次搜索屏一亮就关（揭示没走完），再交谈",
	"fast_leave": "对照（不遇敌）：同一点搜一次、一亮就关，在「再搜 / 走」上直接走",
	"revisit": "同一起点交谈后：离开再回到这个点；走到下一个搜索点开搜，旧按钮、流程入口、旧会话再提交",
	"reload": "同一起点：停在战前屏时存档退出、读盘继续，再交谈",
	"human": "对照：点 14 自然遇人（smuggler），战前屏有没有「交谈」；开战",
	"built": "构造野兽：点 14 内容写死野兽遭遇，迎战 → 交谈",
}

var out_path := ""
var shots := ""
var scan_to := 0
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		elif args[i] == "--shots" and i + 1 < args.size():
			shots = args[i + 1]
		elif args[i] == "--scan" and i + 1 < args.size():
			scan_to = int(args[i + 1])
	_go.call_deferred()


static func make_game(r: Window) -> Callable:
	return func(prefix: String, keep: bool) -> Object:
		var p := Support.paths(prefix)
		if not keep:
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
static func route_of(scene: String) -> Dictionary:
	return ALT if scene in ["human", "built"] else NAT


## 返回 {"run", "steps": [[方法名, 参数...]], "res"}；"shot" 步只在工具里截图
static func plan(mk: Callable, scene: String) -> Dictionary:
	var route := route_of(scene)
	var r := Mod614Run.open(mk, "mod614_%s" % scene, int(route["seed"]), int(route["entry"]))
	r.target = int(route["node"])
	var st: Array = []
	if scene == "built":
		st.append(["plant"])
	st.append(["walk"])
	if scene == "fast_leave":
		st.append(["search", 0, 1])
		st.append(["leave"])
		st.append(["after"])
		st.append(["shot", "end"])
		return {"run": r, "steps": st, "res": {"scene": scene}}
	st.append(["search", 0 if scene == "fast" else 300])
	st.append(["shot", "met"])
	match scene:
		"flee":
			st.append(["flee"])
		_:
			st.append(["fight_choose"])
			st.append(["shot", "prebattle"])
	match scene:
		"talk", "fast", "built":
			st.append(["talk"])
		"fight", "human":
			st.append(["press_fight"])
		"double":
			st.append(["keep_button"])
			st.append(["talk"])
			st.append(["talk_old"])
			st.append(["smite"])
		"revisit":
			st.append(["keep_button"])
			st.append(["keep_session"])
			st.append(["talk"])
		"reload":
			st.append(["reload"])
			st.append(["shot", "reloaded"])
			st.append(["talk"])
	st.append(["after"])
	if scene in ["fight", "human"]:
		st.append(["leave"])
		st.append(["after"])
	st.append(["shot", "end"])
	if scene == "revisit":
		st.append(["away"])
		st.append(["back"])
		st.append(["next_search"])
		st.append(["shot", "next"])
		st.append(["talk_old"])
		st.append(["smite"])
		st.append(["old_search"])
	return {"run": r, "steps": st, "res": {"scene": scene}}


static func do_step(r: Mod614Run, step: Array, res: Dictionary) -> Mod614Run:
	match String(step[0]):
		"plant":
			res["planted"] = r.plant_beast(r.target)
		"walk":
			res["walk"] = r.walk_to(r.target)
		"search":
			var s := r.search_until_encounter("搜", int(step[1]), int(step[2]) if step.size() > 2 else 8)
			res["met"] = s["met"]
			res["enemy"] = s["enemy"]
			res["met_at"] = r.run.events.current_search.searches_done if r.run.events.current_search != null else -1
		"fight_choose":
			r.choose_fight("迎战")
			res["button"] = r.talk_button() != null
			res["button_text"] = r.talk_button().text if r.talk_button() != null else ""
		"flee":
			r.choose_flee("逃跑")
		"talk":
			r.press_talk("交谈")
		"press_fight":
			r.press_fight("开战")
		"keep_button":
			res["old_button"] = r.talk_button()
		"keep_session":
			res["old_session"] = r.run.events.current_search
		"talk_old":
			var ob: Variant = res.get("old_button")
			var alive := ob != null and is_instance_valid(ob)
			res["old_button_alive"] = alive
			r.press_talk("旧按钮再按" + ("" if alive else "（按钮已释放）"), (ob as Button) if alive else null)
		"smite":
			r.direct_talk("流程入口 smite(talk)")
		"after":
			r.after("看完叠层")
		"leave":
			if r.run.events.pending_event() != null:
				var def := r.run.events.pending_event()
				r.record("离开", "choose_leave", func() -> Variant: return r.flow.choose_event(def.options.size() - 1))
		"reload":
			r = r.reload()
			res["after_reload"] = {"screen": r.screen_name(), "button": r.talk_button() != null, "session": r.run.events.current_search != null if r.run != null else false}
		"away":
			var way: Array = res.get("walk", {}).get("way", [])
			var nb: int = int(way[-2]) if way.size() >= 2 else -1
			res["away_to"] = nb
			r.record("离开到 %d" % nb, "step", func() -> Variant: return r.step(nb)["ok"])
			r.settle()
		"back":
			r.record("回到 %d" % r.target, "step", func() -> Variant: return r.step(r.target)["ok"])
			res["back"] = {"screen": r.screen_name(), "event": String(r.run.events.pending_event().id) if r.run.events.pending_event() != null else ""}
			r.settle()
		"next_search":
			var near := r.searches_near()
			if near.is_empty():
				res["next"] = -1
			else:
				res["next"] = near[0]
				var w := r.walk_to(near[0])
				res["next_walk"] = w
				r.record("下一个搜索点 %d 开搜" % near[0], "choose_search", func() -> Variant: return r.choose("OpenSearch"))
				res["next_session"] = r.run.events.current_search != null and r.run.events.current_search.node.id == near[0]
		"old_search":
			var old: SearchSession = res.get("old_session")
			r.record("旧会话再搜", "old_session_search", func() -> Variant:
				return "null" if old == null else ("inactive_empty" if old.search().is_empty() else "searched"))
		"shot":
			pass
	return r


## 测试用：一场同步跑完
static func run_scene(mk: Callable, scene: String) -> Dictionary:
	var h := plan(mk, scene)
	var r: Mod614Run = h["run"]
	var res: Dictionary = h["res"]
	for step: Array in h["steps"]:
		r = do_step(r, step, res)
	res["summary"] = summary(r, res)
	return {"run": r, "res": res}


## 一场的结论
static func summary(r: Mod614Run, _res: Dictionary) -> Dictionary:
	var closes: Array[String] = []
	for s: Dictionary in r.heard:
		if String(s["sig"]) == "search_closed" and int(s["node"]) == r.target:
			closes.append(String(s["reason"]))
	var end := Mod614Track.snap(r.run, r.flow, r.target)
	var talks := r.book.filter(func(row: Dictionary) -> bool: return String(row["how"]) in ["press_talk", "flow_smite"])
	var subs: Array[String] = []
	for row: Dictionary in talks:
		subs.append("%s=%s gift_n+%d" % [row["stage"], str(row["ret"]), int(row["delta"]["gift_n"])])
	return {
		"pending": Mod614Run.count(r.heard, "battle_pending"), "finished": Mod614Run.count(r.heard, "battle_finished"),
		"skipped": Mod614Run.count(r.heard, "battle_skipped"), "gifted": Mod614Run.count(r.heard, "gifted"),
		"won": r.heard.filter(func(s: Dictionary) -> bool: return String(s["sig"]) == "battle_finished" and bool(s["won"])).size(),
		"closes": closes, "closed": end["closed"], "total": end["total"], "visited": end["visited"], "node_searches": end["node_searches"],
		"gift_n": end["gift_n"], "talk_last": end["talk_last"], "places": r.places(), "session_left": end["session"], "screen": r.screen_name(), "subs": subs,
	}
#endregion


func _go() -> void:
	var mk := make_game(root)
	if scan_to > 0:
		_scan(mk)
		return
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
	md.append("# MOD-614 搜索遭遇的交谈收尾")
	md.append("")
	md.append("真实游戏屏（导演 + 叠层），事件选项走 flow.choose_event（事件屏按钮同一入口），战前屏「交谈」按真实按钮的 pressed，「开战」走战前屏 start_battle。每步之间等两个真实帧。")
	md.append("")
	var table: Array[String] = ["| 场景 | 遇敌（第几次搜） | 交谈按钮 | 挂起 / 结束 / 跳过 | 会话结束原因 | 总账（closed / total） | 点用过 | gift_n | 搜索原收获在哪 | 赠物在哪 | 提交 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	for scene: String in SCENES:
		print("scene ", scene, " ", Time.get_ticks_msec())
		var h := plan(mk, scene)
		var r: Mod614Run = h["run"]
		var res: Dictionary = h["res"]
		for step: Array in h["steps"]:
			if String(step[0]) == "shot":
				if shots != "":
					await _shot("%s_%s" % [scene, String(step[1])])
				continue
			r = do_step(r, step, res)
			for k in 2:
				await process_frame
		res["summary"] = summary(r, res)
		var sm: Dictionary = res["summary"]
		var met_txt := ("%s（%d）" % [String(res.get("enemy", "")), int(res.get("met_at", -1))]) if bool(res.get("met", false)) else "未遇敌"
		table.append("| %s | %s | %s | %d / %d / %d | %s | %d / %d | %s | %d | %s | %s | %s |" % [scene, met_txt,
			_yn(bool(res.get("button", false))), int(sm["pending"]), int(sm["finished"]), int(sm["skipped"]), "、".join(sm["closes"]) if not (sm["closes"] as Array).is_empty() else "—",
			int(sm["closed"]), int(sm["total"]), _yn(bool(sm["visited"])), int(sm["gift_n"]), _places(sm["places"]["finds"]), _places(sm["places"]["gifts"]),
			"；".join(sm["subs"]) if not (sm["subs"] as Array).is_empty() else "—"])
		_write_scene(scene, r, res)
		r.close()
		await process_frame
	md.insert(4, "\n".join(table) + "\n")
	_save()
	quit()


func _scan(mk: Callable) -> void:
	md.append("# MOD-614 扫描：自由模式种子 1–%d、起点 1，各搜索点头一回遇敌是第几次搜、遇的是谁" % scan_to)
	md.append("")
	md.append("在点的副本上按宿主同一套随机数现算（_rng_for(search) / ambush:k / _enemy_for），开局那一刻的探索度；只列遇野兽的点。路 = 从起点到它不经战斗 / 商店 / 精英 / 核心 / 撤离的步数（0 = 走不到）。")
	md.append("")
	md.append("| 种子 | 起点 | 点 | 第几次搜 | 敌人 | 路 |")
	md.append("|---|---|---|---|---|---|")
	for sd in range(1, scan_to + 1):
		var r := Mod614Run.open(mk, "mod614_scan", sd, 1)
		if r.run != null:
			for row in r.scan():
				if String(row["species"]) == "beast":
					md.append("| %d | %d | %d | %d | %s | %d |" % [sd, r.here(), int(row["node"]), int(row["at"]), String(row["enemy"]), int(row["dist"])])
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


func _write_scene(scene: String, r: Mod614Run, res: Dictionary) -> void:
	md.append("## %s：%s" % [scene, ABOUT[scene]])
	md.append("")
	for n in r.notes:
		md.append("- " + n)
	if res.has("walk"):
		md.append("- 走到点 %d：%s（路 %s）" % [r.target, _yn(bool(res["walk"].get("ok", false))), str(res["walk"].get("way", []))])
	if res.has("button"):
		md.append("- 战前屏「交谈」按钮：%s %s" % [_yn(bool(res["button"])), String(res.get("button_text", ""))])
	if res.has("after_reload"):
		md.append("- 读盘继续后：屏 %s，交谈按钮 %s，搜索会话 %s" % [res["after_reload"]["screen"], _yn(bool(res["after_reload"]["button"])), _yn(bool(res["after_reload"]["session"]))])
	if res.has("back"):
		md.append("- 离开到 %d 再回点 %d：屏 %s，事件 %s" % [int(res.get("away_to", -1)), r.target, res["back"]["screen"], res["back"]["event"] if res["back"]["event"] != "" else "无"])
	if res.has("next"):
		md.append("- 下一个搜索点 %d：开出新会话 %s" % [int(res["next"]), _yn(bool(res.get("next_session", false)))])
	md.append("")
	md.append("| 步 | 做法 | 返回 | 屏 前 → 后 | 会话（同一个 / 开着 / 搜过） | 搜索次数 变化 / 总账 变化 | 待取（收获箱） | 新落地 | 新进包 | gift_n 变化 | 点用过 | 信号 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	for row: Dictionary in r.book:
		var d: Dictionary = row["delta"]
		var b: Dictionary = row["after"]
		var sigs: Array[String] = []
		for s: Dictionary in row["heard"]:
			var extra := ""
			if s.has("reason"):
				extra = "(%s)" % s["reason"]
			elif s.has("uid") and String(s["sig"]) == "gifted":
				extra = "(%d %s)" % [int(s["uid"]), s["def"]]
			elif s.has("won"):
				extra = "(赢)" if bool(s["won"]) else "(输)"
			elif s.has("enemy"):
				extra = "(%s)" % s["enemy"]
			sigs.append(String(s["sig"]) + extra)
		md.append("| %s | %s | %s | %s → %s | %s / %s / %d | %+d / %+d | %s | %s | %s | %+d | %s | %s |" % [row["stage"], row["how"], str(row["ret"]), row["screen_before"], row["screen_after"],
			_yn(bool(d["session_same"])), _yn(bool(b["active"])), int(b["done"]), int(d["done"]), int(d["closed"]), str(b["haul"]), str(d["new_ground"]), str(d["new_bag"]),
			int(d["gift_n"]), d["visited"], "、".join(sigs)])
	md.append("")


static func _places(m: Dictionary) -> String:
	if m.is_empty():
		return "—"
	var parts: Array[String] = []
	for k in m:
		var w := String(m[k])
		parts.append("%d %s" % [int(k), ("点 %s 地上" % w.substr(5)) if w.begins_with("node:") else {"ground": "地上", "bag": "包里", "haul": "收获箱", "gone": "消失"}[w]])
	return "、".join(parts)


static func _yn(b: bool) -> String:
	return "是" if b else "否"
