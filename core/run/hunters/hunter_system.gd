## 猎手系统（069 伪 PVP，报告 071）：一局里所有猎手的回合、领地、感知、开打、战败后果、存档。
##
## 由 [HunterMechanic]（难度清单里的一个机制）装进一局：`run.hunters`。玩家每走一步它动一回合（134：在进点之前，[RunState] 的进点闸门里）：
## 该出现的出现（默认在离玩家最远的点）→ 每个活着的猎手按行动逻辑走几小步（只在自己领地里、不进别人的领地）→
## 进了感知范围提示一次 → 距离 ≤ 开打距离就**开打前先过事件屏**（迎战 / 逃跑），走的是事件层那条路（`NodeEvents.pending` + 合成的 [EventDef]）。
## 迎战：按当时的探索度现造敌人（和随机点同一条路），打赢猎手死、掉落率乘 `drop_mult`；打输执行这只猎手生成时选定的那一档（[HunterLossOption]，134）。
## 逃跑：按成功率掷，逃掉猎手歇几步，没逃掉扣体力然后照打。
##
## 随机数走 `RunRNG` 的 `hunters` 流，读档接着走和没存过一样。本类不认识具体的行动逻辑与后果 —— 它们是构件。
class_name HunterSystem
extends RefCounted

## 玩家进了它的感知范围（进入那一刻一次）
signal sensed(h: Hunter)
signal player_expelled(to_id: int)
signal changed()
## BAG-PACK-01：贪婪之囊到了上限，[param h] 下一步会多走一步
signal hurried(h: Hunter)
## CHEST-01：听见铃响，往那个点去了
signal heard(h: Hunter)
## HUNTER-04：不追人的猎手那儿有事要说一声（文案键）；翻他的板车
@warning_ignore("unused_signal")     # 由 ErrandHunter 发
signal told(key: String)
@warning_ignore("unused_signal")     # 同上
signal cart_opened()
## HUNTER-04：背着的羊把这件往外拱了一格
signal nudged(inst: ItemInstance)

const STREAM := &"hunters"
const ENCOUNTER_PREFIX := "hunter_encounter:"
const TYPE := &"hunter"
## 320 A10：追击累计攒到这么多多走一步
const CHASE_FULL := 100

var run: RunState = null
var config: HunterMechanic = null
## id → HunterDef（持有方给）
var defs: Dictionary = {}
var metric: MapMetric = null
var hunters: Array[Hunter] = []
var has_spawned: bool = false
## 134：上一场输掉时执行的档名（赢了 / 还没打是空）
var last_loss_id: StringName = &""
## 423: which hunter def the last fight was against (the bubble lines are keyed by it)
var last_fought: StringName = &""
var _next_uid: int = 1
## 正在和哪一名打
var _fighting: Hunter = null
## BAG-PACK-01 贪婪之囊：空 = 没到上限；due = 预告过，玩家下一步时最近的猎手多走一步；done = 这张图用过了
var greed: String = ""
const GREED_DUE := "due"
const GREED_DONE := "done"
## RIDGE-HUNTER-01：图上有单向路（雷鸣山径）。只有这时出生、移动、驻守才按「到不到得了」处理；双向图照旧
var one_way: bool = false


func setup(p_run: RunState, p_config: HunterMechanic, p_defs: Dictionary) -> void:
	run = p_run
	config = p_config
	defs = p_defs
	metric = MapMetric.new(run.map, config.metric if config != null else MapMetric.STEPS)
	one_way = has_one_way_roads(run.map)
	run.hooks.register(&"fight_hunter", fight)
	run.hooks.register(&"flee_hunter", flee)
	run.hooks.register(&"hunter_hear", hear)
	run.hooks.register(&"errand_deal", func(act: StringName) -> String: return ErrandHunter.deal(self, act))
	if run.travel != null:
		run.travel.crowd = func(to_id: int) -> int: return ErrandHunter.squeeze(run, to_id)
	if run.events != null and not run.events.battle_finished.is_connected(_on_battle):
		run.events.battle_finished.connect(_on_battle)
	if run.events != null:
		for id in defs:
			for o in (defs[id] as HunterDef).options():
				_encounter_def(defs[id], o)


func paused() -> bool:
	return run != null and run.module_paused(&"hunters")


## 236：这一局不要了（[method RunState.dispose]）—— 放掉对局的引用（局 ↔ 系统互相抓着，一局放不掉）
func dispose() -> void:
	run = null


