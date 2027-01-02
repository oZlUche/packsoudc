## SET-01：三套旧行头（设计稿 docs/plans/2026-12-24-old-outfits.md）。一套三件，背包里凑齐就有额外的效果，
## 怎么摆都行（作者 12-24）。
##
## - 不参战的、当展品摆着的不算
## - 同名带了几件：每种只认一件，品质高的优先；一套只算一次
## - 凑没凑齐在编译那一刻认好，写进 [member CombatantSpec.breakers] 的 [constant KEY]，战斗里不回看背包
## - 这里也管【闪避】：身上每双 [constant DODGE] 里的鞋给几个百分点，对手的一次出手只掷一次，那次出手的几段一起闪过
class_name Outfits
extends RefCounted

const SPADE := &"mourner_spade"
const COAT := &"mourner_coat"
const BELL := &"mourner_bell"
const KNIVES := &"juggler_knives"
const BALL := &"juggler_ball"
const SHOES := &"juggler_shoes"
const HOOK := &"wellkeeper_hook"
const BUCKET := &"wellkeeper_bucket"
const ROPE := &"wellkeeper_rope"

const MOURNER := &"mourner"
const JUGGLER := &"juggler"
const WELLKEEPER := &"wellkeeper"
const SETS := {
	MOURNER: [SPADE, COAT, BELL],
	JUGGLER: [KNIVES, BALL, SHOES],
	WELLKEEPER: [HOOK, BUCKET, ROPE],
}
## [member CombatantSpec.breakers] 的键：{凑齐的套: true}
const KEY := "outfits"
## 对手低于一半生命时锹加几成：{锹 uid: 百分数}
const LOW := "outfit_low"
## 身上的【闪避】一共几个百分点
const DODGE_PCT := "dodge_pct"
## 闪过一下马上出手的那件的 uid
const DODGE_FIRE := "dodge_fire"
## 每格挡几次马上出手的那件：{"uid", "n"}
const BLOCK_FIRE := "block_fire"
const SEEN := "dodge_seen"     # 对手这次出手掷过了：{出手的事件号: 闪过没有}

const DODGE := {SHOES: 15}
const LOW_PCT := 300
const COAT_ARMOR := 260
const COAT_BELOW := 50
const THROW_EVERY := 3
const THROW_MORE := 2
const BLOCKS := 4
const BUCKET_BLOCK := 8
## 身上有一件时，同一套里还没有的那几件出现的机会乘几
const FIND_MULT := 2.0

const EFFECT_DODGE := "outfit_dodge"
const EFFECT_FIRE := "outfit_fire"


#region 凑齐
static func set_of(id: StringName) -> StringName:
	for key: StringName in SETS:
		if (SETS[key] as Array).has(id):
			return key
	return &""


static func _usable(board: GridInventory, it: ItemInstance) -> bool:
	return it != null and it.def != null and not it.is_benched() and not Showcase.shown(board, it)


## 身上能用的这一套，每种认哪一件（和 [constant SETS] 同序，没有的是 null）：品质高的优先，一样就认先拿到的
static func pieces(board: GridInventory, key: StringName) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = [null, null, null]
	if board == null:
		return out
	for it: ItemInstance in board.items():
		var k := (SETS[key] as Array).find(it.def.id) if it.def != null else -1
		if k < 0 or not _usable(board, it):
			continue
		var best := out[k]
		if best == null or it.quality() > best.quality() or (it.quality() == best.quality() and it.uid < best.uid):
			out[k] = it
	return out
#endregion


#region 找齐
## 身上带着哪套里的一件，同一套里身上还没有的那几件：id → 出现的机会乘几
static func wanted(board: GridInventory) -> Dictionary:
	var have := {}
	if board != null:
		for it: ItemInstance in board.items():
			if it.def != null and set_of(it.def.id) != &"":
				have[it.def.id] = true
	var out := {}
	for id: StringName in have:
		for other: StringName in SETS[set_of(id)]:
			if not have.has(other):
				out[other] = FIND_MULT
	return out
