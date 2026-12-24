## 学舌鸫（MAP06-C）：连着两下来自同一把武器时，后一下伤害减 [constant CUT] %。
## 只看直接攻击的先后：持续伤害、反应不算出手，也不打断。同一次出手打出的几包算一下
class_name EchoGuard
extends FoeTrick

const CUT := 50

var _last_uid := 0
var _last_at := -1
var _halved := false
var _told := false


func struck(ctx: BattleContext, packet: DamagePacket, amount: int) -> int:
	if packet.source_uid == 0:
		return amount
	if packet.source_uid != _last_uid or ctx.now != _last_at:
		_halved = packet.source_uid == _last_uid
	_last_uid = packet.source_uid
	_last_at = ctx.now
	if not _halved or packet.pure:     # 真实伤害减不动，先后照记
		return amount
	if not _told:     # 战记只提第一次，之后每下都写就刷屏了
		_told = true
		note(ctx, side, {"weapon": packet.source_uid})
	return StatMath.mul(amount, StatMath.from_percent(100 - CUT))


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.echo") % CUT


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.echo_hit") % CUT