#region 查询
func rng() -> RandomNumberGenerator:
	return run.rng.next(STREAM)


## 玩家现在的段位（只看步数）
func bracket() -> int:
	return config.bracket_of(step_count()) if config != null else 0


## 这个猎手现在该是几档：定义里按段位的表优先，没有就退回强度规则（探索度）
func strength_for(def: HunterDef, pool: EnemyPool, node: MapNode) -> int:
	var by_bracket := def.strength_for_bracket(bracket())
	if by_bracket >= 0:
		return pool.clamp_strength(by_bracket)
	var depth := float(EnemyPlacer.depths_of(run.map).get(node.id, 0.0))
	var rule: StrengthRule = def.strength_rule if def.strength_rule != null else pool.strength_rule
	var raw := rule.wanted(node, depth, run.chapter.difficulty, run.scale_id(), run.events.exploration()) if rule != null else 0
	return pool.clamp_strength(raw)


func step_count() -> int:
	return run.module_actions(&"hunters", run.travel.clock.total) if run.travel != null and run.travel.clock != null else 0


func player_node() -> int:
	return run.travel.current_id if run.travel != null else -1


func def_of(h: Hunter) -> HunterDef:
	return defs.get(h.def_id, null)


## 134：给玩家看的「输了会怎样」（悬浮说明）。被它感知过之后才说（作者：能事先看到，感知之后显示）；没感知是空串
func loss_hint(h: Hunter) -> String:
	if h == null or not h.sensed:
		return ""
	var option := loss_option_of(h)
	return option.summary() if option != null else ""


## 134：这只猎手输了给哪一档（生成时选定；旧存档没记按第一档）
func loss_option_of(h: Hunter) -> HunterLossOption:
	var def := def_of(h) if h != null else null
	return def.option_by_id(h.loss_id) if def != null else null


func by_uid(uid: int) -> Hunter:
	for h in hunters:
		if h.uid == uid:
			return h
	return null


func _on_battle(node: MapNode, _result: BattleResult, won: bool) -> void:
	if won and not paused() and node != null and run.map.has_node(node.id):
		ErrandHunter.fought(run, node.id)


func alive() -> Array[Hunter]:
	var out: Array[Hunter] = []
	for h in hunters:
		if h.alive:
			out.append(h)
	return out


func distance_to_player(h: Hunter) -> float:
	return metric.distance(h.node_id, player_node()) if player_node() >= 0 else INF


## 感知距离：定义里的数 × 上下文的倍率（角色技能、buff）
func sense_range(h: Hunter) -> float:
	var def := def_of(h)
	return (def.sense_range if def != null else 0.0) * run.buff_context().sense_mult


func senses_player(h: Hunter) -> bool:
	return distance_to_player(h) <= sense_range(h)


## 追你的猎手里玩家现在看得见的：一直可见的、进了 near_range 的、进了侦察距离的（上下文的 scout_range）。
## 不追人的一直看得见，用 [method ErrandHunter.of] 取
func visible_hunters() -> Array[Hunter]:
	var out: Array[Hunter] = []
	var scout := run.buff_context().scout_range
	for h in alive():
		var def := def_of(h)
		if def == null or h.is_errand():
			continue
		var d := distance_to_player(h)
		match def.visibility:
			HunterDef.Visibility.VISIBLE:
				out.append(h)
			HunterDef.Visibility.NEAR:
				if d <= maxf(def.near_range, scout):
					out.append(h)
			_:
				if scout > 0.0 and d <= scout:
					out.append(h)
	return out


func closest_to_player(options: Array[int], fallback: int) -> int:
	var best := fallback
	var best_d := metric.distance(fallback, player_node())
	for id in options:
		var d := metric.distance(id, player_node())
		if d < best_d:
			best = id
			best_d = d
	return best


func farthest_from_player(options: Array[int], fallback: int) -> int:
	var best := fallback
	var best_d := metric.distance(fallback, player_node())
	for id in options:
		var d := metric.distance(id, player_node())
		if d > best_d:
			best = id
			best_d = d
	return best


func random_of(options: Array[int]) -> int:
	return options[rng().randi_range(0, options.size() - 1)] if not options.is_empty() else -1