#endregion


#region 编译
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	if board == null:
		return
	var dodge := 0
	for it: ItemInstance in board.items():
		if it.def != null and DODGE.has(it.def.id) and spec.item_of(it.uid) != null:
			dodge += int(DODGE[it.def.id])
	if dodge > 0:
		spec.breakers[DODGE_PCT] = dodge
	var on := {}
	for key: StringName in SETS:
		var row := pieces(board, key)
		if row.has(null):
			continue
		var items: Array[CompiledItem] = []
		for it: ItemInstance in row:
			items.append(spec.item_of(it.uid))
		if items.has(null):
			continue
		on[String(key)] = true
		_dress(spec, key, items)
	if not on.is_empty():
		spec.breakers[KEY] = on


static func _dress(spec: CombatantSpec, key: StringName, items: Array[CompiledItem]) -> void:
	match key:
		MOURNER:
			spec.breakers[LOW] = {items[0].source_uid: LOW_PCT}
			items[1].rules.append(_last_coat())
		JUGGLER:
			items[0].rules.append(_three_knives(items[0].source_uid))
			spec.breakers[DODGE_FIRE] = items[0].source_uid
		WELLKEEPER:
			spec.breakers[BLOCK_FIRE] = {"uid": items[0].source_uid, "n": 0}
			StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, float(BUCKET_BLOCK)).apply_to(items[1].stats, 1)


## 送葬人：自己头一次低于一半生命，补一份护甲
static func _last_coat() -> AbilityRule:
	var low := OnResourceBelow.new()
	low.percent = COAT_BELOW
	var armor := GainArmor.new()
	armor.amount = COAT_ARMOR
	return _rule(low, Always.new(), [UsesCost.new()] as Array[Cost], [armor] as Array[CombatEffect])


## 杂耍艺人：飞刀每第 3 次自己出手，多扔两把
static func _three_knives(uid: int) -> AbilityRule:
	var fired := OnItemFired.new()
	fired.include_self = true
	fired.source_uids = [uid] as Array[int]
	var third := EveryNthFire.new()
	third.n = THROW_EVERY
	var more: Array[CombatEffect] = []
	for _i in THROW_MORE:
		more.append(DealDamage.new())
	return _rule(fired, third, [] as Array[Cost], more)


static func _rule(trigger: Trigger, cadence: Cadence, costs: Array[Cost], effects: Array[CombatEffect]) -> AbilityRule:
	var r := AbilityRule.new()
	r.trigger = trigger
	r.cadence = cadence
	r.costs = costs
	r.effects = effects
	return r


## 送葬人：对手低于一半生命时锹的伤害加几倍
static func amps(breakers: Dictionary) -> Array[DamageAmp]:
	if not breakers.has(LOW):
		return [] as Array[DamageAmp]
	var a := DamageAmp.for_items(&"outfit_low", breakers[LOW])
	a.when = DamageAmp.When.FOE_UNDER_HALF
	return [a] as Array[DamageAmp]
#endregion


#region 战斗
## 这一下闪没闪过。对手的一次出手只掷一次，它的几段同进同退
static func dodges(ctx: BattleContext, packet: DamagePacket) -> bool:
	var me := packet.victim
	var pct := int(me.breakers.get(DODGE_PCT, 0))
	if pct <= 0 or not packet.is_attack() or packet.source_side < 0 or packet.source_side == me.side:
		return false
	var cause := ctx.current_cause()
	var seen: Dictionary = me.breakers.get_or_add(SEEN, {})
	var id := int(cause[0]) if not cause.is_empty() else -1
	if id >= 0 and seen.has(id):
		return bool(seen[id])
	var ok := ctx.roll("outfit_dodge", 1, 100, pct) <= pct
	seen.clear()     # 只要记最近的一次
	seen[id] = ok
	if ok:
		packet.dodged = true
		ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": EFFECT_DODGE, "pct": pct})
	return ok


