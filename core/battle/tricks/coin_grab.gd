## 顺手的：每打中你一次摸走 [constant EACH] 金，整场最多 [constant CAP]；你赢了全部还你、另加 [constant TIP]，不然就没了。
## [member value] = 这一场最多摸得走多少（钱包里有多少，[FoePrepare]）。战斗里只记数，钱由 [method FoePrepare.settle_coins] 在分出胜负时动
class_name CoinGrab
extends FoeTrick

const EACH := 2
const CAP := 20
const TIP := 5

var taken := 0


func landed(ctx: BattleContext, packet: DamagePacket) -> void:
	var n := mini(EACH, mini(CAP, value) - taken)
	if n <= 0:
		return
	taken += n
	note(ctx, packet.victim.side, {"coins": n, "total": taken})


func describe(spec: CombatantSpec) -> String:
	return UiText.t("trick.coins") % [EACH, CAP, TIP] + (UiText.t("trick.coins_none") if spec.trick_value <= 0 else "")


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.coins_taken") % [e.get_int(&"coins"), e.get_int(&"total")]


## 这一场一共摸走多少
static func total_of(result: BattleResult) -> int:
	var n := 0
	for e in result.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == EFFECT and e.payload.has("coins"):
			n = e.get_int(&"total")
	return n
