## GLOVE-01：四副手套（设计稿 docs/plans/2026-12-24-gloves-and-boots.md）。手套靠增益槽给效果（作者 2027-01-02），只认一把。
##
## - 认哪把：站在增益槽上的武器里，按 [member AdjacencyProfile.grant_cells] 的先后取头一把。格位跟着手套转，转一下就能换一把
## - 一把武器只认一副：两副都认它时给靠上靠左的那副；没轮到的那副不改认别的
## - 左手的手套只认单手武器、架鹰手套还认宠物，都写在格位的条件里
##
## 麻绳手套的减耗耐写在数据里（grant_mods），其余几副的效果在这里。摆法在编译那一刻读成 [member CombatantSpec.breakers] 的 [constant KEY]，战斗里不回看背包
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
## 左右手：[{"uid": 手套 uid, "pair": [增益槽里头两把武器], "last": 上一次出手的是哪把}]
const HANDS := "hands"

## 架鹰手套：每命中几次叫一次宠物，两次之间至少隔几秒
const PET_EVERY := 3
const PET_GAP := 4
## 铁手套：出手后身上带的状态（几点格挡、几秒写在状态里）
const GUARD := &"mailed_guard"
## 左手的手套：再出一次的机会、那一次的伤害
const AGAIN_PCT := 15
const AGAIN_DAMAGE := 60
## 左右手：那两把轮流出手，另一把的这次冷却短百分之几
const HANDS_PCT := 8


#region 摆法
static func is_glove(def: ItemDef) -> bool:
	return def != null and IDS.has(def.id)


static func present(board: GridInventory, it: ItemInstance) -> bool:
	return it.def != null and not it.is_benched() and not Showcase.shown(board, it)


## 手套 uid → 它管着的武器 uid。[param active] = 有效信仰（同 [method BattleCompiler._lit_neighbors]）
static func pairs(board: GridInventory, active: StringName = &"?") -> Dictionary:
	var out := {}
	if board == null:
		return out
	var won := {}     # 武器 uid → 手套
	for it: ItemInstance in board.items():
		if not is_glove(it.def) or not present(board, it):
			continue
		var weapon := wanted(board, it, active)
		if weapon != null and (not won.has(weapon.uid) or before(it, won[weapon.uid])):
			won[weapon.uid] = it
	for uid: int in won:
		out[(won[uid] as ItemInstance).uid] = uid
	return out


## 站在这副手套增益槽上的道具，按格位先后；搭桥镜这类连上的排在后面，靠上靠左的在前
static func on_slots(board: GridInventory, glove: ItemInstance, active: StringName = &"?") -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var p := glove.def.adjacency
	if p == null:
		return out
	var lit := BattleCompiler._lit_neighbors(board, glove, p.grant_cells, p.grant_filter, p.grant_filter_all, active, true)
	for uid in BattleCompiler._first_by_cells(board, glove, p.grant_cells, lit, lit.size()):
		out.append(board.get_item(uid))
		lit.erase(uid)
	var far: Array[ItemInstance] = []
	for uid in lit:
		far.append(board.get_item(uid))
	far.sort_custom(before)
	out.append_array(far)
	return out


static func _tagged(board: GridInventory, glove: ItemInstance, tag: StringName, active: StringName) -> Array[ItemInstance]:
	return on_slots(board, glove, active).filter(func(it: ItemInstance) -> bool: return it.def.has_tag(tag))


## 这副手套想认的那把（可能已经归了别的手套）；增益槽上没有武器 = null
static func wanted(board: GridInventory, glove: ItemInstance, active: StringName = &"?") -> ItemInstance:
	var on := _tagged(board, glove, &"weapon", active)
	return on[0] if not on.is_empty() else null


## 架鹰手套叫的那只：增益槽上的头一只宠物
static func pet_of(board: GridInventory, glove: ItemInstance, active: StringName = &"?") -> ItemInstance:
	var on := _tagged(board, glove, &"pet", active)
	return on[0] if not on.is_empty() else null


## 左右手管着轮流出手的两把 `[uid, uid]`：增益槽上的头两把武器；不到两把就是空
static func two_of(board: GridInventory, glove: ItemInstance, active: StringName = &"?") -> Array[int]:
	var out: Array[int] = []
	var on := _tagged(board, glove, &"weapon", active)
	if on.size() >= 2:
		out.assign([on[0].uid, on[1].uid])
	return out


