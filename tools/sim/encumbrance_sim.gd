## 负重统计模拟（只读游戏代码，不改规则）：用真实的 GameFlow / RunState 跑自由模式多局，
## 一个「不看负重、只看价值」的机器人逐点搜刮，记下每局撤离前的负重 / 上限。
##
##   godot --headless --path . --script res://tools/sim/encumbrance_sim.gd -- <每组局数> <输出 jsonl> [规模] [拿法] [难度] [血量] [夜里] [起始局] [真打] [星轨] [熄灯]
##
## 269 校准：[难度] 写难度 id（用 , 分开，如 normal,ascension_1,ascension_3；空 = 不挑难度），[血量] 写 0 = 正常血量（会打输），
## 默认 10000（必赢）。每局记下结算的 outcome / score / score_parts
##
## NIGHT-01：[夜里] 写 1 = 夜里出发（看不见的点当成「不知道是什么」，也会去）；[起始局] = 从第几局的种子开始，好分几个进程跑；[真打] 写 1 = 战斗照实打（会输），不按赢了收尾
##
## STAR-LINES-02：[星轨] 写次序（如 BACDB），就当整局都摆着那条走图的星轨；每局多记 value（带的东西一共值多少，包不算）和星轨用了几次
## NIGHT-02：没看见的点只当成「不知道是什么」：按离得多远去碰，出口、侵蚀也只认看见的；[熄灯] 写 1 = 头几个搜索点都吹灭灯再搜（一趟最多 [constant Night.SNUFFS] 次）
##
## 机器人：
## - 路线：从出生点起，每次去最近的没去过的「有东西」的点（搜索 / 战斗 / 精英 / 宝箱 / 事件 / 随机），
##   倒计时剩的步数只够走到最近的撤离点（按当前的行动点倍率算）时转去撤离。
##   320 F：被侵蚀的点不当目标；同样近的一步挑侵蚀浅的；体力剩两点就去撤离
## - 战斗：玩家血量设成 10000（必赢），只看搜刮，不看打不打得过。
## - 搜索：能搜就搜满；事件：在能选的选项里随机挑。商店 / 休息 / 保险箱 / 神坛直接离开。
## - 拿东西：按「价值 / 格」从高到低往棋盘放；包有空位就拿；放不下时拿棋盘上价值 / 格最低的一两件换（换完更值钱才换）。
##   约束：武器至多 3 件（多了只换更值钱的武器）；防御道具（盾 / 防具）不足 2 件时优先拿，且不会被换到少于 2 件。
extends SceneTree

const FS = preload("res://tests/run/flow_support.gd")
const INTERESTING := [&"search", &"battle", &"elite", &"chest", &"event", &"random"]

var rng := RandomNumberGenerator.new()
var c: TestSupport.Content
var out_file: FileAccess
var want_extract := false
## greedy = 放得下就拿；picky = 白色（稀有度 0）的不拿（包、防御道具除外）
var policy := "greedy"
var last_snap := {}
var hp := 10000.0
## 320 E：这一局猎手开打前事件屏出现在第几步（统计接战次数、连着两步被拦）
var hunter_steps: Array[int] = []
var cur_step := 0
## 320 F：这一局侵蚀满了损毁的道具件数
var destroyed := 0
var difficulty: DifficultyDef = null
var night := false
var real_fights := false
var snuffing := false


