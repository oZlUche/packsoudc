## TERRAIN-01 战场地形（设计稿 docs/plans/2026-12-24-battle-ground.md）：主图上三成普通和精英战斗点带一种地形，落在背包格子上，对手的棋盘也受同一条。
##
## - 节点内容里记 [constant KEY]：{"id" 哪一种, "seed" 碎石抽哪三格用}。开局用自己的种子抽，别的随机不动，读档不重抽。
## - 受影响的格子只问 [method cells]：画的、编译的是同一份。按有包的格子的最外沿算，几只包拼在一起当一整块。
## - 能写成属性的在 [method compile_into] 里并进编译结果；打起来才有的（停手、打滑、转、回血）记在 [member CombatantSpec.terrain]，由下面「打起来」那一段结算。
class_name Terrain
extends RefCounted

const KEY := "terrain"
const EFFECT := &"terrain"
const PASS := &"narrow_pass"
const WATER := &"ankle_water"
const GRAVEL := &"loose_gravel"
const WIND := &"tail_wind"
const GEAR := &"gear_floor"
const MOSS := &"soft_moss"
const ALL: Array[StringName] = [PASS, WATER, GRAVEL, WIND, GEAR, MOSS]
const OF_MAP := {
	&"free_mode": [PASS, MOSS],
	&"clockwork_hourglass": [GEAR],
	&"thunder_ridge": [PASS, GRAVEL, WIND],
	&"sunken_mine": [PASS, GRAVEL],
	&"frozen_ford": [WATER, WIND],
	&"tangled_wood": [WIND, MOSS],
	&"stranded_hulk": [WATER],
}
const CHANCE := 30

const PASS_SEC := 4
const WATER_COST := 20
const WATER_SLOW := 10
const STONES := 3
const SLIP_PCT := 10
const DRY_ARMOR := 12
const WIND_WEIGHT := 6     # 一把小刀的重量。设计稿写 3，那样连最便宜的匕首都吹不动
const WIND_SPEED := 15
const TURN_SEC := 6
const TURN_CUT := 0.5
const MOSS_SEC := 3
const MOSS_HEAL := 4


static func of(content: Dictionary) -> Dictionary:
	var raw: Variant = content.get(KEY, null)
	return raw if raw is Dictionary and ALL.has(StringName(String(raw.get("id", "")))) else {}


static func id_of(terrain: Dictionary) -> StringName:
	return StringName(String(terrain.get("id", "")))


static func make(id: StringName, stones := 0) -> Dictionary:
	return {"id": String(id), "seed": stones}


#region 抽
## 给整张主图抽。教学、固定地图、不在表里的章没有；首领、猎手、事件里的战斗不是这两种点，也没有
static func roll_map(run: RunState) -> void:
	if run.map == null or run.chapter == null or run.chapter.profile != &"" or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return
	var kinds: Array = OF_MAP.get(run.chapter.id, [])
	if kinds.is_empty():
		return
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not node.type in [&"battle", &"elite"] or not EnemyKit.has_enemy(node.content):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("terrain:%d:%d" % [run.run_seed, id])
		if rng.randi_range(1, 100) <= CHANCE:
			node.content[KEY] = make(kinds[rng.randi_range(0, kinds.size() - 1)], rng.randi_range(0, 0xffffff))
#endregion


#region 落在哪几格
static func cells(board: GridInventory, terrain: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if board == null or terrain.is_empty():
		return out
	var all: Array[Vector2i] = []
	for y in board.size.y:
		for x in board.size.x:
			if board.is_covered(Vector2i(x, y)):
				all.append(Vector2i(x, y))
	if all.is_empty():
		return out
	var low := all[0]
	var high := all[0]
	for c in all:
		low = low.min(c)
		high = high.max(c)
	if id_of(terrain) == GRAVEL:
		var draw := int(terrain.get("seed", 0))
		all.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return hash([draw, a.x, a.y]) < hash([draw, b.x, b.y]))
		out.assign(all.slice(0, STONES))
		return out
	@warning_ignore("integer_division")
	var mid := Rect2i(low + Vector2i(maxi(0, (high.x - low.x - 1) / 2), maxi(0, (high.y - low.y - 1) / 2)), Vector2i(2, 2))
	for c in all:
		var on := false
		match id_of(terrain):
			PASS:
				on = c.x == low.x or c.x == high.x
			WATER:
				on = c.y >= high.y - 1
			WIND:
				on = c.y == low.y
			GEAR:
				on = mid.has_point(c)
			MOSS:
				on = c.x <= low.x + 1 and c.y >= high.y - 1
		if on:
			out.append(c)
	return out


## 占着那几格的东西（包不算），占几格都只算一次
static func standing(board: GridInventory, on: Array[Vector2i]) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for item: ItemInstance in board.items():
		if item.def != null and not board.acts_as_bag(item.def) and item.cells().any(func(c: Vector2i) -> bool: return on.has(item.origin + c)):
			out.append(item)
	return out
#endregion


## 编译的最后一步之前：把 [param terrain] 落到 [param spec] 上，玩家和对手同一条路
static func compile_into(spec: CombatantSpec, board: GridInventory, terrain: Dictionary) -> void:
	var on := cells(board, terrain)
	if on.is_empty():
		return
	var id := id_of(terrain)
	var there := standing(board, on)
	var fighters: Array[CompiledItem] = []
	var weapons: Array[int] = []
	for item in there:
		var it := spec.item_of(item.uid)
		if it == null:
			continue
		fighters.append(it)
		if it.tags.has(&"weapon"):
			weapons.append(item.uid)
	spec.terrain = terrain.duplicate()
	match id:
		WATER:
			for it in fighters:
				StatModifier.make(BattleStats.STAMINA_COST, StatModifier.Mode.MULT, -WATER_COST).apply_to(it.stats, 1)
				StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, -WATER_SLOW).apply_to(it.stats, 1)
		WIND:
			for it in fighters:
				if weapons.has(it.source_uid) and ItemWeight.of_in(board.get_item(it.source_uid), board) <= WIND_WEIGHT:
					StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, WIND_SPEED).apply_to(it.stats, 1)
		GRAVEL:
			spec.terrain["uids"] = weapons
			if there.is_empty():
				StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.ADD, DRY_ARMOR).apply_to(spec.baseline, 1)
		MOSS:
			spec.terrain["bare"] = not there.any(func(i: ItemInstance) -> bool: return i.def.has_tag(&"weapon"))
		_:
			spec.terrain["uids"] = weapons