## 增益槽上真的吃到这副手套效果的那几件：格位只在它们身上点亮，连结也只连它们
static func served(board: GridInventory, glove: ItemInstance, active: StringName = &"?") -> Array[int]:
	var out: Array[int] = []
	if not present(board, glove):
		return out
	var on := pairs(board, active)
	if on.has(glove.uid):
		out.append(int(on[glove.uid]))
		var pet := pet_of(board, glove, active) if glove.def.id in [FALCON, ECHO] else null
		if pet != null and not out.has(pet.uid):
			out.append(pet.uid)
	if glove.def.id == ECHO:
		for uid in two_of(board, glove, active):
			if not out.has(uid):
				out.append(uid)
	return out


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
#endregion


#region 编译
static func compile_into(spec: CombatantSpec, board: GridInventory, active: StringName = &"?") -> void:
	if board == null:
		return
	var worn := {}
	var on := pairs(board, active)
	for glove: int in on:
		var item := spec.item_of(int(on[glove]))
		if item == null or spec.item_of(glove) == null:
			continue
		var inst := board.get_item(glove)
		var row := {"id": String(inst.def.id), "uid": glove}
		match inst.def.id:
			FALCON:
				var pet := pet_of(board, inst, active)
				if pet == null or spec.item_of(pet.uid) == null:
					continue
				row["pet"] = pet.uid
			ECHO:
				var bird := pet_of(board, inst, active)
				row["pet"] = bird.uid if bird != null and spec.item_of(bird.uid) != null else 0
		worn[item.source_uid] = row
	if not worn.is_empty():
		spec.breakers[KEY] = worn
	var hands: Array = []
	for it: ItemInstance in board.items():
		if it.def == null or it.def.id != ECHO or not present(board, it):
			continue
		var two := two_of(board, it, active)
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


## 摆在背包里、算数的时候才说得上生效没有
static func _laid(inst: ItemInstance, board: ItemContainer) -> bool:
	var grid := board as GridInventory
	return grid != null and grid.requires_bag and grid.has_item(inst.uid) and present(grid, inst)


## 悬浮窗：这副给出去的效果，一条一行（前面配增益槽图标），没生效的是灰的（[TipTone]）；麻绳手套的由 [AdjacencyText] 按数据写
static func rule_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not is_glove(inst.def):
		return out
	var id := inst.def.id
	var grid := board as GridInventory
	var laid := _laid(inst, board)
	var on := not laid or pairs(grid).has(inst.uid)
	if id in [FALCON, ECHO]:
		out.append(TipTone.state(UiText.t("tip.falconer_glove") % [PET_EVERY, PET_GAP], on and (not laid or pet_of(grid, inst) != null)))
	if id in [LEFT, ECHO]:
		out.append(TipTone.state(UiText.t("tip.left_glove") % [AGAIN_PCT, AGAIN_DAMAGE], on))
	if id == ECHO:
		out.append(TipTone.state(UiText.t("tip.echo_gloves") % HANDS_PCT, not laid or two_of(grid, inst).size() == 2))
	var guard := ContentLibrary.buffs().get(GUARD, null) as BuffDef if id == FISTS else null
	if guard != null:
		out.append(TipTone.state(UiText.t("tip.mailed_fists") % [roundi(guard.duration_sec), guard.axis_stacks_per(StatAxes.BLOCK)], on))
	return out


## 悬浮窗：只戴一把的规矩；摆在背包里时再写现在戴在哪把上
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not is_glove(inst.def):
		return out
	var grid := board as GridInventory
	var laid := _laid(inst, board)
	var weapon := wanted(grid, inst) if laid else null
	var on := not laid or pairs(grid).has(inst.uid)
	out.append(TipTone.tell(UiText.t("tip.glove_rule"), on))
	if not laid:
		return out
	var pet := pet_of(grid, inst) if inst.def.id in [FALCON, ECHO] else null
	if inst.def.id == ECHO:
		var two := two_of(grid, inst)
		out.append(TipTone.state(UiText.t("tip.echo_pair") % [Names.of_item(grid.get_item(two[0])), Names.of_item(grid.get_item(two[1]))] if two.size() == 2 else UiText.t("tip.echo_idle"), two.size() == 2))
	if weapon == null:
		out.append(TipTone.state(UiText.t("tip.glove_idle_left" if inst.def.id == LEFT else "tip.glove_idle"), false))
		return out
	out.append(TipTone.state(UiText.t("tip.glove_on" if on else "tip.glove_taken") % Names.of_item(weapon), on))
	if on and inst.def.id in [FALCON, ECHO]:
		out.append(TipTone.state(UiText.t("tip.glove_pet") % Names.of_item(pet) if pet != null else UiText.t("tip.glove_no_pet"), pet != null))
	return out
#endregion
