## 拉车人的矿车（ELITE-01，设计稿 docs/plans/2026-12-23-elites-and-matriarch.md「三名精英」）。
##
## 每 [constant EVERY] 推一车撞过来，后一车比前一车重 [constant STEP]，推完 [constant MAX] 车就没有了。
## 走普通的物理攻击结算（护甲、格挡照吃），先于这一刻的出手，不掷随机数。
class_name OreCarts
extends RefCounted

const EFFECT := &"ore_cart"
## 伤害出处（字在 `meter.fx.ore_cart`）
const ORIGIN := "fx:ore_cart"
## 会推矿车的敌人（[EnemyKit]）
const ENEMY := &"ore_hauler"
const EVERY := 4 * StatMath.ONE
const FIRST := 14
const STEP := 8
const MAX := 6

## 第一车多重、每车多多少（定点，难度倍率已经乘进去）
var first := 0
var step := 0
## 推出去几车了
var sent := 0


static func from_spec(spec: CombatantSpec) -> OreCarts:
	if spec.ore_cart <= 0:
		return null
	var out := OreCarts.new()
	out.first = spec.ore_cart
	@warning_ignore("integer_division")
	out.step = spec.ore_cart * STEP / FIRST
	return out


## 第 [param n] 车（从 1 数）多重（定点）
func damage_of(n: int) -> int:
	return first + step * (n - 1)


## 下一车的时刻；没有了 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side in ctx.sides:
		var c := (side as CombatantRuntime).carts
		if c != null and c.sent < MAX and (best < 0 or c._due() < best):
			best = c._due()
	return best


func _due() -> int:
	return EVERY * (sent + 1)


static func resolve_due(ctx: BattleContext) -> void:
	for side in ctx.sides:
		var hauler := side as CombatantRuntime
		var c := hauler.carts
		var victim := ctx.opponent_of(hauler)
		if c == null or c.sent >= MAX or c._due() > ctx.now or not hauler.is_alive() or victim == null or not victim.is_alive():
			continue
		c.sent += 1
		ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {"effect": String(EFFECT), "cart": c.sent})
		DamageResolver.deal(ctx, victim, c.damage_of(c.sent), DamageTypes.PHYSICAL, hauler.side, 0, DamagePacket.Route.ATTACK, ORIGIN)
		ctx.drain()


static func message(e: BattleEvent) -> String:
	var n := e.get_int(&"cart")
	return UiText.t("cart.last" if n >= MAX else "cart.hit") % n


## 战前敌情那一行（没有矿车 = 空）
static func intel(spec: CombatantSpec) -> String:
	var c := from_spec(spec) if spec != null else null
	if c == null:
		return ""
	return UiText.t("cart.intel") % [StatMath.to_int(EVERY), roundi(StatMath.to_float(c.first)), roundi(StatMath.to_float(c.step)), MAX]
