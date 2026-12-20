## MOD-636 真实游戏屏的驱动（沿用 MOD-625 的同一套：自由模式种子 9、起点 1，出生在点 4；点 6 是搜索点，第二次搜遇幼年焰狼）。
## 本卡加：逃跑失败的代价按卡构造（失败扣 3、背虚弱、成功率 0），遇敌时体力摆到 3（扣光）或 4（剩 1）；天平「不求饶」之后
## 追踪 pending_battle、搜索会话、阶段与结算，再从三类来源发开战请求：屏上真实按钮（此刻屏上按得到的 / 先前留住的旧按钮）、
## 延迟回调（call_deferred，下一帧才跑）、直接调用（流程 / 事件入口，玩家按不到）。每一下记阶段、信号顺序、会话关闭次数、总账、掉落编号、
## 随机状态、钱、结算次数。[member gate] 非空 = 隔离副本：请求先过终局闸门（Mod636Gate）。界面对象由测试 / 工具造，这里只按方法名调。
class_name Mod636Run
extends RefCounted

const KEY := "mod636"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "core/run/node_events.gd refuse_ransom → vitality.spend(flee)", "use": "天平不求饶才扣逃跑失败的体力；扣光 → defeated(vitality_depleted)，pending_battle 不清"},
	{"at": "core/run/game_flow.gd start_battle", "use": "只问 run.events.start_pending_battle()：不看局有没有结束"},
	{"at": "core/run/node_events.gd start_pending_battle / smite_pending_battle", "use": "有待战就打（或秒杀）：发 battle_finished、掉落进战利品箱、_after_battle 收会话"},
	{"at": "core/run/game_flow.gd ambush_battle", "use": "战前屏「偷袭」：先用技能再 start_battle"},
	{"at": "core/run/game_flow.gd _settle_run", "use": "局结束结算一次（result 非空就跳过）"},
	{"at": "core/run/node_events.gd _close_search(encounter)", "use": "掷中遭遇：挂「有人来了」（search_encounter + encounter 副本），会话留在 current_search、开着标记 active=false"},
	{"at": "core/run/node_events.gd choose → flee_roll", "use": "选「逃跑」：先掷（种子 = 点 + flee:步数:总账）；没逃掉当场扣 flee.fail_vitality（能求饶就先挂天平、不扣）、背 flee.fail_buff；都在开战之前"},
	{"at": "core/run/node_events.gd _after_option", "use": "逃掉 → _finish_search(slipped) + 点用过；没逃掉 / 迎战 → _battle_at(search)，开着 pause_before_battle 停战前屏"},
	{"at": "core/run/node_events.gd _after_battle(search)", "use": "打赢且局没结束：session.resume()（同一个会话、遭遇清掉、次数照旧），挂 again 事件（搜满挂 done）；打输 → _finish_search(encounter)、点用过"},
	{"at": "core/run/game_flow.gd hide_overlay（战利品屏）", "use": "搜索遭遇打赢的战利品：没拿完也能关，drop_encounter_loot 全落地，再往下走到「再搜 / 走」"},
	{"at": "core/run/node_events.gd _finish_search", "use": "searches_closed += 会话搜过的次数；current_search = null；发 search_closed(node, haul, reason)"},
	{"at": "core/run/game_flow.gd start_battle / close_search", "use": "战前屏「开战」= start_pending_battle（没有等着的一场返回 false）；关搜索屏：亮过的落地，再挂「再搜 / 走」"},
	{"at": "data/authoring/node_rules/standard.json flee", "use": "自由模式（standard）逃跑：成功率 0.5、失败扣体力 0、失败 buff 空"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var target := 6
var notes: Array[String] = []
var heard: Array[Dictionary] = []
var book: Array[Dictionary] = []
## 遭遇前搜索屏亮出来的编号（本次搜索收获）
var finds: Array[int] = []
## 战利品箱里的编号（战斗掉落）
var drops: Array[int] = []
## 打赢后再搜亮出来的编号（下一搜新物品）
var nexts: Array[int] = []
var _won := false
## 隔离副本的终局闸门（null = 原样）
var gate: Mod636Gate = null
## 替引擎删掉的排队删除的旧屏数
var flushed := 0
## 结算次数（meta.runs 的增量）
var runs0 := 0
## 改过的逃跑规则（close 时还原，规则对象各局共用）
var _flee_saved: Variant = null


static func save(cfg: Mod636Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod636Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod636Config.from({})
	return Mod636Config.from(m["cfg"])


## 开关关了 / 坏值：只回原因；开着：读数
static func look(cfg: Mod636Config, r: RunState, node_id: int) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var s := Mod636Track.snap(r, node_id)
	s["why"] = ""
	return s


#region 开局
static func open(make: Callable, prefix: String, sd: int, entry: int) -> Mod636Run:
	var r := Mod636Run.new()
	r.game = make.call(prefix)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
		r.flow.settings.leave_ground_warn = false
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		r.notes.append("没开成局")
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if r.run.map.entry_ids.has(entry) else r.run.map.entry_ids[0])
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = r.run.vitality.maximum
	r._wire()
	r.runs0 = r.flow.meta.runs
	r.notes.append("布置：自由模式种子 %d、起点 %d、关猎手、体力抬满 9999" % [sd, r.here()])
	return r


func _wire() -> void:
	var ev := run.events
	ev.search_opened.connect(func(n: MapNode, s: SearchSession) -> void:
		heard.append({"sig": "search_opened", "node": n.id, "session": s.get_instance_id()}))
	ev.search_shown.connect(func(n: MapNode, s: SearchSession) -> void:
		var got: Array[int] = []
		for it in s.last_new:
			var u := (it as ItemInstance).uid
			got.append(u)
			var into := nexts if _won else finds
			if not into.has(u):
				into.append(u)
		heard.append({"sig": "search_shown", "node": n.id, "session": s.get_instance_id(), "done": s.searches_done, "new": got}))
	ev.search_closed.connect(func(n: MapNode, haul: GridInventory, why: StringName) -> void:
		heard.append({"sig": "search_closed", "node": n.id, "reason": String(why), "haul": Mod636Track.uids(haul)}))
	ev.battle_pending.connect(func(n: MapNode, type: StringName, content: Dictionary) -> void:
		heard.append({"sig": "battle_pending", "node": n.id, "type": String(type), "enemy": String(content.get("enemy", ""))}))
	ev.battle_finished.connect(func(n: MapNode, _r: BattleResult, won: bool) -> void:
		if won:
			_won = true
		heard.append({"sig": "battle_finished", "node": n.id, "won": won}))
	ev.loot_ready.connect(func(n: MapNode, corpse: GridInventory) -> void:
		var got := Mod636Track.uids(corpse)
		for u in got:
			if not drops.has(u):
				drops.append(u)
		heard.append({"sig": "loot_ready", "node": n.id, "new": got}))
	ev.battle_skipped.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_skipped", "node": n.id}))
	ev.event_pending.connect(func(n: MapNode, def: EventDef) -> void:
		heard.append({"sig": "event_pending", "node": n.id, "event": String(def.id)}))
	ev.option_chosen.connect(func(n: MapNode, op: EventOption) -> void:
		var label := op.label_for()
		if label.contains("{") and label.contains("（"):
			label = label.substr(0, label.find("（"))     # 模板里的占位（倒计时、成功率）只在按钮上填
		heard.append({"sig": "option_chosen", "node": n.id, "label": label}))
	ev.ransom_offered.connect(func(n: MapNode, price: int) -> void:
		heard.append({"sig": "ransom_offered", "node": n.id if n != null else -1, "price": price}))
	ev.ransom_settled.connect(func(n: MapNode, paid: bool) -> void:
		heard.append({"sig": "ransom_settled", "node": n.id if n != null else -1, "paid": paid}))
	ev.defeated.connect(func(why: StringName) -> void: heard.append({"sig": "defeated", "reason": String(why)}))
	run.phase_changed.connect(func(ph: int, why: StringName) -> void: heard.append({"sig": "phase", "phase": String(RunState.Phase.keys()[ph]).to_lower(), "reason": String(why)}))
	if run.vitality != null:
		run.vitality.changed.connect(func(_c: int, _m: int, d: int, why: StringName) -> void:
			heard.append({"sig": "vitality", "delta": d, "reason": String(why)}))


func close() -> void:
	if _flee_saved != null and run != null and run.events.rules != null:
		run.events.rules.flee = _flee_saved
		_flee_saved = null
	if game != null and is_instance_valid(game):
		game.call("queue_free")
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


## [param n] 帧（1/60 秒）；搜索屏开着时它的揭示也走一帧
func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)
		flush()
		var ov := overlay()
		if ov != null and is_instance_valid(ov) and int(flow.screen) == GameFlow.Screen.SEARCH:
			var lv_: Object = ov.get("_loot")
			if lv_ != null and is_instance_valid(lv_):
				lv_.call("_process", 1.0 / 60.0)


