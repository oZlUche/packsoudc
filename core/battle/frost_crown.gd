## MAP05-D：霜冠的冷风 —— 每 7 秒吹一次：对手得到 4 层【寒冷】，然后霜冠的护甲变成对手身上【寒冷】层数 × 6。
## 只挂在本场真有这条规则的一方（[member CombatantSpec.frost_crown]）；战记写这一阵给了几层、对手现在几层、护甲多少
class_name FrostCrown
extends RefCounted

const EFFECT := &"frost_crown"
const PERIOD := 7 * StatMath.ONE
const GIVE := 4
const ARMOR_PER := 6
## 寒意每级开战带几层【寒冷】（设计「寒意与火堆」；战前敌情按它算开场层数）
const PER_LEVEL := 2
const CHILL := &"chill"

var due := PERIOD
var winds := 0
var _owner: CombatantRuntime = null


static func attach(rt: CombatantRuntime) -> FrostCrown:
	var f := FrostCrown.new()
	f._owner = rt
	return f


static func opening(cold_level: int) -> int:
	return maxi(0, cold_level) * PER_LEVEL


func advance(ctx: BattleContext) -> void:
	while due >= 0 and ctx.now >= due and _owner != null and not _owner.dead:
		due += PERIOD
		var foe := ctx.opponent_of(_owner)
		if foe == null or foe.dead:
			return
		var path := ContentPaths.asset_file("buffs", String(CHILL))
		var chill := load(path) as BuffDef if ResourceLoader.exists(path) else null
		if chill != null:
			ApplyStatus.give(RuleContext.create(ctx, _owner, null), foe, chill, GIVE)
			ctx.drain()
		var stacks := foe.stacks_of(CHILL)
		var key := BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
		var target := StatMath.from_float(float(stacks * ARMOR_PER))
		if _owner.resources.maximum(key) < target:
			_owner.resources.set_max(key, target)
		var delta := target - _owner.resources.current(key)
		if delta != 0:
			_owner.resources.change(key, delta, BattleEvent.REASON_HEAL if delta > 0 else BattleEvent.REASON_COST)
		winds += 1
		ctx.emit(BattleEvent.EFFECT_RESOLVED, _owner.side, {"effect": String(EFFECT), "count": winds, "given": GIVE, "stacks": stacks, "armor": _owner.resources.current(key)})


static func message(e: BattleEvent) -> String:
	return UiText.pick({"zh": "吹冷风：你多 %d 层【寒冷】（现在 %d 层），它的护甲变成 %s", "en": "Cold wind: you gain %d Chill (now %d), its armor becomes %s"}) % [e.get_int(&"given"), e.get_int(&"stacks"), StatMath.to_float(e.get_int(&"armor"))]


## 战前敌情一句：此刻寒意几级、开场带几层、第一阵风后它大约多少护甲
static func intel(cold_level: int) -> String:
	var n := opening(cold_level)
	return UiText.pick({"zh": "现在寒意 %d 级，开场你带 %d 层【寒冷】；7 秒时它吹冷风再给 4 层，护甲 = 你身上的层数 × 6（不消退约 %d）", "en": "Cold level %d now: you start with %d Chill; at 7s its wind adds 4, armor = your Chill × 6 (about %d if none fades)"}) % [maxi(0, cold_level), n, (n + GIVE) * ARMOR_PER]
