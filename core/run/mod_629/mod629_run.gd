## MOD-629 真实游戏屏的驱动：自由模式，万神院选自然，「亲近自然」直接记进已拿（布置），关猎手，体力抬满。
## 地图屏真实 step 走路；事件屏按真实选项（「先回地图」= 不结清就走、休息 = 结清）；每一次到达分开记
## 到达、first_visit、走前走后 visited 与暂离标记、事件完成、奖励来源与增量、行动、倒计时、提示、饱腹、信仰点、探索步、累计；
## 副本按同一地点首次进入只奖一次重算（Mod629Credit.replay）。界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod629Run
extends RefCounted

const KEY := "mod629"
const CHAPTER := &"free_mode"
const NEAR := NatureCyclePerk.NEAR
const NEAR_UP := NatureCyclePerk.NEAR_UP
const NEAR_KEY := NatureCyclePerk.NEAR_KEY

const HOST_POINTS := [
	{"at": "core/run/map_travel.gd apply / _arrive", "use": "first_visit = 目的地还没标走过；头一回才交给点的事件，然后发 moved(first_visit)"},
	{"at": "core/run/node_events.gd 「先回地图」(ctx.revisit)", "use": "不标走过，只记 revisit_event；所以走回来时 first_visit 仍为真（不走 _arrived_again）"},
	{"at": "core/run/node_events.gd _visited", "use": "事件做完才标走过并擦掉暂离标记"},
	{"at": "core/run/modules/altar_module.gd _on_moved", "use": "moved 上逐个信仰效果 on_node_entered(first)，有字就发 noted（地图提示）"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd on_node_entered", "use": "拿了「亲近自然」、首访、平静类型且内容不是战斗：NEAR_KEY += 牌上的 hp（升级版看升级牌）；settle 战后清零"},
	{"at": "core/run/modules/meal_module.gd / core/run/run_state.gd travel credit", "use": "饱腹度、信仰「进入节点」也按 moved 的 first_visit 记"},
	{"at": "save / load", "use": "Mod629Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var notes: Array[String] = []
var adjust: Array[String] = []
var rows: Array = []
## 事件选择（不是到达）：选项、行动、倒计时、点的状态
var acts: Array = []
var heard: Array = []
var _mark_clear := false


static func save(cfg: Mod629Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod629Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod629Config.from({})
	return Mod629Config.from(m["cfg"])


## 开关关 / 写坏：只回原因；开：逐次到达表 + 副本
static func look(cfg: Mod629Config, p_rows: Array) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "rows": p_rows.duplicate(true), "copy": Mod629Credit.replay(p_rows)}


#region 开局
static func open(make: Callable, prefix: String, sd: int, entry: int, p_card: bool = true) -> Mod629Run:
	var r := Mod629Run.new()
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
	r.begin(sd, entry, p_card)
	return r


## 开一局（新局同编号也走这里）
func begin(sd: int, entry: int, p_card: bool = true) -> bool:
	flow.next_run_seed = sd
	flow.new_run()
	var setup: Object = game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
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
	lv = LevelModule.of(run)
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
	if lv != null and p_card:
		lv.taken[String(NEAR)] = 1
	_wire()
	adjust.append("自由模式种子 %d、起点 %d、开局信仰 %s、关猎手、体力抬满 9999%s" % [sd, here(), String(run.active_faith_id()), "、「亲近自然」直接记进已拿" if p_card else "、不拿「亲近自然」"])
	return true


func _wire() -> void:
	var altar := AltarModule.of(run)
	if altar != null:
		altar.noted.connect(func(t: String) -> void: heard.append({"sig": "noted", "text": t}))
	run.events.event_resolved.connect(func(n: MapNode, outcome: StringName, _d: Dictionary) -> void: heard.append({"sig": "resolved", "node": n.id, "outcome": String(outcome)}))
	run.travel.moved.connect(func(i: MoveIntent, first: bool) -> void: heard.append({"sig": "moved", "to": i.to_id, "first": first}))


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


## 升级（布置）：已拿里加「亲近自然」升级版
func upgrade() -> void:
	lv.taken[String(NEAR_UP)] = 1
	adjust.append("「亲近自然」升级版直接记进已拿（基础牌留着，宿主升级版要求先有基础牌）")


## 背包放几件道具（布置：开局只有两只包打不赢）
func arm(ids: Array) -> void:
	var n := 0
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
			n += 1
	adjust.append("背包放 %s（放下 %d 件）" % [str(ids), n])
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


func near() -> float:
	return float(lv.god_state.get(NEAR_KEY, 0.0)) if lv != null else 0.0


func node_state(id: int) -> Dictionary:
	var n := run.map.get_node(id)
	return {"visited": n.is_visited(), "revisit": bool(n.content.get("revisit_event", false)), "type": String(NodeEvents.effective_type(n))}


func snap() -> Dictionary:
	var cd := CountdownModule.of(run)
	var meal := run.module(&"meal") as MealModule
	return {"at": here(), "screen": screen_name(), "near": near(), "clock": run.travel.clock.total, "countdown": cd.left() if cd != null and cd.has_countdown() else -1,
		"satiety": meal.satiety if meal != null else -1, "faith": run.faith_power.points_of(&"nature") if run.faith_power != null else -1,
		"exploration": run.travel.exploration, "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else "", "vit": run.vitality.current if run.vitality != null else -1}


## 当前事件屏的选项（文字，看机会还在不在）
func options() -> Array[String]:
	var out: Array[String] = []
	var def := run.events.pending_event()
	if def == null:
		return out
	for o in def.options:
		out.append((o as EventOption).label)
	return out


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


#region 走与选
const AVOID := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]


func route_to_id(to: int, avoid: Array = AVOID) -> Array[int]:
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
			if not avoid.has(n.type):
				queue.append(nb)
	return []


## 地图屏真实走一步，记这一次到达
func step(to_id: int, tag: String = "") -> Dictionary:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	var b := snap()
	var st0 := node_state(to_id)
	var n0 := heard.size()
	var gate := Mod629Credit.host_gate(lv, run.map.get_node(to_id), not st0["visited"])
	var ok: bool = map().call("step", to_id)
	tick()
	var a := snap()
	var hs := heard.slice(n0)
	var first := false
	var hint := ""
	for h: Dictionary in hs:
		if String(h["sig"]) == "moved":
			first = bool(h["first"])
		elif String(h["sig"]) == "noted":
			hint = String(h["text"])
	var gain := float(a["near"]) - float(b["near"])
	var row := {"k": rows.size() + 1, "tag": tag, "run": run.run_id, "node": to_id, "ok": ok, "first_visit": first, "before": st0, "after": node_state(to_id),
		"gate": gate, "gain": gain, "near_before": b["near"], "near_after": a["near"], "cleared_before": _mark_clear,
		"source": (Mod629Credit.SRC_AGAIN if bool(st0["revisit"]) else Mod629Credit.SRC_FIRST) if gain > 0.0 else Mod629Credit.SRC_NONE,
		"actions": int(a["clock"]) - int(b["clock"]), "countdown": a["countdown"], "countdown_spent": int(b["countdown"]) - int(a["countdown"]) if int(b["countdown"]) >= 0 else -1,
		"satiety": [b["satiety"], a["satiety"]], "faith": [b["faith"], a["faith"]], "exploration": [b["exploration"], a["exploration"]],
		"hint": hint, "screen": a["screen"], "options": option_classes(), "heard": hs}
	row["zh"] = Mod629Credit.line(row, "zh")
	row["en"] = Mod629Credit.line(row, "en")
	_mark_clear = false
	rows.append(row)
	return row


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
			var n := run.map.get_node(at)
			acts.append({"after_row": rows.size(), "tag": tag, "node": at, "option": (def.options[i] as EventOption).label, "cls": cls, "ok": ok,
				"actions": int(a["clock"]) - int(b["clock"]), "countdown": a["countdown"], "near": a["near"], "vit": [b["vit"], a["vit"]],
				"state": node_state(at), "used_rest": bool(n.content.get("used_rest", false)), "used_altar": bool(n.content.get("used_altar", false)), "screen": a["screen"]})
			return ok
	return false


## 「先回地图」：休息点上是「不算用掉」那一项（没有结果）；别的门禁事件是 RevisitLater
func leave() -> bool:
	return choose("RevisitLater", "leave") or choose("", "leave")


## 结清休息点：休息一份 + 神坛一份（宿主 settle_rest：两份都用掉才标走过）。神坛这份按真实选项「献祭或特殊操作」开神坛，
## 再走神坛屏献祭的同一入口 AltarModule.offer（祭品是造的一件能献的道具，记进 adjust）；然后关神坛
func finish_rest() -> bool:
	var a := choose("RestoreVitality", "rest") or choose("Proceed", "rest")
	var at := here()
	var b := choose("OpenAltar", "altar")
	var altar := AltarModule.of(run)
	var got := {}
	if b and altar != null and altar.is_open():
		var inst := _offering()
		if inst != null:
			got = altar.offer([inst], run.map.get_node(at))
			adjust.append("神坛献祭：造一件 %s 直接交给 AltarModule.offer（神坛屏献祭同一入口）" % String(inst.def.id))
		flow.close_altar()
		tick()
	acts.append({"after_row": rows.size(), "tag": "offer", "node": at, "option": "AltarModule.offer %s" % JSON.stringify(got.get("count", 0)), "cls": "offer", "ok": int(got.get("count", 0)) > 0,
		"actions": 0, "countdown": snap()["countdown"], "near": near(), "vit": [run.vitality.current, run.vitality.current], "state": node_state(at),
		"used_rest": bool(run.map.get_node(at).content.get("used_rest", false)), "used_altar": bool(run.map.get_node(at).content.get("used_altar", false)), "screen": screen_name()})
	settle()
	return a and b and run.map.get_node(at).is_visited()


## 一件这位神收的祭品（按编号找第一件献祭值 > 0 的）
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


## 战前屏开战，打完收回地图；宿主战后清零的，下一次到达标「之前清零」（给副本看）
func fight() -> Dictionary:
	var b := near()
	var ok := flow.start_battle()
	tick()
	settle()
	_mark_clear = _mark_clear or not lv.god_state.has(NEAR_KEY)
	return {"ok": ok, "near_before": b, "near_after": near(), "phase": String(RunState.Phase.keys()[int(run.phase)])}
#endregion
