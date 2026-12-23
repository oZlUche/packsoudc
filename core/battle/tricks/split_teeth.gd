## 错齿大钟（FOE-VARIANT-01，设计稿 docs/plans/2026-12-15-early-game-content.md「遭遇变体」）：
## 第二片钟摆的首击晚它自己半个间隔，之后照自己的节奏走，不加次数。
## [member uids] = [先落的一片, 晚落的一片]，由 [FoeVariant] 从这一份配装里定
class_name SplitTeeth
extends FoeTrick

## 每片第一次打中的时刻（uid → 定点）
var _hit := {}
var _told := false


func first(rc: RuleContext, base: int) -> int:
	if uids.size() != 2 or rc.source_uid() != uids[1]:
		return base
	@warning_ignore("integer_division")
	return base + base / 2


func landed(ctx: BattleContext, packet: DamagePacket) -> void:
	if uids.has(packet.source_uid) and not _hit.has(packet.source_uid):
		_hit[packet.source_uid] = ctx.now


func after_fire(rc: RuleContext, _fired: bool) -> void:
	if _told or _hit.size() < 2:
		return
	_told = true
	note(rc.battle, side, {"gap": absi(int(_hit[uids[1]]) - int(_hit[uids[0]]))})


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.teeth")


func line(e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.teeth_gap") % FoeVariant.sec(e.get_int(&"gap"))
