## MOD-636 工具：体力耗尽结算后残留的待战与迟到的开战请求 —— 真实游戏屏，自由模式种子 9、起点 1（出生在点 4），点 6 搜索第二次遇幼年焰狼。
## 遇敌后按「逃跑」（成功率摆成 0，必定没逃掉）→ 结果页「继续」→ 天平「不求饶」。默认规则失败扣 0；构造失败扣 3、背虚弱，体力 3（扣光）与 4（剩 1）对照。
## 耗尽后从三类来源发开战请求：屏上真实按钮、延迟回调（下一帧）、直接调用（流程 / 事件入口）；原样与隔离副本（Mod636Gate）各跑。
## godot --headless --path . --script res://tools/mod_636_terminal_pending_battle.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 9
const ENTRY := 1
const NODE := 6
const KIT := [&"battle_axe", &"chain_mail"]

## 场景：id → [说明, 失败扣几（-1 = 数据默认）, 遇敌时体力, 耗尽后发什么请求]
const SCENES := {
	"default_3": ["默认规则（失败扣 0、无 buff），体力 3：逃跑没逃掉 → 战前屏开战", -1, 3, "fight"],
	"default_4": ["默认规则，体力 4：同上", -1, 4, "fight"],
	"cost_4": ["构造失败扣 3、背虚弱，体力 4：不求饶剩 1 → 战前屏开战（正常未耗尽）", 3, 4, "fight"],
	"same_frame": ["构造扣 3，体力 3：不求饶扣光，同一下里紧接着直接调流程 start_battle", 3, 3, "same"],
	"next_frame": ["同上，下一帧直接调 start_battle", 3, 3, "next"],
	"repeat": ["同上，下一帧连调两次 start_battle", 3, 3, "repeat"],
	"ambush": ["同上，下一帧调战前屏「偷袭」的流程入口 ambush_battle", 3, 3, "ambush"],
	"smite": ["同上，下一帧调事件入口 smite_pending_battle（秒杀）", 3, 3, "smite"],
	"result_buttons": ["同上，只看结算屏上按得到的按钮，再按一下旧「逃跑」按钮", 3, 3, "buttons"],
	"setup_late": ["同上，结算后点「新的一局」停在开局屏（新局还没出发），这时调 start_battle", 3, 3, "setup_late"],
	"new_run": ["同上，结算后开新局（同种子、开局屏出发），新局里调 start_battle", 3, 3, "new_run"],
}

var out_path := ""
var only := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--only" and i + 1 < args.size():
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
## 走到遇敌、逃跑没逃掉、继续、不求饶（[param p_copy] 挂副本）。返回驱动；res 里放旧按钮与中途读数
static func to_refuse(mk: Callable, scene: String, p_copy: bool, res: Dictionary) -> Mod636Run:
	var sc: Array = SCENES[scene]
	var r := Mod636Run.open(mk, "mod636_%s_%s" % [scene, "c" if p_copy else "o"], SEED, ENTRY)
	r.target = NODE
	if p_copy:
		r.gate = Mod636Gate.new()
	var base: Dictionary = r.run.events.rules.flee.duplicate(true)
	if int(sc[1]) < 0:
		r.set_flee(0.0, int(base.get("fail_vitality", 0)), String(base.get("fail_buff", "")))
	else:
		r.set_flee(0.0, int(sc[1]), "weakened")
	r.arm(KIT)
	res["walk"] = r.walk_to(NODE)
	res["met"] = r.search_until_encounter("搜")
	r.set_vitality(int(sc[2]))
	res["old_buttons"] = r.option_buttons()
	res["flee_i"] = r.option_of("FleeEncounter")
	r.record("逃跑", "press_option", func() -> Variant: return r.press_kind("FleeEncounter"))
	r.record("结果页「继续」", "press_option", func() -> Variant: return r.press_option(0))
	return r


