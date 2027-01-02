## CURSE-01：六件有毛病的东西（设计稿 docs/plans/2026-12-24-cursed-things.md）。效果比同档强，毛病去不掉，只能靠摆法伺候。
##
## - 吃醋的剑：挨着别的武器就不出手（[method quiet]，编译时当它不在场）
## - 饿匣子：打完一场吃一件挨着的（[method meal]）；吃过几件给全部武器加伤，记在一局里（[CursedRun]）
## - 走来走去的戒指：每走一步挪一格（[CursedRun]）；急速写在它自己的邻接里
## - 沉甸甸的心：重量跟着等级走（[method extra_weight]），护甲跟着自身重量走
## - 倒着点的灯：指着的一整条（没转时朝上）空着才亮，空几格回几份（[method open_above]）
## - 最后一页：背包空格不多才算数，一局救一次（[method save]）
##
## 这里管摆法、编译、战斗和说明；什么时候吃、挪、救过没有、从哪来，在 [CursedRun]
class_name Cursed
extends RefCounted

const BLADE := &"jealous_blade"
const BOX := &"hungry_box"
const RING := &"wandering_ring"
const HEART := &"heavy_heart"
const LAMP := &"upside_lamp"
const PAGE := &"last_page"
const IDS: Array[StringName] = [BLADE, BOX, RING, HEART, LAMP, PAGE]

## 饿匣子：每吃一件加几（%）、最多加几；没得吃下一场少几（%）生命
const FED_PCT := 4
const FED_MAX := 40
const HUNGER_PCT := 10
## 沉甸甸的心：最低多重、每点重量几点护甲、等级记在 [member ItemInstance.state] 的哪一键
const HEART_MIN := 8
const HEART_ARMOR := 12
const LEVEL_KEY := "heart_level"
## 最后一页：空格最多几格、救回来给几成（%）生命
const PAGE_ROOM := 4
const PAGE_HEAL := 30
## [member CombatantSpec.breakers] 的键：最后一页这一场还能救
const SAVE := "last_page"


#region 摆法
static func is_cursed(def: ItemDef) -> bool:
	return def != null and IDS.has(def.id)


## 挨着的道具：四边相贴的，加上搭桥镜、连根连上的
static func near(board: GridInventory, inst: ItemInstance) -> Array[int]:
	var out := RuleBreakers.touching(board, inst)
	for uid in RuleBreakers.peers(board, inst.uid):
		if not out.has(uid):
			out.append(uid)
	return out


## 摆在这儿不起作用的：挨着武器的剑、指着的那条没空出来的灯。编译时当它们不在场
static func quiet(board: GridInventory, inst: ItemInstance) -> bool:
	if board == null or inst == null or inst.def == null or not board.has_item(inst.uid):
		return false
	match inst.def.id:
		BLADE:
			return rival(board, inst) != null
		LAMP:
			return open_above(board, inst) <= 0
	return false


## 让剑吃醋的那把；没有 = null
static func rival(board: GridInventory, blade: ItemInstance) -> ItemInstance:
	for uid in near(board, blade):
		var it := board.get_item(uid)
		if it != null and it.def.has_tag(&"weapon") and not it.is_benched():
			return it
	return null


## 灯指着的那条空着几格（只数能放东西的格）。从灯到棋盘边有一件东西就是 0
static func open_above(board: GridInventory, lamp: ItemInstance) -> int:
	var n := 0
	var step := ItemSide.way(lamp.def, lamp.rotation)
	for start in ItemSide.of(lamp):
		var at := start
		while board.in_bounds(at):
			if board.cell_uid(at) != GridInventory.EMPTY_UID:
				return 0
			if board.is_covered(at):
				n += 1
			at += step
	return n


## 饿匣子下一件吃谁：挨着的里面最便宜的，一样便宜吃先拿到的。没得吃 = null
static func meal(board: GridInventory) -> ItemInstance:
	var box := RuleBreakers.active(board, BOX)
	if box == null:
		return null
	var best: ItemInstance = null
	for uid in near(board, box):
		var it := board.get_item(uid)
		if edible(board, it) and (best == null or _cheaper(it, best)):
			best = it
	return best


static func _cheaper(a: ItemInstance, b: ItemInstance) -> bool:
	var va := bite_value(a)
	var vb := bite_value(b)
	return va < vb or (va == vb and a.uid < b.uid)


## 一口吃掉的值多少：成摞的、打捆的一口只吃一个
static func bite_value(it: ItemInstance) -> int:
	return ItemValue.unit_of(it) if it.def.stackable or it.state.has("bundle_members") else ItemValue.of_instance(it)


## 吃得了吗：包、任务物品、借来的、绑定的、玩家锁上的都不吃
static func edible(board: GridInventory, it: ItemInstance) -> bool:
	return it != null and it.def != null and not board.acts_as_bag(it.def) and not it.def.is_commission() and not it.def.is_signature() \
		and not it.is_loan() and not it.is_issued() and not it.is_bonded() and not it.is_reserved() and not it.is_locked_by_player() and not it.is_prepped() \
		and not board.holds(it.uid)


