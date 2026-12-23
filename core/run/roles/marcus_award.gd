## MARCUS-03（docs/plans/2026-12-16-marcus.md「授勋位与【主属性】」「论功行赏 · 晋阶留勋」、12-17 复审「授勋」）：
## 马库斯授勋路线的五张牌 ——
##
## - 质变【旗手】：军功牌正上方一格（授勋位）那件，开战时主属性按军功牌阶位 +10／15／20／25／30%；单拿只认武器。
## - 质变【论功行赏】：每次晋阶，授勋位的合格道具留下该阶授勋幅度的一半，记在**那件实例**上到本趟结束
##   （移位保留、同名换件不继承）。空位或不合格时这一阶进补发队列；之后每次胜利补发最早的一笔，入队当场不取。
##   晚选：第一次结算时把已跨过的阶入队。
## - 质变【纵横战阵】：军功牌同行同列延伸到棋盘边，线上的武器拿当前圈加成的一半；和原圈重叠的照原圈（取高）。
## - 次生专属【各尽其才】（拿了旗手才出）：非武器也能授勋 / 留勋，每次复选非武器再 +5 个百分点。
## - 普通专属【军械保养】：每带一种不同的武器或盾，所有装备的主属性 +2%，复选每种再 +2 个百分点；同名只算一次。
##
## 开战结算在 [method compile]（role_rules.gd 的 before_battle 调，战前预览也走这里）；胜利记账在 [method settle]（[HonorModule] 加完军功后调）。
## 队列与已结算到第几阶记在军功牌实例上，留勋记在受勋那件上，都跟着本趟存档走，回基地时 [method ItemInstance.close_run] 摘掉
class_name MarcusAward
extends RefCounted

const CHARACTER := &"marcus"
const PHALERA := &"legion_phalera"
const BANNER := &"card_marcus_banner"
const MERIT := &"card_marcus_merit"
const CROSS := &"card_marcus_cross"
const EACH := &"card_marcus_each"
const UPKEEP := &"card_marcus_upkeep"

## 主属性写 none = 明确不可授勋
const NONE := &"none"
## 授勋位：军功牌正上方一格
const SLOT_OFFSET := Vector2i(0, -1)
## 铜、银、金、鎏金、桂冠的授勋幅度（%）
const TIER_PCT: Array[float] = [10.0, 15.0, 20.0, 25.0, 30.0]
## 各尽其才每次复选给非武器再加的百分点
const EACH_STEP := 5.0
## 军械保养每种每选的百分点
const UPKEEP_STEP := 2.0

## 受勋那件身上：留勋累计的百分点
const KEEP_KEY := "merit_keep"
## 军功牌身上：论功行赏已结算到第几阶（没有 = 还没开始记，下一次胜利按晚选补记）
const SEEN_KEY := "merit_seen"
## 军功牌身上：待补发的阶（升序，每阶最多一笔）
const QUEUE_KEY := "merit_queue"


## 这张马库斯牌拿了几次（同 role_rules.gd 的 rank：等级模块暂停 = 0；信神时质变牌与次生牌 = 0）
static func rank(run: RunState, key: String) -> int:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused or run.character_id != CHARACTER:
		return 0
	var id := StringName("card_marcus_%s" % key)
	if run.active_faith_id() != &"" and (lv.rules().is_qual(id) or lv.rules().card(id).has("after")):
		return 0
	return lv.count_of(id)


#region 主属性
## [param def] 的主属性键；没有 / 明确不可授勋 = 空
static func primary_of(def: ItemDef) -> StringName:
	if def == null:
		return &""
	if def.primary_stat == NONE:
		return &""
	if def.primary_stat != &"":
		return def.primary_stat
	if def.has_tag(&"weapon"):
		return BattleStats.DAMAGE
	if def.has_tag(BattleStats.SHIELD_TAG):
		return BattleStats.BLOCK
	return &""


## 装备 = 武器或盾
static func is_gear(def: ItemDef) -> bool:
	return def != null and (def.has_tag(&"weapon") or def.has_tag(BattleStats.SHIELD_TAG))


## 授勋资格：有主属性；非武器要拿过【各尽其才】
static func eligible(def: ItemDef, each: int) -> bool:
	if primary_of(def) == &"":
		return false
	return def.has_tag(&"weapon") or each > 0


