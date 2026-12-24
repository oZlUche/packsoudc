## 合抱老树的枝条（MAP06-D，设计稿 docs/plans/2026-12-23-map-06-tangled-wood.md「首领」）。
##
## 每 [constant EVERY] 伸一根枝条进对手的背包，缠住四周空格最多的那把武器，停 [constant HOLD]。
## 四周 = 上下左右挨着它的格；空格 = 背包里能放东西、现在又没放的格（背包外面、缺格、根须占着的都不算）。
## 四周一个空格都没有的武器伸不进去；没有缠得到的就什么也不发生。
##
## 缠谁由摆放定死、不掷随机数，战前敌情和开战用同一个函数（[method target_of]），所以标哪把就缠哪把。停住走 [ItemHold]。
class_name BranchSnare
extends RefCounted

const EFFECT := &"branch_snare"
## 会伸枝条的敌人（[EnemyKit]）
const BOSS := &"elder_tree"
const WEAPON := &"weapon"
const EVERY := 6 * StatMath.ONE
const HOLD := 2 * StatMath.ONE

var due := EVERY


## 会缠 [param board] 上的哪一把（uid；没有 = 0）。[param me] = 这块棋盘编译出来的一方：只看真会出手的武器，一样多空格时取伤害高的，
## 再一样取最靠上、最靠左的
static func target_of(board: GridInventory, me: CombatantSpec) -> int:
	var best := 0
	var most := 0
	var hit := 0
	var at := Vector2i.ZERO
	if board == null or me == null:
		return 0
	for it in me.items:
		if not it.tags.has(WEAPON) or not it.is_active() or not board.has_item(it.source_uid):
			continue
		var item := board.get_item(it.source_uid)
		var room := open_cells(board, item).size()
		var damage := it.stats.total_of(BattleStats.DAMAGE, 0) if it.stats != null else 0
		if room == 0 or room < most or (room == most and damage < hit):
			continue
		var top := _top_left(item)
		if room > most or damage > hit or top.y < at.y or (top.y == at.y and top.x < at.x):
			best = it.source_uid
			most = room
			hit = damage
			at = top
	return best


## [param item] 上下左右挨着的空格（每格只算一次）
static func open_cells(board: GridInventory, item: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in item.cells():
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var p: Vector2i = item.origin + c + d
			if not out.has(p) and board.is_covered(p) and board.cell_uid(p) == GridInventory.EMPTY_UID:
				out.append(p)
	return out


static func _top_left(item: ItemInstance) -> Vector2i:
	var out := Vector2i(1 << 20, 1 << 20)
	for c in item.cells():
		var p := item.origin + c
		if p.y < out.y or (p.y == out.y and p.x < out.x):
			out = p
	return out


## 下一次伸枝条的时刻；两边都不会 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side in ctx.sides:
		var s := (side as CombatantRuntime).snare
		if s != null and (best < 0 or s.due < best):
			best = s.due
	return best


static func resolve_due(ctx: BattleContext) -> void:
	for side in ctx.sides:
		var tree := side as CombatantRuntime
		var s := tree.snare
		var victim := ctx.opponent_of(tree)
		if s == null or s.due > ctx.now or victim == null:
			continue
		s.due += EVERY
		if victim.snare_target == 0:
			continue
		ItemHold.stop(ctx, victim, victim.snare_target, HOLD)
		ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {"effect": String(EFFECT), "target": victim.snare_target})
		ctx.drain()


static func message(item: String) -> String:
	return UiText.t("snare.hold") % [item, StatMath.to_int(HOLD)]


## 战前敌情那一行（不会伸枝条 = 空）；知道会缠哪把就写上
static func intel(spec: CombatantSpec) -> String:
	if spec == null or not spec.snares:
		return ""
	var line := UiText.t("snare.intel") % [StatMath.to_int(EVERY), StatMath.to_int(HOLD)]
	return line + (UiText.t("snare.aim") % spec.snare_aim if spec.snare_aim != "" else "")
