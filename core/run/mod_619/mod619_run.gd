## MOD-619 真实游戏屏的驱动：自由模式，万神院选神（自然 / 对照蛮神），「亲近自然」直接记进已拿（或不拿），关猎手，体力抬满。
## 地图屏走到非战斗点（首访累计 NEAR_KEY），再走到战斗点：事件屏 / 战前屏按真实入口开战、逃跑、交谈、秒杀；
## 每一下记 NEAR_KEY、编译出的生命上限与常驻加成、战前屏属性签、实战开场生命上限、结算信号，以及下一次编译。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod619Run
extends RefCounted

const KEY := "mod619"
const CHAPTER := &"free_mode"
const NEAR := NatureCyclePerk.NEAR
const NEAR_KEY := NatureCyclePerk.NEAR_KEY
const SMITE := &"god_brute_smite"

const HOST_POINTS := [
	{"at": "core/run/faith/perks/nature_cycle_perk.gd on_node_entered", "use": "首访非战斗点（event / search / shop / rest / random，内容不是战斗）且拿了牌：NEAR_KEY += 牌上的 hp"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd compile_into", "use": "NEAR_KEY > 0：开战基线生命上限 ADD，记一条常驻加成（战前屏「特殊」里那一条）"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd settle", "use": "result.final 为空就整段跳过（不消耗）；否则 erase(NEAR_KEY)"},
	{"at": "core/run/modules/level_module.gd _on_battle", "use": "battle_finished 上，奉的是自然（god() == nature）才调 settle；赢输都调"},
	{"at": "core/run/node_events.gd _fight / smite_pending_battle / skip_pending_battle", "use": "真打 = BattleSim 结果（final 有）；秒杀 = 空 BattleResult 也发 battle_finished；跳过（交谈 / 脱身）不发 battle_finished"},
	{"at": "core/run/faith/perks/smite_perk.gd", "use": "秒杀按钮只在蛮神信仰的效果里（神罚牌），同一局只奉一位神"},
	{"at": "ui/game/prebattle_screen.gd / ui/widgets/stats_strip.gd", "use": "战前屏玩家属性签：生命 = spec.max_hp_int()，特殊 = 常驻加成"},
	{"at": "save / load", "use": "Mod619Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var faith: StringName = &"nature"
var card := true
## 关掉明细（开关 off）：只记结果，不读编译与战前屏
var trace := true
var notes: Array[String] = []
var heard: Array = []
var book: Array = []
var _god_changes := 0


static func save(cfg: Mod619Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod619Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod619Config.from({})
	return Mod619Config.from(m["cfg"])


## 开关关 / 写坏：只回原因，不读局面
static func look(cfg: Mod619Config, r: RunState) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var l := LevelModule.of(r) if r != null else null
	return {"why": "", "near": float(l.god_state.get(NEAR_KEY, 0.0)) if l != null else 0.0}


#region 开局
static func open(make: Callable, prefix: String, sd: int, entry: int, p_card: bool = true, p_faith: StringName = &"nature", extra: Array = [], p_trace: bool = true) -> Mod619Run:
	var r := Mod619Run.new()
	r.card = p_card
	r.faith = p_faith
	r.trace = p_trace
	r.game = make.call(prefix)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
		r.flow.settings.leave_ground_warn = false
	r.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not r.flow.meta.temples.has(p_faith):
		r.flow.meta.temples.append(p_faith)
	var chose := Pantheon.choose(r.flow.meta, p_faith)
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
	r.lv = LevelModule.of(r.run)
	if r.lv != null:
		r.lv.qual_done = maxi(r.lv.qual_done, r.lv.rules().qual_slots_at(1) - (1 if r.lv.opening_skipped() else 0))
		r.lv.offer_ids.clear()
		r.lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = r.run.vitality.maximum
	if r.lv != null:
		if p_card and p_faith == &"nature":
			r.lv.taken[String(NEAR)] = 1
		if p_faith == &"brute":
			r.lv.taken[String(SMITE)] = 1
		for c in extra:
			r.lv.taken[String(c)] = 1
	r._wire()
	r.notes.append("布置：自由模式种子 %d、起点 %d、万神院选 %s %s、开局信仰 %s、关猎手、体力抬满 9999%s" % [sd, r.here(), String(p_faith), "成功" if chose else "失败",
		String(r.run.active_faith_id()), ("、「亲近自然」直接记进已拿" if p_card else "、不拿「亲近自然」") if p_faith == &"nature" else "、「神罚」直接记进已拿"])
	return r


func _wire() -> void:
	var ev := run.events
	ev.battle_pending.connect(func(n: MapNode, type: StringName, content: Dictionary) -> void:
		heard.append({"sig": "battle_pending", "node": n.id, "type": String(type), "enemy": String(content.get("enemy", "")), "near": near()}))
	ev.battle_finished.connect(func(n: MapNode, res: BattleResult, won: bool) -> void:
		heard.append({"sig": "battle_finished", "node": n.id, "won": won, "final_empty": res == null or res.final.is_empty(), "start_hp": start_hp(res), "end_hp": start_hp(res, "final"), "initial_empty": res == null or res.initial.is_empty(),
			"smite": bool(ev.last_battle.get("smite", false)), "near_seen": near()}))
	ev.battle_skipped.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_skipped", "node": n.id, "near": near()}))
	if lv != null:
		lv.god_state_changed.connect(func() -> void: _god_changes += 1)


func close() -> void:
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


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


func near() -> float:
	return float(lv.god_state.get(NEAR_KEY, 0.0)) if lv != null else 0.0


## 实战生命上限：开战瞬间（initial）/ 结算那一刻（final）己方资源池里生命的上限（空结果 = -1）
static func start_hp(res: BattleResult, at: String = "initial") -> int:
	if res == null:
		return -1
	var snap_: Dictionary = res.initial if at == "initial" else res.final
	var sides: Array = snap_.get("sides", [])
	if sides.is_empty():
		return -1
	var pools: Dictionary = (sides[0] as Dictionary).get("resources", {})
	for k in pools:
		if String(k) == "hp":
			return int((pools[k] as Array)[1])
	return -1


## 此刻编译一次（和开战同一条 player_spec）：生命上限与「亲近自然」那条常驻加成
func compiled() -> Dictionary:
	var spec := run.hooks.player_spec() if run != null else null
	if spec == null:
		return {"hp": -1, "notes": []}
	var names: Array[String] = []
	for p in spec.passives:
		names.append((p as PassiveNote).name)
	return {"hp": spec.max_hp_int(), "notes": names, "near_note": _near_note(spec)}


## 加生命上限的常驻加成（名字：效果），「亲近自然」那条就在里面
static func _near_note(spec: CombatantSpec) -> String:
	var out: Array[String] = []
	for p in spec.passives:
		var n := p as PassiveNote
		for m in n.mods:
			if (m as StatModifier).stat == BattleStats.MAX_HP:
				out.append(n.name + "：" + Glossary.mods_text(n.mods))
				break
	return " / ".join(out)


## 战前屏玩家属性签（不在战前屏 = 空）
func strip() -> Dictionary:
	if int(flow.screen) != GameFlow.Screen.PREBATTLE:
		return {}
	var ov := overlay()
	if ov == null or not is_instance_valid(ov):
		return {}
	var st: Object = ov.get("_player_strip")
	if st == null:
		return {}
	return {"hp": (st.call("texts", &"hp") as Array)[0], "special": String(st.call("tip_text", &"special"))}


func snap() -> Dictionary:
	if not trace:
		return {"at": here(), "screen": screen_name(), "phase": String(RunState.Phase.keys()[int(run.phase)]), "near": near(), "vit": run.vitality.current if run.vitality != null else -1,
			"rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}
	return {"at": here(), "screen": screen_name(), "phase": String(RunState.Phase.keys()[int(run.phase)]), "near": near(), "vit": run.vitality.current if run.vitality != null else -1,
		"compiled": compiled(), "strip": strip(), "god_changes": _god_changes, "rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


func record(how: String, before: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var row := {"how": how, "before": before, "after": snap()}
	row.merge(extra)
	book.append(row)
	return row
#endregion


#region 走
const AVOID := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]


## 到 [param to] 的路（不经商店 / 战斗 / 精英 / 核心 / 撤离，目标除外）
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


## 没去过的某类点，按路程近远
func nearest(types: Array, unvisited: bool = true) -> Array[int]:
	var out: Array[int] = []
	var dist := {}
	for n in run.map.nodes.values():
		var nd := n as MapNode
		if not types.has(NodeEvents.effective_type(nd)) or (unvisited and nd.is_visited()):
			continue
		var way := route_to_id(nd.id)
		if way.is_empty():
			continue
		dist[nd.id] = way.size()
		out.append(nd.id)
	out.sort_custom(func(a: int, b: int) -> bool: return dist[a] < dist[b] or (dist[a] == dist[b] and a < b))
	return out


func step(to_id: int) -> Dictionary:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	var b := near()
	var ok: bool = map().call("step", to_id)
	tick()
	return {"to": to_id, "ok": ok, "screen": screen_name(), "near_before": b, "near_after": near(), "type": String(NodeEvents.effective_type(run.map.get_node(to_id)))}


## 走到 [param to]（途中屏收回地图），停在它的第一屏；每一步记 NEAR_KEY 前后
func walk_to(to: int) -> Dictionary:
	var way := route_to_id(to)
	if way.is_empty():
		return {"ok": false, "why": "no_way", "steps": []}
	var steps: Array = []
	for i in way.size() - 1:
		steps.append(step(way[i]))
		settle()
	steps.append(step(way[-1]))
	return {"ok": here() == to, "way": way, "screen": screen_name(), "steps": steps}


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


func option_of(cls: String) -> int:
	var def := run.events.pending_event()
	if def == null:
		return -1
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o != null and o.get_script() != null and String(o.get_script().get_global_name()) == cls:
				return i
	return -1


func choose(cls: String) -> bool:
	var i := option_of(cls)
	var ok := i >= 0 and flow.choose_event(i)
	tick()
	return ok
#endregion


#region 一下
## 战前屏按「开战」（真打）；之后收回地图
func fight() -> Dictionary:
	var b := snap()
	var n0 := heard.size()
	var ok := flow.start_battle()
	tick()
	var mid := snap()
	var done := settle()
	return record("fight", b, {"ok": ok, "mid": mid, "settled": done, "heard": heard.slice(n0)})


## 战前屏的信仰按钮（秒杀 / 交谈），走流程入口 smite（和按钮同一条）
func press(option: StringName) -> Dictionary:
	var b := snap()
	var n0 := heard.size()
	var acts: Array = []
	var altar := AltarModule.of(run)
	if altar != null:
		for p in altar.perks():
			for a in (p as FaithPerk).prebattle_actions(run, StringName(String(run.events.pending_battle.get("type", "battle")))):
				acts.append(String(a["option"]))
	var ok := flow.smite(option)
	tick()
	var done := settle()
	return record("press:%s" % option, b, {"ok": ok, "actions": acts, "settled": done, "heard": heard.slice(n0)})


## 对照：空结果直接调（不经按钮、不看信仰）
func direct_smite() -> Dictionary:
	var b := snap()
	var n0 := heard.size()
	var ok := run.events.smite_pending_battle()
	flow.call("_flush")
	tick()
	var done := settle()
	return record("direct_smite", b, {"ok": ok, "settled": done, "heard": heard.slice(n0)})


## 事件屏选逃跑（战前返回）
func flee() -> Dictionary:
	var b := snap()
	var n0 := heard.size()
	var ok := choose("FleeEncounter")
	var done := settle()
	return record("flee", b, {"ok": ok, "settled": done, "heard": heard.slice(n0)})


## 搜索点的事件屏上一路「搜 / 再搜一次」直到遇敌（停在「有人来了」或战前屏）；每次搜后直接关屏
func search_until_encounter(cap: int = 8) -> Dictionary:
	var n := 0
	for k in cap:
		if run.events.pending_event() == null or bool(run.events.pending.get("search_encounter", false)) or not run.events.pending_battle.is_empty():
			break
		if not choose("OpenSearch"):
			break
		n += 1
		if int(flow.screen) == GameFlow.Screen.SEARCH:
			flow.close_search()
			tick()
	var met := bool(run.events.pending.get("search_encounter", false)) or not run.events.pending_battle.is_empty()
	return {"searches": n, "met": met, "screen": screen_name()}


## 事件屏进战前屏（「迎战」）
func to_prebattle() -> bool:
	if int(flow.screen) == GameFlow.Screen.PREBATTLE:
		return true
	if run.events.pending_event() != null:
		choose("StartBattle")
	return int(flow.screen) == GameFlow.Screen.PREBATTLE
#endregion


#region 布置
## 背包放几件道具（布置：开局只有两只包，打不赢任何一场）；放下的编号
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
	notes.append("布置：背包放 %s（放下 %d 件）" % [str(ids), out.size()])
	return out
#endregion
