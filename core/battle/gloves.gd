## GLOVE-01：四副手套（设计稿 docs/plans/2026-12-24-gloves-and-boots.md）。手套要和武器共边才有用，只认一把。
##
## - 认哪把：共边最长的那把；一样长的认靠上的，再认靠左的。左手的手套只在单手武器里认
## - 一把武器只认一副：两副都认它时给共边长的那副，一样长给靠上靠左的；没轮到的那副不改认别的
##
## 摆法在编译那一刻读成 [member CombatantSpec.breakers] 的 [constant KEY]，战斗里不回看背包
class_name Gloves
extends RefCounted

const ROPE := &"rope_gloves"
const FALCON := &"falconer_glove"
const FISTS := &"mailed_fists"
const LEFT := &"left_glove"
const ECHO := &"echo_gloves"     # FUSE-01：架鹰手套和左手的手套合成一副，再加一条自己的
const IDS: Array[StringName] = [ROPE, FALCON, FISTS, LEFT, ECHO]
const HALVES: Array[StringName] = [FALCON, LEFT]

## [member CombatantSpec.breakers] 的键：{武器 uid: {"id": 哪副, "uid": 手套 uid, "pet": 架鹰手套叫的宠物 uid}}
const KEY := "gloves"
## 左右手：[{"uid": 手套 uid, "pair": [左边那把, 右边那把], "last": 上一次出手的是哪把}]
const HANDS := "hands"

## 麻绳手套：耗耐少百分之几
const ROPE_PCT := 20
## 架鹰手套：每命中几次叫一次宠物，两次之间至少隔几秒
const PET_EVERY := 3
const PET_GAP := 4
## 铁手套：出手后身上带的状态（几点格挡、几秒写在状态里）
const GUARD := &"mailed_guard"
## 左手的手套：再出一次的机会、那一次的伤害
const AGAIN_PCT := 15
const AGAIN_DAMAGE := 60
## 左右手：左右两把轮流出手，另一把的这次冷却短百分之几
const HANDS_PCT := 8


#region 摆法
static func is_glove(def: ItemDef) -> bool:
	return def != null and IDS.has(def.id)


static func present(board: GridInventory, it: ItemInstance) -> bool:
	return it.def != null and not it.is_benched() and not Showcase.shown(board, it)


## 手套 uid → 它管着的武器 uid
static func pairs(board: GridInventory) -> Dictionary:
	var out := {}
	if board == null:
		return out
	var won := {}     # 武器 uid → [共边, 手套]
	for it: ItemInstance in board.items():
		if not is_glove(it.def) or not present(board, it):
			continue
		var weapon := wanted(board, it)
		if weapon == null:
			continue
		var edge := shared_edge(board, it, weapon.uid)
		var held: Array = won.get(weapon.uid, [])
		if held.is_empty() or edge > int(held[0]) or (edge == int(held[0]) and before(it, held[1])):
			won[weapon.uid] = [edge, it]
	for uid: int in won:
		out[(won[uid][1] as ItemInstance).uid] = uid
	return out


## 这副手套想认的那把（可能已经归了别的手套）；没有挨着的武器 = null
static func wanted(board: GridInventory, glove: ItemInstance) -> ItemInstance:
	return closest(board, glove, func(it: ItemInstance) -> bool:
		return it.def.has_tag(&"weapon") and (glove.def.id != LEFT or it.def.has_tag(&"one_hand")))


## 架鹰手套叫的那只：共边最长的宠物，一样长算靠上靠左的；没有挨着的再看搭桥镜连上的
static func pet_of(board: GridInventory, glove: ItemInstance) -> ItemInstance:
	var is_pet := func(it: ItemInstance) -> bool: return it.def.has_tag(&"pet")
	var near := closest(board, glove, is_pet)
	if near != null:
		return near
	for uid in RuleBreakers.peers(board, glove.uid):
		var it := board.get_item(uid)
		if it != null and present(board, it) and is_pet.call(it) and (near == null or before(it, near)):
			near = it
	return near


