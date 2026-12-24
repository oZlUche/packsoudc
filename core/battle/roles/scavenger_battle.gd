## 拾荒者在战斗里的专属部分：废料投射包（报告 478）。弹药由 [code]core/run/scrap_ammo.gd[/code] 开战前装好。
##
## 普通：每 3 秒打出下一件；齐射：每 3 秒每摞各打一件，单发七成半；护身：不主动打，挨直接攻击时用下一件抵挡并反击
class_name ScavengerBattle
extends RoleBattle

const INTERVAL := 3 * StatMath.ONE
const SALVO_PCT := 75

## {"mode": normal / salvo / guard, "ammo": [{"uid", "units": [实物 uid…], "damage"}…]}；空 = 没背投射包。场上打掉一件，units 就少一个
var launcher: Dictionary = {}

## 打到第几摞；下一次什么时候打（−1 = 还没排）
var _idx := 0
var _next_at := -1


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> ScavengerBattle:
	var role := holder.get("role") as ScavengerBattle
	if role == null:
		role = ScavengerBattle.new()
		holder.set("role", role)
	return role


## 只看不放：装好的弹药（没有 = 空）
static func loaded(holder: RefCounted) -> Dictionary:
	var role := holder.get("role") as ScavengerBattle
	return role.launcher if role != null else {}


func fresh() -> RoleBattle:
	var r := ScavengerBattle.new()
	r.launcher = launcher.duplicate(true)
	return r


func next_due(ctx: BattleContext, me: CombatantRuntime) -> int:
	if not me.is_alive() or not _shoots() or _entry().is_empty():
		return -1
	if _next_at < 0:
		_next_at = ctx.now + INTERVAL
	return maxi(_next_at, ctx.now)


func resolve_due(ctx: BattleContext, me: CombatantRuntime) -> void:
	var due := next_due(ctx, me)
	if due < 0 or due > ctx.now:
		return
	var target := ctx.opponent_of(me)
	if target == null or not target.is_alive():
		return
	if String(launcher["mode"]) == "salvo":
		for entry: Dictionary in launcher["ammo"]:
			if not target.is_alive() or not me.is_alive():
				break
			if (entry["units"] as Array).is_empty():
				continue
			_spend(me, entry)
			_shoot(ctx, me, target, StatMath.mul(int(entry["damage"]), StatMath.from_percent(SALVO_PCT)))
	else:
		var entry := _entry()
		_spend(me, entry)
		_shoot(ctx, me, target, int(entry["damage"]))
	_next_at = ctx.now + INTERVAL


## 07B02 护身弹：敌方直接攻击命中、扣护甲前，消耗下一件材料抵挡至多原单发伤害，按实际抵挡量反击
func shield(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket, amount: int) -> int:
	if amount <= 0 or packet.origin == "brutus_toss" or not packet.is_attack() or packet.pure or packet.def().pure \
			or packet.source_side < 0 or packet.source_side == me.side or String(launcher.get("mode", "")) != "guard":
		return amount
	var entry := _entry()
	if entry.is_empty() or int(entry["damage"]) <= 0:
		return amount
	_spend(me, entry)
	var blocked := mini(amount, int(entry["damage"]))
	packet.final = amount - blocked
	var foe := ctx.opponent_of(me)
	if foe != null and foe.is_alive():
		DamageResolver.deal(ctx, foe, blocked, DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.EFFECT, &"scrap_guard")
	return amount - blocked


func _shoots() -> bool:
	return ["normal", "salvo"].has(String(launcher.get("mode", "")))


## 下一件从哪一摞出；打光了 = 空
func _entry() -> Dictionary:
	var ammo: Array = launcher.get("ammo", [])
	while _idx < ammo.size():
		if not (ammo[_idx]["units"] as Array).is_empty():
			return ammo[_idx]
		_idx += 1
	return {}


func _spend(me: CombatantRuntime, entry: Dictionary) -> void:
	me.fired.append(int((entry["units"] as Array).pop_front()))


func _shoot(ctx: BattleContext, me: CombatantRuntime, target: CombatantRuntime, damage: int) -> void:
	DamageResolver.deal(ctx, target, damage, DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.ATTACK, &"scrap_launcher")
	ctx.drain()