## 能走的相邻点：自己领地里的（领地空 = 整张图）、不是别人领地里的、没被别的猎手站着的
func allowed_moves(h: Hunter) -> Array[int]:
	var out: Array[int] = []
	for id in run.map.neighbors(h.node_id):
		if not h.territory.is_empty() and not h.territory.has(id):
			continue
		if one_way and (_off_limits(id) or metric.distance(id, player_node()) >= float(1 << 20)):
			continue     # RIDGE-HUNTER-01：单向图上不走到首领、撤离点，也不走到再也追不上玩家的地方
		var blocked := false
		for other in alive():
			if other == h:
				continue
			if other.node_id == id or (not other.territory.is_empty() and other.territory.has(id)):
				blocked = true
				break
		if not blocked and not ErrandHunter.scared_off(self, h, id):
			out.append(id)
	return out
#endregion


#region 回合
## 玩家走完一步：出现、移动、感知、开打
func on_player_step() -> void:
	if paused():
		return
	if run == null or run.is_over() or player_node() < 0:
		return
	var fresh := false
	if not has_spawned and step_count() >= (config.spawn_after_steps if config != null else 0):
		spawn()
		fresh = true     # 320 A10：出现的那一步不追击
	for h in alive():
		if h.uid == run.race.get("uid",-1):
			h.cooldown = maxi(0,h.cooldown-1)
			sync_race()
			continue
		if h.is_errand():
			ErrandHunter.step(self, h)
			continue
		if h.cooldown > 0:
			h.cooldown -= 1
			continue
		if h.stalled > 0:
			h.stalled -= 1     # ESCAPE-BAG-01：扔包引开了，这一次不走
			continue
		if SignalSmoke.burning(run) or TrophyModule.hunted(run):
			_close_in(h)
			continue
		if Night.hunter_rests(run, h, senses_player(h)):
			continue     # NIGHT-01
		_move(h)
		if not fresh:
			_chase(h)
	var pushed := ErrandHunter.nudge(run)
	if pushed != null:
		nudged.emit(pushed)
	_greed_step()
	_update_sense()
	check_engagement()
	changed.emit()


## 出现：数量按地图规模，位置默认离玩家（和已出现的猎手）最远、且离玩家至少 spawn_min_distance
func spawn() -> void:
	if paused():
		return
	has_spawned = true
	if config == null or config.hunter_ids.is_empty() or defs.is_empty():
		return
	var count := config.count_for(run.scale_id())
	var taken: Array[int] = [player_node()]
	for i in count:
		var def: HunterDef = defs.get(config.hunter_ids[i % config.hunter_ids.size()], null)
		if def == null:
			continue
		var home := _farthest_node(taken, config.spawn_min_distance)
		if i == 0 and not run.race.is_empty():
			home = run.race.route[0]
			run.race.uid = _next_uid
			run.race.next = step_count()+4
		if home < 0:
			break
		var h := Hunter.new()
		h.uid = _next_uid
		_next_uid += 1
		h.def_id = def.id
		h.node_id = home
		h.home_id = home
		h.territory = _territory_around(home, def.territory_radius)
		h.loss_id = def.pick_option(self)     # 134：战败结果档生成时就定，跟着存档
		h.local = LocalHunter.pick(run, h.uid)     # HUNTER-02
		var who := ErrandHunter.pick(run, def, h.uid) if h.local == &"" else &""     # HUNTER-04
		if who != &"":
			ErrandHunter.begin(self, h, who)
		hunters.append(h)
		taken.append(home)


## 离 [param taken] 里每个点都最远的点（比较的是到它们的最小距离），且离玩家至少 [param min_from_player]；没有满足的就放宽
func _farthest_node(taken: Array[int], min_from_player: float) -> int:
	if one_way:
		return _reachable_spawn(taken, min_from_player)
	var best := -1
	var best_d := -1.0
	var relaxed := -1
	var relaxed_d := -1.0
	for id in run.map.node_ids():
		if taken.has(id):
			continue
		var d := INF
		for t in taken:
			d = minf(d, metric.distance(id, t))
		if d > relaxed_d:
			relaxed = id
			relaxed_d = d
		if metric.distance(id, player_node()) >= min_from_player and d > best_d:
			best = id
			best_d = d
	return best if best >= 0 else relaxed


func _territory_around(home: int, radius: float) -> Array[int]:
	var out: Array[int] = []
	if radius <= 0.0:
		return out
	for id in run.map.node_ids():
		if metric.distance(home, id) <= radius:
			out.append(id)
	return out


func _move(h: Hunter) -> void:
	var def := def_of(h)
	if def == null or h.guarding:
		return
	for i in maxi(0, def.speed):
		if not _step(h, def):
			break
		h.moved += 1


