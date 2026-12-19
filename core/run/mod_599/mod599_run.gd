## MOD-599 真实游戏屏的驱动：自由模式、进阶九、种子 7，关猎手。出生点往外一条只经普通点的三步路（标走过 = 布置），
## 侵蚀推到满档（布置：这三步都在侵蚀里），体力按逐段预告摆到「第一步就扣光 / 第一步后还剩 1 / 第三步正好扣光 / 走完还剩 1」。
## 玩家同一入口：连走（地图屏 walk_to / _walk_next）或单步（地图屏 step 逐个点）；动画开时 walk_to 只走同步那一步，
## 之后手动调 _walk_next 代替计时器到点。逐个信号记 phase、位置、体力、时钟、倒计时、道具侵蚀层数、损毁。
## 另在存档副本（RunSave 读回的独立 RunState）上：阶段检查挡不挡 step_to、直接 travel.apply 又会怎样。界面对象由测试 / 工具给的 make_game 造，这里只按方法名调。
class_name Mod599Run
extends RefCounted

const KEY := "mod599"
const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7
## 回头走过不会开屏的类型
const PLAIN := [&"battle", &"search", &"junction", &"event", &"random", &"resource", &"rest", &"elite", &"altar"]

const HOST_POINTS := [
	{"at": "ui/game/map_screen.gd walk_to / _walk_next", "use": "逐步 step；step 失败、走完不在地图屏、阶段不是 ON_MAP 都清掉余路；开动画时等棋子站定（计时器）再走下一步"},
	{"at": "ui/game/map_screen.gd step / _update_tooltip", "use": "flow.step_to；浮窗按 ActionPreview.of(run, 整条路) 报"},
	{"at": "core/run/run_state.gd step_to", "use": "phase 不是 ON_MAP / 有待开的战斗 / 付钱脱身 → 拒；否则 travel.step_to → _after_move（stepped 照发）"},
	{"at": "core/run/map_travel.gd apply", "use": "扣行动 → 侵蚀推进 → 途经点与目的地侵蚀结算 → 进点闸门 → _arrive（点事件、moved）；不看阶段"},
	{"at": "core/run/game_flow.gd _adopt", "use": "存档副本：照它补难度与 install_modules，接上侵蚀（不调 _adopt，原局不动）"},
	{"at": "core/run/erosion/erosion_field.gd settle", "use": "各效果过门（扣体力、道具侵蚀 +1 / 到上限损毁）；体力见底就 events.defeated(erosion)"},
	{"at": "core/run/action_preview.gd _preview", "use": "整条路累加：体力按剩余截断，但行动、倒计时、道具侵蚀照算到最后一步"},
	{"at": "core/run/game_flow.gd step_to", "use": "run.step_to 成了就存档、推屏"},
	{"at": "save / load", "use": "Mod599Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var anim := false
var notes: Array[String] = []
var ops: Array[Dictionary] = []
var line: Array[int] = []
var _fades_before := true
var _log: Array = []


static func save(cfg: Mod599Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod599Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod599Config.from({})
	return Mod599Config.from(m["cfg"])


static func look(cfg: Mod599Config, r: RunState, path: Array[int]) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var plan := Mod599Plan.rows(r, path)
	return {"why": "", "plan": plan, "judge": Mod599Plan.judge(plan)}


#region 开局
static func open(make_game: Callable, prefix: String, p_anim: bool) -> Mod599Run:
	var r := Mod599Run.new()
	r.anim = p_anim
	r.game = make_game.call(prefix)
	r.flow = r.game.get("flow")
	var gs: Object = r.game.get_script()
	r._fades_before = bool(gs.get("fades_allowed"))
	gs.set("fades_allowed", p_anim)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = p_anim
	for gch in r.flow.chapters:
		if gch.grants_unlock != &"":
			r.flow.meta.grant_unlock(gch.grants_unlock)
	for i in range(1, 10):
		r.flow.meta.grant_unlock(StringName("ascension_%d" % i))
	r.flow.next_run_seed = SEED
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var avail := r.flow.available_difficulties()
	for i in avail.size():
		if avail[i].id == DIFFICULTY:
			setup.call("choose_difficulty", i)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		return r
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", r.run.map.entry_ids[0])
	var lv := LevelModule.of(r.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	r.run.set_module_enabled(&"hunters", false)
	r.notes.append("布置：关猎手；动画%s" % ("开" if p_anim else "关"))
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.get_script().set("fades_allowed", _fades_before)
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func ok() -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP
#endregion


#region 读数
## 随身道具的侵蚀层数 {uid: 层}（没被侵蚀的不列）与件数
func layers() -> Dictionary:
	var out := {}
	if run.board == null:
		return out
	for inst in run.board.items():
		var n := ItemErosion.count(inst)
		if n > 0:
			out[inst.uid] = n
	return out


func snap() -> Dictionary:
	var cd := CountdownModule.of(run)
	var f := run.travel.erosion
	return {"phase": int(run.phase), "reason": String(run.end_reason), "at": run.travel.current_id, "clock": run.travel.clock.total,
		"countdown": cd.spent() if cd != null and cd.has_countdown() else -1, "bands": f.eroded_bands if f != null else -1,
		"vit": run.vitality.current if run.vitality != null else -1, "items": run.board.items().size() if run.board != null else 0,
		"layers": layers(), "screen": int(flow.screen), "walking": walking(), "save": RunSave.to_text(run).hash(),
		"rng": JSON.stringify(run.rng.to_dict()) if run.rng != null else ""}


func walking() -> bool:
	var m := map()
	return m != null and m.has_method("walking") and bool(m.call("walking"))


static func phase_name(p: int) -> String:
	for k in RunState.Phase.keys():
		if int(RunState.Phase[k]) == p:
			return String(k)
	return str(p)
#endregion


#region 信号
func _tap() -> Array:
	_log = []
	var cbs := [
		[run.stepped, func(id: int, why: StringName) -> void: _note("stepped", "%d %s" % [id, why])],
		[run.travel.moved, func(it: MoveIntent, first: bool) -> void: _note("moved", "%d→%d%s" % [it.from_id, it.to_id, " 头一回" if first else ""])],
		[run.travel.refused, func(it: MoveIntent, _why: String, code: StringName) -> void: _note("refused", "%d %s" % [it.to_id if it != null else -1, code])],
		[run.events.defeated, func(why: StringName) -> void: _note("defeated", String(why))],
		[run.phase_changed, func(p: int, why: StringName) -> void: _note("phase", "%s %s" % [phase_name(p), why])],
		[run.vitality.changed, func(cur: int, _mx: int, d: int, why: StringName) -> void: _note("vitality", "%+d → %d %s" % [d, cur, why])],
	]
	if run.travel.erosion != null:
		cbs.append([run.travel.erosion.applied, func(node: MapNode, _d: Variant) -> void: _note("erosion", "点 %d" % node.id)])
	for c in cbs:
		(c[0] as Signal).connect(c[1])
	return cbs


func _untap(cbs: Array) -> void:
	for c in cbs:
		if (c[0] as Signal).is_connected(c[1]):
			(c[0] as Signal).disconnect(c[1])


func _note(sig: String, what: String) -> void:
	_log.append({"sig": sig, "what": what, "phase": phase_name(int(run.phase)), "at": run.travel.current_id, "vit": run.vitality.current,
		"clock": run.travel.clock.total, "layers": layers().size()})
#endregion


#region 布置
## 出生点往外 n 步、只经回头不开屏的点、每步至少 1 行动点（不含脚下）
func plain_line(n: int) -> Array[int]:
	var start := run.travel.current_id
	var prev := {start: -1}
	var depth := {start: 0}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if int(depth[at]) == n:
			var out: Array[int] = []
			var b := at
			while b != start:
				out.push_front(b)
				b = int(prev[b])
			return out
		for nb in MapNavigator.available_moves(run.map, at):
			var it := MapNavigator.resolve_step(run.map, at, nb)
			if it == null or prev.has(nb) or it.action_cost < 1 or not PLAIN.has(NodeEvents.effective_type(run.map.get_node(nb))):
				continue
			prev[nb] = at
			depth[nb] = int(depth[at]) + 1
			queue.append(nb)
	return [] as Array[int]


## 三步路标走过、侵蚀推到满档（这三步都在侵蚀里）；返回布好了没有
func lay(n: int = 3) -> bool:
	line = plain_line(n)
	if line.size() != n:
		notes.append("出生点往外没有 %d 步的普通路" % n)
		return false
	for id in line:
		run.travel.mark_visited(id)
	var f := run.travel.erosion
	if f == null or f.mechanic == null:
		notes.append("这一局没有侵蚀")
		return false
	f.eroded_bands = f.max_band
	notes.append("布置：路 %s 标走过；侵蚀推到满档 %d（各点侵蚀档 %s）" % [str(line), f.max_band, str(line.map(func(id: int) -> int: return run.map.get_node(id).erosion_band))])
	return true


## 背包里放 [param n] 件能被侵蚀的普通道具（id 序第一批能放进去的），各预置 [param preset] 层（上限 3）：再侵蚀一次就到上限损毁。返回放进去的 uid
func arm(n: int, preset: int) -> Array[int]:
	var out: Array[int] = []
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		if out.size() >= n:
			break
		var def := flow.items.get_def(id)
		if def == null or def.is_bag:
			continue
		var inst := ItemInstance.create(def, 0)
		if not ItemErosion.eligible(inst):
			continue
		var placed := false
		for y in 12:
			for x in 12:
				if not placed and run.board.can_place_item(inst, Vector2i(x, y), 0):
					placed = run.board.place(inst, Vector2i(x, y), 0)
		if placed:
			for i in preset:
				ItemErosion.add(inst)
			out.append(inst.uid)
	notes.append("布置：背包放 %d 件可被侵蚀的道具 %s，各预置侵蚀 %d / 3" % [out.size(), str(out.map(func(u: int) -> String: return String(run.board.get_item(u).def.id))), preset])
	return out


## 体力摆到 [param v]（上限不够先抬）
func set_vit(v: int) -> void:
	if run.vitality.maximum < v:
		run.vitality.maximum = v
	run.vitality.current = v
#endregion


#region 一次走
## [param how]：walk = 连走；single = 一步一步点。预告前后核存档 / 随机流不动
func go(name: String, tag: String, how: String) -> Dictionary:
	var s0 := snap()
	var plan := Mod599Plan.rows(run, line)
	var again := Mod599Plan.rows(run, line)
	var s0b := snap()
	var op := {"name": name, "tag": tag, "how": how, "anim": anim, "path": line.duplicate(), "plan": plan, "judge": Mod599Plan.judge(plan), "before": s0,
		"preview_same": str(plan) == str(again), "preview_save_same": s0["save"] == s0b["save"], "preview_rng_same": s0["rng"] == s0b["rng"]}
	var cbs := _tap()
	var m := map()
	var clicks: Array = []
	if how == "walk":
		op["went"] = bool(m.call("walk_to", line[line.size() - 1]))
		op["walking_after_call"] = walking()
		# 动画开：计时器没到点；这里替它把余下几步按时调 _walk_next（与计时器回调同一个函数）
		var guard := 0
		while walking() and guard < 10:
			guard += 1
			var before := _log.size()
			m.call("_walk_next")
			clicks.append({"timer": guard, "new_signals": _log.size() - before, "walking": walking()})
	else:
		for id in line:
			var before := _log.size()
			var took := bool(m.call("step", id))
			clicks.append({"to": id, "took": took, "new_signals": _log.size() - before, "phase": phase_name(int(run.phase))})
	_untap(cbs)
	var s1 := snap()
	op["after"] = s1
	op["log"] = _log.duplicate()
	op["clicks"] = clicks
	return _judge(op)


func _judge(op: Dictionary) -> Dictionary:
	var s0: Dictionary = op["before"]
	var s1: Dictionary = op["after"]
	var steps := 0
	var defeats := 0
	var erosions := 0
	var after_defeat: Array[String] = []
	var dead := false
	for e: Dictionary in op["log"]:
		match String(e["sig"]):
			"stepped": steps += 1
			"defeated": defeats += 1
			"erosion": erosions += 1
		if dead:
			after_defeat.append("%s %s" % [e["sig"], e["what"]])
		if String(e["sig"]) == "defeated":
			dead = true
	var j: Dictionary = op["judge"]
	op["steps"] = steps
	op["defeats"] = defeats
	op["erosions"] = erosions
	op["after_defeat"] = after_defeat
	op["stop_node"] = int(s1["at"])
	op["actions"] = int(s1["clock"]) - int(s0["clock"])
	op["countdown"] = int(s1["countdown"]) - int(s0["countdown"]) if int(s0["countdown"]) >= 0 else -1
	op["vit_spent"] = int(s0["vit"]) - int(s1["vit"])
	op["items_lost"] = int(s0["items"]) - int(s1["items"])
	var lay_n := 0
	for uid in s1["layers"]:
		lay_n += int(s1["layers"][uid]) - int((s0["layers"] as Dictionary).get(uid, 0))
	op["layers_added"] = lay_n
	op["phase_end"] = phase_name(int(s1["phase"]))
	op["reason_end"] = String(s1["reason"])
	if not j.is_empty():
		var rows_: Array = op["plan"]["rows"]
		var upto: Dictionary = rows_[int(j["stop"]) - 1]
		op["stop_ok"] = steps == int(j["stop"])
		op["actions_ok"] = int(op["actions"]) == int(upto["cum_actions"])
		op["countdown_ok"] = int(op["countdown"]) == int(upto["cum_countdown"])
		op["vit_ok"] = int(op["vit_spent"]) == int(upto["cum_vit"])
	ops.append(op)
	return op
#endregion


#region 存档副本上直接调底层
## 走之前的存档读回一个独立 RunState（[param text0]），照同一条路用 step_to 逐步走到战败（与原局比停点、体力、道具侵蚀）；
## 然后 step_to（有阶段检查）与 travel.apply（没有）各再走一步。原局不动
func copy_replay(text0: String, op: Dictionary) -> Dictionary:
	var c := RunSave.from_text(text0, flow.items, flow.enemies, flow.sets)
	if c == null:
		op["copy"] = {"made": false}
		return op["copy"]
	var raw := c.travel.erosion
	var out := {"made": true, "raw_wired": raw != null and raw.run == c and raw.mechanic != null}
	# 存档读回只装本体模块；难度机制（侵蚀在里面）要持有方按 id 找回难度再装一次。照 GameFlow._adopt 的这两行补上，不接管 flow
	if c.difficulty == null and c.difficulty_id != &"":
		c.difficulty = c.resolve_difficulty(flow.difficulty_of(c.difficulty_id))
		c.install_modules()
	if c.events != null:
		c.events.difficulty_def = c.difficulty
		c.events.enemy_hp_mult = c.enemy_hp_mult()
		c.events.enemy_stamina_mult = c.enemy_stamina_mult()
	var f := c.travel.erosion
	out["erosion_wired"] = f != null and f.run == c and f.mechanic != null
	op["copy"] = out
	var defeats := [0]
	var whys: Array[String] = []
	c.events.defeated.connect(func(why: StringName) -> void:
		defeats[0] += 1
		whys.append(String(why)))
	var applied := [0]
	if f != null:
		f.applied.connect(func(_n: MapNode, _d: Variant) -> void: applied[0] += 1)
	var path: Array = op["path"]
	var walked := 0
	for id in path:
		if c.phase != RunState.Phase.ON_MAP:
			break
		if not c.step_to(int(id)):
			break
		walked += 1
	var s1: Dictionary = op["after"]
	out["walked"] = walked
	out["same_stop"] = c.travel.current_id == int(s1["at"]) and walked == int(op["steps"])
	out["same_vit"] = c.vitality.current == int(s1["vit"])
	out["same_items"] = (c.board.items().size() if c.board != null else 0) == int(s1["items"])
	out["phase"] = phase_name(int(c.phase))
	if c.phase == RunState.Phase.ON_MAP:
		return out
	var at := c.travel.current_id
	var i := path.find(at)
	var next := int(path[i + 1]) if i >= 0 and i + 1 < path.size() else int(path[maxi(0, i - 1)])
	out["from"] = at
	out["to"] = next
	out["dest_eroded"] = f != null and f.is_eroded(c.map.get_node(next))
	var d0: int = defeats[0]
	var a0: int = applied[0]
	var v0 := c.vitality.current
	var k0 := c.travel.clock.total
	var l0 := c.board.items().size() if c.board != null else 0
	var lay0 := _layer_sum(c)
	out["step_to"] = c.step_to(next)
	out["step_to_moved"] = c.travel.current_id != at
	var intent := MapNavigator.resolve_step(c.map, c.travel.current_id, next)
	out["apply"] = c.travel.apply(intent) if intent != null else false
	out["at_after"] = c.travel.current_id
	out["actions"] = c.travel.clock.total - k0
	out["vit_spent"] = v0 - c.vitality.current
	out["defeats"] = defeats[0] - d0
	out["defeat_why"] = whys.slice(d0)
	out["applied"] = applied[0] - a0
	out["items_lost"] = l0 - (c.board.items().size() if c.board != null else 0)
	out["layers_added"] = _layer_sum(c) - lay0
	out["phase_after"] = phase_name(int(c.phase))
	out["orig_same"] = RunSave.to_text(run).hash() == int(s1["save"])
	op["copy"] = out
	return out


static func _layer_sum(c: RunState) -> int:
	var n := 0
	if c.board != null:
		for inst in c.board.items():
			n += ItemErosion.count(inst)
	return n
#endregion


#region 场景
## 体力该摆多少：先抬高看逐段预告的每步扣体力 [s1, s2, s3]
func step_costs() -> Array[int]:
	set_vit(9999)
	var plan := Mod599Plan.rows(run, line)
	var out: Array[int] = []
	for r: Dictionary in plan["rows"]:
		out.append(int(r["vit"]))
	return out


## [param case_]：first（第一步就扣光）/ cont（第一步后剩 1，第二步扣光）/ exact（第三步正好扣光）/ finish（走完剩 1）
static func vit_for(case_: String, costs: Array[int]) -> int:
	var total := 0
	for c in costs:
		total += c
	match case_:
		"first": return costs[0]
		"cont": return costs[0] + 1
		"exact": return total
		_: return total + 1


## [param armed]：背包放两件预置 2 层的道具（再侵蚀一次就损毁）；否则开局原样（只有两个皮包，没有能被侵蚀的道具）
## [param back]：构造回头路 —— 先真走到第三步（体力抬高），侵蚀退一档，再往回走（第一步浅、后两步深）：第一步不侵蚀道具、后两步一定侵蚀
static func scene(make_game: Callable, case_: String, how: String, p_anim: bool, armed: bool = true, back: bool = false) -> Mod599Run:
	var r := open(make_game, "m599_%s_%s_%d_%d_%d" % [case_, how, int(p_anim), int(armed), int(back)], p_anim)
	if not r.ok() or not r.lay():
		return r
	if back:
		var home := r.run.travel.current_id
		r.set_vit(9999)
		for id in r.line:
			r.map().call("step", id)
		var f := r.run.travel.erosion
		f.eroded_bands = f.max_band - 1
		r.line = [r.line[1], r.line[0], home] as Array[int]
		r.notes.append("构造：先真走到 %d，侵蚀退到 %d 档，回头路 %s（各点侵蚀深度 %s）" % [r.run.travel.current_id, f.eroded_bands, str(r.line),
			str(r.line.map(func(id: int) -> int: return f.depth_of(r.run.map.get_node(id))))])
	if armed:
		r.arm(2, 2)
	var costs := r.step_costs()
	var v := vit_for(case_, costs)
	r.set_vit(v)
	r.notes.append("布置：每步预告扣体力 %s，体力摆到 %d（%s）" % [str(costs), v, case_])
	var text0 := RunSave.to_text(r.run)
	var op := r.go(case_, "自然路线 + 布置" + ("（背包放了可侵蚀道具）" if armed else "（开局原样，没有可侵蚀道具）"), how)
	r.copy_replay(text0, op)
	return r
#endregion
