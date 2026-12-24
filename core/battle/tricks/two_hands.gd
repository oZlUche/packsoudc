## 守门人的两手（FOE-VARIANT-01，设计稿 docs/plans/2026-12-15-early-game-content.md「遭遇变体」）：
## 副手第一次就绪晚 [constant WAIT]；主手第一次打中之后，自己的下一次就绪也晚 [constant WAIT]。各只一次，不改伤害和之后的节奏。
## [member uids] = [主手, 副手]，由 [FoeVariant] 从这一份配装里定
class_name TwoHands
extends FoeTrick

const WAIT := 2 * StatMath.ONE

var _main_hit := false
var _main_done := false
var _off_done := false


func first(rc: RuleContext, base: int) -> int:
	return base + WAIT if uids.size() == 2 and rc.source_uid() == uids[1] else base


func landed(_ctx: BattleContext, packet: DamagePacket) -> void:
	if uids.size() == 2 and packet.source_uid == uids[0]:
		_main_hit = true


func after_fire(rc: RuleContext, fired: bool) -> void:
	if uids.size() != 2 or rc.runtime.buff != null or not fired:
		return
	if rc.source_uid() == uids[0] and _main_hit and not _main_done:
		_main_done = true
		var st := rc.state()
		if st.has(CooldownCadence.READY_AT):
			st[CooldownCadence.READY_AT] = int(st[CooldownCadence.READY_AT]) + WAIT
			note(rc.battle, side, {"stopped": [uids[0]], "hold": WAIT})
	elif rc.source_uid() == uids[1] and not _off_done:
		_off_done = true
		note(rc.battle, side, {"off": uids[1]})


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.hands") % [StatMath.to_int(WAIT), StatMath.to_int(WAIT)]


func line(e: BattleEvent, item: Callable) -> String:
	if e.payload.has("off"):
		return UiText.t("trick.hands_off") % [item.call(e.get_int(&"off")), FoeVariant.sec(e.time)]
	return UiText.t("trick.hands_main") % [item.call(int((e.payload.get("stopped", [0]) as Array)[0])), StatMath.to_int(e.get_int(&"hold"))]