## CHEST-01：[param node_id] 那个点响了一声 —— 最近的、走得动的猎手过去看，领地不再拦它。没有这样的猎手返回 false
func hear(node_id: int) -> bool:
	if paused():
		return false
	var best: Hunter = null
	for h in alive():
		var def := def_of(h)
		if def == null or def.speed <= 0 or h.guarding or h.is_errand() or h.uid == run.race.get("uid", -1):
			continue
		if best == null or metric.distance(h.node_id, node_id) < metric.distance(best.node_id, node_id):
			best = h
	if best == null:
		return false
	best.heard = node_id
	best.territory.clear()
	heard.emit(best)
	return true


## 听见铃响的朝那个点走；到了、或者感知到玩家了，就照自己的行动逻辑来
func _toward_noise(h: Hunter, options: Array[int]) -> int:
	if h.heard >= 0 and (h.heard == h.node_id or senses_player(h)):
		h.heard = -1
	if h.heard < 0:
		return -1
	var best := h.node_id
	for id in options:
		if metric.distance(id, h.heard) < metric.distance(best, h.heard):
			best = id
	return best


## EXTRACT-01：信号烟点着了 —— 不管领地和行动逻辑，抄近路朝玩家走一步。够得着了就不走；本来就不动的照旧不动
func _close_in(h: Hunter) -> void:
	var def := def_of(h)
	if def == null or h.guarding or def.speed <= 0 or distance_to_player(h) <= def.engage_range:
		return
	var home := h.territory
	h.territory = [] as Array[int]
	var options := allowed_moves(h)
	h.territory = home
	var next := closest_to_player(options, h.node_id)
	if next != h.node_id:
		h.node_id = next
		h.moved += 1


## CARGO-01：狗叫了一声 —— 最近的、走得动的猎手朝玩家走近一步
func lure_one() -> void:
	if paused():
		return
	var best: Hunter = null
	for h in alive():
		var def := def_of(h)
		if def == null or def.speed <= 0 or h.guarding or h.uid == run.race.get("uid", -1):
			continue
		if best == null or distance_to_player(h) < distance_to_player(best):
			best = h
	if best != null:
		_close_in(best)
		changed.emit()


## EXTRACT-01：信号烟点着的那一刻，每名猎手都知道人在哪
func see_player() -> void:
	if not paused():
		_update_sense()
		changed.emit()


## 按行动逻辑走一小步（只走合法的相邻点）。没走成返回 false
func _step(h: Hunter, def: HunterDef) -> bool:
	var options := allowed_moves(h)
	var next := _toward_noise(h, options)
	if next < 0:
		next = def.behavior.next_node(h, self, options) if def.behavior != null else h.node_id
	if next == h.node_id or not options.has(next):
		return false
	h.node_id = next
	return true


## 320 A10：这一档的追击加速（百分数；没有难度 = 0）
func chase_percent() -> int:
	return run.difficulty.hunter_chase_percent if run != null and run.difficulty != null else 0


## 320 A10 安全窗口：开打距离再往外几步以内不多走（0 = 只看开打距离；1 = 多走的那一步不会直接撞上）
func chase_window() -> float:
	return float(run.difficulty.hunter_chase_window) if run != null and run.difficulty != null else 0.0


## 320 A10：每次原本能走的机会（速度几就算几次）攒 [method chase_percent]，攒满一百多走一步。
## 原有那一步走完已经够得着玩家、或只差安全窗口那么远就不多走（留着）；没路可走也留着；有路时行动逻辑选了站着也算用掉；最多攒满一次，攒不出第二步
func _chase(h: Hunter) -> void:
	var pct := chase_percent()
	var def := def_of(h)
	if pct <= 0 or def == null or h.guarding or def.speed <= 0:
		return
	h.chase = mini(h.chase + pct * def.speed, CHASE_FULL)
	if h.chase < CHASE_FULL or distance_to_player(h) <= def.engage_range + chase_window() or allowed_moves(h).is_empty():
		return
	h.chase -= CHASE_FULL     # 多给的是一次机会：行动逻辑这一下选了站着也算用掉（和原有移动同一口径）
	if _step(h, def):
		h.chased += 1


## 贪婪之囊催得动的猎手：离玩家最近、没在歇、没驻守、不是抢补给的；没有 = null
func greed_target() -> Hunter:
	var best: Hunter = null
	for h in alive():
		var def := def_of(h)
		if def == null or def.speed <= 0 or h.cooldown > 0 or h.guarding or h.is_errand() or h.uid == run.race.get("uid", -1):
			continue
		if best == null or distance_to_player(h) < distance_to_player(best):
			best = h
	return best


