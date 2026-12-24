## INSTR-01 乐器（docs/plans/2026-12-24-instruments.md）：隔一段时间响一次，不打人、不耗耐力。
##
## 每件响的时候做什么写在道具规则的 [RingInstrument] 里；这里放共用的部分：
## 两件不同名的乐器相隔不到 [constant WINDOW_SEC] 秒先后响就【合上】，两件这一次的效果都加倍。
## 先响的那件已经做过一遍，所以合上那一刻补一遍；后响的那件直接做两份。一次只和一件合上，先响的先配
class_name Instruments
extends RefCounted

const EFFECT := "instrument"
const TAG := &"instrument"
const WINDOW_SEC := 0.2
const PAIR := "pair"
const CHEER := "cheer"
const DELAY := "delay"
const HURRY := "hurry"


## [param effect] 这件响了一次
static func ring(ctx: RuleContext, effect: RingInstrument) -> void:
	var owner := ctx.owner
	var uid := ctx.source_uid()
	var now := ctx.battle.now
	owner.rings = owner.rings.filter(func(r: Dictionary) -> bool: return now - int(r["at"]) <= StatMath.from_float(WINDOW_SEC))
	var mate := {}
	for r in owner.rings:
		if not r["paired"] and r["name"] != owner.instruments.get(uid, &""):
			mate = r
			break
	var mine := {"uid": uid, "name": owner.instruments.get(uid, &""), "at": now, "paired": not mate.is_empty(), "rt": ctx.runtime, "effect": effect}
	mine["did"] = effect.sound(ctx, 1 if mate.is_empty() else 2)
	owner.rings.append(mine)
	if mate.is_empty():
		return
	mate["paired"] = true
	note(ctx, PAIR, {"target": int(mate["uid"])})
	(mate["effect"] as RingInstrument).again(RuleContext.create(ctx.battle, owner, mate["rt"] as RuleRuntime), mate["did"])


static func note(ctx: RuleContext, phase: String, more: Dictionary = {}) -> void:
	var row := {"effect": EFFECT, "phase": phase, "uid": ctx.source_uid()}
	row.merge(more)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, row)


## [param side] 那一边的乐器这一场合上了几次
static func pairs(result: BattleResult, side: int) -> int:
	return result.log.filter(func(e: BattleEvent) -> bool:
		return e.name == BattleEvent.EFFECT_RESOLVED and e.side == side and String(e.payload.get("effect", "")) == EFFECT and String(e.payload.get("phase", "")) == PAIR).size()


## 战记里被点名的那件在哪一边
static func target_side(e: BattleEvent) -> int:
	return 1 - e.side if String(e.payload.get("phase", "")) == DELAY else e.side


## 战记一行；[param item] 是响的那件，[param target] 是合上的另一件、被推迟或提前的武器
static func message(e: BattleEvent, item: String, target: String) -> String:
	var secs := TextTemplate.num(snappedf(StatMath.to_float(e.get_int(&"fp")), 0.01))
	match String(e.payload.get("phase", "")):
		PAIR:
			return UiText.t("log.ring_pair") % [target, item]
		CHEER:
			return UiText.t("log.ring_cheer") % [item, e.get_int(&"percent")]
		DELAY:
			return UiText.t("log.ring_delay") % [item, target, secs]
		HURRY:
			return UiText.t("log.ring_hurry") % [item, target, secs]
	return ""