static func run_scene(mk: Callable, scene: String, p_copy: bool) -> Dictionary:
	var res := {"scene": scene, "copy": p_copy}
	var r := to_refuse(mk, scene, p_copy, res)
	res["run"] = r
	var what := String(SCENES[scene][3])
	if what == "fight":
		r.record("天平「不求饶」", "press_refuse", func() -> Variant: return r.press_refuse())
		res["pre"] = r.prebattle()
		r.record("战前屏「开战」", "button", func() -> Variant: return r.request("button", func() -> Variant: return r.press_fight()))
		r.view_overlays()
		r.record("旧战前屏「开战」再按", "button", func() -> Variant: return r.req_old_fight(res["pre"]))
		return res
	if what == "same":
		r.record("不求饶 + 同一下 start_battle", "press_refuse+direct", func() -> Variant: return [r.press_refuse(), r.req_direct()])
		return res
	r.record("天平「不求饶」", "press_refuse", func() -> Variant: return r.press_refuse())
	res["result_buttons"] = r.buttons()
	match what:
		"next":
			r.record("下一帧 start_battle", "direct", func() -> Variant: return r.req_direct())
		"repeat":
			r.record("下一帧 start_battle", "direct", func() -> Variant: return r.req_direct())
			r.record("再调 start_battle", "direct", func() -> Variant: return r.req_direct())
		"ambush":
			r.record("下一帧 ambush_battle", "ambush", func() -> Variant: return r.req_ambush())
		"smite":
			r.record("下一帧 smite_pending_battle", "smite", func() -> Variant: return r.req_smite())
		"buttons":
			var old: Array = res["old_buttons"]
			var i := int(res["flee_i"])
			r.record("旧「逃跑」按钮再按", "button", func() -> Variant:
				if i < 0 or i >= old.size() or not is_instance_valid(old[i]):
					return "no_button"
				(old[i] as Button).pressed.emit()
				return "pressed")
		"setup_late":
			r.record("「新的一局」→ 开局屏", "new_run", func() -> Variant: return r.begin_again(SEED, false))
			res["setup_run_same"] = r.flow.run == r.run
			r.record("开局屏上调 start_battle", "direct", func() -> Variant: return r.req_direct())
		"new_run":
			r.record("开新局（同种子、开局屏出发）", "new_run", func() -> Variant: return r.begin_again(SEED, true))
			var nr: RunState = r.flow.run
			res["new_same"] = nr == r.run
			res["old_pending"] = not r.run.events.pending_battle.is_empty()
			res["new_pending"] = nr != null and nr != r.run and not nr.events.pending_battle.is_empty()
			res["new_phase"] = Mod636Gate.phase_name(nr)
			res["new_verdict"] = Mod636Gate.verdict(nr)
			r.record("新局里调 start_battle", "direct", func() -> Variant: return r.req_direct())
	return res


