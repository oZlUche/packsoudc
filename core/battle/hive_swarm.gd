## 驮蜂巢的熊背上的蜂（MAP06-D，设计稿 docs/plans/2026-12-23-map-06-tangled-wood.md「首领」）。
##
## 生命每掉一成放出一群蜂：看的是掉到过的最低处，一口气掉三成就放三群；每一成只放一次，回血之后再掉不重放。
## 每群蜂每秒叮对手一次，能叠，直到打完：固定伤害，不是攻击，所以不吃格挡，护甲照常吸收。
## 【灼伤】跳的那一下、或火焰的直接攻击命中熊，赶走一群，每秒最多一群。先赶已经在飞的，这一下打出来的新蜂不算。
## 不掷随机数。
class_name HiveSwarm
extends RefCounted

const EFFECT := &"hive_swarm"
## 伤害出处（字在 `meter.fx.hive_swarm`）
const ORIGIN := "fx:hive_swarm"
## 会放蜂的敌人（[EnemyKit]）
const BOSS := &"hive_bear"
const STEPS := 10
const STING := 2
const EVERY := StatMath.ONE

## 一群蜂一下多少（定点，难度倍率已经乘进去）
var sting := 0
## 放出过几群；现在还有几群在飞
var released := 0
var flying := 0
## 下一次叮的时刻（没有蜂 = -1）；到这一刻之前火赶不走下一群
var due := -1
var _calm_until := 0


static func from_spec(spec: CombatantSpec) -> HiveSwarm:
	if spec.hive_sting <= 0:
		return null
	var out := HiveSwarm.new()
	out.sting = spec.hive_sting
	return out


## 熊身上落了一笔伤害（[DamageResolver]，已经扣完血）
func after_land(ctx: BattleContext, bear: CombatantRuntime, packet: DamagePacket) -> void:
	if packet.final <= 0:
		return
	if flying > 0 and ctx.now >= _calm_until and packet.type == DamageTypes.FIRE and (packet.is_attack() or packet.route == DamagePacket.Route.DOT):
		flying -= 1
		_calm_until = ctx.now + EVERY
		if flying == 0:
			due = -1
		ctx.emit(BattleEvent.EFFECT_RESOLVED, bear.side, {"effect": String(EFFECT), "phase": "driven", "count": 1, "flying": flying})
	var hp := bear.resources.current(BattleStats.RES_HP)
	var full := bear.resources.maximum(BattleStats.RES_HP)
	if hp <= 0 or full <= 0:
		return
	@warning_ignore("integer_division")
	var fresh := (full - hp) * STEPS / full - released
	if fresh <= 0:
		return
	released += fresh
	if flying == 0:
		due = ctx.now + EVERY
	flying += fresh
	ctx.emit(BattleEvent.EFFECT_RESOLVED, bear.side, {"effect": String(EFFECT), "phase": "out", "count": fresh, "flying": flying})


## 下一次叮的时刻；没有蜂在飞 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side in ctx.sides:
		var h := (side as CombatantRuntime).hive
		if h != null and h.due >= 0 and (best < 0 or h.due < best):
			best = h.due
	return best


static func resolve_due(ctx: BattleContext) -> void:
	for side in ctx.sides:
		var bear := side as CombatantRuntime
		var h := bear.hive
		var victim := ctx.opponent_of(bear)
		if h == null or h.due < 0 or h.due > ctx.now or victim == null:
			continue
		h.due += EVERY
		DamageResolver.deal(ctx, victim, h.sting * h.flying, DamageTypes.PHYSICAL, bear.side, 0, DamagePacket.Route.EFFECT, ORIGIN)
		ctx.drain()


static func message(e: BattleEvent) -> String:
	var driven := e.get_name(&"phase") == &"driven"
	return UiText.t("hive.driven") % e.get_int(&"flying") if driven else UiText.t("hive.out") % [e.get_int(&"count"), e.get_int(&"flying")]


## 战前敌情那一行（没有蜂 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null or spec.hive_sting <= 0:
		return ""
	return UiText.t("hive.intel") % sting_text(spec)


## 一群蜂一下几点，写给人看（2、2.4）
static func sting_text(spec: CombatantSpec) -> String:
	return ("%.1f" % StatMath.to_float(spec.hive_sting)).trim_suffix(".0")
