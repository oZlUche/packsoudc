## 补网的（FOE-NEW-01）：每 [constant EVERY] 撒一网，罩住背包里一块 [constant SPAN]，里面会动的东西停 [constant HOLD]。
## 先罩东西最多的那块，下一网罩剩下的里东西最多的，都罩过一遍就从头来。
## 罩哪几块开战前按此刻的背包定好（[method plan]，[FoePrepare] 填）：[member uids] 逐网排开，[member rows] = 每件在第几网
class_name NetThrow
extends FoeTrick

const EVERY := 7 * StatMath.ONE
const HOLD := 2 * StatMath.ONE
const SPAN := Vector2i(2, 2)

var _next := EVERY
var _throws := 0
var _nets: Array = []


func setup(spec: CombatantSpec) -> void:
	for i in uids.size():
		var n := spec.trick_rows[i]
		while _nets.size() <= n:
			_nets.append([] as Array[int])
		(_nets[n] as Array[int]).append(uids[i])


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += EVERY
	if owner.dead or _nets.is_empty():
		return
	var foe := ctx.opponent_of(owner)
	var net: Array[int] = _nets[_throws % _nets.size()]
	_throws += 1
	for uid in net:
		ItemHold.stop(ctx, foe, uid, HOLD)
	note(ctx, foe.side, {"stopped": net.duplicate(), "hold": HOLD})


## 每一网罩住哪几件（uid）。[param me] = 这块棋盘编译出来的一方；只数有规则、没被停用的。一样多取最靠上、再取最靠左的一块
static func plan(board: GridInventory, me: CombatantSpec) -> Array:
	var out: Array = []
	if board == null or me == null:
		return out
	var live := {}
	for it in me.items:
		if board.has_item(it.source_uid) and not it.rules.is_empty() and it.is_active() and not it.stopped:
			live[it.source_uid] = true
	while not live.is_empty():
		var best: Array[int] = []
		for y in maxi(1, board.size.y - SPAN.y + 1):
			for x in maxi(1, board.size.x - SPAN.x + 1):
				var here := _under(board, Vector2i(x, y), live)
				if here.size() > best.size():
					best = here
		if best.is_empty():
			break
		out.append(best)
		for uid in best:
			live.erase(uid)
	return out


static func _under(board: GridInventory, at: Vector2i, live: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for y in SPAN.y:
		for x in SPAN.x:
			var c := at + Vector2i(x, y)
			if c.x >= board.size.x or c.y >= board.size.y:
				continue
			var uid := board.cell_uid(c)
			if live.has(uid) and not out.has(uid):
				out.append(uid)
	return out


func describe(spec: CombatantSpec) -> String:
	var now := UiText.t("trick.net_now") % UiText.t("strip.list_sep").join(PackedStringArray(spec.trick_names)) if not spec.trick_names.is_empty() else UiText.t("trick.net_none")
	return UiText.t("trick.net") % [StatMath.to_int(EVERY), StatMath.to_int(HOLD)] + now


func line(e: BattleEvent, item: Callable) -> String:
	var names: Array[String] = []
	for uid in e.payload.get("stopped", []):
		names.append(String(item.call(int(uid))))
	return UiText.t("trick.net_hit") % [UiText.t("strip.list_sep").join(PackedStringArray(names)), StatMath.to_int(HOLD)]