func snap() -> Dictionary:
	var s := Mod636Track.snap(run, target)
	s["screen"] = screen_name()
	s["buttons"] = buttons()
	s["phase"] = Mod636Gate.phase_name(run)
	s["rng"] = str(JSON.stringify(run.rng.to_dict()).hash()) if run.rng != null else ""
	s["settled"] = flow.meta.runs - runs0 if flow.meta != null else -1
	s["result"] = flow.result != null
	s["closes"] = count(heard, "search_closed")
	return s


## 帧末删除：同步驱动里导演 queue_free 掉的旧屏留在树上（MOD-634 记过），替引擎删掉
func flush() -> int:
	var n := 0
	for c in (game as Node).get_children():
		if c.is_queued_for_deletion():
			c.free()
			n += 1
	flushed += n
	return n


## 此刻屏上能按的：事件屏的选项文字、战前屏「开战」、天平「不求饶」
func buttons() -> Array[String]:
	var out: Array[String] = []
	var ov := overlay()
	if ov == null or not is_instance_valid(ov):
		ov = game.call("base")     # 结算屏等是底屏，不是叠层
	if ov == null or not is_instance_valid(ov):
		return out
	match int(flow.screen):
		GameFlow.Screen.EVENT:
			for b in option_buttons():
				out.append(b.text)
		GameFlow.Screen.PREBATTLE:
			out.append("开战" if String(ov.call("can_start")) == "" else "开战（灰）")
		GameFlow.Screen.RANSOM:
			out.append("不求饶")
		GameFlow.Screen.SEARCH:
			out.append("关屏")
		_:
			for b in all_buttons(ov as Node):
				out.append(b.text if b.text != "" else String(b.name))
			if out.is_empty() and ov.has_method("continue_button"):
				var c: Object = ov.call("continue_button")
				if c != null and is_instance_valid(c):
					out.append("%s（%s）" % [String(c.get("text")) if String(c.get("text")) != "" else "继续", "按得到" if (c as BaseButton).is_visible_in_tree() and not (c as BaseButton).disabled else "看不见或灰"])
			if out.is_empty():
				out.append("（%s 上没找到按钮）" % String((ov as Node).get_script().resource_path.get_file()) if (ov as Node).get_script() != null else "（没找到按钮）")
	return out