func _greed_full() -> bool:
	return PackRules.greed_full(run.board, run.wallet.balance if run.wallet != null else 0)


## 预告的那一步到了就让它多走一步；钱花下去、把包收起来就不算数，下次到上限再预告。没有猎手就什么都不发生
func _greed_step() -> void:
	if greed == GREED_DONE:
		return
	var target := greed_target() if _greed_full() else null
	if target == null:
		greed = ""
	elif greed == GREED_DUE:
		var def := def_of(target)
		if distance_to_player(target) > def.engage_range:
			_step(target, def)
		greed = GREED_DONE
	else:
		greed = GREED_DUE
		hurried.emit(target)


## 猎手提示里的那一行；不是它 = 空串
func greed_hint(h: Hunter) -> String:
	return UiText.t("hunter.greed") if greed == GREED_DUE and _greed_full() and greed_target() == h else ""


func _update_sense() -> void:
	for h in alive():
		if h.is_errand():
			continue
		var now := senses_player(h) or SignalSmoke.burning(run) or TrophyModule.hunted(run)
		if now and not h.sensed:
			sensed.emit(h)
		h.sensed = now


## 有猎手够得着玩家就开打前过事件屏。玩家正忙（等着选的事件、开着的会话）时不打扰，等空了再问（[RunState.poke_hunters]）
func sync_race() -> void:
	if paused() or run == null or run.race.is_empty():
		return
	var s := run.race
	var h := by_uid(s.uid)
	if h == null or not h.alive:
		return
	SupplyRace.advance(s,step_count(),run.library_destination == s.target and player_node() == s.target)
	if s.phase == "gone":
		h.node_id = s.escape.back()
		h.alive = false
	else:
		h.node_id = SupplyRace.location(s)


func check_engagement() -> bool:
	sync_race()
	if paused():
		return false
	if run == null or run.is_over() or run.events == null or player_node() < 0:
		return false
	if not run.events.pending.is_empty() or run.events.current_search != null or run.events.current_shop != null \
			or not run.events.pending_battle.is_empty():
		return false
	if run.skills != null and run.skills.evading():
		return false     # 局内技能「躲避」（082）：这几步够不着
	for h in alive():
		var def := def_of(h)
		if def == null or h.cooldown > 0 or h.errand.has("met"):
			continue
		if distance_to_player(h) <= def.engage_range:
			_engage(h, def)
			return true
	return false


func _engage(h: Hunter, def: HunterDef) -> void:
	h.chase = 0     # 320 A10：撞上一次就清掉攒的，打完 / 逃掉不能立刻再追上来
	var node := run.current_node()
	if h.is_errand():
		h.errand["met"] = true
		run.events.set_pending(node, ErrandHunter.encounter(self, h), TYPE, {"hunter": h.uid})
		return
	var ev := _encounter_def(def, loss_option_of(h))
	run.events.set_pending(node, ev, TYPE, {"hunter": h.uid})


## 开打前的事件屏：迎战 / 逃跑（逃不掉的猎手没有第二项）。合成一次、登记在 NodeEvents.extra_defs 里（跟着 id 存档也找得回来）。
## 134：每一档一份（id 带档名），正文写「输了会怎样」，让「迎战还是逃跑」有依据（140：不带档的那份删了，老存档由 RunMigrations v3 → v4 处理）
func _encounter_def(def: HunterDef, option: HunterLossOption = null) -> EventDef:
	var id := StringName(ENCOUNTER_PREFIX + String(def.id) + ("/" + String(option.id) if option != null else ""))
	var own := RoleRun.of(run).hunter_options(run)     # 478：角色自己的办法
	if run.events.extra_defs.has(id) and own.is_empty():
		return run.events.extra_defs[id]
	var ev := EventDef.new()
	ev.id = id
	ev.title = Names.of(def) if def.display_name != "" else String(def.id)
	ev.text = Names.description_of(def) if def.description != "" else UiText.t("hunter.stares")
	if option != null and option.summary() != "":
		ev.text += UiText.t("hunter.loss_line") % option.summary()
	var fight_opt := EventOption.new()
	fight_opt.label = UiText.t("hunter.fight")
	fight_opt.outcomes.append(HunterFight.new())
	ev.options.append(fight_opt)
	if def.can_flee():
		var flee_opt := EventOption.new()
		flee_opt.label = UiText.t("hunter.flee") % (clampf(def.flee_chance + run.buff_context().flee_bonus, 0.0, 1.0) * 100.0)
		flee_opt.outcomes.append(HunterFlee.new())
		ev.options.append(flee_opt)
	# 136：角色有「脱身」：多一项，必定逃掉（次数与冷却和战前准备屏上同一本账；用不了时这一项锁着、写原因）
	var slip := _slip_skill()
	if slip != null:
		var slip_opt := EventOption.new()
		slip_opt.label = UiText.t("hunter.slip") % Names.of(slip)
		var ready := SkillReady.new()
		ready.skill = slip.id
		slip_opt.requires.append(ready)
		var out := HunterFlee.new()
		out.skill = slip.id
		slip_opt.outcomes.append(out)
		ev.options.append(slip_opt)
	ev.options.append_array(own)
	run.events.extra_defs[id] = ev
	return ev
