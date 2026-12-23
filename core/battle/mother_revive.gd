## MAP04-C：菌床母体的复苏 —— 每 8 秒蓄力 2 秒，蓄完回最大生命的 7%，整场最多回两次；
## 蓄力期间累计掉血达到最大生命的 6%，这次复苏作废（打断）。打断不算次数，下一次照旧在 8 秒后。
## 只挂在本场真有这条规则的一方（[member CombatantSpec.mother_revive]）；战记写「开始蓄力 / 打断 / 没打断，回了多少」
class_name MotherRevive
extends RefCounted

const EFFECT := &"mother_revive"
const PERIOD := 8 * StatMath.ONE
const CHARGE := 2 * StatMath.ONE
const HEAL_PCT := 7
const BREAK_PCT := 6
const MAX_HEALS := 2

var heals := 0
## 下一个时刻：没在蓄力 = 下次开始蓄力；在蓄力 = 蓄满的时刻；-1 = 不再复苏
var due := PERIOD
var charging := false
## 本次蓄力里累计掉的生命（定点）
var lost := 0
var _owner: CombatantRuntime = null


static func attach(rt: CombatantRuntime) -> MotherRevive:
	var r := MotherRevive.new()
	r._owner = rt
	rt.resources.changed.connect(r._on_changed)
	return r


func _on_changed(key: StringName, delta: int, _reason: StringName) -> void:
	if charging and key == BattleStats.RES_HP and delta < 0:
		lost -= delta


func advance(ctx: BattleContext) -> void:
	while due >= 0 and ctx.now >= due and _owner != null and not _owner.dead:
		var top := _owner.resources.maximum(BattleStats.RES_HP)
		if not charging:
			charging = true
			lost = 0
			due += CHARGE
			_note(ctx, "charge", {"threshold": StatMath.mul(top, StatMath.from_percent(BREAK_PCT))})
			continue
		charging = false
		var start := due - CHARGE
		var threshold := StatMath.mul(top, StatMath.from_percent(BREAK_PCT))
		if lost >= threshold:
			_note(ctx, "broken", {"lost": lost, "threshold": threshold})
		else:
			var got := _owner.heal(ctx, StatMath.mul(top, StatMath.from_percent(HEAL_PCT)), &"mother_revive")
			heals += 1
			_note(ctx, "healed", {"lost": lost, "threshold": threshold, "amount": got, "count": heals})
		due = start + PERIOD if heals < MAX_HEALS else -1


func _note(ctx: BattleContext, phase: String, extra: Dictionary) -> void:
	var row := {"effect": String(EFFECT), "phase": phase, "due": due}
	row.merge(extra)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, _owner.side, row)


static func message(e: BattleEvent) -> String:
	match e.get_name(&"phase"):
		&"charge":
			return UiText.pick({"zh": "开始蓄力复苏（2 秒内掉 %s 生命可打断）", "en": "Gathering to revive (deal %s within 2s to interrupt)"}) % StatMath.to_float(e.get_int(&"threshold"))
		&"broken":
			return UiText.pick({"zh": "复苏被打断（蓄力中掉了 %s 生命）", "en": "Revival interrupted (lost %s HP while gathering)"}) % StatMath.to_float(e.get_int(&"lost"))
		&"healed":
			return UiText.pick({"zh": "没打断，复苏回了 %s 生命（第 %d 次，最多 2 次）", "en": "Not interrupted: revived %s HP (%d of 2)"}) % [StatMath.to_float(e.get_int(&"amount")), e.get_int(&"count")]
	return ""