## 屏上看得见、按得动的按钮（结算屏等）
static func all_buttons(n: Node) -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	_collect_any(n, out)
	return out


static func _collect_any(n: Node, out: Array[BaseButton]) -> void:
	if n is BaseButton and (n as BaseButton).is_visible_in_tree() and not (n as BaseButton).disabled:
		out.append(n as BaseButton)
	for c in n.get_children():
		_collect_any(c, out)


## 事件屏上的选项按钮（墨线条目）
func option_buttons() -> Array[Button]:
	var out: Array[Button] = []
	var ov := overlay()
	if ov != null and is_instance_valid(ov) and int(flow.screen) == GameFlow.Screen.EVENT:
		_collect(ov as Node, out)
	return out


static func _collect(n: Node, out: Array[Button]) -> void:
	if n is Button and "mark" in n:     # 墨线条目：带圈里编号 mark 的按钮（ui/widgets/ink_option.gd）
		out.append(n as Button)
		return
	for c in n.get_children():
		_collect(c, out)


func record(stage: String, how: String, act: Callable) -> Dictionary:
	var a := snap()
	var h0 := heard.size()
	var ret: Variant = act.call()
	tick()
	var b := snap()
	var row := {"stage": stage, "how": how, "ret": ret, "before": a, "after": b, "heard": heard.slice(h0), "delta": Mod636Track.delta(a, b)}
	book.append(row)
	return row