#endregion


## 136：角色带的「脱身」技能（没有 = null）
func _slip_skill() -> RunSkill:
	if run == null or run.skills == null:
		return null
	for d in run.skills.defs:
		if d is SlipSkill:
			return d
	return null


#region 开打与后果
## 迎战：按当时的探索度现造敌人、打一场。返回赢没赢；输了执行这只猎手选定的那一档（134），档名记在 [member last_loss_id]
func fight(node: MapNode, uid: int, _ctx: EventContext) -> bool:
	if paused():
		return false
	var h := by_uid(uid)
	var def := def_of(h) if h != null else null
	if h == null or def == null:
		return false
	var content := build_content(h, node)
	if content.is_empty():
		return false
	RedSources.arm(content, run, rng())     # 281：猎手也可能拿着红武劣化版
	run.events.last_handled_id = node.id
	var loot_ctx := run._loot_context()
	loot_ctx.drop_mult *= def.drop_mult
	last_loss_id = &""
	last_fought = h.local if h.local != &"" and BarkDef.get_def(h.local) != null else def.id     # 本地的、不追人的说自己的话
	var racing: bool = uid == run.race.get("uid",-1)
	if racing:
		run.events.race_wounded = false
		run.events.race_cargo = run.race
	_fighting = h
	var won := run.events.fight_content(node, TYPE, content, loot_ctx, loss_cost_of(def))
	_fighting = null
	if racing:
		run.events.race_cargo = {}
	if won:
		h.alive = false
		if h.is_errand():
			ErrandHunter.beaten(run, h)
		if h.local != ErrandHunter.TENDER:     # HUNTER-BAG-01：收拾的人有自己的车
			run.events.leave_foe_chest(node, content, loot_ctx, hash("%d:foe_chest:%d" % [run.run_seed, h.uid]))
	else:
		var option := loss_option_of(h)
		last_loss_id = option.id if option != null else &""
		for o in (option.outcomes if option != null else [] as Array[HunterLossOutcome]):
			if run.is_over():
				break
			var outcome := o as HunterLossOutcome
			if outcome != null:
				outcome.apply(h, self)
		if racing and not run.is_over():
			SupplyRace.after_loss(run,h,run.events.race_wounded,step_count())
	changed.emit()
	return won


## 打赢猎手的尸体：不追人的那两位多掉自己的东西（[method RunState._won_corpse]）
func on_loot(corpse: GridInventory) -> void:
	if _fighting != null and _fighting.is_errand():
		ErrandHunter.spoils(run, _fighting, corpse)


## HUNTER-BAG-01：现在打赢 [param h] 能得几档的箱子（没有 = -1）
func chest_of(h: Hunter) -> int:
	var def := def_of(h) if h != null else null
	if def == null or h.local == ErrandHunter.TENDER:
		return -1
	var pool: EnemyPool = run.pool_by_id(def.enemy_pool) if def.enemy_pool != &"" else run.pool
	return run.events.foe_chest_rarity(strength_for(def, pool, run.current_node())) if pool != null else -1


