## MAP05-B：寒意与火堆。章节写了 [member ChapterDef.chill_rule] 才装（[method RunState.install_modules]），别的章节没有这个模块。
##
## - **寒意**：沿路走一段算一步，攒满升 1 级；满级后改扣体力。踏上休息点清零。算在猎手追上之前，那一场挨的就是新的寒意。
## - **开战**：每级给自己几层【寒冷】（[method apply]，编译时加一条开战规则，效果与消退全走现有规则）。
## - **火堆**：一块小棋盘（[member pit]）。放可燃的东西、点火（[method ignite]）。没点着的在关窗时退回原处（[method unload]）；
##   放着东西存了档，读回来时直接退回背包，放不下落地。
class_name ChillModule
extends RunModule

const ID := &"chill"
const PIT_ID := 4
const VITALITY_REASON := &"chill"
const FIRE_REASON := &"campfire"

## 放不进火堆的原因（界面按 `fire.why_<原因>` 取文案）
const WHY_GONE := "gone"
const WHY_MERCHANT := "merchant"
const WHY_WEAPON := "weapon"
const WHY_BAG := "bag"
const WHY_COMMISSION := "commission"
const WHY_RUN_ONLY := "run_only"     # GARDENER-02
const WHY_BORROWED := "borrowed"
const WHY_KEPT := "kept"
const WHY_FUEL := "fuel"
const WHY_SIZE := "size"

## 寒意变了（升、降、清零）；[param vitality] = 这次因为冷扣掉的体力
signal chilled(level: int, was: int, vitality: int)

var rule: ChillRule = null
var level: int = 0
## 离上次升级攒了几步
var steps: int = 0
var pit: GridInventory = null
## 手炉的接口（MAP05-E）：`func(nth: int, commit: bool) -> bool`，寒意要升级时问「第 nth 次能不能抵掉」；
## commit = false 只问不动（走路预告用），true = 真的烧掉一件。没接就不问
var spare: Callable = Callable()
var _saved: Dictionary = {}
## 开火堆时棋盘上每件的位置（uid → [origin, rotation]），没点着的退回原位用
var _homes: Dictionary = {}


static func make(p_rule: ChillRule) -> ChillModule:
	var m := ChillModule.new()
	m.rule = p_rule
	return m


## 这一局的寒意（这一章没有、停用了都返回 null）
static func of(run: RunState) -> ChillModule:
	var m := run.module(ID) as ChillModule if run != null else null
	return m if m != null and not m.paused else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if pit == null:
		pit = GridInventory.new(rule.fire_size, PIT_ID, false)
		pit.transit = true
		var left: Variant = _saved.get("pit", null)
		if left is Dictionary:
			_return_saved(left as Dictionary)
		_saved = {}
	if not run.walking.is_connected(_on_walking):
		run.walking.connect(_on_walking)
	if not run.arrived.is_connected(_on_arrived):
		run.arrived.connect(_on_arrived)
	if run.hooks != null:
		run.hooks.register(&"cold_level", func() -> int: return 0 if paused else level)     # MAP05-D 战前敌情按它写
	if run.events != null and not run.events.revealed.is_connected(_on_revealed):
		run.events.revealed.connect(_on_revealed)


## 存档里还放在火堆上的：没点着，退回背包，放不下落地
func _return_saved(d: Dictionary) -> void:
	var lost: Array = []
	var box := GridInventory.from_dict(d, _run.items, Vector2i.ZERO, lost)
	for inst in box.items().duplicate():
		box.remove((inst as ItemInstance).uid)
		lost.append(inst)
	for inst in lost:
		if not _run.board.try_add(inst) and not _run.storage.insert(inst):
			_run.rehome(inst, null, "modules.chill")


func to_dict() -> Dictionary:
	var out := {"level": level, "steps": steps}
	if pit != null and pit.item_count() > 0:
		out["pit"] = pit.to_dict()
	return out


func restore(d: Dictionary) -> void:
	_saved = d.duplicate(true)
	level = clampi(int(d.get("level", 0)), 0, rule.max_level)
	steps = clampi(int(d.get("steps", 0)), 0, maxi(0, rule.steps_per_level - 1))


#region 寒意
## 走这一段会怎样，只算不动。[param from] 是起算的状态（连走几段时接着上一段的结果），空 = 现在
func forecast(intent: MoveIntent, from: Dictionary = {}) -> Dictionary:
	var at: int = from.get("level", level)
	var done: int = from.get("steps", steps)
	var used: int = from.get("spared", 0)
	var asked := [used]
	var ask := func(_nth: int) -> bool:
		var ok := spare.is_valid() and bool(spare.call(asked[0], false))
		if ok:
			asked[0] += 1
		return ok
	var kinds := _kinds(intent) if intent.kind == MoveIntent.STEP else ([] as Array[StringName])
	if intent.kind != MoveIntent.STEP and _kind_of(intent.to_id) == &"rest":
		kinds = [&"rest"] as Array[StringName]
	var calm: int = from.get("calm", _calm())
	var warm := not kinds.is_empty() and kinds[-1] == &"rest"     # 到了休息点才暖和过来，冰在那之前先冒寒气
	if warm:
		kinds.pop_back()
	var out := rule.walk(at, done, _cold_kinds(kinds, calm), ask)
	var foot: int = from.get("foot", 0)
	var gone := intent.passes_through.size() + 1 if intent.kind == MoveIntent.STEP else 0
	calm = maxi(0, calm - gone)
	for i in TrophyModule.chills(_run, intent, foot):     # 搬着的冰，和 [method climb] 一样算
		if calm > 0:
			calm -= 1
			continue
		var got := _climb_from(int(out["level"]), ask)
		out["level"] = got["level"]
		out["vitality"] = int(out["vitality"]) + int(got["vitality"])
	if warm:
		out["level"] = 0
		out["steps"] = 0
	out["spared"] = asked[0]
	out["calm"] = calm
	out["foot"] = foot + gone
	return out