#endregion


#region 走
const AVOID := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]


func route_to_id(to: int) -> Array[int]:
	var from := here()
	var prev := {from: -1}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for nb in run.map.neighbors(at):
			if prev.has(nb):
				continue
			var n: MapNode = run.map.get_node(nb)
			if n == null:
				continue
			prev[nb] = at
			if nb == to:
				var out: Array[int] = [nb]
				var c: int = at
				while c != from:
					out.push_front(c)
					c = prev[c]
				return out
			if not AVOID.has(n.type):
				queue.append(nb)
	return []


func step(to_id: int) -> bool:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	var ok: bool = map().call("step", to_id)
	tick()
	return ok


## 走到 [param to]（途中屏收回地图），停在它的第一屏
func walk_to(to: int) -> Dictionary:
	var way := route_to_id(to)
	if way.is_empty():
		return {"ok": false, "why": "no_way", "way": []}
	for i in way.size() - 1:
		step(way[i])
		settle()
	step(way[-1])
	return {"ok": here() == to, "way": way, "screen": screen_name()}


## 途中屏收回地图：事件选最后一项、别的叠层收起（途中的点，不是要记的那个）
func settle() -> Array[String]:
	var did: Array[String] = []
	for i in 16:
		if int(flow.screen) == GameFlow.Screen.MAP:
			break
		did.append(screen_name())
		if int(flow.screen) == GameFlow.Screen.RANSOM:
			flow.refuse_ransom()
		elif run.events.pending_event() != null:
			var def := run.events.pending_event()
			flow.choose_event(maxi(0, def.options.size() - 1))
		elif int(flow.screen) == GameFlow.Screen.SEARCH:
			flow.close_search()
		elif not flow.hide_overlay():
			flow.resume()
		tick()
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	return did
#endregion


#region 事件选项（按后果认：开搜索 / 开战 / 逃跑）
func option_of(cls: String) -> int:
	var def := run.events.pending_event()
	if def == null:
		return -1
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o != null and o.get_script() != null and String(o.get_script().get_global_name()) == cls:
				return i
	return -1


## 按事件屏上第 [param i] 个真实按钮（pressed，和鼠标点同一个回调）；屏不在 / 按钮不在返回原因
func press_option(i: int) -> Variant:
	var bs := option_buttons()
	if i < 0 or i >= bs.size():
		return "no_button"
	bs[i].pressed.emit()
	return "pressed"


## 认后果按：[param cls] 那一项的真实按钮
func press_kind(cls: String) -> Variant:
	return press_option(option_of(cls))


## 「离开 / 走」：没有开搜索、开战、逃跑后果的那一项；没有这一项（比如「有人来了」）返回 no_leave
func press_leave() -> Variant:
	var def := run.events.pending_event()
	if def == null:
		return "no_event"
	for i in def.options.size():
		var hit := false
		for o in (def.options[i] as EventOption).outcomes:
			if o != null and o.get_script() != null and String(o.get_script().get_global_name()) in ["OpenSearch", "StartBattle", "FleeEncounter"]:
				hit = true
		if not hit:
			return press_option(i)
	return "no_leave"
#endregion


#region 搜
## 搜索屏看 [param reveal] 帧再关（关屏按钮同一入口 close_search）
func close_screen(reveal: int = 120) -> bool:
	tick(maxi(1, reveal))
	if int(flow.screen) != GameFlow.Screen.SEARCH:
		return false
	return flow.close_search()