func _init() -> void:
	_main()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var per_group := int(args[0]) if args.size() > 0 else 5
	var out_path := String(args[1]) if args.size() > 1 else "user://enc_sim.jsonl"
	var scales: Array = (String(args[2]) if args.size() > 2 else "small,medium").split(",")
	var policies: Array = (String(args[3]) if args.size() > 3 else "greedy,picky").split(",")
	var diff_ids: Array = (String(args[4]) if args.size() > 4 and String(args[4]) != "" else "").split(",", false)
	hp = float(args[5]) if args.size() > 5 else 10000.0
	night = args.size() > 6 and int(args[6]) == 1
	real_fights = args.size() > 8 and int(args[8]) == 1
	snuffing = args.size() > 10 and int(args[10]) == 1
	var first := int(args[7]) if args.size() > 7 else 0
	if args.size() > 9 and String(args[9]) != "":
		StarRoad.forced = {String(args[9]): {}}
	c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters",
		"hunter_defs", "difficulties", "meta_rules"])
	out_file = FileAccess.open(out_path, FileAccess.WRITE)
	var loadout: LoadoutDef = null
	for l in c.loadouts:
		if l.id == &"standard":
			loadout = l
	var diffs: Array = [null]
	if not diff_ids.is_empty():
		diffs = []
		for id in diff_ids:
			for d in c.difficulties:
				if String(d.id) == String(id):
					diffs.append(d)
	for diff in diffs:
		difficulty = diff
		for pol in policies:
			policy = pol
			for si in scales.size():
				for ci in c.characters.size():
					var ch: CharacterDef = c.characters[ci]
					if not [&"andreus", &"marcus", &"brutus"].has(ch.id):
						continue
					for i in range(first, first + per_group):
						var seed_ := 1000 + i * 7919 + si * 101 + ci * 13     # 两种拿法用同一组种子，好对照
						rng.seed = seed_ * 31 + 7
						var rec := _one_run(StringName(scales[si]), ch, loadout, seed_)
						rec["policy"] = policy
						rec["difficulty"] = String(diff.id) if diff != null else ""
						out_file.store_line(JSON.stringify(rec))
						out_file.flush()
						print("[sim] %s %s %s #%d -> %s/%s lv%d %s %s" % [policy, scales[si], ch.id, i, rec.get("weight"), rec.get("capacity"), rec.get("level"), rec.get("outcome", ""), rec.get("score", "")])
	out_file.close()
	quit(0)


## 开局之前还要备好什么（别的脚本接着写）
func _prepare(_f: GameFlow) -> void:
	pass


func _one_run(scale: StringName, ch: CharacterDef, loadout: LoadoutDef, p_seed: int) -> Dictionary:
	var f := FS.flow(c, "encsim", hp)
	f.settings.battle_trace = false     # 每场写三份日志会越跑越慢
	_prepare(f)
	if difficulty != null and difficulty.requires_unlock != &"":
		f.meta.grant_unlock(difficulty.requires_unlock)
	f.meta.grant_unlock(StringName("main:" + String(c.chapter.id)))
	if night:
		f.meta.core_clears.append(c.chapter.id)
		f.night = true
	var run := f.begin(c.chapter, loadout, p_seed, [] as Array[int], ch, [], difficulty, scale)
	if run == null:
		return {"error": "no run", "scale": String(scale), "char": String(ch.id), "seed": p_seed}
	if run.travel.current_id < 0:
		var entries: Array = run.map.entry_ids
		f.pick_spawn(entries[rng.randi_range(0, entries.size() - 1)])
		_begun(f)
		_settle(f)
	var visited := {}
	var steps := 0
	var peak := 0.0
	var level_steps := [0, 0, 0, 0]
	var nodes_by_type := {}
	var guard := 0
	var extracted := false
	var snap := {}
	var why := "guard"
	want_extract = false
	last_snap = {}
	hunter_steps.clear()
	cur_step = 0
	destroyed = 0
	run.item_destroyed.connect(func(_inst: ItemInstance, _why: StringName): destroyed += 1)
	while not run.is_over() and guard < 400:
		guard += 1
		_stepped(f)
		visited[run.travel.current_id] = true
		var cap := run.carry_capacity()
		var ratio := float(run.carry_weight()) / float(cap) if cap > 0 else 0.0
		peak = maxf(peak, ratio)
		var lv := run.encumbrance_level()
		level_steps[lv] += 1
		var cd := CountdownModule.of(run)
		var left := cd.left() if cd != null else 999
		var ext := _nearest_extract(run)
		var mult := maxi(1, run.travel.action_cost_mult)
		var pct := run.difficulty.countdown_percent if run.difficulty != null else 0     # 320 F：进阶七起倒计时多扣
		@warning_ignore("integer_division")
		var ext_cost := int(ext["dist"]) * mult * (100 + pct) / 100 + 1 if not ext.is_empty() else 999
		var target := -1
		var low := run.vitality != null and run.vitality.current <= mini(2, run.vitality.maximum - 2)     # 320 F：体力见底就撤（侵蚀扣体力）
		if not ext.is_empty() and (want_extract or low or left <= ext_cost + 2 * mult):
			want_extract = true
			target = int(ext["id"])
		else:
			target = _nearest_target(run, visited)
			if target < 0 and not ext.is_empty():
				want_extract = true
				target = int(ext["id"])
		if target < 0:
			why = "no_target"
			break
		if target == run.travel.current_id:
			snap = _snapshot(run)
			extracted = f.extract()
			why = "extract_here"
			break
		var dist := _steps_to(run.map, target)
		var best := -1
		for nb in run.travel.available_moves():     # 320 F：同样近的里挑侵蚀浅的，侵蚀一层算多走两步
			if dist.has(nb) and (best < 0 or _cost(run, nb, dist) < _cost(run, best, dist)):
				best = nb
		if best < 0 or not f.step_to(best):
			why = "step_refused:%d screen%d" % [best, f.screen]
			break
		steps += 1
		cur_step = steps
		var t := String(NodeEvents.effective_type(run.current_node())) if run.current_node() != null else ""
		if not visited.has(best):
			nodes_by_type[t] = int(nodes_by_type.get(t, 0)) + 1
		_settle(f)
	for _i in 4:
		if run.is_over() and f.result == null:
			f.resume()     # 真打输在回放里：翻过去才结算
	if run.phase == RunState.Phase.EXTRACTED:
		extracted = true
	if snap.is_empty():
		snap = last_snap if not last_snap.is_empty() else _snapshot(run)
	snap["scale"] = String(scale)
	snap["char"] = String(ch.id)
	snap["seed"] = p_seed
	snap["steps"] = steps
	if night:
		snap["night"] = {"lifts": run.night["lifts"], "more": run.night["more"], "snuffs": run.night["snuffs"]}
	snap["why"] = why if not run.is_over() else "over:%d" % run.phase
	snap["left"] = CountdownModule.of(run).left() if CountdownModule.of(run) != null else -1
	snap["extracted"] = extracted
	snap["peak_ratio"] = peak
	snap["level_steps"] = level_steps
	snap["nodes"] = nodes_by_type
	snap["hunter"] = _hunter_stats(run)
	snap["destroyed"] = destroyed
	_ended(f, run, snap)
	snap["reason"] = String(f.result.reason) if f.result != null else ""
	if f.result != null:     # 269：结算的分（absorb 里算过，含图鉴新点亮）
		snap["outcome"] = String(f.result.outcome)
		snap["score"] = f.result.score
		snap["score_parts"] = f.result.score_parts
	FS.cleanup("encsim")
	return snap