## 阶位 [param stage] 对 [param def] 的授勋幅度（%）：武器只吃原表；非武器首选同档，每次复选 +5
static func award_pct(stage: int, def: ItemDef, each: int) -> float:
	var base := TIER_PCT[clampi(stage, 0, TIER_PCT.size() - 1)]
	if def != null and not def.has_tag(&"weapon") and each > 1:
		base += EACH_STEP * (each - 1)
	return base
#endregion


#region 读棋盘
static func phalera_of(run: RunState) -> ItemInstance:
	if run == null or run.board == null:
		return null
	for raw in run.board.items():
		var it := raw as ItemInstance
		if it != null and it.def != null and it.def.id == PHALERA:
			return it
	return null


## 授勋位的格子；没有军功牌 = (-1, -1)
static func slot_cell(run: RunState) -> Vector2i:
	var p := phalera_of(run)
	if p == null:
		return Vector2i(-1, -1)
	var c := p.origin + SLOT_OFFSET
	return c if run.board.in_bounds(c) else Vector2i(-1, -1)


## 授勋位上实际占格的那一件（空洞不算；不参战、展柜里的不算）
static func slot_item(run: RunState) -> ItemInstance:
	var c := slot_cell(run)
	if c.x < 0:
		return null
	var uid := run.board.cell_uid(c)
	if uid == GridInventory.EMPTY_UID:
		return null
	var it := run.board.get_item(uid)
	if it == null or it.def == null or it.def.id == PHALERA or it.is_benched() or Showcase.shown(run.board, it):
		return null
	return it