## 比定义里重多少：沉甸甸的心跟着等级走；最后一页没有重量（定义里写 0 是「按公式算」）
static func extra_weight(inst: ItemInstance) -> int:
	if inst.def.id == PAGE:
		return -ItemWeight.of(inst.def)
	if inst.def.id != HEART:
		return 0
	return maxi(HEART_MIN, int(inst.state.get(LEVEL_KEY, 0))) - inst.def.weight


static func heart_armor(board: GridInventory, inst: ItemInstance) -> int:
	return HEART_ARMOR * ItemWeight.of_in(inst, board)


static func page_counts(board: GridInventory) -> bool:
	return RuleBreakers.active(board, PAGE) != null and board.free_cell_count() <= PAGE_ROOM


## 存档读回来：等级还原成整数，读不懂的当没记过
static func normalize_state(state: Dictionary) -> void:
	if not state.has(LEVEL_KEY):
		return
	var n: Variant = state[LEVEL_KEY]
	if (n is int or n is float) and int(n) > 0:
		state[LEVEL_KEY] = int(n)
	else:
		state.erase(LEVEL_KEY)
#endregion


#region 编译
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null:
		return
	for item in spec.items:
		match item.def_id:
			LAMP:
				item.rules = BattleCompiler.amount_scaled_rules(item.rules, float(open_above(board, board.get_item(item.source_uid))))
			HEART:
				var inst := board.get_item(item.source_uid)
				item.stats.ensure(BattleStats.MAX_ARMOR).base += StatMath.ONE * (heart_armor(board, inst) - HEART_ARMOR * inst.def.weight)
	if page_counts(board):
		spec.breakers[SAVE] = true
#endregion


#region 战斗
## 最后一页：生命归零、神明和角色的保命都用完了，先轮到它，再轮到借命灯
static func save(who: CombatantRuntime, ctx: BattleContext) -> bool:
	if ctx == null or not bool(who.breakers.get(SAVE, false)):
		return false
	who.breakers[SAVE] = false
	who.resources.change(BattleStats.RES_HP, StatMath.ONE, BattleEvent.REASON_HEAL)
	who.resources.change(BattleStats.RES_HP, StatMath.mul(who.resources.maximum(BattleStats.RES_HP), StatMath.from_percent(PAGE_HEAL)), BattleEvent.REASON_HEAL)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": String(PAGE)})
	return true


static func message(_e: BattleEvent) -> String:
	return UiText.t("log.last_page") % PAGE_HEAL
#endregion


#region 说明
## 悬浮窗：毛病一行，再写好处；摆在背包里再写现在怎么样
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not is_cursed(inst.def):
		return out
	var id := inst.def.id
	out.append("[color=@danger]%s[/color]" % _fill("curse.%s" % id, {BOX: [HUNGER_PCT], HEART: [HEART_MIN], PAGE: [PAGE_ROOM]}.get(id, [])))
	if id != BLADE and id != RING:     # 剑的伤害、戒指给的急速，下面的数据行自己会写
		out.append("[color=@grant]%s[/color]" % _fill("curse.%s_good" % id, {BOX: [FED_PCT, FED_MAX], HEART: [HEART_ARMOR], PAGE: [PAGE_HEAL]}.get(id, [])))
	var grid := board as GridInventory
	if grid == null or not grid.requires_bag or not grid.has_item(inst.uid):
		return out
	var on := _works(grid, inst)
	var now := _now(grid, inst)
	if now != "":
		out.append(TipTone.tell(now, on))
	return TipTone.tell_all(out, on)


## 现在算不算数：不参战、被同名的顶掉、自己的毛病正好犯着（挨着武器的剑、没空出来的灯、空格太多的末页）= 不算
static func _works(grid: GridInventory, inst: ItemInstance) -> bool:
	if inst.is_benched() or Showcase.shown(grid, inst) or quiet(grid, inst):
		return false
	match inst.def.id:
		BOX:
			return RuleBreakers.active(grid, BOX) == inst
		PAGE:
			return RuleBreakers.active(grid, PAGE) == inst and grid.free_cell_count() <= PAGE_ROOM
	return true


static func _fill(key: String, values: Array) -> String:
	return UiText.t(key) % values if not values.is_empty() else UiText.t(key)


static func _now(grid: GridInventory, inst: ItemInstance) -> String:
	match inst.def.id:
		BLADE:
			var other := rival(grid, inst)
			return UiText.t("curse.now_blade") % Names.of_item(other) if other != null else ""
		BOX:
			if RuleBreakers.active(grid, BOX) != inst:
				return UiText.t("tip.breaker_spare")
			var next := meal(grid)
			return UiText.t("curse.now_box") % Names.of_item(next) if next != null else UiText.t("curse.now_box_empty")
		LAMP:
			var n := open_above(grid, inst)
			return UiText.t("curse.now_lamp") % n if n > 0 else UiText.t("curse.now_lamp_off")
		PAGE:
			if RuleBreakers.active(grid, PAGE) != inst:
				return UiText.t("tip.breaker_spare")
			return UiText.t("curse.now_page") % grid.free_cell_count()
	return ""
#endregion
