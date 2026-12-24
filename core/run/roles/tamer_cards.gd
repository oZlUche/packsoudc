## TAMER-02 驯兽师的八张牌（docs/plans/2026-12-23-tamer-cards.md）。开战前在编好的我方上改数，不写回道具定义。
##
## 普通专属（不限信仰）：【同窝】互相占住伙伴格的两只各 +10% 直接伤害 / 次；【训哨】所有宠物首次出手提前 0.4 秒 / 次（3 次封顶，
## 最早开战时）；【喂熟】本趟每带走一只幼崽，所有宠物 +4% 直接伤害 / 次；【轻笼】兽栏外的宠物计重减半（[method weight_rule]）。
## 无信者质变：【头狼】最高（同高取靠左）的宠物自主出手推进其余宠物冷却 10%（[code]core/battle/tamer_lead.gd[/code]）；
## 【独狼】棋盘上只有一只宠物：直接伤害 ×3，并当作自己的伙伴格已被占住（写给伙伴的跳过）；【混群】伙伴格也认武器；
## 【两手都要】见 [TamerTame]。
class_name TamerCards
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const LITTER_PCT := 10
const WHISTLE_SEC := 0.4
const WHISTLE_MAX := 3
const FED_PCT := 4
const LONE_PCT := 200     # ×3 = +200%
const PET := &"pet"
const WEAPON := &"weapon"


## 牌在这一局的层数（信神时质变牌为 0）
static func rank(run: RunState, key: String) -> int:
	return RoleRules.rank(run, key) if run != null and run.character_id == TamerTame.CHARACTER else 0


## 棋盘上参战的宠物 uid（升序）
static func pets(run: RunState, spec: CombatantSpec = null) -> Array[int]:
	var out: Array[int] = []
	if run == null or run.board == null:
		return out
	for it: ItemInstance in run.board.items():
		if it.def.has_tag(PET) and not it.is_benched() and (spec == null or spec.item_of(it.uid) != null):
			out.append(it.uid)
	out.sort()
	return out


## 宠物 [param uid] 的伙伴格上站着的、符合 [param filter] 的件
static func partners(board: GridInventory, uid: int, filter: Array[StringName]) -> Array[int]:
	var holder := board.get_item(uid)
	var prof: AdjacencyProfile = GrowthProfile.adjacency_of(holder) if holder != null else null
	if prof == null:
		return [] as Array[int]
	var cells: Array[Vector2i] = []
	cells.append_array(prof.receive_cells)
	for c in prof.grant_cells:
		if not cells.has(c):
			cells.append(c)
	return BattleCompiler._lit_neighbors(board, holder, cells, filter)