## 逃跑：掷成功率。逃掉它歇几步；没逃掉扣体力、背虚弱（248），调用方接着开打。返回逃没逃掉
func flee(node: MapNode, uid: int, ctx: EventContext) -> bool:
	if paused():
		return false
	var h := by_uid(uid)
	var def := def_of(h) if h != null else null
	if h == null or def == null:
		return false
	var own := RoleRun.of(run).flee_hunter(run, uid, ctx.flee_skill) if ctx != null else -1     # 478
	if own >= 0:
		changed.emit()
		return own == 1
	var chance := clampf(def.flee_chance + run.buff_context().flee_bonus, 0.0, 1.0)
	if ctx != null and ctx.flee_skill != &"" and run.skills != null and run.skills.consume(ctx.flee_skill) == "":
		chance = 1.0     # 136：脱身
	# 248：和搜索遭遇、伏击同一把（[method NodeEvents.flee_roll]）：成功率、失败扣的体力、歇几步按这只猎手的定义；失败也背虚弱
	# 256：没逃掉先问求饶（开价按这只猎手这一档打赢的钱算）
	var pool: EnemyPool = run.pool_by_id(def.enemy_pool) if def.enemy_pool != &"" else run.pool
	var foe := {"strength": strength_for(def, pool, node)} if pool != null and node != null else {}
	var escaped := run.events.flee_roll(chance, def.flee_fail_vitality, rng(), ctx, spend_vitality, node, foe, TYPE)
	if escaped:
		h.cooldown = maxi(0, def.flee_cooldown)
	changed.emit()
	return escaped



## ESCAPE-BAG-01：扔掉逃生袋甩掉撞上来的这一名 —— 和逃跑掷成了一样歇几步，不掷、不扣体力；挂起的进点由之后的 [method RunState.poke_hunters] 接着进
func shake_off(h: Hunter) -> void:
	if h == null:
		return
	run.events.pending = {}
	var def := def_of(h)
	h.cooldown = maxi(1, def.flee_cooldown if def != null else 1)
	changed.emit()


## 360 第二批 A8：和猎手打输扣的体力 = 猎手定义的 + 难度多扣的（必死、不扣的不加）
func loss_cost_of(def: HunterDef) -> int:
	var base := def.loss_cost if def != null else NodeEvents.LOSS_DEFAULT
	if base == NodeEvents.LOSS_DEFAULT:
		base = run.events.rules.loss_cost_of(TYPE) if run != null and run.events != null and run.events.rules != null else 1
	var extra := run.difficulty.hunter_loss_extra if run != null and run.difficulty != null else 0
	return base + extra if base > 0 and extra > 0 else base


## 猎手的敌人内容：从它指定的池（或这一章的池）按强度规则现造，探索度就是现在的
func build_content(h: Hunter, node: MapNode) -> Dictionary:
	var def := def_of(h)
	var pool: EnemyPool = run.pool_by_id(def.enemy_pool) if def != null and def.enemy_pool != &"" else run.pool
	if def == null or pool == null or run.enemies == null or run.items == null:
		return {}
	var view := MapNode.from_dict(node.to_dict())
	view.type = &"battle"
	var wanted := strength_for(def, pool, view)
	var r := rng()
	var who: StringName = h.local if run.enemies.enemy(h.local) != null else &""     # HUNTER-02：本地猎手
	var tough := 1.0
	if who == &"":
		var entry := EnemyPlacer.pick(pool, run.enemies, view, wanted, r)
		if entry == null:
			return {}
		who = entry.enemy
		tough = entry.hunter_hp     # HUNTER-BAG-01
	var boost := {"quality": run.difficulty.enemy_weapon_quality} if run.difficulty != null and run.difficulty.enemy_weapon_quality > 0 else {}     # 360 第二批：A8 起
	var built := EnemyPlacer.build_content(run.enemies.enemy(who), pool, run.items, wanted, r, null, null, boost, ErrandHunter.armed_with(h))
	var content: Dictionary = built.get("content", {})     # build_content 的回报是 {content, dropped}，和 NodeEvents._enemy_for 一样只取内容
	EnemyKit.stamp_hp(content, hp_mult() * tough)
	EnemyKit.stamp_stamina(content, run.enemy_stamina_mult())     # 454
	EnemyKit.stamp_damage(content, run.difficulty.hunter_damage_mult() if run.difficulty != null else 1.0)     # 320 A8
	return content


## 320：猎手这会儿的生命倍率 —— 段内渐变（A3）× 这一档的猎手生命（A5）× 454 进阶难度的敌人生命
func hp_mult() -> float:
	var ramp := config.hp_for_steps(step_count()) if config != null else 1.0
	if run == null or run.difficulty == null:
		return ramp
	return ramp * run.difficulty.hunter_hp_mult() * run.enemy_hp_mult()