## ROLE-EVEN-01：给 role_haul.gd 留的三处：站上出生点、每走一步之前、收场
func _begun(_f: GameFlow) -> void:
	pass


func _stepped(_f: GameFlow) -> void:
	pass


func _ended(_f: GameFlow, _r: RunState, _snap: Dictionary) -> void:
	pass


## 320 E：接战次数、连着两步被拦几次、猎手原有移动 / 追击多走的步数
func _hunter_stats(run: RunState) -> Dictionary:
	var moved := 0
	var chased := 0
	if run.hunters != null:
		for h in run.hunters.hunters:
			moved += h.moved
			chased += h.chased
	var back := 0
	for i in range(1, hunter_steps.size()):
		if hunter_steps[i] - hunter_steps[i - 1] == 1:
			back += 1
	return {"encounters": hunter_steps.size(), "first": hunter_steps[0] if not hunter_steps.is_empty() else -1, "back_to_back": back, "moved": moved, "chased": chased}


func _snapshot(run: RunState) -> Dictionary:
	var weapons := 0
	var defense := 0
	var precious := 0
	var bags := 0
	var by_tag := {}
	var items := []
	for inst in run.board.items():
		var d: ItemDef = (inst as ItemInstance).def
		var w := ItemWeight.of(d)
		items.append([String(d.id), w, d.rarity, d.cell_count(), d.is_bag, Array(d.tags).map(func(x): return String(x)), ItemValue.of(d)])
		if d.is_bag:
			bags += 1
			by_tag["bag"] = int(by_tag.get("bag", 0)) + w
			continue
		if d.tags.has(&"weapon"):
			weapons += 1
		if d.tags.has(&"shield") or d.tags.has(&"armor"):
			defense += 1
		if d.rarity >= 2:
			precious += 1
		var k := "other"
		for tag in [&"weapon", &"shield", &"armor", &"material", &"treasure", &"remedy", &"food"]:
			if d.tags.has(tag):
				k = String(tag)
				break
		by_tag[k] = int(by_tag.get(k, 0)) + w
	var cap := run.carry_capacity()
	var value := 0
	for inst: ItemInstance in run.board.items():
		value += 0 if inst.def.is_bag else ItemValue.of(inst.def)
	return {"value": value, "star_used": run.map.layout_meta.get(StarRoad.USED, {}), "weight": run.carry_weight(), "capacity": cap, "ratio": float(run.carry_weight()) / float(cap) if cap > 0 else 0.0,
		"level": run.encumbrance_level(), "weapons": weapons, "defense": defense, "precious": precious, "bags": bags,
		"usable_cells": run.board.usable_cell_count(), "free_cells": run.board.free_cell_count(),
		"by_kind": by_tag, "items": items}


