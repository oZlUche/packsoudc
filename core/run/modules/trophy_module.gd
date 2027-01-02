## TROPHY-01 搬得动就是你的（docs/plans/2026-12-24-boss-trophies.md）：打赢主图的核心首领以后，地上多一件大件。
##
## 不要，照旧直接离开；搬，就得自己走到一个还开着的撤离点。打赢首领之前没有这个模块，没得到过大件的局存档里也没有它。
## - 搬起来的那一刻：行动钟多给 [constant CLOCK] 点，猎手从此知道人在哪（[method hunted]），雷鸣山径的单向路能往下走
## - 路上：每件一种麻烦（[constant TROUBLE]），走一步算一步
## - 放下就留在那个点的地上，走回来能再拿；回到首领那儿可以改主意，留下它直接离开
## - 说了不搬、又暂不撤离：先前放在半路的那件还在，拿起来就接着搬（[method _picked_up]）
## - 带出去的结算在 [Trophies]
class_name TrophyModule
extends RunModule

const ID := &"trophy"
const CLOCK := 6
## 打赢了还没决定 / 搬着走 / 不要了
const OFFERED := &"offered"
const HAUL := &"haul"
const LEFT := &"left"

## 每张主图一件
const OF_MAP := TrophyItems.OF_MAP
const PENDULUM := &"trophy_pendulum"
const ANVIL := &"trophy_anvil"
const HEART := &"trophy_heart"
const SLAB := &"trophy_slab"
const RING := &"trophy_ring"
const ANCHOR := &"trophy_anchor"
## 每走几步出一次事
const EVERY := {PENDULUM: 4, HEART: 3, SLAB: 4}
const SPARK := 6.0

## 路上出了事，地图屏说一句
signal notice(text: String)

var trophy: StringName = &""
var stage: StringName = OFFERED
## 离上次出事攒了几步
var steps := 0


static func is_trophy(def: ItemDef) -> bool:
	return TrophyItems.is_trophy(def)


static func of(run: RunState) -> TrophyModule:
	return run.module(ID) as TrophyModule if run != null else null


## 读档：这一局有过大件才装
static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID))


## 这张图的首领打倒以后有没有大件。教学、固定地图、小型区域、谈判过关的没有
static func for_run(run: RunState) -> StringName:
	if run == null or run.phase != RunState.Phase.ON_MAP or not run.boss_cleared or run.core_negotiated or not run.ways_out or not Pace.on(run, "trophies") or run.difficulty == null \
			or not LinkedTrip.formal_map(run):
		return &""
	var id_: StringName = OF_MAP.get(run.chapter.id, &"")
	return id_ if run.items != null and run.items.get_def(id_) != null else &""


## 打赢了：把大件放在首领脚下的地上。放不出来（没有这一件）返回 null
static func offer(run: RunState) -> TrophyModule:
	var id_ := for_run(run)
	if of(run) != null or id_ == &"":
		return of(run)
	var m := TrophyModule.new()
	m.trophy = id_
	run.install_module(m)
	var inst := ItemInstance.create(run.items.get_def(id_))
	run.storage.insert(inst)
	run.record_source(inst, "trophy")
	return m


func id() -> StringName:
	return ID


func can_pause() -> bool:
	return false


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if not run.walking.is_connected(_on_walking):
		run.walking.connect(_on_walking)
	if run.board != null and not run.board.changed.is_connected(_picked_up):
		run.board.changed.connect(_picked_up)
	if stage == HAUL:
		_haul_on()
	_picked_up()     # 旧档里不搬以后又捡起来的，接着算搬


func to_dict() -> Dictionary:
	return {"id": String(trophy), "stage": String(stage), "steps": steps}


func restore(d: Dictionary) -> void:
	trophy = StringName(String(d.get("id", "")))
	var was := StringName(String(d.get("stage", "")))
	stage = was if was in [OFFERED, HAUL, LEFT] else LEFT
	steps = clampi(int(d.get("steps", 0)), 0, maxi(0, int(EVERY.get(trophy, 1)) - 1))


#region 搬不搬
## 背包里的大件；没带着 = null
func held() -> ItemInstance:
	if _run == null or _run.board == null:
		return null
	for it: ItemInstance in _run.board.items():
		if it.def.id == trophy:
			return it
	return null


static func holding(run: RunState, which: StringName) -> ItemInstance:
	var m := of(run)
	return m.held() if m != null and m.trophy == which and m.stage == HAUL else null


