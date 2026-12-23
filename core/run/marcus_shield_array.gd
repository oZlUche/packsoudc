## MARCUS-02：马库斯盾阵六张牌在编译之后按开战这一刻的摆法接上（[code]core/run/role_rules.gd[/code] 的 before_battle 调）。
## 设计 docs/plans/2026-12-16-marcus.md「盾阵」；牌面 docs/plans/2026-12-15-faithless-character-cards.md 马库斯表。
##
## - 【守纪】discipline（质变）：贴牌（与军功牌正交共边）的有效盾是阵首；副盾 80%、最强阵首 120% 保底由协防读
##   [member CombatantSpec.marcus_discipline] 算（折算只有 [P07MarcusGuard] 一处）。阵首沿盾与盾的共边连通，连上的盾都算「在圈内」。
## - 【盾后列兵】rearguard（守纪之后的连续质变）：与阵内盾共边、又不在原生圈里的武器，拿到军功牌当前阶的完整原生圈增益。
## - 【交叉掩护】cross（质变）：军功牌正交对侧一边是武器、另一边是武器或盾时，武器这一边直接伤害 +15%，同件只计一次。
## - 【守住阵线】line（质变）：只开 [member CombatantSpec.marcus_line]，战斗里由 [code]core/battle/marcus_line.gd[/code] 结算。
## - 【列阵】array（普通专属，可复选）：圈内盾（原生圈 + 守纪连通的阵）自身格挡铜至桂冠 +1／1／1.5／2／2.5，每次复选再 +0.5。
## - 【盾墙】wall（守纪之后的次生专属，可复选）：阵内每面盾每有一面共边的阵内友盾，自身格挡 +10% × 选取次数；同一邻盾多格共边只算一次。
## 单盾上盾墙的百分比只乘盾自己的格挡，再加列阵的固定值（[StatValue] 的通用算法），随后才进协防 / 守纪的排序折算。不改定义、不写档，每场从新编译开始。
class_name MarcusShieldArray
extends RefCounted

const PIN := &"legion_phalera"
const SHIELD := &"shield"
const WEAPON := &"weapon"
## 【列阵】铜、银、金、鎏金、桂冠
const ARRAY_TIERS: Array[float] = [1.0, 1.0, 1.5, 2.0, 2.5]
const ARRAY_STEP := 0.5
const WALL_STEP := 10
const CROSS_PCT := 15
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]


## 棋盘上的军功牌（没有 = null）
static func pin_of(board: GridInventory) -> ItemInstance:
	if board == null:
		return null
	for it: ItemInstance in board.items():
		if it.def.id == PIN:
			return it
	return null


## 一件物品占的绝对格 → true
static func cells_of(it: ItemInstance) -> Dictionary:
	var out := {}
	for c in it.cells():
		out[it.origin + c] = true
	return out


## 两件是否共边（任一格正交相邻）
static func share_edge(a: Dictionary, b: Dictionary) -> bool:
	for c: Vector2i in a:
		for d in SIDES:
			if b.has(c + d):
				return true
	return false


## 参战的盾（定义带盾标签、编译结果里有）
static func shields(board: GridInventory, spec: CombatantSpec) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it: ItemInstance in board.items():
		if it.def.has_tag(SHIELD) and spec.item_of(it.uid) != null:
			out.append(it)
	return out


## 阵首：与军功牌正交共边的参战盾 uid → true
static func heads(board: GridInventory, spec: CombatantSpec, pin: ItemInstance = null) -> Dictionary:
	var out := {}
	if pin == null:
		pin = pin_of(board)
	if pin == null:
		return out
	var pc := cells_of(pin)
	for s in shields(board, spec):
		if share_edge(cells_of(s), pc):
			out[s.uid] = true
	return out


## 阵：从阵首沿盾与盾的共边连通到的全部盾 uid → true（对角、空洞、不参战的盾都不传）
static func formation(board: GridInventory, spec: CombatantSpec, pin: ItemInstance = null) -> Dictionary:
	var all := shields(board, spec)
	var cells := {}
	for s in all:
		cells[s.uid] = cells_of(s)
	var seen := heads(board, spec, pin)
	var queue: Array = seen.keys()
	while not queue.is_empty():
		var uid: int = queue.pop_front()
		for s in all:
			if not seen.has(s.uid) and share_edge(cells[uid], cells[s.uid]):
				seen[s.uid] = true
				queue.append(s.uid)
	return seen


## 阵内一面盾有几面共边的阵内友盾（同一邻盾多格共边只算一次）
static func neighbors_in(board: GridInventory, uid: int, form: Dictionary) -> int:
	var me := board.get_item(uid)
	if me == null:
		return 0
	var mine := cells_of(me)
	var n := 0
	for other: int in form:
		if other != uid and board.get_item(other) != null and share_edge(mine, cells_of(board.get_item(other))):
			n += 1
	return n


## 军功牌此刻的阶（0 铜 … 4 桂冠）
static func stage_of(pin: ItemInstance) -> int:
	if pin == null or pin.def.growth == null:
		return 0
	return P07MarcusHonorPreview.stage_for(pin.def.growth, GrowthProfile.honor_of(pin))