## 有一次出手被闪过去了（哪来的闪避都算，一次出手只报一回）
static func dodged(ctx: BattleContext, me: CombatantRuntime) -> void:
	if me.breakers.has(DODGE_FIRE):
		_fire(ctx, me, int(me.breakers[DODGE_FIRE]), SHOES)


## 真的格挡掉了一点以上
static func blocked(ctx: BattleContext, me: CombatantRuntime) -> void:
	if not me.breakers.has(BLOCK_FIRE):
		return
	var row: Dictionary = me.breakers[BLOCK_FIRE]
	row["n"] = int(row["n"]) + 1
	if int(row["n"]) >= BLOCKS and _fire(ctx, me, int(row["uid"]), BUCKET):
		row["n"] = 0


static func _fire(ctx: BattleContext, me: CombatantRuntime, uid: int, why: StringName) -> bool:
	if not me.is_alive() or me.stopped_uids.has(uid):
		return false
	for rt: RuleRuntime in me.rules:
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.is_valid() and rt.rule.trigger.is_self_driven():
			ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": EFFECT_FIRE, "target": uid, "why": String(why)})
			return RuleEngine.fire_free(ctx, me, rt)
	return false
#endregion


#region 文字
static func message(e: BattleEvent, target: String) -> String:
	if e.payload.get("effect", "") == EFFECT_DODGE:
		return UiText.t("log.outfit_dodge")
	return UiText.t("log.outfit_block" if String(e.payload.get("why", "")) == String(BUCKET) else "log.outfit_dodged") % target


## 悬浮窗：闪避一行、三件各是什么（背包里有的亮着，缺的暗着）、两个效果各一行（凑齐了亮着）
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	var key := set_of(inst.def.id) if inst != null and inst.def != null else &""
	if key == &"":
		return out
	if DODGE.has(inst.def.id):
		out.append(UiText.t("tip.outfit_dodge") % int(DODGE[inst.def.id]))
	var grid := board as GridInventory
	var here := grid != null and grid.requires_bag and grid.has_item(inst.uid)
	var have := pieces(grid if here else null, key)
	var names: Array[String] = []
	for k in have.size():
		names.append(TipTone.state(_short(SETS[key][k]), have[k] != null))
	var whole := not have.has(null)
	var head := UiText.t("tip.outfit_head").split("%s")     # 前后几个字单独上色，不把部件名的亮暗包进去
	var around: Array[String] = []
	for bit in head:
		around.append(TipTone.tell(bit, whole) if bit != "" else "")
	out.append(TipTone.tell(UiText.t("tip.list_sep"), whole).join(names).join(PackedStringArray(around)))
	for n: int in [1, 2]:
		out.append(says(key, n, not have.has(null)))
	return out


static func _lit(text: String, on: bool) -> String:
	return TipTone.state(text, on)


## 去掉「送葬人的」这半截，只留是什么
static func _short(id: StringName) -> String:
	var full := Names.of(load("res://data/items/%s.tres" % id))
	for cut: String in ["的", "'s "]:
		if full.contains(cut):
			return full.get_slice(cut, 1)
	return full


## 第 [param n] 个效果（1 起）。以数值结尾的排成两列，数值靠右
static func says(key: StringName, n: int, on: bool = false) -> String:
	var line := UiText.t("tip.outfit_%s_%d" % [key, n])
	match [key, n]:
		[MOURNER, 1]:
			return EffectRows.mark(_lit(line % (1 + floori(LOW_PCT / 100.0)), on))
		[MOURNER, 2]:
			return EffectRows.mark(_lit(line % COAT_ARMOR, on))
		[JUGGLER, 1]:
			return _lit(line % [THROW_EVERY, THROW_MORE + 1], on)
		[WELLKEEPER, 1]:
			return _lit(line % BLOCKS, on)
		[WELLKEEPER, 2]:
			return EffectRows.mark(_lit(line % BUCKET_BLOCK, on))
	return _lit(line, on)
#endregion