## 一路按「搜 / 再搜一次」直到「有人来了」、战前屏、搜满或 [param cap] 次
func search_until_encounter(stage: String, cap: int = 8) -> bool:
	for k in cap:
		if run.events.pending_event() == null or bool(run.events.pending.get("search_encounter", false)) or not run.events.pending_battle.is_empty():
			break
		var row := record("%s·搜%d" % [stage, k + 1], "press_search", func() -> Variant: return press_kind("OpenSearch"))
		if row["ret"] != "pressed":
			break
		if int(flow.screen) == GameFlow.Screen.SEARCH:
			record("%s·关屏%d" % [stage, k + 1], "close_search", func() -> Variant: return close_screen())
	return bool(run.events.pending.get("search_encounter", false)) or not run.events.pending_battle.is_empty()
#endregion


#region 战前屏 / 天平 / 叠层
func prebattle() -> Object:
	return overlay() if int(flow.screen) == GameFlow.Screen.PREBATTLE else null


## 战前屏按「开战」（屏上的 start_battle，和战旗、铜章同一条）
func press_fight(screen: Object = null) -> Variant:
	var ov: Object = screen if screen != null else prebattle()
	if ov == null or not is_instance_valid(ov):
		return "no_screen"
	return ov.call("start_battle")


## 天平上按「不求饶」
func press_refuse() -> Variant:
	var ov := overlay()
	if int(flow.screen) != GameFlow.Screen.RANSOM or ov == null:
		return "no_screen"
	return ov.call("refuse")


## 打完的叠层看完（回放、战利品收起；战利品没拿的落地），停在事件 / 地图 / 战前屏 / 搜索屏 / 天平 / 结算
func view_overlays() -> Array[String]:
	var did: Array[String] = []
	for i in 12:
		if int(flow.screen) in [GameFlow.Screen.MAP, GameFlow.Screen.EVENT, GameFlow.Screen.SEARCH, GameFlow.Screen.PREBATTLE, GameFlow.Screen.RANSOM, GameFlow.Screen.RESULT]:
			break
		did.append(screen_name())
		if not flow.hide_overlay():
			flow.resume()
		tick()
	return did
#endregion


#region 开战请求（三类来源）
## 发一次开战请求：[param via] 来源、[param host] 宿主入口。副本开着先过闸门；原样直接调。返回宿主返回值或拒绝原因
func request(via: String, host: Callable, on_run: RunState = null) -> Variant:
	if gate != null:
		var g := gate.ask(on_run if on_run != null else (flow.run if flow.run != null else run), via, host)
		return g["ret"] if bool(g["ok"]) or String(g["why"]) == Mod636Gate.WHY_NO_BATTLE else "refused:" + String(g["why"])
	return host.call()


## 直接调用：流程入口 start_battle（玩家按不到）
func req_direct() -> Variant:
	return request("direct", func() -> Variant: return flow.start_battle())


## 直接调用：战前屏「偷袭」的流程入口
func req_ambush() -> Variant:
	return request("ambush", func() -> Variant: return flow.ambush_battle())


## 直接调用：秒杀等着的一场（蛮神 3 级那条入口）
func req_smite() -> Variant:
	return request("smite", func() -> Variant: return run.events.smite_pending_battle(), run)


## 屏上按钮：先前留住的战前屏对象的「开战」（屏已释放就返回 no_screen）
func req_old_fight(old: Variant) -> Variant:
	if old == null or not is_instance_valid(old) or not (old is Object):
		return "no_screen"
	return request("button", func() -> Variant: return old.call("start_battle"))


## 开新局：主菜单「新的一局」→ 开局屏选同一章出发（同种子）。返回 went / not_went / setup_only（只到开局屏）。
## 驱动的 run 仍指旧局（好对照旧局残留），新局在 flow.run
func begin_again(sd: int, depart: bool = true) -> String:
	flow.next_run_seed = sd
	flow.new_run()
	tick()
	if not depart:
		return "setup_only"
	var setup: Object = game.call("base")
	if setup == null or not setup.has_method("depart"):
		return "no_setup"
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var went: bool = setup.call("depart")
	if went and flow.screen == GameFlow.Screen.EVENT and bool(flow.last_payload.get("briefing", false)):
		flow.close_briefing()
	tick()
	return "went" if went else "not_went"