## 摆放时要不要标出授勋位：拿了旗手或论功行赏
static func shows_slot(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER and (rank(run, "banner") > 0 or rank(run, "merit") > 0)


## 这件的留勋（百分点）
static func keep_of(inst: ItemInstance) -> float:
	return float(inst.state.get(KEEP_KEY, 0.0)) if inst != null else 0.0


## 这块军功牌还欠着哪几阶（「银、金」）；没欠 = 空
static func owed_names(phalera: ItemInstance) -> String:
	var names := PackedStringArray()
	for v in phalera.state.get(QUEUE_KEY, []):
		var i := int(v) - 1
		if i >= 0 and i < phalera.def.growth.stages.size():
			names.append(phalera.def.growth.stages[i].name_in())
	return "、".join(names)


## 军功牌上待补发的阶
static func queue_of(run: RunState) -> Array[int]:
	var out: Array[int] = []
	var p := phalera_of(run)
	if p == null:
		return out
	for v in p.state.get(QUEUE_KEY, []):
		out.append(int(v))
	return out
#endregion


#region 开战结算
## 开战时把五张牌的加成写进各件的编译属性（在 [BattleCompiler] 之后）。顺序无关：都是同一乘区的百分点相加
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if run == null or run.board == null or spec == null:
		return
	var banner := rank(run, "banner")
	var merit := rank(run, "merit")
	var cross := rank(run, "cross")
	var each := rank(run, "each")
	var upkeep := rank(run, "upkeep")
	var phalera := phalera_of(run)
	var stage := GrowthProfile.stage_of(phalera) if phalera != null else 0
	var add := {}     # uid → {stat: 百分点}
	if banner > 0 and phalera != null:
		var slot := slot_item(run)
		if slot != null and eligible(slot.def, each):
			_bump(add, slot.uid, primary_of(slot.def), award_pct(stage, slot.def, each))
	if merit > 0:
		for raw in run.board.items():
			var it := raw as ItemInstance
			var k := keep_of(it)
			if k > 0.0 and primary_of(it.def) != &"":
				_bump(add, it.uid, primary_of(it.def), k)
	if upkeep > 0:
		var kinds := {}
		for raw in run.board.items():
			var it := raw as ItemInstance
			if it != null and is_gear(it.def) and spec.item_of(it.uid) != null:
				kinds[it.def.id] = true
		var pct := UPKEEP_STEP * upkeep * kinds.size()
		if pct > 0.0:
			for raw in run.board.items():
				var it := raw as ItemInstance
				if it != null and is_gear(it.def) and primary_of(it.def) != &"":
					_bump(add, it.uid, primary_of(it.def), pct)
	for uid in add:
		var item := spec.item_of(int(uid))
		if item == null or item.stats == null:
			continue
		var per: Dictionary = add[uid]
		for stat in per:
			if item.stats.has(StringName(stat)):
				StatModifier.make(StringName(stat), StatModifier.Mode.MULT, float(per[stat])).apply_to(item.stats, 1)
	if cross > 0 and phalera != null:
		_cross(run, spec, phalera)


static func _bump(add: Dictionary, uid: int, stat: StringName, pct: float) -> void:
	var per: Dictionary = add.get_or_add(uid, {})
	per[stat] = float(per.get(stat, 0.0)) + pct


## 【纵横战阵】：同行同列到棋盘边的武器拿当前圈加成的一半；已经在圈里的不再加（取高 = 原圈）
static func _cross(run: RunState, spec: CombatantSpec, phalera: ItemInstance) -> void:
	var profile := GrowthProfile.adjacency_of(phalera)
	if profile == null or profile.grant_mods.is_empty():
		return     # 铜阶没有圈加成
	var give := BattleCompiler.give_mult_of(run.board, phalera.uid) * 0.5
	for uid in cross_uids(run):
		var item := spec.item_of(uid)
		if item == null or item.stats == null:
			continue
		for mod in profile.grant_mods:
			BattleCompiler.scaled_mod(mod as StatModifier, give).apply_to(item.stats, 1)


## 【纵横战阵】线上（不在原圈里）的那几件 uid —— 测试与悬浮窗用
static func cross_uids(run: RunState) -> Array[int]:
	var out: Array[int] = []
	var phalera := phalera_of(run)
	if phalera == null:
		return out
	var profile := GrowthProfile.adjacency_of(phalera)
	if profile == null:
		return out
	var board := run.board
	var circle := BattleCompiler._lit_neighbors(board, phalera, profile.grant_cells, profile.grant_filter, profile.grant_filter_all)
	var line: Array[Vector2i] = []
	for dx in range(-board.size.x, board.size.x + 1):
		if dx != 0:
			line.append(Vector2i(dx, 0))
	for dy in range(-board.size.y, board.size.y + 1):
		if dy != 0:
			line.append(Vector2i(0, dy))
	for uid in BattleCompiler._lit_neighbors(board, phalera, line, profile.grant_filter, profile.grant_filter_all):
		if not circle.has(uid):
			out.append(uid)
	return out
#endregion


#region 胜利记账
## 打赢一场、军功加完以后：[param before] = 这一场之前军功牌的阶。先发本场新晋的各阶，再补一笔旧记录
static func settle(run: RunState, before: int) -> void:
	if run == null or run.character_id != CHARACTER or rank(run, "merit") <= 0:
		return
	var phalera := phalera_of(run)
	if phalera == null:
		return
	var each := rank(run, "each")
	var now := GrowthProfile.stage_of(phalera)
	var queue := queue_of(run)
	if not phalera.state.has(SEEN_KEY):
		for t in range(1, mini(before, now) + 1):     # 晚选：拿牌前已经跨过的阶入队（不算本场入队，本场就能补）
			if not queue.has(t):
				queue.append(t)
		phalera.state[SEEN_KEY] = mini(before, now)
	var seen := int(phalera.state[SEEN_KEY])
	var slot := slot_item(run)
	var ok := slot != null and eligible(slot.def, each)
	var fresh: Array[int] = []
	for t in range(seen + 1, now + 1):
		if ok:
			_keep(slot, award_pct(t, slot.def, each) * 0.5)
		elif not queue.has(t):
			queue.append(t)
			fresh.append(t)
	phalera.state[SEEN_KEY] = maxi(seen, now)
	queue.sort()
	if ok:
		for t in queue:
			if not fresh.has(t):
				_keep(slot, award_pct(t, slot.def, each) * 0.5)
				queue.erase(t)
				break
	phalera.state[QUEUE_KEY] = queue


static func _keep(inst: ItemInstance, pct: float) -> void:
	inst.state[KEEP_KEY] = keep_of(inst) + pct
#endregion