## 有边相贴、[param fits] 认的里面贴得最长的那件，一样长算靠上靠左的
static func closest(board: GridInventory, glove: ItemInstance, fits: Callable) -> ItemInstance:
	var best: ItemInstance = null
	var most := 0
	for uid in RuleBreakers.touching(board, glove):
		var it := board.get_item(uid)
		if it == null or not present(board, it) or not fits.call(it):
			continue
		var edge := shared_edge(board, glove, uid)
		if edge > most or (edge == most and best != null and before(it, best)):
			best = it
			most = edge
	return best


## 两件东西贴着的边一共几格长
static func shared_edge(board: GridInventory, inst: ItemInstance, uid: int) -> int:
	var n := 0
	for local in inst.cells():
		for d in RuleBreakers.DIRS:
			if board.cell_uid(inst.origin + local + d) == uid:
				n += 1
	return n


## [param a] 是不是比 [param b] 更靠上；一样高就看谁更靠左
static func before(a: ItemInstance, b: ItemInstance) -> bool:
	var ca := _corner(a)
	var cb := _corner(b)
	return ca.y < cb.y or (ca.y == cb.y and ca.x < cb.x)


## 最上面一排里最左的那格
static func _corner(it: ItemInstance) -> Vector2i:
	var best := Vector2i(1 << 20, 1 << 20)
	for local in it.cells():
		var c := it.origin + local
		if c.y < best.y or (c.y == best.y and c.x < best.x):
			best = c
	return best


