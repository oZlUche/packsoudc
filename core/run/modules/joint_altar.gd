## JOINT-03（docs/plans/2026-12-15-joint-rewards.md 第一节）：在神坛上用的两种联合服务，给 [JointModule] 用的规则。
##
## - 晶石献仪：献一枚基础晶石，把赐福给包里另一件带同一种元素的东西，占掉这座神坛的那一次机会。候选先摆出来，挑定了才收晶石；
##   二档摆两件；三档可以改挑别的元素。候选按这一局的种子抽，不放回，神坛原本会赐福的那件不算。
## - 灯下施食：供一份普通食物，正在生效的一份正向饱食多管 1 步（二档 2 步）；三档可以改成两份各多 1 步。不占神坛的机会。
##   靠隔热餐套多出来的步数和这里的只取长的那一份。
class_name JointAltar
extends RefCounted

const CRYSTALS := {&"fire_crystal_low": &"fire", &"ice_crystal_low": &"ice", &"lightning_crystal_low": &"lightning"}


## 能交出去的：没锁、不是借的、没押着、不是没付钱的
static func _free(run: RunState, inst: ItemInstance) -> bool:
	return not inst.is_locked_by_player() and not inst.is_pinned() and not inst.is_reserved() and not inst.is_staked() \
		and not LoanCase.is_loan(inst) and not ShopSession.blocks(run, inst.uid)


static func can_give(run: RunState, inst: ItemInstance) -> bool:
	return _free(run, inst)