## 正搬着走：打赢首领也不能就地离开
static func hauling(run: RunState) -> bool:
	var m := of(run)
	return m != null and m.stage == HAUL


## 拿起来以后，猎手一直知道人在哪（放下也没用）
static func hunted(run: RunState) -> bool:
	return hauling(run)


## 行动钟另给的点数
static func clock(run: RunState) -> int:
	return CLOCK if hauling(run) else 0


## 搬走：大件要先进背包
func haul() -> bool:
	if stage != OFFERED or held() == null:
		return false
	_start()
	return true


func _start() -> void:
	stage = HAUL
	_run.open_way_down()
	_haul_on()
	if _run.hunters != null:
		_run.hunters.see_player()


## CHK-1225-26：不搬以后，又把放在半路的那件拿进了背包：照样算搬着走，麻烦和奖励都跟着回来
func _picked_up() -> void:
	if stage != LEFT or held() == null or _run.is_over():
		return
	_start()
	notice.emit(say("again"))


func _haul_on() -> void:
	if trophy == PENDULUM and _run.travel != null:
		_run.travel.step_extra = _swing_cost
		_run.travel.extra_every = int(EVERY[PENDULUM])
	if trophy == HEART and _run.module(RootModule.ID) == null:
		var roots := RootModule.make(RootRule.new())     # 这张图本来不长根须：只有这件大件会长（[method _grow]）
		roots.only_grown = true
		_run.install_module(roots)


## 不要了：脚下的收走，照旧离开。背包里的要先拿出来；放在别的点的留在原地
func leave() -> bool:
	if held() != null:
		return false
	stage = LEFT
	for it: ItemInstance in _run.storage.items().duplicate():
		if it.def.id == trophy:
			_run.storage.remove(it.uid)
	return true


## 站在首领那儿，搬着走的还能改主意
func can_rethink() -> bool:
	var here := _run.current_node() if _run != null else null
	return stage == HAUL and here != null and here.type == &"core" and not _run.travel.is_holding()
#endregion


#region 路上的麻烦
func _on_walking(intent: MoveIntent) -> void:
	if stage != HAUL or held() == null or intent.kind != MoveIntent.STEP or _run.is_over():
		return
	if trophy == RING:
		if not ring_full(held()):
			_roll_back(intent)
		return
	var each := int(EVERY.get(trophy, 0))
	if each <= 0:
		return
	for i in intent.passes_through.size() + 1:
		steps += 1
		if steps < each:
			continue
		steps = 0
		match trophy:
			PENDULUM: _swing()
			HEART: _grow()
			SLAB: _chill()


## 还差几步出事；不看步数的 = 0
func left() -> int:
	return int(EVERY.get(trophy, 0)) - steps if EVERY.has(trophy) else 0


## 钟摆翻过去落在哪：照整块棋盘左右对称
func swing_to(it: ItemInstance) -> Vector2i:
	return Vector2i(_run.board.size.x - it.origin.x - it.def.shape.size_rotated(it.rotation).x, it.origin.y)


func swing_blocked() -> bool:
	var it := held()
	return it != null and swing_to(it) != it.origin and not _run.board.can_place_def(it.def, swing_to(it), it.rotation, it.uid)


func _swing() -> void:
	var it := held()
	var to := swing_to(it)
	if to == it.origin:
		return
	if swing_blocked():
		notice.emit(say("bump"))
		return
	it.state.erase(BoardVow.SPOT_KEY)     # 自己荡过去的，不是玩家挪的
	var order := _run.board.order_snapshot()
	_run.board.begin_batch()
	_run.board.remove(it.uid)
	_run.board.place(it, to, it.rotation)
	_run.board.restore_order(order)
	_run.board.end_batch()
	notice.emit(say("swing"))


## 走这一段路里撞上几次，每次多花 1 点（预览和真走同一处）
func _swing_cost(intent: MoveIntent, _total: int, foot: int = 0) -> int:
	return _times(intent, foot) if trophy == PENDULUM and swing_blocked() else 0


## 预告：再走这一步，冰让寒意升几次。[param foot] = 预览里前面已经走过几段
static func chills(run: RunState, intent: MoveIntent, foot: int) -> int:
	var m := of(run)
	return m._times(intent, foot) if m != null and m.trophy == SLAB else 0


