## MOD-614 真实一局的驱动：自由模式、奉自然之神（万神院的选择），走到一个搜索点，按事件屏的「搜」→ 搜索屏 → 关屏 →「再搜一次」
## 一路搜到遭遇；遭遇事件「有人来了」上选「迎战」停在战前准备屏，再按「交谈」/「开战」，或在事件上选「逃跑」。
## 每一下记：搜索会话（哪一个、开没开、搜了几次、遭遇、收获箱里待取的编号与亮过没有）、总账、点的访问状态、
## 等着开打的一场、战斗挂起 / 结束 / 跳过信号、会话结束原因、gift_n、地上与背包的编号；搜索原收获与交谈赠物按编号分开。
## 界面对象由测试 / 工具给的 make_game 造（make_game.call(prefix, keep)），这里只按方法名调。
## 构造：「动物交谈」直接记进已拿（不经升级选牌）；构造野兽遭遇（节点内容写死 encounter，宿主教程点同一条路）单列。
class_name Mod614Run
extends RefCounted

const KEY := "mod614"
const CHAPTER := &"free_mode"
const OPTION := &"talk"
const CARD := &"god_nature_talk"
const FAITH := &"nature"

const HOST_POINTS := [
	{"at": "core/run/node_events.gd _open_search / SearchSession.search", "use": "每搜一次先按遭遇曲线掷；中了这一次什么都翻不到，敌人由 encounter_builder 现造（节点内容写死的 encounter 优先，否则 _enemy_for(node, search, ambush:k)）"},
	{"at": "core/run/node_events.gd _close_search(encounter)", "use": "有「遇敌」事件就挂 search_encounter（迎战 / 逃跑），遭遇内容也记进 pending；会话留在 current_search"},
	{"at": "core/run/node_events.gd _after_option", "use": "迎战 → _battle_at(search)，开着 pause_before_battle 停战前屏；逃掉 → _finish_search(slipped) + 点用过"},
	{"at": "core/run/node_events.gd skip_pending_battle", "use": "交谈（自然之神）走这里：清待战；kind=search → _finish_search(slipped)；点用过；发 battle_skipped"},
	{"at": "core/run/node_events.gd _after_battle(search)", "use": "开战打赢 → 会话 resume、回「再搜 / 走」；打输 → _finish_search(encounter)、点用过、余波事件"},
	{"at": "core/run/node_events.gd _finish_search", "use": "searches_closed += 会话搜过的次数；current_search = null；发 search_closed(node, haul, reason)"},
	{"at": "core/run/run_state.gd drop_seen_haul（search_closed 上接）", "use": "收获箱里搜索屏亮过的落到地上（loot_seen = GameFlow.seen_loot）"},
	{"at": "core/run/game_flow.gd close_search", "use": "玩家关搜索屏：亮过的落地，再挂「再搜 / 走」事件"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd prebattle_actions / prebattle_apply", "use": "敌人 species = beast、不是核心点才给「交谈」；提交先抽赠物（gift_n +1）再 skip_pending_battle，成功才 give 落地"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
## 信号流水：{sig, ...}
var heard: Array[Dictionary] = []
var notes: Array[String] = []
var book: Array[Dictionary] = []
## 搜索屏亮出来的（search_shown 时收获箱里的）编号：搜索原收获
var finds: Array[int] = []
## 赠物编号（gifted）
var gifts: Array[int] = []
var target := -1
var card := true


static func save(cfg: Mod614Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod614Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod614Config.from({})
	return Mod614Config.from(m["cfg"])


## 开关关了 / 坏值：只回原因；开着：读数
static func look(cfg: Mod614Config, r: RunState, node_id: int) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var s := Mod614Track.snap(r, null, node_id)
	s["why"] = ""
	return s


#region 开局
static func open(p_make: Callable, p_prefix: String, sd: int, p_entry: int, p_card: bool = true) -> Mod614Run:
	var r := Mod614Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.card = p_card
	r.game = p_make.call(p_prefix, false)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
		r.flow.settings.leave_ground_warn = false
	r.flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	if not r.flow.meta.temples.has(FAITH):
		r.flow.meta.temples.append(FAITH)
	var chose := Pantheon.choose(r.flow.meta, FAITH)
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
		ms.call("pick_spawn", p_entry if r.run.map.entry_ids.has(p_entry) else r.run.map.entry_ids[0])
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
	if p_card and r.lv != null:
		r.lv.taken[String(CARD)] = 1
	r._wire()
	r.notes.append("布置：自由模式种子 %d、起点 %d、万神院选自然之神 %s、开局信仰 %s、关猎手、体力抬满 9999%s" % [sd, r.here(), "成功" if chose else "失败",
		String(r.run.selected_faith), "、「动物交谈」直接记进已拿" if p_card else "、不拿「动物交谈」"])
	return r


func _wire() -> void:
	var ev := run.events
	ev.search_opened.connect(func(n: MapNode, s: SearchSession) -> void:
		heard.append({"sig": "search_opened", "node": n.id, "session": s.get_instance_id()}))
	ev.search_shown.connect(func(n: MapNode, s: SearchSession) -> void:
		var got: Array[int] = []
		for it in s.last_new:
			got.append((it as ItemInstance).uid)
			if not finds.has((it as ItemInstance).uid):
				finds.append((it as ItemInstance).uid)
		heard.append({"sig": "search_shown", "node": n.id, "session": s.get_instance_id(), "done": s.searches_done, "new": got}))
	ev.search_closed.connect(func(n: MapNode, haul: GridInventory, why: StringName) -> void:
		heard.append({"sig": "search_closed", "node": n.id, "reason": String(why), "haul": Mod614Track.uids(haul)}))
	ev.battle_pending.connect(func(n: MapNode, type: StringName, content: Dictionary) -> void:
		heard.append({"sig": "battle_pending", "node": n.id, "type": String(type), "enemy": String(content.get("enemy", ""))}))
	ev.battle_finished.connect(func(n: MapNode, _r: BattleResult, won: bool) -> void:
		heard.append({"sig": "battle_finished", "node": n.id, "won": won}))
	ev.battle_skipped.connect(func(n: MapNode) -> void: heard.append({"sig": "battle_skipped", "node": n.id}))
	if lv != null:
		lv.gifted.connect(func(inst: ItemInstance, on_ground: bool) -> void:
			if inst != null:
				gifts.append(inst.uid)
			heard.append({"sig": "gifted", "uid": inst.uid if inst != null else -1, "def": String(inst.def.id) if inst != null and inst.def != null else "", "says_ground": on_ground}))


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower() if int(flow.screen) < GameFlow.Screen.size() else str(flow.screen)


## [param n] 帧（1/60 秒）
## 搜索屏开着时它的揭示也走一帧（headless 同步驱动里引擎不自己走帧；工具的真实段等真实帧，不经这里）
func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)
		var ov := overlay()
		if ov != null and is_instance_valid(ov) and int(flow.screen) == GameFlow.Screen.SEARCH:
			var lv_: Object = ov.get("_loot")
			if lv_ != null and is_instance_valid(lv_):
				lv_.call("_process", 1.0 / 60.0)
#endregion


#region 走
const AVOID := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]


## 到 [param to] 的路（不经商店 / 战斗 / 精英 / 核心 / 撤离 / 没去过的搜索点，目标除外）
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


## 没去过的搜索点，按路程近远
func searches_near() -> Array[int]:
	var out: Array[int] = []
	var dist := {}
	for n in run.map.nodes.values():
		var nd := n as MapNode
		if nd.type != &"search" or nd.is_visited():
			continue
		var way := route_to_id(nd.id)
		if way.is_empty():
			continue
		dist[nd.id] = way.size()
		out.append(nd.id)
	out.sort_custom(func(a: int, b: int) -> bool: return dist[a] < dist[b] or (dist[a] == dist[b] and a < b))
	return out


## 地图屏走一步；途中屏（不是目标）用方法收回地图
func step(to_id: int) -> Dictionary:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	var ok: bool = map().call("step", to_id)
	tick()
	return {"to": to_id, "ok": ok, "screen": screen_name()}


## 走到 [param to]（途中屏收回地图），停在它的第一屏
func walk_to(to: int) -> Dictionary:
	var way := route_to_id(to)
	if way.is_empty():
		return {"ok": false, "why": "no_way"}
	for i in way.size() - 1:
		step(way[i])
		settle()
	var last := step(way[-1])
	return {"ok": here() == to, "way": way, "screen": last["screen"]}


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


func choose(cls: String) -> bool:
	var i := option_of(cls)
	return i >= 0 and flow.choose_event(i)
#endregion


#region 搜
## 搜索屏亮完（揭示动画走完）再关：[param reveal] 帧数；0 = 一亮就关
func close_screen(reveal: int) -> bool:
	tick(maxi(1, reveal))
	if int(flow.screen) != GameFlow.Screen.SEARCH:
		return false
	return flow.close_search()


## 在搜索点的事件屏上一路「搜 / 再搜一次」直到遭遇（停在「有人来了」）、搜满或 [param cap] 次。每次搜后看 [param reveal] 帧再关屏
func search_until_encounter(stage: String, reveal: int = 300, cap: int = 8) -> Dictionary:
	var rows: Array[Dictionary] = []
	for k in cap:
		if run.events.pending_event() == null:
			break
		if bool(run.events.pending.get("search_encounter", false)):
			break
		var row := record(stage + "·搜%d" % (k + 1), "choose_search", func() -> Variant: return choose("OpenSearch"))
		rows.append(row)
		if row["ret"] != true:
			break
		if bool(run.events.pending.get("search_encounter", false)) or not run.events.pending_battle.is_empty():
			break
		if int(flow.screen) == GameFlow.Screen.SEARCH:
			rows.append(record(stage + "·关屏%d" % (k + 1), "close_search", func() -> Variant: return close_screen(reveal)))
	return {"rows": rows, "met": bool(run.events.pending.get("search_encounter", false)) or not run.events.pending_battle.is_empty(),
		"enemy": Mod614Track.snap(run, flow, target)["encounter"]}
#endregion


#region 遭遇上的几种做法
func prebattle() -> Object:
	return overlay() if int(flow.screen) == GameFlow.Screen.PREBATTLE else null


func talk_button() -> Button:
	var ov := prebattle()
	return _find(ov as Node) if ov != null else null


static func _find(n: Node) -> Button:
	if n == null:
		return null
	if n is Button and n.has_meta("perk_option") and StringName(n.get_meta("perk_option")) == OPTION:
		return n as Button
	for c in n.get_children():
		var b := _find(c)
		if b != null:
			return b
	return null


func choose_fight(stage: String) -> Dictionary:
	return record(stage, "choose_fight", func() -> Variant: return choose("StartBattle"))


func choose_flee(stage: String) -> Dictionary:
	return record(stage, "choose_flee", func() -> Variant: return choose("FleeEncounter"))


func press_talk(stage: String, b: Button = null) -> Dictionary:
	var btn := b if b != null else talk_button()
	return record(stage, "press_talk", func() -> Variant:
		if btn == null or not is_instance_valid(btn):
			return "no_button"
		btn.pressed.emit()
		return "pressed")


func press_fight(stage: String) -> Dictionary:
	var ov := prebattle()
	return record(stage, "press_fight", func() -> Variant: return ov.call("start_battle") if ov != null else "no_screen")


func direct_talk(stage: String) -> Dictionary:
	return record(stage, "flow_smite", func() -> Variant: return flow.smite(OPTION))


## 打完 / 交谈完的叠层看完（回放、战利品收起），停在事件或地图
func after(stage: String) -> Dictionary:
	return record(stage, "settle_overlays", func() -> Variant:
		var did: Array[String] = []
		for i in 12:
			if int(flow.screen) in [GameFlow.Screen.MAP, GameFlow.Screen.EVENT, GameFlow.Screen.SEARCH, GameFlow.Screen.PREBATTLE]:
				break
			did.append(screen_name())
			if int(flow.screen) == GameFlow.Screen.RANSOM:
				flow.refuse_ransom()
			elif not flow.hide_overlay():
				flow.resume()
			tick()
		return did)


func record(stage: String, how: String, act: Callable) -> Dictionary:
	var row := {"stage": stage, "how": how, "screen_before": screen_name(), "button": talk_button() != null}
	var a := Mod614Track.snap(run, flow, target)
	var h0 := heard.size()
	var ret: Variant = act.call()
	tick()
	var b := Mod614Track.snap(run, flow, target)
	row["ret"] = ret
	row["screen_after"] = screen_name()
	row["heard"] = heard.slice(h0)
	row["before"] = a
	row["after"] = b
	row["delta"] = Mod614Track.delta(a, b)
	book.append(row)
	return row
#endregion


#region 构造
## 构造野兽遭遇：节点内容写死 encounter（宿主教程点同一条路，encounter_builder 先用它）；敌人用宿主 _enemy_for 现造、换随机数直到 species = beast。
## 遇敌时机仍由这个点自己的遭遇曲线掷。返回敌人 id（造不出空）
func plant_beast(node_id: int) -> String:
	var nd: MapNode = run.map.get_node(node_id)
	if nd == null:
		return ""
	for k in 200:
		var c: Dictionary = run.events._enemy_for(nd, &"search", run.events._rng_for(nd, "mod614_beast:%d" % k))
		var d: Variant = run.events.enemies.enemy(StringName(String(c.get("enemy", ""))))
		if d != null and d.species == &"beast":
			nd.content["encounter"] = c
			notes.append("构造：点 %d 的内容写死遭遇 %s（第 %d 次换随机数造出的野兽）；遇敌时机照这个点的遭遇曲线" % [node_id, String(c["enemy"]), k + 1])
			return String(c["enemy"])
	return ""
#endregion


#region 存档退出再继续
## 存档退出、重造游戏屏读盘、继续；记录与编号表接着用
func reload() -> Mod614Run:
	var r2 := Mod614Run.new()
	r2.make = make
	r2.prefix = prefix
	r2.heard = heard
	r2.notes = notes
	r2.book = book
	r2.finds = finds
	r2.gifts = gifts
	r2.target = target
	r2.card = card
	var saved := flow.save_and_quit()
	close()
	r2.game = make.call(prefix, true)
	r2.flow = r2.game.get("flow")
	r2.game.get_script().set("fades_allowed", false)
	if r2.flow.settings != null:
		r2.flow.settings.ui_fades = false
		r2.flow.settings.leave_ground_warn = false
	var went := r2.flow.continue_run()
	r2.run = r2.flow.run
	if r2.run != null:
		r2.lv = LevelModule.of(r2.run)
		r2.run.set_module_enabled(&"hunters", false)
		r2._wire()
	r2.tick()
	notes.append("存档退出 %s、重造游戏屏读盘继续 %s，停在 %s" % [saved, went, r2.screen_name()])
	return r2
#endregion


#region 读
## 信号里某种的个数
static func count(sigs: Array, name: String) -> int:
	return sigs.filter(func(s: Dictionary) -> bool: return String(s["sig"]) == name).size()


## 搜索原收获与赠物此刻各在哪
func places() -> Dictionary:
	return {"finds": Mod614Track.where(run, finds), "gifts": Mod614Track.where(run, gifts)}


## 每个搜索点头几次搜索会不会遇敌、遇的是谁（在点的副本上按宿主同一套随机数现算，不动这一局）：[{node, at, enemy, species}]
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
		var row := {"node": nd.id, "at": -1, "enemy": "", "species": "", "dist": route_to_id(nd.id).size()}
		for k in s.max_total():
			ev._apply_kind(s, cp)
			var got := s.search()
			if got.is_empty():
				break
			var met: Dictionary = got["encounter"]
			if not met.is_empty():
				var en := StringName(String(met.get("enemy", "")))
				var d: Variant = ev.enemies.enemy(en)
				row["at"] = k + 1
				row["enemy"] = String(en)
				row["species"] = String(d.species) if d != null else ""
				break
		out.append(row)
	return out
#endregion
