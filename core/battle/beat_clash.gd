## 司拍的拍子（ELITE-01，设计稿 docs/plans/2026-12-23-elites-and-matriarch.md「三名精英」）。
##
## 每 [constant EVERY] 敲一拍，双方比剩余耐力占上限的百分之几：低的一方所有武器停 [constant HOLD]，一样就都不停。
## 按整数百分比比，和战报写出来的两个数一致。先于这一刻的出手结算，不掷随机数。
class_name BeatClash
extends RefCounted

const EFFECT := &"beat_clash"
## 会敲拍子的敌人（[EnemyKit]）
const ENEMY := &"beat_keeper"
const WEAPON := &"weapon"
const EVERY := 5 * StatMath.ONE
const HOLD := StatMath.ONE

## 下一拍的时刻
var due := EVERY


## 下一拍；两边都不敲 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side in ctx.sides:
		var b := (side as CombatantRuntime).beat
		if b != null and (best < 0 or b.due < best):
			best = b.due
	return best


static func resolve_due(ctx: BattleContext) -> void:
	for side in ctx.sides:
		var keeper := side as CombatantRuntime
		if keeper.beat != null and keeper.beat.due <= ctx.now:
			keeper.beat.due += EVERY
			_beat(ctx, keeper)
			ctx.drain()


## 剩余耐力占上限的百分之几（向下取整）
static func percent_of(rt: CombatantRuntime) -> int:
	var top := rt.resources.maximum(BattleStats.RES_STAMINA)
	@warning_ignore("integer_division")
	return rt.resources.current(BattleStats.RES_STAMINA) * 100 / top if top > 0 else 0


static func _beat(ctx: BattleContext, keeper: CombatantRuntime) -> void:
	var foe := ctx.opponent_of(keeper)
	if foe == null:
		return
	var mine := percent_of(keeper)
	var theirs := percent_of(foe)
	var loser: CombatantRuntime = null
	if mine != theirs:
		loser = keeper if mine < theirs else foe
	var stopped: Array[int] = []
	if loser != null:
		for uid: int in loser.item_tags:
			if loser.tags_of(uid).has(WEAPON):
				stopped.append(uid)
				ItemHold.stop(ctx, loser, uid, HOLD)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, keeper.side, {"effect": String(EFFECT), "mine": mine, "theirs": theirs,
		"loser": loser.side if loser != null else -1, "stopped": stopped})


## 战报那一行（[param who] = 停下的那一方的名字；平手不看它）
static func message(e: BattleEvent, who: String) -> String:
	var loser := e.get_int(&"loser", -1)
	if loser < 0:
		return UiText.t("beat.tie") % e.get_int(&"mine")
	var low := mini(e.get_int(&"mine"), e.get_int(&"theirs"))
	return UiText.t("beat.stop") % [who, low, maxi(e.get_int(&"mine"), e.get_int(&"theirs")), StatMath.to_int(HOLD)]


## 战前敌情那一行（不敲拍子 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null or not spec.beat:
		return ""
	return UiText.t("beat.intel") % [StatMath.to_int(EVERY), StatMath.to_int(HOLD)]