## 开战那一刻给自己几层【寒冷】
func opening_stacks() -> int:
	return level * rule.stacks_per_level


## 编译玩家这一方时加一条开战规则。层数走 [ApplyStatus]，和别的来源的【寒冷】一样进状态栏、一样消退
func apply(input: CompileInput) -> void:
	var chill: BuffDef = ContentLibrary.buffs().get(&"chill", null)
	if opening_stacks() <= 0 or chill == null:
		return
	var give := ApplyStatus.new()
	give.target = CombatEffect.Target.SELF
	give.buff = chill
	give.stacks = opening_stacks()
	var r := AbilityRule.new()
	r.trigger = OnBattleStart.new()
	r.cadence = Always.new()
	r.effects.append(give)
	input.rules.append(r)


## 一段路依次踏上的点的类型（途经点在前，终点在最后）
func _kinds(intent: MoveIntent) -> Array[StringName]:
	var out: Array[StringName] = []
	for id_ in intent.passes_through:
		out.append(_kind_of(id_))
	out.append(_kind_of(intent.to_id))
	return out


func _kind_of(node_id: int) -> StringName:
	return NodeEvents.effective_type(_run.map.get_node(node_id)) if _run.map.has_node(node_id) else &""


func _on_walking(intent: MoveIntent) -> void:
	if paused or intent.kind != MoveIntent.STEP or _run.is_over():
		return
	var kinds := _kinds(intent)
	if kinds[-1] == &"rest":
		kinds.pop_back()     # 真正进了休息点才清零（猎手可能把人拦在门口），这一段路也不算冷
	var ask := func(nth: int) -> bool: return spare.is_valid() and bool(spare.call(nth, true))
	var got := rule.walk(level, steps, _cold_kinds(kinds, _calm()), ask)
	_use_calm(intent.passes_through.size() + 1)
	steps = int(got["steps"])
	_settle_climb(got)


## DISH-01 摆渡鳗：还有几步寒意不涨
func _calm() -> int:
	var food := FoodModule.of(_run)
	return (food.road_left(DishRoad.CHILL) if food != null else 0) + MendedPlaces.calm_left(_run)     # TRACE-01：灯塔亮着的头几步


func _use_calm(n: int) -> void:
	n = MendedPlaces.use_calm(_run, n)
	var food := FoodModule.of(_run)
	if food != null and n > 0:
		food.use_road(DishRoad.CHILL, n)


## 头 [param calm] 步不算冷；路过休息点照样暖和过来
static func _cold_kinds(kinds: Array, calm: int) -> Array:
	var out: Array = []
	for i in kinds.size():
		if i >= calm or StringName(kinds[i]) == &"rest":
			out.append(kinds[i])
	return out


## 照 [method ChillRule.walk] 算出来的升级、扣体力；体力扣光就是行动失败
func _settle_climb(got: Dictionary) -> void:
	var hurt := 0
	if int(got["vitality"]) > 0 and _run.vitality != null:
		hurt = -_run.vitality.change(-int(got["vitality"]), VITALITY_REASON)
	_set_level(int(got["level"]), hurt)
	if hurt > 0 and _run.vitality.is_depleted():
		_run.fail(&"vitality_depleted")


## 不看攒了几步，当场升 1 级（冰下的路每走一格一次）：手炉先抵，满级扣体力；离下次升级攒的步数不动
func climb() -> void:
	if _calm() > 0:
		_use_calm(1)
		return
	_settle_climb(_climb_from(level, func(nth: int) -> bool: return spare.is_valid() and bool(spare.call(nth, true))))


## 连着 [method climb] 这么多次会怎样，只算不动：{level, vitality}
func climb_forecast(times: int) -> Dictionary:
	var at := level
	var hurt := 0
	times -= _calm()
	var asked := [0]
	var ask := func(_nth: int) -> bool:
		var ok := spare.is_valid() and bool(spare.call(asked[0], false))
		if ok:
			asked[0] += 1
		return ok
	for i in times:
		var got := _climb_from(at, ask)
		at = int(got["level"])
		hurt += int(got["vitality"])
	return {"level": at, "vitality": hurt}


func _climb_from(at: int, ask: Callable) -> Dictionary:
	return rule.walk(at, rule.steps_per_level - 1, [&""], ask)