func spend_vitality(amount: int) -> void:
	if run.vitality == null or amount <= 0:
		return
	run.vitality.spend(amount, TYPE)
	if run.vitality.is_depleted():
		run.events.defeated.emit(TYPE)


func kill_player() -> void:
	run.events.defeated.emit(TYPE)


func remove(h: Hunter) -> void:
	h.alive = false


func retreat(h: Hunter, steps: int, cooldown: int) -> void:
	for i in maxi(0, steps):
		var options := allowed_moves(h)
		if options.is_empty():
			break
		var next := farthest_from_player(options, h.node_id)
		if next == h.node_id:
			break
		h.node_id = next
	h.cooldown = maxi(h.cooldown, cooldown)


## 把玩家赶回上一个点（不花行动点、不触发那个点的事）。
## 134：猎手是在进点之前追上的（旅程挂着这一次进点）就把进点取消 —— 这个点不标走过、事不发生、不记首访；
## 已经在点上忙完才追上的（[RunState.poke_hunters] 那条路），只退位置
func expel_player() -> void:
	if run.travel.is_holding():
		run.travel.cancel_arrival()
	var hist := run.travel.history
	if hist.size() < 2:
		return
	var to := hist[hist.size() - 2]
	run.travel.current_id = to
	hist.append(to)
	player_expelled.emit(to)
	var bell := BellModule.of(run)
	if bell != null:
		bell.settle(false)     # BELL-01：败退当场结清
#endregion


#region 存档
func to_dict() -> Dictionary:
	var list: Array = []
	for h in hunters:
		list.append(h.to_dict())
	return {"spawned": has_spawned, "next_uid": _next_uid, "hunters": list, "greed": greed}


func restore(d: Dictionary) -> void:
	has_spawned = bool(d.get("spawned", false))
	_next_uid = int(d.get("next_uid", 1))
	greed = String(d.get("greed", ""))
	hunters.clear()
	for row in d.get("hunters", []):
		if row is Dictionary:
			var h := Hunter.from_dict(row)
			hunters.append(h)
			if h.is_errand():
				ErrandHunter.wake(self, h, row)
#endregion


## 全部猎手定义（id → HunterDef）
static func load_all() -> Dictionary:
	var out := {}
	for res in ContentPaths.load_resources(ContentPaths.HUNTERS):
		if res is HunterDef:
			out[(res as HunterDef).id] = res
	return out


#region RIDGE-HUNTER-01 单向路
## 图上有没有单向路
static func has_one_way_roads(graph: MapGraph) -> bool:
	if graph == null:
		return false
	for e in graph.edges:
		if e.directed:
			return true
	return false


## 单向图上猎手不站的点：首领、撤离点
func _off_limits(id: int) -> bool:
	var n := run.map.get_node(id)
	return n == null or n.type in [&"core", &"extract"]


## 单向图的出生点：顺着路走得到玩家、不是首领和撤离点；离玩家和已出现的猎手都尽量远（猎手之间不分方向），
## 离玩家至少 [param min_from_player]，没有满足的就放宽；同样远取低一层、再取 id 小的
func _reachable_spawn(taken: Array[int], min_from_player: float) -> int:
	var best := -1
	var best_key := []
	var relaxed := -1
	var relaxed_key := []
	var cap := float(1 << 20)
	for id in run.map.node_ids():
		if taken.has(id) or _off_limits(id):
			continue
		var to_player := metric.distance(id, player_node())
		if to_player >= cap:
			continue
		var d := to_player
		for t in taken:
			if t != player_node():
				d = minf(d, minf(metric.distance(id, t), metric.distance(t, id)))
		var key := [d, -int(run.map.get_node(id).layout.get("row", 0)), -id]
		if relaxed < 0 or key > relaxed_key:
			relaxed = id
			relaxed_key = key
		if to_player >= min_from_player and (best < 0 or key > best_key):
			best = id
			best_key = key
	return best if best >= 0 else relaxed


## 能不能在 [param node] 驻守：单向图上守在这里时玩家脚下还得走得到首领（不守死唯一的上山路）。双向图恒为真
func may_guard(node: int) -> bool:
	if not one_way:
		return true
	var core := -1
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"core":
			core = id
	var from := player_node()
	if core < 0 or from < 0 or from == node:
		return true
	var seen := {from: true, node: true}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		if at == core:
			return true
		for nb in run.map.neighbors(at):
			if not seen.has(nb):
				seen[nb] = true
				queue.append(nb)
	return false
#endregion
