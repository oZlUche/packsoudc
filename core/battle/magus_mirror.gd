class_name MagusMirror
extends RefCounted

const EFFECT := &"magus_mirror"
const SECOND := StatMath.ONE
var short_first := false
var count := 0
var windows := 0
var due := -1
var active := false
# 每次独立出手只有一张实付凭据，首笔合格直击消费。
var paid := {}


func register(rc: RuleContext) -> void:
	if rc.fire_seq >= 0 and rc.paid_positive and due < 0 and windows < 2:
		paid[rc.fire_seq] = [rc.owner.side, rc.source_uid()]


func advance(ctx: BattleContext, side: int) -> void:
	while due >= 0 and ctx.now >= due:
		if active:
			active = false
			due = -1
			_note(ctx,side,"miss")
		else:
			active = true
			windows += 1
			due += (SECOND >> 1) if short_first and windows == 1 else 2 * SECOND
			_note(ctx,side,"open")


func resolve(ctx: BattleContext, p: DamagePacket, amount: int, pure: bool) -> int:
	var side := p.victim_side()
	advance(ctx,side)
	if not p.is_attack() or p.source_side < 0 or p.source_side == side or p.inverted or p.cancelled:
		return amount
	var eligible: bool = paid.get(p.fire_seq) == [p.source_side,p.source_uid]
	if eligible:
		paid.erase(p.fire_seq)
	if active and not pure and amount > 0:
		active = false
		due = -1
		p.mirror_before = amount
		p.mirror_after = amount >> 1
		return p.mirror_after
	if eligible and due < 0 and windows < 2:
		count += 1
		if count == 10:
			count = 0
			paid.clear()
			due = ctx.now + SECOND
			_note(ctx,side,"warn",p)
	return amount


func _note(ctx: BattleContext, side: int, phase: String, p: DamagePacket = null) -> void:
	var row := {"effect":String(EFFECT),"phase":phase,"due":due,"window":windows + (1 if phase=="warn" else 0)}
	if p != null:
		row.merge({"source_side":p.source_side,"weapon":p.source_uid,"fire_seq":p.fire_seq,
			"before":p.mirror_before,"after":p.mirror_after,"actual":-p.applied})
	ctx.emit(BattleEvent.EFFECT_RESOLVED,side,row)


static func message(e: BattleEvent) -> String:
	match e.get_name(&"phase"):
		&"warn": return UiText.pick({"zh":"第 10 次付费攻击，1 秒后开镜幕","en":"10 paid attacks. Mirror in 1s."})
		&"open": return UiText.pick({"zh":"镜幕开启","en":"Mirror opens"})
		&"miss": return UiText.pick({"zh":"镜幕落空","en":"Mirror expired"})
		&"hit":
			return UiText.pick({"zh":"镜幕减半 %s → %s，实扣 %s","en":"Mirror %s → %s, HP lost %s"}) % [
				StatMath.to_float(e.get_int(&"before")),StatMath.to_float(e.get_int(&"after")),StatMath.to_float(e.get_int(&"actual"))]
	return ""