## 左右手左边、右边紧挨着的那把武器 `[左, 右]`：一边有几把就取贴得最长的，一样长算靠上的；哪边没有就是空
static func sides(board: GridInventory, glove: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		var edge := {}
		for local in glove.cells():
			var uid := board.cell_uid(glove.origin + local + d)
			var it := board.get_item(uid) if uid > GridInventory.EMPTY_UID and uid != glove.uid else null
			if it != null and present(board, it) and it.def.has_tag(&"weapon"):
				edge[uid] = int(edge.get(uid, 0)) + 1
		var best := 0
		for uid: int in edge:
			if best == 0 or edge[uid] > edge[best] or (edge[uid] == edge[best] and before(board.get_item(uid), board.get_item(best))):
				best = uid
		if best == 0 or out.has(best):
			return [] as Array[int]
		out.append(best)
	return out
#endregion


#region 编译
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null:
		return
	var worn := {}
	var on := pairs(board)
	for glove: int in on:
		var item := spec.item_of(int(on[glove]))
		if item == null or spec.item_of(glove) == null:
			continue
		var inst := board.get_item(glove)
		var row := {"id": String(inst.def.id), "uid": glove}
		match inst.def.id:
			ROPE:
				StatModifier.make(BattleStats.STAMINA_COST, StatModifier.Mode.MULT, -float(ROPE_PCT)).apply_to(item.stats, 1)
			FALCON:
				var pet := pet_of(board, inst)
				if pet == null or spec.item_of(pet.uid) == null:
					continue
				row["pet"] = pet.uid
			ECHO:
				var bird := pet_of(board, inst)
				row["pet"] = bird.uid if bird != null and spec.item_of(bird.uid) != null else 0
		worn[item.source_uid] = row
	if not worn.is_empty():
		spec.breakers[KEY] = worn
	var hands: Array = []
	for it: ItemInstance in board.items():
		if it.def == null or it.def.id != ECHO or not present(board, it):
			continue
		var two := sides(board, it)
		if two.size() == 2 and two.all(func(uid: int) -> bool: return spec.item_of(uid) != null):
			hands.append({"uid": it.uid, "pair": two, "last": 0})
	if not hands.is_empty():
		spec.breakers[HANDS] = hands
#endregion


#region 战斗
static func _row(owner: CombatantRuntime, uid: int, id: StringName) -> Dictionary:
	var row: Dictionary = (owner.breakers.get(KEY, {}) as Dictionary).get(uid, {})
	var worn := StringName(String(row.get("id", "")))
	return row if worn == id or (worn == ECHO and HALVES.has(id)) else {}


## 武器发出手事件的那一刻：铁手套、左右手
static func on_fired(owner: CombatantRuntime, rc: RuleContext) -> void:
	if owner.breakers.has(KEY) and not _row(owner, rc.source_uid(), FISTS).is_empty():
		ApplyStatus.give(rc, owner, ContentLibrary.buffs().get(GUARD, null) as BuffDef, 1)
	if owner.breakers.has(HANDS) and rc.kind == RuleEngine.KIND_AUTO and WeaponHabits.strikes(owner, rc.runtime):
		_alternate(owner, rc)


## 左右手：这一把和上一次出手的不是同一把，就让另一把的这次冷却短一截
static func _alternate(owner: CombatantRuntime, rc: RuleContext) -> void:
	var uid := rc.source_uid()
	for row: Dictionary in owner.breakers[HANDS]:
		var pair: Array = row["pair"]
		if not pair.has(uid):
			continue
		var other: int = pair[1] if pair[0] == uid else pair[0]
		var turn := int(row["last"]) == other
		row["last"] = uid
		if not turn:
			continue
		var full := 0
		for rt: RuleRuntime in owner.rules:
			if rt.source_uid == other and WeaponHabits.on_cooldown(rt) and WeaponHabits.strikes(owner, rt):
				full = maxi(full, int(rt.state.get(CooldownCadence.LAST_FULL, 0)))
		var moved := WeaponHabits.hasten(rc, other, StatMath.mul(full, StatMath.from_percent(HANDS_PCT)))
		if moved > 0:
			_note(rc.battle, owner.side, ECHO, {"uid": int(row["uid"]), "target": other, "fp": moved})


## 武器打中了一下：架鹰手套数满就叫宠物。还在歇的时候照数，歇够了的下一次命中再叫
static func on_hit(rc: RuleContext) -> void:
	var owner := rc.owner
	if owner == null or not owner.breakers.has(KEY) or rc.kind == RuleEngine.KIND_ENCHANT:
		return
	var row := _row(owner, rc.source_uid(), FALCON)
	if row.is_empty():
		return
	row["hits"] = int(row.get("hits", 0)) + 1
	var now := rc.battle.now
	var pet := int(row.get("pet", 0))
	if pet == 0 or int(row["hits"]) < PET_EVERY or now < int(row.get("ready", 0)) or owner.stopped_uids.has(pet):
		return
	for raw in owner.rules:
		var rt := raw as RuleRuntime
		if rt.source_uid != pet or rt.buff != null or rt.rule == null or not rt.rule.is_valid() or not rt.rule.trigger.is_self_driven():
			continue
		row["hits"] = 0
		row["ready"] = now + PET_GAP * StatMath.ONE
		_note(rc.battle, owner.side, FALCON, {"uid": int(row["uid"]), "target": pet, "ready_at": row["ready"]})
		RuleEngine.fire_free(rc.battle, owner, rt)
		return


## 武器这一次出手结算完了：左手的手套掷一次，中了再出一次。再出的那一次不掷，所以不会自己接自己
static func again(rc: RuleContext) -> RuleContext:
	var owner := rc.owner
	if not owner.breakers.has(KEY) or rc.kind == RuleEngine.KIND_EXTRA or rc.fire_seq < 0 or rc.runtime.buff != null:
		return null
	var row := _row(owner, rc.source_uid(), LEFT)
	if row.is_empty() or not owner.tags_of(rc.source_uid()).has(&"one_hand") or not WeaponHabits.strikes(owner, rc.runtime):
		return null
	var foe := rc.opponent()
	if not owner.is_alive() or foe == null or not foe.is_alive() or not owner.owns_rule(rc.runtime):
		return null
	if rc.roll("left_glove", 1, 100, AGAIN_PCT) > AGAIN_PCT:
		return null
	_note(rc.battle, owner.side, LEFT, {"uid": int(row["uid"]), "target": rc.source_uid()})
	var more := RuleContext.create(rc.battle, owner, rc.runtime)
	more.kind = RuleEngine.KIND_EXTRA
	more.root = rc.root
	more.parent = rc.fire_seq
	more.amps = [DamageAmp.make(LEFT, float(AGAIN_DAMAGE - 100), DamageAmp.When.ALWAYS, DamageAmp.At.SWING)]
	return more


static func _note(ctx: BattleContext, side: int, id: StringName, more: Dictionary) -> void:
	var row := {"effect": String(id)}
	row.merge(more)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, side, row)