## 延迟回调：排一个下一帧才跑的开战请求（真实帧里才会跑，同步驱动里由工具 await）
func req_deferred() -> void:
	var cb := func() -> void:
		var ret: Variant = request("deferred", func() -> Variant: return flow.start_battle())
		heard.append({"sig": "deferred_ran", "ret": str(ret)})
	cb.call_deferred()
#endregion


#region 布置
## 背包放几件道具（开局两只包打不赢）；放下的编号
func arm(ids: Array) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		var def := flow.items.get_def(StringName(String(id)))
		if def == null:
			continue
		var inst := ItemInstance.create(def, 0)
		var placed := false
		for y in 12:
			for x in 12:
				if not placed and run.board.can_place_item(inst, Vector2i(x, y), 0):
					placed = run.board.place(inst, Vector2i(x, y), 0)
		if placed:
			out.append(inst.uid)
	notes.append("布置：背包放 %s（放下 %d 件，编号 %s）" % [str(ids), out.size(), str(out)])
	return out


## 改这一局的逃跑规则（成功率 / 失败扣体力 / 失败 buff）；close 时还原
func set_flee(chance: float, fail_vitality: int, fail_buff: String) -> void:
	var rules := run.events.rules
	if _flee_saved == null:
		_flee_saved = rules.flee.duplicate(true)
	rules.flee = {"chance": chance, "fail_vitality": fail_vitality, "fail_buff": fail_buff}
	notes.append("布置：逃跑规则改为成功率 %.2f、失败扣体力 %d、失败 buff %s（原 %s）" % [chance, fail_vitality, fail_buff if fail_buff != "" else "空", JSON.stringify(_flee_saved)])


func set_vitality(n: int) -> void:
	run.vitality.current = n
	notes.append("布置：体力摆到 %d / %d" % [n, run.vitality.maximum])


## 点的搜索上限（节点内容 search_max，宿主教程点同一个键）
func set_search_max(n: int) -> void:
	run.map.get_node(target).content["search_max"] = n
	notes.append("布置：点 %d 内容写 search_max = %d（遇敌那一次就是最后一次）" % [target, n])
#endregion


#region 读
static func count(sigs: Array, name: String) -> int:
	return sigs.filter(func(s: Dictionary) -> bool: return String(s["sig"]) == name).size()


## 三类编号此刻各在哪
func places() -> Dictionary:
	return {"finds": Mod636Track.where(run, finds), "drops": Mod636Track.where(run, drops), "nexts": Mod636Track.where(run, nexts)}


## 每个搜索点一路搜到上限会是什么样（在点的副本上按宿主同一套随机数现算，遇敌后照宿主 resume 接着搜；不动这一局）：
## [{node, pattern（E = 遇敌、+ = 翻到东西、0 = 空手）, enemies, dist}]
func scan() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ev := run.events
	for n in run.map.nodes.values():
		var nd := n as MapNode
		if nd.type != &"search":
			continue
		var cp := MapNode.from_dict(nd.to_dict())
		var s := SearchSession.new(cp, ev.rules.search, ev.items, ev._rng_for(cp, "search"), ev._depth_of(nd))
		s.extra_searches = ev.hooks.run_context().extra_searches
		s.search_floor = SearchSession.floor_for(cp, ev.rules.search, ev.difficulty_def)
		s.produce = cp.produce
		var wr: WeakRef = weakref(s)
		s.encounter_builder = func() -> Dictionary:
			var live := wr.get_ref() as SearchSession
			return ev._enemy_for(nd, &"search", ev._rng_for(nd, "ambush:%d" % (live.searches_done if live != null else 0)))
		var pat := ""
		var foes: Array[String] = []
		for k in s.max_total():
			ev._apply_kind(s, cp)
			var got := s.search()
			if got.is_empty():
				break
			var met: Dictionary = got["encounter"]
			if not met.is_empty():
				pat += "E"
				foes.append(String(met.get("enemy", "")))
				s.resume()
			else:
				pat += "+" if not s.last_new.is_empty() else "0"
		out.append({"node": nd.id, "pattern": pat, "enemies": foes, "dist": route_to_id(nd.id).size()})
	return out
#endregion