## 互相占住伙伴格的宠物（两边的伙伴格上都是对方）
static func mutual(board: GridInventory, ids: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for a in ids:
		for b in partners(board, a, [PET] as Array[StringName]):
			if ids.has(b) and partners(board, b, [PET] as Array[StringName]).has(a) and not out.has(a):
				out.append(a)
	out.sort()
	return out


## 本趟带走过几只幼崽（选牌前带走的也算）
static func tamed(run: RunState) -> int:
	var n := 0
	if run == null:
		return n
	for k in run.item_sources:
		if String((run.item_sources[k] as Dictionary).get("source", "")) == "tame":
			n += 1
	return n


## 按位置排：最高的在前，同高靠左的在前（看占的格子）
static func by_place(board: GridInventory, ids: Array[int]) -> Array[int]:
	var top := {}     # uid → 最靠上、再靠左的那一格，写成（行，列）好直接比
	for uid in ids:
		top[uid] = _cells_of(board.get_item(uid)).map(func(c: Vector2i) -> Vector2i: return Vector2i(c.y, c.x)).min()
	var out := ids.duplicate()
	out.sort_custom(func(a: int, b: int) -> bool: return top[a] < top[b])
	return out


## 头狼：最高的一只，同高取靠左；没有 = 0
static func lead_of(board: GridInventory, ids: Array[int]) -> int:
	return by_place(board, ids)[0] if not ids.is_empty() else 0


static func _cells_of(it: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in it.def.cells_rotated(it.rotation):
		out.append(it.origin + c)
	return out


## 开战前：在编好的我方上按牌改数
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if run == null or run.character_id != TamerTame.CHARACTER or run.board == null:
		return
	var board := run.board
	var ids := pets(run, spec)
	if ids.is_empty():
		return
	var litter := rank(run, "litter")
	if litter > 0:
		for uid in mutual(board, ids):
			spec.item_of(uid).stats.ensure(BattleStats.DAMAGE).add_percent(float(LITTER_PCT * litter))
	var fed := rank(run, "fed") * tamed(run)
	if fed > 0:
		for uid in ids:
			spec.item_of(uid).stats.ensure(BattleStats.DAMAGE).add_percent(float(FED_PCT * fed))
	var whistle := mini(WHISTLE_MAX, rank(run, "whistle"))
	if whistle > 0:
		for uid in ids:
			spec.pet_early[uid] = int(spec.pet_early.get(uid, 0)) + StatMath.from_float(WHISTLE_SEC * whistle)     # 和【撒欢】相加
	if rank(run, "mixed") > 0:
		for uid in ids:
			_mix(board, spec, uid)
	if rank(run, "lone") > 0 and ids.size() == 1:
		_lone(board, spec, ids[0])
	if rank(run, "lead") > 0 and ids.size() >= 2:
		var lead := lead_of(board, ids)
		var rest: Array = ids.filter(func(u: int) -> bool: return u != lead)
		spec.tamer_lead = {"uid": lead, "pets": rest}


## 混群：伙伴格上的武器当作那只伙伴 —— 宠物照自己的配合效果生效（受益给自己、增益给武器）
static func _mix(board: GridInventory, spec: CombatantSpec, uid: int) -> void:
	var holder := board.get_item(uid)
	var prof: AdjacencyProfile = GrowthProfile.adjacency_of(holder)
	var me := spec.item_of(uid)
	if prof == null or me == null:
		return
	var weapon := [WEAPON] as Array[StringName]
	if not prof.receive_cells.is_empty():
		var givers: Array[int] = BattleCompiler._lit_neighbors(board, holder, prof.receive_cells, weapon)
		givers = givers.filter(func(o: int) -> bool: return spec.item_of(o) != null)
		if not givers.is_empty():
			for mod in prof.receive_mods:
				(mod as StatModifier).apply_to(me.stats, givers.size())
		for o in givers:
			for r in prof.receive_rules:
				if r != null:
					BattleCompiler._attach(me, r, board.get_item(o).def.id, o)
	if prof.has_grant():
		var takers: Array[int] = BattleCompiler._lit_neighbors(board, holder, prof.grant_cells, weapon)
		for o in takers:
			var it := spec.item_of(o)
			if it == null:
				continue
			for mod in prof.grant_mods:
				BattleCompiler.scaled_mod(mod as StatModifier, 1.0).apply_to(it.stats, 1)
			for r in prof.grant_rules:
				if r != null:
					BattleCompiler._attach(it, r, holder.def.id, uid)


## 独狼：伤害 ×3；伙伴格当作已被占住 —— 写给自己的受益照常（没有真伙伴时补一份），听伙伴出手、写给伙伴的跳过
static func _lone(board: GridInventory, spec: CombatantSpec, uid: int) -> void:
	var me := spec.item_of(uid)
	var holder := board.get_item(uid)
	me.stats.ensure(BattleStats.DAMAGE).add_percent(float(LONE_PCT))
	var prof: AdjacencyProfile = GrowthProfile.adjacency_of(holder)
	if prof == null or prof.receive_cells.is_empty():
		return
	if not BattleCompiler._lit_neighbors(board, holder, prof.receive_cells, prof.receive_filter).is_empty():
		return     # 已经真的被占住（混群下的武器）：不再补
	for mod in prof.receive_mods:
		(mod as StatModifier).apply_to(me.stats, 1)
	for r in prof.receive_rules:
		var rule := r as AbilityRule
		if rule == null or (rule.trigger is OnItemFired and (rule.trigger as OnItemFired).from_giver):
			continue
		BattleCompiler._attach(me, rule, holder.def.id, 0)


## 轻笼：兽栏外的宠物计重减半（兽栏里本来就不计重）
static func weight_rule(run: RunState) -> Dictionary:
	if rank(run, "cage") <= 0:
		return {}
	return {"tags": [PET], "percent": -50, "multiply": true}


## 选牌页：这张牌现在的收益（空 = 不写）
static func now_text(run: RunState, card_id: StringName) -> String:
	if run == null or run.board == null:
		return ""
	var extra := TamerRun.now_text(run, card_id)     # TAMER-03
	if extra != "":
		return extra
	var ids := pets(run)
	match String(card_id):
		"card_tamer_litter":
			return UiText.t("tamer.now_litter") % mutual(run.board, ids).size()
		"card_tamer_whistle":
			return UiText.t("tamer.now_whistle") % (WHISTLE_SEC * mini(WHISTLE_MAX, rank(run, "whistle")))
		"card_tamer_fed":
			return UiText.t("tamer.now_fed") % [tamed(run), FED_PCT * rank(run, "fed") * tamed(run)]
		"card_tamer_cage":
			var outside := 0
			for u in ids:
				var bag_uid := run.board.bag_of(u)
				if bag_uid == GridInventory.EMPTY_UID or run.board.get_item(bag_uid).def.bag_weight_mult != 0.0:
					outside += 1
			return UiText.t("tamer.now_cage") % outside
		"card_tamer_lead":
			var lead := lead_of(run.board, ids)
			return UiText.t("tamer.now_lead") % Names.of(run.board.get_item(lead).def) if ids.size() >= 2 else UiText.t("tamer.now_lead_none")
		"card_tamer_lone":
			return UiText.t("tamer.now_lone_on") if ids.size() == 1 else UiText.t("tamer.now_lone_off") % ids.size()
		"card_tamer_mixed":
			var n := 0
			for u in ids:
				n += partners(run.board, u, [WEAPON] as Array[StringName]).size()
			return UiText.t("tamer.now_mixed") % n
	return ""
