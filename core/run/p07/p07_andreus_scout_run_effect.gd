## P07-L1-07 · 安德烈乌斯【藏身】（01P3）的战斗规则：开战那一刻给自己一份 [member CombatantRuntime.hit_ward]
## （受伤结算 [method DamageResolver.resolve] 第 5 步前抵消），开战写一句「留着空位」，真抵消时写抵了多少、实际扣了多少。
## 只在 [method P07AndreusScoutRun.rule_for] 判定开战时同包有 2×2 空格时才挂上；不掷随机、不改时钟。
class_name P07AndreusScoutRunEffect
extends CombatEffect

## 最多抵消（生命，浮点；写进战斗前换定点）
@export var cap: float = 18.0
## 留空的那只包与空格左上角（只给战记）
@export var bag_uid: int = 0
@export var at: Vector2i = Vector2i.ZERO


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	match e.name:
		BattleEvent.BATTLE_START:
			ctx.owner.hit_ward = StatMath.from_float(cap)
			ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side,
				{"effect": P07AndreusScoutRunText.KEY, "act": P07AndreusScoutRunText.A_READY, "cap": StatMath.from_float(cap), "bag": bag_uid, "at": [at.x, at.y]})
		BattleEvent.DAMAGE:
			var w := e.get_int(&"warded")
			if e.side == ctx.owner.side and w > 0:
				ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side,
					{"effect": P07AndreusScoutRunText.KEY, "act": P07AndreusScoutRunText.A_USED, "warded": w, "lost": e.get_int(&"amount"),
						"uid": e.get_int(&"uid"), "from": e.get_int(&"source_side", -1)})


func describe() -> String:
	return ""