## 原生圈格（绝对格 → true），按此刻的阶
static func ring_of(pin: ItemInstance) -> Dictionary:
	var out := {}
	if pin == null:
		return out
	var prof := GrowthProfile.adjacency_of(pin)
	if prof == null:
		return out
	for c in pin.absolute_cells(prof.grant_cells):
		out[c] = true
	return out


## 【列阵】这一面盾加几点格挡（没拿 = 0）
static func array_block(stage: int, picks: int) -> float:
	if picks <= 0:
		return 0.0
	return ARRAY_TIERS[clampi(stage, 0, ARRAY_TIERS.size() - 1)] + ARRAY_STEP * (picks - 1)


## 每面盾的加成：uid → {array: 加几点, wall: 百分点}（只列有加成的）
static func shield_bonus(board: GridInventory, spec: CombatantSpec, array_picks: int, wall_picks: int,
		discipline: bool) -> Dictionary:
	var out := {}
	var pin := pin_of(board)
	if pin == null or (array_picks <= 0 and wall_picks <= 0):
		return out
	var form := formation(board, spec, pin) if discipline else {}
	var ring := ring_of(pin)
	var stage := stage_of(pin)
	for s in shields(board, spec):
		var a := 0.0
		if array_picks > 0:
			var inside := form.has(s.uid)
			if not inside:
				for c: Vector2i in cells_of(s):
					if ring.has(c):
						inside = true
						break
			if inside:
				a = array_block(stage, array_picks)
		var w := 0
		if wall_picks > 0 and form.has(s.uid):
			w = WALL_STEP * wall_picks * neighbors_in(board, s.uid, form)
		if a > 0.0 or w > 0:
			out[s.uid] = {"array": a, "wall": w}
	return out


## 【交叉掩护】受益的武器 uid → true
static func cross_targets(board: GridInventory, spec: CombatantSpec) -> Dictionary:
	var out := {}
	var pin := pin_of(board)
	if pin == null:
		return out
	for pair in [[Vector2i.UP, Vector2i.DOWN], [Vector2i.LEFT, Vector2i.RIGHT]]:
		var a := _at(board, spec, pin.origin + (pair[0] as Vector2i))
		var b := _at(board, spec, pin.origin + (pair[1] as Vector2i))
		if a == null or b == null or a.uid == b.uid:
			continue
		if a.def.has_tag(WEAPON) and (b.def.has_tag(WEAPON) or b.def.has_tag(SHIELD)):
			out[a.uid] = true
		if b.def.has_tag(WEAPON) and (a.def.has_tag(WEAPON) or a.def.has_tag(SHIELD)):
			out[b.uid] = true
	return out


static func _at(board: GridInventory, spec: CombatantSpec, cell: Vector2i) -> ItemInstance:
	var uid := board.cell_uid(cell)
	if uid == GridInventory.EMPTY_UID or spec.item_of(uid) == null:
		return null
	var it := board.get_item(uid)
	return null if it == null or it.is_benched() else it


## 【盾后列兵】补拿原生圈增益的武器 uid → true（与阵内盾共边、不在原生圈里）
static func rearguard_targets(board: GridInventory, spec: CombatantSpec) -> Dictionary:
	var out := {}
	var pin := pin_of(board)
	if pin == null:
		return out
	var form := formation(board, spec, pin)
	if form.is_empty():
		return out
	var ring := ring_of(pin)
	for it: ItemInstance in board.items():
		if not it.def.has_tag(WEAPON) or spec.item_of(it.uid) == null or it.is_benched():
			continue
		var mine := cells_of(it)
		var in_ring := false
		for c: Vector2i in mine:
			if ring.has(c):
				in_ring = true
				break
		if in_ring:
			continue
		for uid: int in form:
			if share_edge(mine, cells_of(board.get_item(uid))):
				out[it.uid] = true
				break
	return out


## 接到编译结果上。[param ranks]：{discipline, rearguard, cross, line, array, wall}（各自选了几张）
static func apply(board: GridInventory, spec: CombatantSpec, ranks: Dictionary) -> void:
	if board == null or spec == null:
		return
	var discipline := int(ranks.get("discipline", 0)) > 0
	if int(ranks.get("line", 0)) > 0:
		spec.marcus_line = true
	var pin := pin_of(board)
	if pin == null:
		return
	if discipline:
		spec.marcus_discipline = heads(board, spec, pin)
	var bonus := shield_bonus(board, spec, int(ranks.get("array", 0)), int(ranks.get("wall", 0)) if discipline else 0, discipline)
	for uid: int in bonus:
		var stats: StatSet = spec.item_of(uid).stats
		if float(bonus[uid]["array"]) > 0.0:
			StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, float(bonus[uid]["array"])).apply_to(stats)
		if int(bonus[uid]["wall"]) > 0:
			StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.MULT, float(bonus[uid]["wall"])).apply_to(stats)
	if int(ranks.get("cross", 0)) > 0:
		for uid: int in cross_targets(board, spec):
			StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, float(CROSS_PCT)).apply_to(spec.item_of(uid).stats)
	if discipline and int(ranks.get("rearguard", 0)) > 0:
		var prof := GrowthProfile.adjacency_of(pin)
		if prof != null:
			var give := BattleCompiler.give_mult_of(board, pin.uid)
			for uid: int in rearguard_targets(board, spec):
				for mod in prof.grant_mods:
					BattleCompiler.scaled_mod(mod as StatModifier, give).apply_to(spec.item_of(uid).stats)