#region 打起来
## 窄道：两边那几件头几秒不能出手，也不会被带动；冷却照走
static func open(ctx: BattleContext) -> void:
	for s in ctx.sides:
		var who := s as CombatantRuntime
		if id_of(who.terrain) != PASS:
			continue
		var until := ctx.now + PASS_SEC * StatMath.ONE
		for uid: int in who.terrain.get("uids", []):
			who.held[uid] = maxi(int(who.held.get(uid, 0)), until)
			ctx.schedule.hold_item(who.side, uid, until)


static func _step(who: CombatantRuntime) -> int:
	match id_of(who.terrain):
		GEAR:
			return TURN_SEC * StatMath.ONE if not (who.terrain.get("uids", []) as Array).is_empty() else 0
		MOSS:
			return MOSS_SEC * StatMath.ONE if bool(who.terrain.get("bare", false)) else 0
	return 0


## 下一次转、下一口血在什么时刻；没有 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for s in ctx.sides:
		var who := s as CombatantRuntime
		var step := _step(who)
		if step > 0 and not who.dead and (best < 0 or step * (who.terrain_beats + 1) < best):
			best = step * (who.terrain_beats + 1)
	return best


static func resolve_due(ctx: BattleContext) -> void:
	for s in ctx.sides:
		var who := s as CombatantRuntime
		var step := _step(who)
		if step <= 0 or who.dead or step * (who.terrain_beats + 1) > ctx.now:
			continue
		who.terrain_beats += 1
		if id_of(who.terrain) == MOSS:
			var got := who.heal(ctx, MOSS_HEAL * StatMath.ONE)
			if got > 0:
				ctx.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": String(EFFECT), "terrain": String(MOSS), "amount": got})
		else:
			_turn(ctx, who)
		ctx.drain()


static func _turn(ctx: BattleContext, who: CombatantRuntime) -> void:
	var moved := {}
	for rt: RuleRuntime in who.rules:
		if not (who.terrain["uids"] as Array).has(rt.source_uid) or who.stopped_uids.has(rt.source_uid) or not WeaponHabits.on_cooldown(rt) or not rt.state.has(CooldownCadence.READY_AT):
			continue
		var before := int(rt.state[CooldownCadence.READY_AT])
		var ready := ctx.schedule.advance_time(rt, StatMath.from_float(TURN_CUT), ctx.now)
		if ready >= 0 and ready < before:
			rt.state[CooldownCadence.READY_AT] = ready
			moved[rt.source_uid] = maxi(before - ready, int(moved.get(rt.source_uid, 0)))
	if not moved.is_empty():
		ctx.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": String(EFFECT), "terrain": String(GEAR), "moved": moved})


## 碎石：占着石头的武器付完一次耐力，有一成再付一份（不够就付到光，不拦它出手）
static func paid(ctx: RuleContext, cost: int) -> void:
	var who := ctx.owner
	if cost <= 0 or id_of(who.terrain) != GRAVEL or not (who.terrain["uids"] as Array).has(ctx.source_uid()) or ctx.battle.rng.randi_range(1, 100) > SLIP_PCT:
		return
	var more := -who.resources.change(BattleStats.RES_STAMINA, -mini(cost, who.resources.current(BattleStats.RES_STAMINA)), BattleEvent.REASON_COST)
	if more > 0:
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": String(EFFECT), "terrain": String(GRAVEL), "uid": ctx.source_uid(), "amount": more})


## 战记那一行；[param item] 是 uid → 名字
static func message(e: BattleEvent, item: Callable) -> String:
	match e.get_name(&"terrain"):
		MOSS:
			return UiText.t("terrain.log.soft_moss") % TextTemplate.num(StatMath.to_float(e.get_int(&"amount")))
		GRAVEL:
			return UiText.t("terrain.log.loose_gravel") % [item.call(e.get_int(&"uid")), TextTemplate.num(StatMath.to_float(e.get_int(&"amount")))]
	var names: Array = (e.payload["moved"] as Dictionary).keys().map(func(uid: Variant) -> String: return item.call(int(uid)))
	return UiText.t("terrain.log.gear_floor") % UiText.t("terrain.and").join(PackedStringArray(names))
#endregion


#region 文字
static func title(id: StringName) -> String:
	return UiText.t("terrain.name." + String(id))


static func what(id: StringName) -> String:
	var args: Array = {
		PASS: [PASS_SEC], WATER: [WATER_COST, WATER_SLOW], GRAVEL: [SLIP_PCT, DRY_ARMOR], WIND: [WIND_WEIGHT, WIND_SPEED],
		GEAR: [TURN_SEC, TURN_CUT], MOSS: [MOSS_SEC, MOSS_HEAL],
	}[id]
	return UiText.t("terrain.what." + String(id)) % args


## 敌情和节点说明里那一行；没有地形 = 空
static func intel(content: Dictionary) -> String:
	var id := id_of(of(content))
	return UiText.t("terrain.line") % [title(id), what(id)] if id != &"" else ""
#endregion
