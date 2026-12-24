## AREA-01：没有人的集市。章节写了 [member ChapterDef.lantern_rule] 才装。
##
## - **摊子**：九个商店点归它开（钩子 `lantern_arrive`），货在 [LanternRow]，换东西在 [LanternStall]
## - **直接拿**：每拿一件，之后每走一步都掷一次遇敌（[method chance]），打赢了清零；对手是已经开放的主图里的精英
class_name LanternModule
extends RunModule

const ID := &"lantern"

var rule: LanternRule = null
## 上次打赢以来直接拿了几件
var taken: int = 0
## 这一步掷过了没（记行动钟，读档不重掷）
var rolled_at: int = -1
## 对手从哪几个敌池里抽（出发时定）
var pools: Array[StringName] = []
## 说过哪几句
var lines: Array[String] = []
## 等着界面说的那一句（[method take_line]）
var _line := ""


static func make(p_rule: LanternRule) -> LanternModule:
	var m := LanternModule.new()
	m.rule = p_rule
	return m


static func of(run: RunState) -> LanternModule:
	var m := run.module(ID) as LanternModule if run != null else null
	return m if m != null and not m.paused else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if not LanternRow.laid(run.map):
		pools.assign(run.module_input(ID).get("pools", []).map(func(p: Variant) -> StringName: return StringName(String(p))))
		var rare: Array[StringName] = []
		rare.assign(run.module_input(ID).get("rare", []))
		LanternRow.lay(run.map, rule, run.items, run.economy.shop_exclude_tags if run.economy != null else [] as Array[StringName], run.run_seed, rare)
		CursedRun.stock_fair(run, rule)     # CURSE-01
	run.hooks.register(&"lantern_arrive", arrive)
	if run.stepped.is_connected(_on_stepped):
		return
	run.stepped.connect(_on_stepped)
	run.events.battle_finished.connect(_on_fought)


#region 摊子
## 踩上、回到、站着再打开一个摊子；遇敌打完也回到这里。不是摊子返回 false（照平常的商店开）
func arrive(node: MapNode, fought: bool = false) -> bool:
	if paused or not LanternRow.is_stall(node):
		if fought and SideAreaModule.of(_run) != null:
			SideAreaModule.of(_run).try_home()
		return false
	if _overtime() or _ambush(node):
		return true
	if LanternRow.is_dark(node):
		_run.events.finish_node(node)
		if fought and SideAreaModule.of(_run) != null:
			SideAreaModule.of(_run).try_home()
		return true
	var stall := LanternStall.new(node, _run.economy, _run.items, _run.wallet, rule.table)
	stall.dealt.connect(func(_got: Array, _gave: Array, _paid: int, _change: int) -> void: _say_once("lantern.left"))
	stall.grabbed.connect(_on_grabbed)
	_run.events.show_shop(node, stall)
	return true


func _on_grabbed(_inst: ItemInstance) -> void:
	taken += 1
	_say_once("lantern.taken")


func _say_once(key: String) -> void:
	if not lines.has(key):
		lines.append(key)
		_line = UiText.t(key)


## 要说的那一句，说过就没了
func take_line() -> String:
	var out := _line
	_line = ""
	return out


## 地图上每一摊下面写的字：卖哪一类；灯灭了的不写
func marks() -> Dictionary:
	var out := {}
	for at in _run.map.node_ids():
		var node := _run.map.get_node(at)
		if LanternRow.is_stall(node) and not LanternRow.is_dark(node):
			out[at] = LanternRow.kind_name(node)
	return out
#endregion


#region 遇敌
## 下一步遇敌的概率（%）
func chance(more: int = 0) -> int:
	return mini(rule.chance_max, (taken + more) * rule.chance_each)


## 行动钟走到 [param now] 这一步用的随机数：只看种子和钟，读档重走还是同一个
static func step_rng(run_seed: int, now: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:lantern_step:%d" % [run_seed, now])
	return rng


static func hit(rng: RandomNumberGenerator, percent: int) -> bool:
	return percent > 0 and rng.randi_range(1, 100) <= percent


## 这一步掷一次。打起来了返回 true
func _ambush(node: MapNode) -> bool:
	var now := _run.travel.clock.total
	if rolled_at == now:
		return false
	rolled_at = now
	var rng := step_rng(_run.run_seed, now)
	if not hit(rng, chance()):
		return false
	var foe := _foe(node, rng)
	return not foe.is_empty() and _run.events.ambush(node, &"elite", foe, hp_mult())


## 已经开放的主图里随便一张的精英
func _foe(node: MapNode, rng: RandomNumberGenerator) -> Dictionary:
	var from: Array[EnemyPool] = []
	for pid in pools:
		var p := _run.pool_by_id(pid)
		if p != null:
			from.append(p)
	if from.is_empty() and _run.pool != null:
		from.append(_run.pool)
	if from.is_empty():
		return {}
	var view := MapNode.from_dict(node.to_dict())
	view.type = &"elite"
	view.content = {}
	var ev := _run.events
	var built := EnemyPlacer.place_one(view, from[rng.randi_range(0, from.size() - 1)], _run.enemies, _run.items, ev.depth_at(node), ev.difficulty,
		ev.scale_id, rng, ev.exploration(), ev.carry_rule, ev.bag_pool, ev.gear_difficulty)
	return built.get("content", {})


func hp_mult() -> float:
	return 1.0 + float(rule.foe_hp_percent) / 100.0


func _on_fought(_node: MapNode, _result: BattleResult, won: bool) -> void:
	if won:
		taken = 0


func _on_stepped(_node_id: int, _reason: StringName) -> void:
	if paused:
		return
	var node := _run.current_node()
	if node != null and not LanternRow.is_stall(node) and _run.phase == RunState.Phase.ON_MAP and not _overtime() and StillLoft.idle(_run):
		_ambush(node)


## 钟已经走过头了（最后一步正好走完的那一摊还能看）
func _overtime() -> bool:
	var cd := CountdownModule.of(_run)
	return cd != null and cd.has_countdown() and _run.travel.clock.total > cd.limit()
#endregion


func to_dict() -> Dictionary:
	return {"taken": taken, "rolled_at": rolled_at, "lines": lines.duplicate(), "pools": pools.map(func(p: StringName) -> String: return String(p))}


func restore(d: Dictionary) -> void:
	taken = maxi(0, int(d.get("taken", 0)))
	rolled_at = int(d.get("rolled_at", -1))
	lines.assign(d.get("lines", []))
	pools.assign(d.get("pools", []).map(func(p: Variant) -> StringName: return StringName(String(p))))