func _on_arrived(node_id: int, _first: bool) -> void:
	if not paused and _kind_of(node_id) == &"rest":
		_warm_up()


## 「?」点翻开是休息点
func _on_revealed(node: MapNode, type: StringName) -> void:
	if not paused and type == &"rest" and node != null and node.id == _run.travel.current_id:
		_warm_up()


func _warm_up() -> void:
	steps = 0
	_set_level(0)


func _set_level(to: int, vitality: int = 0) -> void:
	var was := level
	level = clampi(to, 0, rule.max_level)
	if level != was or vitality > 0:
		chilled.emit(level, was, vitality)
#endregion


#region 火堆
## 现在能不能打开火堆：站在地图上，没有战斗、事件、搜刮等着
static func can_open(run: RunState) -> bool:
	return of(run) != null and run.phase == RunState.Phase.ON_MAP and not run.is_over() and not MapBusy.busy(run) and not run.in_hideout()


## 打开火堆时记下棋盘上每件的位置
func remember_homes() -> void:
	_homes.clear()
	for inst in _run.board.items():
		var it := inst as ItemInstance
		_homes[it.uid] = [it.origin, it.rotation]
	for inst in _run.storage.items():
		_homes[(inst as ItemInstance).uid] = []     # 原来就在地上


## 这一件为什么放不进火堆；能放返回空串。不看现在还有没有空位
func why_not(inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return WHY_GONE
	if _run._merchant_owns(inst.uid):
		return WHY_MERCHANT
	if inst.def.is_commission():
		return WHY_RUN_ONLY if inst.def.is_run_only() else WHY_COMMISSION
	if inst.is_issued() or inst.state.has("role_loan"):
		return WHY_BORROWED
	if inst.def.tags.has(&"weapon"):
		return WHY_WEAPON
	if not MetaState.keeps(inst.def):
		return WHY_BAG
	if not rule.burns(inst.def):
		return WHY_FUEL
	if inst.is_pinned() or inst.is_locked_by_player() or (_run.board.has_item(inst.uid) and _run.board.holds(inst.uid)):
		return WHY_KEPT
	return ""


## 空火堆装不装得下这个形状（能转）
func fits_empty(def: ItemDef) -> bool:
	return bool(GridInventory.new(rule.fire_size, 0, false).find_first_fit(def, true)["found"])


## 点火之前写给玩家看的账，只算不动。reason 空 = 能点：
## empty 没放东西 / not_cold 寒意是 0 / no_time 点了倒计时就耗尽 / busy 现在不行
func preview() -> Dictionary:
	var fuel: Array = pit.items() if pit != null else []
	var drop := rule.levels_of(fuel)
	var out := {"reason": "", "level": level, "after": maxi(0, level - drop), "drop": drop, "waste": maxi(0, drop - level),
		"cost": rule.fire_cost, "left": -1, "left_after": -1, "closing_extract": -1}
	var cd := CountdownModule.of(_run)
	if cd != null and cd.has_countdown() and not cd.paused:
		out["left"] = cd.left()
		out["left_after"] = maxi(0, cd.limit() - cd.spent_at(_run.travel.clock.total + rule.fire_cost))
		out["closing_extract"] = cd.closes_between(int(out["left"]), int(out["left_after"]))
	if not can_open(_run):
		out["reason"] = "busy"
	elif fuel.is_empty():
		out["reason"] = "empty"
	elif level <= 0:
		out["reason"] = "not_cold"
	elif int(out["left_after"]) == 0:
		out["reason"] = "no_time"
	return out


## 点火：放着的全烧掉、降级，再花行动钟（侵蚀、猎手、倒计时照走）。返回 [method preview] 那份账，外加 ok
func ignite() -> Dictionary:
	var out := preview()
	out["ok"] = String(out["reason"]) == ""
	if not out["ok"]:
		return out
	Feats.on_burned(_run, pit.items())     # ACH-01
	for inst in pit.items().duplicate():
		pit.remove((inst as ItemInstance).uid)
	_set_level(int(out["after"]))
	_run.wait_in_place(rule.fire_cost, FIRE_REASON)
	return out


## 没点着的全退回去：原来在棋盘上的回原位，占了就另找空位；原来在地上的回地上。返回落到地上的几件（本来就在地上的不算）
func unload() -> int:
	var dropped := 0
	if pit == null:
		return 0
	for i in pit.items().duplicate():
		var inst := i as ItemInstance
		var home: Variant = _homes.get(inst.uid, null)
		var in_pit := [inst.origin, inst.rotation]
		pit.remove(inst.uid)
		if home is Array and (home as Array).is_empty():
			if _run.storage.insert(inst):
				continue
		elif home is Array and _run.board.place(inst, home[0], int(home[1])):
			continue
		if _run.board.try_add(inst):
			continue
		if _run.storage.insert(inst):
			dropped += 1
		else:
			pit.place(inst, in_pit[0], int(in_pit[1]))     # 两边都收不下（不该发生）：留在火堆里，别丢
	_homes.clear()
	return dropped
#endregion