#region 走
func _nearest_target(run: RunState, visited: Dictionary) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	var best_d := 1 << 30
	for id in dist.keys():
		if visited.has(id) or id == run.travel.current_id:
			continue
		var node := run.map.get_node(id)
		if node == null or not (INTERESTING.has(NodeEvents.effective_type(node)) or Weather.hidden(run, id)):
			continue
		if not Weather.hidden(run, id) and run.travel.erosion != null and run.travel.erosion.is_eroded(node):
			continue     # 320 F：被侵蚀的点不去搜
		var d := int(dist[id]) * 100 + rng.randi_range(0, 99)
		if d < best_d:
			best_d = d
			best = id
	return best


## 每个点离 [param target] 几步，只走得过去的方向（雷脊的路不回头）
static func _steps_to(map: MapGraph, target: int) -> Dictionary:
	var into := {}
	for id in map.node_ids():
		for nb in MapNavigator.available_moves(map, id):
			if not into.has(nb):
				into[nb] = []
			into[nb].append(id)
	var out := {target: 0}
	var line := [target]
	while not line.is_empty():
		var at: int = line.pop_front()
		for id: int in into.get(at, []):
			if not out.has(id):
				out[id] = int(out[at]) + 1
				line.append(id)
	return out


## 320 F：走到相邻点 [param id] 的代价：离目标几步 + 侵蚀层数 × 2
func _cost(run: RunState, id: int, dist: Dictionary) -> int:
	var depth := run.travel.erosion.depth_of(run.map.get_node(id)) if run.travel.erosion != null else 0
	return int(dist[id]) + (0 if Weather.hidden(run, id) else depth * 2)


func _nearest_extract(run: RunState) -> Dictionary:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var cd := CountdownModule.of(run)
	var best := {}
	for id in dist.keys():
		var node := run.map.get_node(id)
		if node == null or NodeEvents.effective_type(node) != &"extract":
			continue
		if cd != null and cd.extract_closed(node):
			continue
		var fee := run.events.extract_fee(node)
		if fee > 0 and run.wallet != null and run.wallet.balance < fee:
			continue
		if best.is_empty() or int(dist[id]) < int(best["dist"]):
			best = {"id": id, "dist": int(dist[id])}
	return best
#endregion


#region 叠层
func _settle(f: GameFlow) -> void:
	var guard := 0
	while f.run != null and not f.run.is_over() and GameFlow.is_overlay(f.screen) and guard < 60:
		guard += 1
		_settle_one(f)


func _settle_one(f: GameFlow) -> void:
	var run := f.run
	match f.screen:
		GameFlow.Screen.PREBATTLE:
			# 必赢：只看搜刮。秒杀 = 按赢了收尾（掉落、进账照旧）
			if not real_fights and run.events.smite_pending_battle():
				f._flush()
			else:
				f.start_battle()
		GameFlow.Screen.LOOT:
			if run.pending_loot != null:
				_pick(run, run.pending_loot)
			f.discard_loot()
		GameFlow.Screen.SEARCH:
			var s := run.events.current_search
			if s != null:
				_pick(run, s.haul())
			if not f.close_search():
				f.resume()
		GameFlow.Screen.BATTLE:
			f.resume()     # 404：回放看完接着看战利品（以前走 hide_overlay 收起回放，排着的战利品没拿就走了）
		GameFlow.Screen.CHEST:
			if not f.open_chest():
				f.leave_chest()
		GameFlow.Screen.SHOP:
			if run.events.current_shop != null:
				run.events.current_shop.leave()
			f.resume()
		GameFlow.Screen.SAFE:
			f.close_safe()
		GameFlow.Screen.ALTAR:
			f.close_altar()
		GameFlow.Screen.RANSOM:
			f.refuse_ransom()     # 真打输了：不求饶，照输算
		GameFlow.Screen.EVENT:
			var def := run.events.pending_event()
			if def == null:
				f.resume()
				return
			var ok: Array[int] = []
			for i in def.options.size():
				if bool(run.events.option_state(i).get("ok", false)):
					ok.append(i)
			var sid := String(def.id)
			if sid.begins_with(HunterSystem.ENCOUNTER_PREFIX) and (hunter_steps.is_empty() or hunter_steps[-1] != cur_step):
				hunter_steps.append(cur_step)     # 同一步的事件屏重画不重记
			var pick := 0
			if sid.begins_with("extract"):
				if want_extract:
					last_snap = _snapshot(run)
				pick = 0 if want_extract else (1 if def.options.size() > 1 else 0)
			elif sid.begins_with("search_") or ok.is_empty():
				if snuffing and Night.can_snuff(run):
					Night.snuff(run)
				pick = 0 if (ok.is_empty() or ok.has(0)) else ok[0]
			else:
				pick = ok[rng.randi_range(0, ok.size() - 1)]
			if not f.choose_event(pick):
				if not f.hide_overlay():
					f.resume()
		_:
			if not f.hide_overlay():
				f.resume()