#endregion


#region 文字
## 战记一行；[param glove] 手套名、[param target] 出手那件的名字
static func message(e: BattleEvent, glove: String, target: String) -> String:
	if e.get_name(&"effect") == ECHO:
		return UiText.t("log.echo_gloves") % [glove, target, TextTemplate.num(snappedf(StatMath.to_float(e.get_int(&"fp")), 0.01))]
	return UiText.t("log.%s" % e.payload.get("effect", "")) % [glove, target]


## 悬浮窗：规则一行；摆在背包里时再写现在戴在哪把上
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not is_glove(inst.def):
		return out
	var grid := board as GridInventory
	var laid := grid != null and grid.requires_bag and grid.has_item(inst.uid) and present(grid, inst)
	var weapon := wanted(grid, inst) if laid else null
	var on := not laid or (weapon != null and pairs(grid).has(inst.uid))
	var two: Array = sides(grid, inst) if laid and inst.def.id == ECHO else []
	var pet := pet_of(grid, inst) if laid and inst.def.id in [FALCON, ECHO] else null
	match inst.def.id:
		ROPE:
			out.append(TipTone.tell(UiText.t("tip.rope_gloves") % ROPE_PCT, on))
		FALCON:
			out.append(TipTone.tell(UiText.t("tip.falconer_glove") % [PET_EVERY, PET_GAP], on and (not laid or pet != null)))
		FISTS:
			var guard := ContentLibrary.buffs().get(GUARD, null) as BuffDef
			if guard != null:
				out.append(TipTone.tell(UiText.t("tip.mailed_fists") % [roundi(guard.duration_sec), guard.axis_stacks_per(StatAxes.BLOCK)], on))
		LEFT:
			out.append(TipTone.tell(UiText.t("tip.left_glove") % [AGAIN_PCT, AGAIN_DAMAGE], on))
		ECHO:
			out.append(TipTone.tell(UiText.t("tip.falconer_glove") % [PET_EVERY, PET_GAP], on and (not laid or pet != null)))
			out.append(TipTone.tell(UiText.t("tip.left_glove") % [AGAIN_PCT, AGAIN_DAMAGE], on))
			out.append(TipTone.tell(UiText.t("tip.echo_gloves") % HANDS_PCT, not laid or two.size() == 2))
	out.append(TipTone.tell(UiText.t("tip.glove_rule"), on))
	if not laid:
		return out
	if inst.def.id == ECHO:
		out.append(TipTone.state(UiText.t("tip.echo_pair") % [Names.of_item(grid.get_item(two[0])), Names.of_item(grid.get_item(two[1]))] if two.size() == 2 else UiText.t("tip.echo_idle"), two.size() == 2))
	if weapon == null:
		out.append(TipTone.state(UiText.t("tip.glove_idle_left" if inst.def.id == LEFT else "tip.glove_idle"), false))
		return out
	out.append(TipTone.state(UiText.t("tip.glove_on" if on else "tip.glove_taken") % Names.of_item(weapon), on))
	if on and inst.def.id in [FALCON, ECHO]:
		out.append(TipTone.state(UiText.t("tip.glove_pet") % Names.of_item(pet) if pet != null else UiText.t("tip.glove_no_pet"), pet != null))
	return out
#endregion