## 走完 [param foot] 段以后再走这一步，会出几次事
func _times(intent: MoveIntent, foot: int) -> int:
	if stage != HAUL or held() == null or intent == null or intent.kind != MoveIntent.STEP:
		return 0
	var each := int(EVERY[trophy])
	@warning_ignore("integer_division")
	return ((steps + foot) % each + intent.passes_through.size() + 1) / each


func _grow() -> void:
	var roots := RootModule.of(_run)
	if roots != null and roots.grow_one():
		notice.emit(say("grow"))


func _chill() -> void:
	var chill := ChillModule.of(_run)
	if chill != null:
		chill.climb()
		notice.emit(say("chill"))


## 树桩圈中间那格里有东西
func ring_full(it: ItemInstance) -> bool:
	return _run.board.cell_uid(it.origin + Vector2i.ONE) != GridInventory.EMPTY_UID


func _roll_back(intent: MoveIntent) -> void:
	var it := held()
	var from: int = intent.passes_through.back() if not intent.passes_through.is_empty() else intent.from_id
	_run.board.remove(it.uid)
	_run.leave_on_node(from, [it])
	notice.emit(say("roll"))


## 船锚：船往它那一侧多倾一档。摆在正中 = 0
static func tilt(run: RunState) -> int:
	var it := holding(run, ANCHOR)
	return signi(it.origin.x * 2 + 3 - run.board.size.x) if it != null else 0


## 雷打过的砧：挨着几件金属的
static func sparks(run: RunState) -> int:
	var it := holding(run, ANVIL)
	if it == null:
		return 0
	var seen := {}
	for c in it.cells():
		for d: Vector2i in RootModule.DIRS:
			var near := run.board.get_item(run.board.cell_uid(it.origin + c + d))
			if near != null and near != it and near.def.material == &"metal":
				seen[near.uid] = true
	return seen.size()


static func compile_into(input: CompileInput, run: RunState) -> void:
	for i in sparks(run):
		var hit := DealDamage.new()
		hit.target = CombatEffect.Target.SELF
		hit.damage_type = DamageTypes.LIGHTNING
		hit.damage_stat = &""
		hit.amount = SPARK
		var r := AbilityRule.new()
		r.trigger = OnBattleStart.new()
		r.cadence = Always.new()
		r.effects.append(hit)
		input.rules.append(r)
#endregion


#region 文案
const TROUBLE := {
	&"trophy_throne": {"zh": "只是重", "en": "Just heavy"},
	PENDULUM: {"zh": "每走 4 步，在背包内左右摆动 1 次。受阻时留在原位，该步额外消耗 1 点倒计时", "en": "Swings to the other side of your pack every 4 steps. If blocked, it stays and that step costs 1 more action."},
	ANVIL: {"zh": "每有 1 件相邻金属道具，开战时自身受到 6 点雷电伤害", "en": "Take 6 Thunder damage at battle start for each metal item next to it"},
	HEART: {"zh": "每走 3 步，背包内长出 1 格根须", "en": "Grows one root in your pack every 3 steps"},
	SLAB: {"zh": "每走 4 步，寒意提升 1 级", "en": "Chill rises one level every 4 steps"},
	RING: {"zh": "中心格为空时移动，树桩圈会滚回上一个地点", "en": "Keep something in the middle. If it's empty when you move, the ring rolls back to the last point."},
	ANCHOR: {"zh": "船身向放置船锚的一侧额外倾斜 1 档", "en": "The ship leans one step further toward the side you carry it on"},
}
const SAID := {
	"again": {"zh": "又搬起来了，走到撤离点才算带走", "en": "Hauling it again. Reach an extraction point to bring it home."},
	"swing": {"zh": "钟摆荡到了另一边", "en": "The pendulum swung to the other side"},
	"bump": {"zh": "钟摆受阻，额外消耗 1 点倒计时", "en": "The pendulum hit something. That step cost 1 more action."},
	"grow": {"zh": "根又长出一格", "en": "The root grew by one"},
	"chill": {"zh": "冰冒着寒气，寒意升一级", "en": "Cold seeps from the ice. Chill rises one level."},
	"roll": {"zh": "中间空着，树桩圈滚回了上一个点", "en": "The middle was empty. The ring rolled back to the last point."},
}


static func trouble_of(id_: StringName) -> String:
	return UiText.pick(TROUBLE[id_]) if TROUBLE.has(id_) else ""


static func say(key: String) -> String:
	return UiText.pick(SAID[key])
#endregion
