## 吐籽的花（FOE-NEW-01）：每 [constant EVERY] 往对手一件武器上粘一粒籽，那件下一次出手慢 [constant SLOW]。
## 先粘粘得最少的；一样多从背包左上角数起。
## 有哪些武器开战前按此刻的背包定好（[member uids]，[FoePrepare] 填）
class_name SeedSpit
extends FoeTrick

const EVERY := 4 * StatMath.ONE
@warning_ignore("integer_division")
const SLOW := StatMath.ONE * 4 / 10

var _next := EVERY
## 武器 uid → 粘过几粒
var _seeds: Dictionary = {}


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	if owner.dead:
		return
	var foe := ctx.opponent_of(owner)
	var uid := _pick()
	if uid == 0:
		return
	_seeds[uid] = int(_seeds.get(uid, 0)) + 1
	ctx.schedule.delay_item(foe.side, uid, SLOW)
	note(ctx, foe.side, {"seeded": uid})


func _pick() -> int:
	var best := 0
	for uid in uids:
		if best == 0 or int(_seeds.get(uid, 0)) < int(_seeds.get(best, 0)):
			best = uid
	return best


## 会自己出手的武器，从上到下、从左到右
static func weapons_of(board: GridInventory, me: CombatantSpec) -> Array[int]:
	var hits: Array[ItemInstance] = []
	for it in (me.items if me != null else []):
		if it.tags.has(&"weapon") and it.is_active() and not it.stopped and board != null and board.has_item(it.source_uid):
			hits.append(board.get_item(it.source_uid))
	hits.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.origin.x < b.origin.x if a.origin.y == b.origin.y else a.origin.y < b.origin.y)
	var out: Array[int] = []
	for item in hits:
		if not out.has(item.uid):
			out.append(item.uid)
	return out


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.seed") % [StatMath.to_int(EVERY), StatMath.to_float(SLOW)]


func line(e: BattleEvent, item: Callable) -> String:
	return UiText.t("trick.seed_hit") % [String(item.call(e.get_int(&"seeded"))), StatMath.to_float(SLOW)]
