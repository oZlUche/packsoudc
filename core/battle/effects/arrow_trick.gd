## ARROW-01（docs/plans/2026-12-24-arrows-and-gambler.md 第一节）：四种箭各自的本事。
##
## 写在箭的供给规则里。编译时跟着这捆箭进轮读表（[member CompiledItem.loaded] 的 `trick`），轮到它那一箭才算数，
## 由 [FireLoaded] 调；不会常驻在弓上。字段各管一样，可以同时写几样
class_name ArrowTrick
extends CombatEffect

## 哨箭：命中后，挨着弓的武器下一次直接伤害加百分之几（0 = 没有）
@export var cheer: int = 0
## 钩绳箭：命中后，对手最快就绪的武器推迟几秒（0 = 没有）
@export var delay: float = 0.0
## 同一件武器至少隔几秒才会再被推迟
@export var delay_every: float = 3.0
## 碎石箭：一箭分成几下
@export var hits: int = 1
## 每一下是原来伤害的百分之几
@export var hit_percent: int = 100
## 牵线箭：每场第一次命中时，有百分之几的机会收回来，这一场不耗箭（0 = 没有）
@export var keep: int = 0

const EFFECT := "arrow_trick"
const CHEER := "cheer"
const KEEP := "keep"


## 轮到这捆箭的那一下由 [FireLoaded] 调 [method landed]，自己不触发
func apply(_ctx: RuleContext) -> void:
	pass


## 进轮读表的样子，全是普通值；[param near] = 挨着弓的武器 uid
func entry(near: Array[int]) -> Dictionary:
	var out := {"hits": maxi(1, hits), "hit_percent": hit_percent}
	if cheer > 0:
		out["cheer"] = cheer
		out["beside"] = near
	if delay > 0.0:
		out["delay"] = StatMath.from_float(delay)
		out["delay_every"] = StatMath.from_float(delay_every)
	if keep > 0:
		out["keep"] = keep
	return out


static func of_rule(rule: AbilityRule) -> ArrowTrick:
	if rule == null:
		return null
	for e in rule.effects:
		if e is ArrowTrick:
			return e as ArrowTrick
	return null


## 和这把弓有边相贴的武器
static func beside(board: GridInventory, bow: ItemInstance) -> Array[int]:
	var out: Array[int] = []
	for uid in RuleBreakers.touching(board, bow):
		var it := board.get_item(uid)
		if it != null and it.def != null and it.def.has_tag(&"weapon") and not it.is_benched():
			out.append(uid)
	return out


static func hits_of(loaded: Dictionary) -> int:
	return maxi(1, int((loaded.get("trick", {}) as Dictionary).get("hits", 1)))


## 每一下的倍率（定点）
static func rate_of(loaded: Dictionary) -> int:
	return StatMath.from_percent(int((loaded.get("trick", {}) as Dictionary).get("hit_percent", 100)))


## 这一箭打中了
static func landed(ctx: RuleContext, loaded: Dictionary) -> void:
	var trick: Dictionary = loaded.get("trick", {})
	if trick.is_empty():
		return
	var arrow := int(loaded.get("uid", 0))
	if trick.has("cheer"):
		_cheer(ctx, arrow, int(trick["cheer"]), trick.get("beside", []))
	if trick.has("delay"):
		WeaponHabits.delay_fastest(ctx, int(trick["delay"]), int(trick["delay_every"]))
	if trick.has("keep") and not ctx.owner.arrow_rolled.has(arrow):
		ctx.owner.arrow_rolled[arrow] = true
		var need := StatMath.from_percent(int(trick["keep"]))
		if ctx.roll("arrow_keep", 1, StatMath.ONE, need) <= need:
			_note(ctx, KEEP, arrow, {})


## 每捆箭一条「只用一次」的增幅，打中了就重新备好；没用掉的不叠
static func _cheer(ctx: RuleContext, arrow: int, percent: int, uids: Array) -> void:
	if uids.is_empty():
		return
	var id_ := StringName("arrow_cheer_%d" % arrow)
	var owner := ctx.owner
	if owner.amps.any(func(a: DamageAmp) -> bool: return a.id == id_):
		for uid in uids:
			owner.amps_used.erase([id_, int(uid)])
		return
	var percents := {}
	for uid in uids:
		percents[int(uid)] = percent
	var amp := DamageAmp.for_items(id_, percents)
	amp.once = true
	owner.amps.append(amp)
	_note(ctx, CHEER, arrow, {"percent": percent})


static func _note(ctx: RuleContext, phase: String, arrow: int, more: Dictionary) -> void:
	var row := {"effect": EFFECT, "phase": phase, "uid": arrow}
	row.merge(more)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, row)


## 这一场 [param side] 收回来的箭：uid → true（[WearModule] 不扣它们）
static func kept(result: BattleResult, side: int) -> Dictionary:
	var out := {}
	if result == null:
		return out
	for e in result.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == side and String(e.payload.get("effect", "")) == EFFECT \
				and String(e.payload.get("phase", "")) == KEEP:
			out[e.get_int(&"uid")] = true
	return out


## 战记一行
static func message(e: BattleEvent, item: String) -> String:
	if String(e.payload.get("phase", "")) == KEEP:
		return UiText.t("log.arrow_keep") % item
	return UiText.t("log.arrow_cheer") % [item, e.get_int(&"percent")]


func describe() -> String:
	var parts: Array[String] = []
	if hits > 1:
		parts.append(UiText.t("fx.arrow_split") % [hits, hit_percent])
	elif hit_percent != 100:
		parts.append(UiText.t("fx.arrow_weak") % (100 - hit_percent))
	if cheer > 0:
		parts.append(UiText.t("fx.arrow_cheer") % cheer)
	if delay > 0.0:
		parts.append(UiText.t("fx.arrow_delay") % [TextTemplate.num(delay), TextTemplate.num(delay_every)])
	if keep > 0:
		parts.append(UiText.t("fx.arrow_keep") % keep)
	return UiText.t("tip.sep").join(parts)


## 151：估值 —— 本事不单独估，分几下的伤害算在弓上（[method CompiledItem.estimated_dps]）
func estimated_value(_ctx: PowerContext) -> float:
	return 0.0