#endregion


#region 拿东西
static func _density(d: ItemDef) -> float:
	return float(ItemValue.of(d)) / float(maxi(1, d.cell_count()))


static func _is_def(d: ItemDef) -> bool:
	return d.tags.has(&"shield") or d.tags.has(&"armor")


func _count(run: RunState, pred: Callable) -> int:
	var n := 0
	for inst in run.board.items():
		if not (inst as ItemInstance).def.is_bag and pred.call((inst as ItemInstance).def):
			n += 1
	return n


func _pick(run: RunState, src: ItemContainer) -> void:
	if src == null:
		return
	var cands: Array = src.items().duplicate()
	var defs_now := _count(run, _is_def)
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var ka := (1e9 if a.def.is_bag else 0.0) + (1e6 if (_is_def(a.def) and defs_now < 2) else 0.0) + _density(a.def)
		var kb := (1e9 if b.def.is_bag else 0.0) + (1e6 if (_is_def(b.def) and defs_now < 2) else 0.0) + _density(b.def)
		return ka > kb)
	for inst in cands:
		var it := inst as ItemInstance
		if not src.has_item(it.uid):
			continue
		var d := it.def
		if policy == "picky" and d.rarity <= 0 and not d.is_bag and not (_is_def(d) and _count(run, _is_def) < 2):
			continue
		if d.tags.has(&"weapon") and _count(run, func(x: ItemDef) -> bool: return x.tags.has(&"weapon")) >= 3:
			var worst := _worst(run, func(x: ItemDef) -> bool: return x.tags.has(&"weapon"))
			if worst == null or ItemValue.of(worst.def) >= ItemValue.of(d):
				continue
			run.board.remove(worst.uid)
			run.storage.admit(worst)
		if InventoryService.transfer_auto(src, it.uid, run.board):
			continue
		if d.is_bag:
			continue
		_try_swap(run, src, it)


## 棋盘上价值 / 格最低、可以换掉的一件（不是包、不让防御道具少于 2 件）
func _worst(run: RunState, pred: Callable = Callable()) -> ItemInstance:
	var defs := _count(run, _is_def)
	var worst: ItemInstance = null
	for inst in run.board.items():
		var it := inst as ItemInstance
		if it.def.is_bag or it.def.is_keepsake() or it.def.is_sealed():
			continue
		if pred.is_valid() and not pred.call(it.def):
			continue
		if _is_def(it.def) and defs <= 2:
			continue
		if worst == null or _density(it.def) < _density(worst.def):
			worst = it
	return worst


func _try_swap(run: RunState, src: ItemContainer, it: ItemInstance) -> void:
	var removed: Array[ItemInstance] = []
	var gain := float(ItemValue.of(it.def))
	for k in 3:
		var worst := _worst(run)
		if worst == null or _density(worst.def) >= _density(it.def):
			break
		var lost := 0.0
		for r in removed:
			lost += ItemValue.of(r.def)
		if lost + ItemValue.of(worst.def) >= gain:
			break
		run.board.remove(worst.uid)
		run.storage.admit(worst)
		removed.append(worst)
		if InventoryService.transfer_auto(src, it.uid, run.board):
			return
	for r in removed:
		InventoryService.transfer_auto(run.storage, r.uid, run.board)
#endregion