#region 晶石献仪
static func crystals(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in run.board.items():
		if CRYSTALS.has(inst.def.id) and _free(run, inst):
			out.append(inst)
	return out


## 身上这件带哪些元素：施加的、附魔盖印的、标签写着的；[param compiled] = 编译后的那一件（法杖里装的晶石也算）
static func elements_in(inst: ItemInstance, compiled: CompiledItem = null) -> Array[StringName]:
	var out := ReactionResolver.elements_of_item(compiled)
	for a in inst.def.applies:
		if a != null and a.buff != null:
			out.append(a.buff.element)
	out.append(StringName(String(Forge.enchant_of(inst).get("element", ""))))
	for e in ReactionResolver.ELEMENTS:
		if inst.def.has_tag(e):
			out.append(e)
	return out


## 晶石能对上的候选：{元素: [ItemInstance]}。只列抽中的（[param n] 件），没有的元素不在里面
static func candidates(run: RunState, n: int) -> Dictionary:
	var god := run.active_faith_id()
	var first := Blessings.best_candidate(run.board, run.items, god)
	if first == null:
		first = Blessings.best_candidate(run.storage, run.items, god)
	var out := {}
	if first == null:
		return out
	var built := {}
	for it in run.compile_player(true).items:
		built[it.source_uid] = it
	var all: Array = run.board.items() + run.storage.items()
	all.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for e: StringName in CRYSTALS.values():
		var kinds := {first.def.id: true}
		var pool: Array[ItemInstance] = []
		for inst: ItemInstance in all:
			if not kinds.has(inst.def.id) and not TempLayers.held(inst) and Blessings.variant_of(run.items, inst.def.id, god) != null \
					and elements_in(inst, built.get(inst.uid)).has(e):
				kinds[inst.def.id] = true
				pool.append(inst)
		if pool.is_empty():
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:crystal_rite:%d:%s" % [run.run_seed, run.travel.current_id, e])
		var picked: Array[ItemInstance] = []
		while picked.size() < n and not pool.is_empty():
			picked.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
		out[e] = picked
	return out


## 献 [param crystal] 能赐福的：三档哪种元素都行，否则只有它自己那一种
static func rite_options(run: RunState, crystal: ItemInstance, tier: int) -> Dictionary:
	var out := candidates(run, 1 if tier < 2 else 2)
	for e: StringName in out.keys():
		if tier < 3 and (crystal == null or CRYSTALS.get(crystal.def.id, &"") != e):
			out.erase(e)
	return out


static func rite_why(run: RunState, tier: int) -> String:
	var altar := AltarModule.of(run)
	if altar == null or not run.faith_bless:
		return UiText.t("field.prayer_locked")
	if not altar.is_open():
		return UiText.t("field.prayer_no_altar")
	if altar.aided_by_other(JointServices.RITE):
		return UiText.t("altar.aided")
	var mine := crystals(run)
	if mine.is_empty():
		return UiText.t("joint.need_crystal")
	var found := candidates(run, 1)
	return "" if mine.any(func(c: ItemInstance) -> bool: return found.has(CRYSTALS[c.def.id]) or (tier >= 3 and not found.is_empty())) else UiText.t("joint.no_match")


## 献上去：先赐福，成了才收晶石。返回说给玩家的一句，空 = 没成
static func rite(run: RunState, tier: int, crystal_uid: int, target: int) -> String:
	var crystal := run.board.get_item(crystal_uid)
	if rite_why(run, tier) != "" or not crystals(run).has(crystal):
		return ""
	if not rite_options(run, crystal, tier).values().any(func(row: Array) -> bool: return row.any(func(i: ItemInstance) -> bool: return i.uid == target)):
		return ""
	var altar := AltarModule.of(run)
	var line := altar.bless_pick(target)
	if line != "":
		altar.aid(JointServices.RITE)
		run.board.remove(crystal_uid)
		run.refresh_encumbrance()
	return line
#endregion


#region 灯下施食
static func foods(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in run.board.items():
		if inst.def.has_tag(FoodModule.TAG) and inst.def.rarity <= 0 and not inst.def.has_faith() and not inst.def.is_blessed() and _free(run, inst):
			out.append(inst)
	return out


## 只挑一份时多几步；两份一起时各多 1 步
static func lamp_steps(tier: int, count: int) -> int:
	return 1 if tier < 2 or count > 1 else 2


## 这一份实际能多几步：隔热餐套已经多给过的不重复给
static func gain(entry: Dictionary, steps: int) -> int:
	return maxi(0, steps - int(entry.get("sleeve", 0)))


## 能延长的饱食在 [member FoodModule.entries] 里的位置
static func lamp_targets(run: RunState, steps: int) -> Array[int]:
	var out: Array[int] = []
	var food := FoodModule.of(run)
	for i in food.entries.size() if food != null else 0:
		if KitModule.positive(food, food.entries[i]) and gain(food.entries[i], steps) > 0:
			out.append(i)
	return out


static func lamp_why(run: RunState, tier: int) -> String:
	if not AltarModule.at_altar(run):
		return UiText.t("joint.at_altar")
	if foods(run).is_empty():
		return UiText.t("joint.need_meal")
	return "" if not lamp_targets(run, lamp_steps(tier, 1)).is_empty() else UiText.t("joint.no_meal_on")


static func lamp(run: RunState, tier: int, food_uid: int, picks: Array[int]) -> String:
	var steps := lamp_steps(tier, picks.size())
	var legal := lamp_targets(run, steps)
	if lamp_why(run, tier) != "" or not foods(run).has(run.board.get_item(food_uid)) or picks.is_empty() or picks.size() > lamp_room(tier) \
			or (picks.size() == 2 and picks[0] == picks[1]) or not picks.all(func(i: int) -> bool: return legal.has(i)):
		return ""
	var food := FoodModule.of(run)
	var said: Array[String] = []
	for i in picks:
		var more := gain(food.entries[i], steps)
		said.append(UiText.t("joint.longer") % [Names.of(food.def_of(food.entries[i])), more])
		food.extend(i, more)
	run.board.remove(food_uid)
	run.refresh_encumbrance()
	return UiText.t("tip.list_sep").join(said)


static func lamp_room(tier: int) -> int:
	return 1 if tier < 3 else 2
#endregion