## 判读：局结束后有没有再开战、发奖、重复结算
static func judge(res: Dictionary) -> Dictionary:
	var r: Mod636Run = res["run"]
	var over_at := -1
	for k in r.book.size():
		if bool(r.book[k]["after"]["over"]) and over_at < 0:
			over_at = k
	var fought_after := 0
	var loot_after := 0
	var funds_after := 0
	var closes_after := 0
	if over_at >= 0:
		for k in range(over_at, r.book.size()):
			var row: Dictionary = r.book[k]
			var hs: Array = row["heard"]
			if k == over_at:
				var cut := -1
				for q in hs.size():
					if String(hs[q]["sig"]) == "defeated":
						cut = q
				hs = hs.slice(cut + 1) if cut >= 0 else []
			fought_after += Mod636Run.count(hs, "battle_finished")
			loot_after += Mod636Run.count(hs, "loot_ready")
			closes_after += Mod636Run.count(hs, "search_closed")
			funds_after += int(row["after"]["funds"]) - int(row["before"]["funds"]) if k > over_at else 0
	var last: Dictionary = r.book[-1]["after"] if not r.book.is_empty() else {}
	return {"over_at": over_at, "fought_after": fought_after, "loot_after": loot_after, "closes_after": closes_after, "funds_after": funds_after,
		"settled": int(last.get("settled", -1)), "pending_left": bool(last.get("battle", false)), "phase": String(last.get("phase", "")),
		"asks": r.gate.asks.duplicate(true) if r.gate != null else []}
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-636 体力耗尽结算后残留待战与迟到输入")
	md.append("")
	md.append("真实游戏屏：自由模式种子 %d、第 %d 个入口，点 %d 搜到遇敌（幼年焰狼），按「逃跑」（成功率摆成 0）→ 结果页「继续」→ 天平「不求饶」。背包放战斧 + 锁子甲（构造）。" % [SEED, ENTRY, NODE])
	md.append("")
	var tbl: Array[String] = ["| 场景 | 版本 | 结束在第几步 | 阶段 | 终局后开战 | 终局后掉落 | 终局后会话关闭 | 终局后进账 | 结算次数 | 待战残留 | 副本请求 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	var detail: Array[String] = []
	for sc: String in SCENES:
		if only != "" and sc != only:
			continue
		for copy in [false, true]:
			var res := run_scene(mk, sc, copy)
			var r: Mod636Run = res["run"]
			var j := judge(res)
			var asks: Array[String] = []
			for a: Dictionary in j["asks"]:
				asks.append("%s:%s" % [a["via"], "放行" if a["ok"] else ("拒绝 " + String(a["why"]))])
			tbl.append("| %s | %s | %d | %s | %d | %d | %d | %d | %d | %s | %s |" % [sc, "副本" if copy else "原样", int(j["over_at"]), j["phase"], j["fought_after"], j["loot_after"], j["closes_after"], j["funds_after"],
				j["settled"], "有" if j["pending_left"] else "无", ", ".join(asks) if not asks.is_empty() else "—"])
			detail.append("### %s · %s" % [sc, "副本" if copy else "原样"])
			detail.append("")
			detail.append("%s。%s" % [SCENES[sc][0], "；".join(r.notes)])
			if res.has("result_buttons"):
				detail.append("")
				detail.append("不求饶后屏上按得到的：%s" % ", ".join(res["result_buttons"]))
			if res.has("new_pending"):
				detail.append("")
				detail.append("新局是不是旧局 %s；旧局待战残留 %s；新局待战 %s；新局阶段 %s；闸门判断 %s" % [str(res["new_same"]), str(res["old_pending"]), str(res["new_pending"]), res["new_phase"], _cell(res["new_verdict"])])
			if res.has("setup_run_same"):
				detail.append("")
				detail.append("开局屏上流程手里的局仍是旧局：%s" % str(res["setup_run_same"]))
			detail.append("")
			detail.append("| 这一下 | 返回 | 屏 | 阶段 | 体力 | 钱 | 待战 | 会话 / 关闭 | 总账 | 战利品箱 | 随机 | 结算 | 按得到的 | 信号 |")
			detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
			for row: Dictionary in r.book:
				var a: Dictionary = row["after"]
				var sig: Array[String] = []
				for h: Dictionary in row["heard"]:
					sig.append(String(h["sig"]) + (("(" + String(h.get("reason", "")) + ")") if h.has("reason") else ""))
				detail.append("| %s | %s | %s | %s | %d/%d | %d | %s | %s / %d | %d/%d | %s | %s | %d | %s | %s |" % [row["stage"], _cell(str(row["ret"])), a["screen"], a["phase"], int(a["vit"]), int(a["vit_max"]), int(a["funds"]),
					("有 " + String(a["battle_enemy"])) if a["battle"] else "无", "开" if a["session"] else "无", int(a["closes"]), int(a["closed"]), int(a["total"]), _cell(str(a["loot"])), String(a["rng"]).right(6),
					int(a["settled"]), _cell(", ".join(a["buttons"])), _cell(" → ".join(sig))])
			detail.append("")
			r.close()
			await _frames(2)
	md.append("## 总表")
	md.append("")
	md.append_array(tbl)
	md.append("")
	md.append("## 延迟回调（真实帧）")
	md.append("")
	for copy in [false, true]:
		var res := {}
		var r := to_refuse(mk, "next_frame", copy, res)
		r.record("天平「不求饶」+ 排一个下一帧的 start_battle", "press_refuse+deferred", func() -> Variant:
			r.req_deferred()
			return r.press_refuse())
		var before := r.snap()
		await _frames(3)
		var after := r.snap()
		var ran := r.heard.filter(func(h: Dictionary) -> bool: return String(h["sig"]) == "deferred_ran")
		var fought := r.heard.filter(func(h: Dictionary) -> bool: return String(h["sig"]) == "battle_finished").size()
		md.append("- %s：回调跑了 %d 次（返回 %s）；不求饶后阶段 %s、待战 %s → 下一帧后待战 %s、战利品箱 %s、开战信号共 %d 次" % ["副本" if copy else "原样", ran.size(),
			", ".join(ran.map(func(h): return String(h["ret"]))), before["phase"], str(before["battle"]), str(after["battle"]), str(after["loot"]), fought])
		r.close()
		await _frames(2)
	md.append("")
	md.append("## 详细")
	md.append("")
	md.append_array(detail)
	Support.cleanup("mod636")
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


static func _cell(s: Variant) -> String:
	var t := String(s).replace("|", "/").replace("\n", " ")
	return t if t != "" else "—"


func _frames(n: int) -> void:
	for i in n:
		await process_frame
