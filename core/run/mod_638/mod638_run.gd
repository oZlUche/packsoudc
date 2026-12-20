## MOD-638 真实游戏屏的驱动：自由模式，万神院选自然（信仰点读得到），关猎手，体力抬满。
## 出征前给食堂开张（委托 grants 记上 canteen）、锅里摆几件食材（布置），出征那一刻宿主 meal_snapshot 自己把这锅带进局。
## 地图屏真实 step 走路；休息点按真实选项「不算用掉」（不结清就走）或休息 + 祷告（结清）；每一次到达分开记：
## 宿主 first_visit、走前走后的 visited 与暂离标记、饱腹剩余、吃饱没有、负重宽限、加成（耐力上限 / 回复、负重、回血）、
## 信仰原始事件（照宿主同一算式重建）与 EnterNodeDeed 两种读法、信仰点、计步、探索步、进事件屏次数；
## 副本（Mod638Copy）只听 moved / arrival_cancelled，按本局首次实际到达重算饱腹。界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod638Run
extends RefCounted

const KEY := "mod638"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "core/run/map_travel.gd apply / _arrive", "use": "first_visit = 目的地还没标走过；头一回才交给点的事件，然后发 moved(first_visit)"},
	{"at": "core/run/node_events.gd 「先回地图」/ 休息点「不算用掉」", "use": "不标走过（只记 revisit_event），走回来 first_visit 仍为真"},
	{"at": "core/run/modules/meal_module.gd install / step", "use": "moved 的 first_visit 为真就 step()：饱腹减 1，归零那一步留负重宽限，之后加成失效"},
	{"at": "core/run/run_state.gd travel.moved / arrival_cancelled", "use": "信仰 travel 事件 {steps, first_visit, node_type}；取消抵达不带 first_visit"},
	{"at": "core/run/faith/deeds/enter_node_deed.gd gain", "use": "首访岔路 first_amount、再踩 again_amount、不带 first_visit 不认；现有信仰数据里没有一位带它"},
	{"at": "core/run/hunters/hunter_system.gd expel_player", "use": "挂起的进点 cancel_arrival → arrival_cancelled，再退回上一个点"},
	{"at": "core/run/game_flow.gd meal_snapshot", "use": "出征时食堂开张且锅里有食材 → 这锅进 module_inputs.meal"},
	{"at": "save / load", "use": "Mod638Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var copy: Mod638Copy = null
var deed := EnterNodeDeed.new()
var notes: Array[String] = []
var adjust: Array[String] = []
var rows: Array = []
var acts: Array = []
var heard: Array = []
## 本局（按 run_id）真到过的点：给信仰分类看「未结事件再入」
var arrived: Dictionary = {}
var screens := 0
var pendings := 0
var _wired_flow := false
var meal_ids: Array = []


static func save(cfg: Mod638Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod638Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod638Config.from({})
	return Mod638Config.from(m["cfg"])


## 开关关 / 写坏：只回原因；开：逐次到达表 + 副本
static func look(cfg: Mod638Config, p_rows: Array) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "rows": p_rows.duplicate(true)}


#region 开局
## [param pot_ids] 锅里摆的食材（空 = 空腹出征）
static func open(make: Callable, prefix: String, sd: int, entry: int, pot_ids: Array) -> Mod638Run:
	var r := Mod638Run.new()
	r.game = make.call(prefix)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
		r.flow.settings.leave_ground_warn = false
	r.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not r.flow.meta.temples.has(&"nature"):
		r.flow.meta.temples.append(&"nature")
	Pantheon.choose(r.flow.meta, &"nature")
	r.meal_ids = pot_ids.duplicate()
	r.begin(sd, entry)
	return r


## 食堂开张 + 锅里摆食材（布置）。锅先清空
func cook(pot_ids: Array) -> void:
	flow.meta.commissions.grants[String(Canteen.ID)] = true
	var pot: GridInventory = flow.meta.canteen.pot
	for it in pot.items():
		pot.remove((it as ItemInstance).uid)
	var n := 0
	for id in pot_ids:
		var def := flow.items.get_def(StringName(String(id)))
		if def == null:
			continue
		var inst := ItemInstance.create(def, 0)
		var placed := false
		for y in pot.size.y:
			for x in pot.size.x:
				if not placed and pot.can_place_item(inst, Vector2i(x, y), 0):
					placed = pot.place(inst, Vector2i(x, y), 0)
		if placed:
			n += 1
	adjust.append("食堂开张（委托 grants 记 canteen）、锅里摆 %s（摆下 %d 件）" % [str(pot_ids), n] if not pot_ids.is_empty() else "食堂开张、锅空着（空腹出征）")


## 开一局（换局同编号也走这里）
func begin(sd: int, entry: int) -> bool:
	cook(meal_ids)
	flow.next_run_seed = sd
	flow.new_run()
	var setup: Object = game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	if not meal_ids.is_empty() and setup.has_method("confirm_meal"):
		setup.call("confirm_meal")     # 出发页「这一锅」的确认键（同一入口）；不确认 = 宿主当空腹出征
	var went: bool = setup.call("depart")
	if went and flow.screen == GameFlow.Screen.EVENT and bool(flow.last_payload.get("briefing", false)):
		flow.close_briefing()
	run = flow.run
	if run == null:
		notes.append("没开成局")
		return false
	var ms := map()
	if run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if run.map.entry_ids.has(entry) else run.map.entry_ids[0])
	var lv := LevelModule.of(run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	run.set_module_enabled(&"hunters", false)
	if run.vitality != null:
		run.vitality.maximum = maxi(run.vitality.maximum, 9999)
		run.vitality.current = run.vitality.maximum
	var meal := meal_mod()
	copy = Mod638Copy.make(run.run_id, here(), meal != null and meal.has_meal(), meal.satiety if meal != null else 0)
	arrived = {here(): true}
	_wire()
	adjust.append("自由模式种子 %d、起点 %d、开局信仰 %s、关猎手、体力抬满 9999；出征饱腹 %d" % [sd, here(), String(run.active_faith_id()), meal.satiety if meal != null else -1])
	return true


func _wire() -> void:
	run.events.event_resolved.connect(func(n: MapNode, outcome: StringName, _d: Dictionary) -> void: heard.append({"sig": "resolved", "node": n.id, "outcome": String(outcome)}))
	run.events.event_pending.connect(func(n: MapNode, _def: EventDef) -> void:
		pendings += 1
		heard.append({"sig": "event_pending", "node": n.id}))
	run.travel.moved.connect(func(i: MoveIntent, first: bool) -> void: heard.append({"sig": "moved", "to": i.to_id, "first": first}))
	run.travel.arrival_cancelled.connect(func(i: MoveIntent, first: bool) -> void: heard.append({"sig": "cancelled", "to": i.to_id, "first": first}))
	var meal := meal_mod()
	if meal != null:
		meal.satiety_changed.connect(func(s: int) -> void: heard.append({"sig": "satiety", "left": s}))
		meal.ended.connect(func() -> void: heard.append({"sig": "meal_ended"}))
		meal.warned.connect(func(s: int) -> void: heard.append({"sig": "meal_warned", "left": s}))
	if not _wired_flow:
		_wired_flow = true
		flow.screen_changed.connect(func(s: int, _p: Dictionary) -> void:
			if s == GameFlow.Screen.EVENT:
				screens += 1)


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func meal_mod() -> MealModule:
	return run.module(MealModule.ID) as MealModule if run != null else null


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


func node_state(id: int) -> Dictionary:
	var n := run.map.get_node(id)
	return {"visited": n.is_visited(), "revisit": bool(n.content.get("revisit_event", false)), "type": String(n.type), "eff": String(NodeEvents.effective_type(n))}


## 这一锅此刻给的加成（新起一份 RunContext 只喂 meal.modify；不写正式状态）
func buffs() -> Dictionary:
	var meal := meal_mod()
	if meal == null:
		return {}
	var ctx := RunContext.new()
	meal.modify(ctx)
	var rg := meal.regen_hp()
	return {"stat_bonus": ctx.stat_bonus.duplicate(), "stat_mult": ctx.stat_mult.duplicate(), "carry": ctx.carry_capacity_bonus, "carry_mult": ctx.carry_capacity_mult,
		"regen": [rg.x, rg.y], "capacity": run.carry_capacity()}


func snap() -> Dictionary:
	var meal := meal_mod()
	return {"at": here(), "screen": screen_name(), "clock": run.travel.clock.total, "exploration": run.travel.exploration, "history": run.travel.history.size(),
		"satiety": meal.satiety if meal != null else -1, "fed": meal != null and meal.is_fed(), "grace": meal != null and meal.carry_grace, "buffs": buffs(),
		"faith": run.faith_power.points_of(run.active_faith_id()) if run.faith_power != null else -1, "screens": screens, "pendings": pendings,
		"rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


func option_classes() -> Array[String]:
	var out: Array[String] = []
	var def := run.events.pending_event()
	if def == null:
		return out
	for o in def.options:
		var cs: Array[String] = []
		for oc in (o as EventOption).outcomes:
			if oc != null and oc.get_script() != null:
				cs.append(String(oc.get_script().get_global_name()))
		out.append("+".join(cs))
	return out
#endregion


#region 布置
## 把一个点改成岔路（布置：种子 9 近处没有岔路）
func make_junction(id: int) -> void:
	var n := run.map.get_node(id)
	adjust.append("点 %d 由 %s 改成岔路（布置）" % [id, String(n.type)])
	n.type = &"junction"
	n.content = {}
	if map().has_method("refresh"):
		map().call("refresh")
#endregion


#region 走与选
## 地图屏真实走一步，记这一次到达。[param expel] = 进点前挂起再驱逐（布置：替宿主的进点闸门返回真，再走猎手系统的驱逐入口）
func step(to_id: int, tag: String = "", expel: bool = false) -> Dictionary:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	var b := snap()
	var st0 := node_state(to_id)
	var n0 := heard.size()
	var before_arrived := arrived.has(to_id)
	var gate0: Callable = run.travel.arrival_gate
	if expel:
		run.travel.arrival_gate = func(_i: MoveIntent, _f: bool) -> bool: return true
	var ok: bool
	if expel:
		ok = run.step_to(to_id)     # 布置：走 RunState 同一入口但不经流程的 _flush（_flush 会在没猎手事件时立刻 resume_arrival）
	else:
		ok = map().call("step", to_id)
		tick()
	if expel:
		var held := run.travel.is_holding()
		if held:
			adjust.append("驱逐：进点挂起后走 %s" % expel_back())
		else:
			notes.append("驱逐：进点没挂起（%d）" % to_id)
		run.travel.arrival_gate = gate0
		tick()
	var a := snap()
	var hs := heard.slice(n0)
	var host_first: Variant = null
	var cancelled := false
	for h: Dictionary in hs:
		if String(h["sig"]) == "moved" and int(h["to"]) == to_id:
			host_first = bool(h["first"])
		elif String(h["sig"]) == "cancelled":
			cancelled = true
	var crow: Dictionary
	if cancelled:
		crow = copy.cancel(to_id)
	elif host_first != null:
		crow = copy.arrive(to_id)
		arrived[to_id] = true
	else:
		crow = {"node": to_id, "why": "no_move", "counted": false, "satiety": copy.satiety}
	var ntype := String(run.map.get_node(to_id).type)
	var fk := Mod638Faith.kind(host_first, before_arrived, ntype) if ok else ""
	var pl := Mod638Faith.payload(int(a["clock"]), host_first, ntype)
	var fr := Mod638Faith.readings(deed, fk, pl) if ok else {"host": 0, "actual": 0, "diff": 0}
	var row := {"k": rows.size() + 1, "tag": tag, "run": run.run_id, "node": to_id, "ok": ok, "host_first": host_first, "cancelled": cancelled, "arrived_before": before_arrived,
		"before": st0, "after": node_state(to_id), "at": a["at"],
		"satiety": [b["satiety"], a["satiety"]], "fed": [b["fed"], a["fed"]], "grace": [b["grace"], a["grace"]], "buffs": [b["buffs"], a["buffs"]],
		"copy": crow, "faith_kind": fk, "payload": pl, "deed": fr, "faith": [b["faith"], a["faith"]],
		"actions": int(a["clock"]) - int(b["clock"]), "clock": a["clock"], "exploration": [b["exploration"], a["exploration"]],
		"screens": int(a["screens"]) - int(b["screens"]), "pendings": int(a["pendings"]) - int(b["pendings"]), "screen": a["screen"], "options": option_classes(), "heard": hs,
		"rng_same": String(a["rng"]) == String(b["rng"])}
	rows.append(row)
	return row


## 驱逐：有猎手系统（关着也留着）就走它的 expel_player；没有就照它的三步做（取消挂起的进点、退回上一个点、记一笔路）
func expel_back() -> String:
	if run.retained_hunters != null:
		run.retained_hunters.expel_player()
		return "hunter_system"
	run.travel.cancel_arrival()
	var hist := run.travel.history
	if hist.size() >= 2:
		var to := hist[hist.size() - 2]
		run.travel.current_id = to
		hist.append(to)
	return "same_steps"


## 事件屏选含 [param cls] 结果的那一项（[param cls] 空 = 没有任何结果的那一项，休息点上是「不算用掉」）；记一笔选择
func choose(cls: String, tag: String = "") -> bool:
	var def := run.events.pending_event()
	if def == null:
		return false
	for i in def.options.size():
		var outs := (def.options[i] as EventOption).outcomes
		var hit := cls == "" and outs.is_empty()
		for o in outs:
			if o != null and o.get_script() != null and String(o.get_script().get_global_name()) == cls:
				hit = true
		if hit:
			var b := snap()
			var at := here()
			var ok := flow.choose_event(i)
			tick()
			var a := snap()
			acts.append({"after_row": rows.size(), "tag": tag, "node": at, "option": (def.options[i] as EventOption).label, "cls": cls, "ok": ok,
				"actions": int(a["clock"]) - int(b["clock"]), "satiety": a["satiety"], "state": node_state(at), "screen": a["screen"]})
			return ok
	return false


## 「先回地图」：休息点上是「不算用掉」那一项（没有结果）；别的门禁事件是 RevisitLater
func leave() -> bool:
	return choose("RevisitLater", "leave") or choose("", "leave")


## 结清休息点：休息一份 + 神坛一份（两份都用掉才标走过）。神坛这份按真实选项开神坛，再走神坛屏献祭的同一入口 AltarModule.offer
func finish_rest() -> bool:
	var a := choose("RestoreVitality", "rest") or choose("Proceed", "rest")
	var at := here()
	var b := choose("OpenAltar", "altar")
	var altar := AltarModule.of(run)
	if b and altar != null and altar.is_open():
		var inst := _offering()
		if inst != null:
			altar.offer([inst], run.map.get_node(at))
			adjust.append("神坛献祭：造一件 %s 直接交给 AltarModule.offer（神坛屏献祭同一入口）" % String(inst.def.id))
		flow.close_altar()
		tick()
	settle()
	return a and b and run.map.get_node(at).is_visited()


func _offering() -> ItemInstance:
	var def := run.active_faith()
	if def == null:
		return null
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		var d := flow.items.get_def(id)
		if d != null and not d.is_bag and def.offering_value(d) > 0:
			return ItemInstance.create(d, 0)
	return null


## 途中屏收回地图：事件选最后一项、别的叠层收起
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
