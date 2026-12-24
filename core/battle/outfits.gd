## SET-01：三套旧行头（设计稿 docs/plans/2026-12-24-old-outfits.md）。一套三件，凑齐了还要摆对才有额外的效果；
## 同一套有两种图样，摆成哪种就是哪种的效果，两种都满足时取靠前的。
##
## - 只看这三件的相对位置，别的东西不管；转了方向照认。不参战的、当展品摆着的不算
## - 同名带了几件：随便哪三件摆对了都算，一套只算一次
## - 图样在编译那一刻认好，写进 [member CombatantSpec.breakers] 的 [constant KEY]，战斗里不回看背包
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
## 提示里画的样子：每套两张，数字是那一件在 [constant SETS] 里的序号，点是空格。只是一种摆法，满足条件的都算
const PICTURES := {
	MOURNER: [["110.", "1102", "110.", "..0."], ["2.0", "110", "110", "110"]],
	JUGGLER: [["220", "110", "11."], ["0..22", "0....", "..11.", "..11."]],
	WELLKEEPER: [["000", "22.", "11.", "11."], ["000.", "2...", "2...", "..11", "..11"]],
}

## [member CombatantSpec.breakers] 的键：{套: 第几种图样（1 起）}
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
const HOOK_SLOW := 5
## 身上有一件时，同一套里还没有的那几件出现的机会乘几
const FIND_MULT := 2.0

const EFFECT_DODGE := "outfit_dodge"
const EFFECT_FIRE := "outfit_fire"


#region 摆法
static func set_of(id: StringName) -> StringName:
	for key: StringName in SETS:
		if (SETS[key] as Array).has(id):
			return key
	return &""


static func _usable(board: GridInventory, it: ItemInstance) -> bool:
	return it != null and it.def != null and not it.is_benched() and not Showcase.shown(board, it)


## 身上能用的这一套，每种各有哪几件（uid 升序）
static func _found(board: GridInventory, key: StringName) -> Array:
	var out := [[], [], []]
	for it: ItemInstance in board.items():
		var k := (SETS[key] as Array).find(it.def.id) if it.def != null else -1
		if k >= 0 and _usable(board, it):
			(out[k] as Array).append(it)
	for row: Array in out:
		row.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 这一套现在摆成了第几种：{"on": 1 或 2, "items": 摆对的那三件}；没摆成是空的
static func worn(board: GridInventory, key: StringName) -> Dictionary:
	if board == null:
		return {}
	var have := _found(board, key)
	for on: int in [1, 2]:
		for a: ItemInstance in have[0]:
			for b: ItemInstance in have[1]:
				for c: ItemInstance in have[2]:
					if _fits(board, key, on, a, b, c):
						return {"on": on, "items": [a, b, c]}
	return {}


static func _fits(board: GridInventory, key: StringName, on: int, a: ItemInstance, b: ItemInstance, c: ItemInstance) -> bool:
	match key:
		MOURNER:
			return _between(a, b, c) if on == 1 else _above(c, b) and _touch(a, b)
		JUGGLER:
			var n := int(_touch(a, b)) + int(_touch(b, c)) + int(_touch(a, c))
			return n == 3 if on == 1 else n == 0
		WELLKEEPER:
			return _stacked(a, c, b) if on == 1 else _at_bottom(board, b) and not _touch(a, b) and not _touch(c, b)
	return false


static func _cells(it: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for local in it.cells():
		out.append(it.origin + local)
	return out


static func _touch(a: ItemInstance, b: ItemInstance) -> bool:
	return RuleBreakers.DIRS.any(func(d: Vector2i) -> bool: return _meets(a, b, d))


## [param b] 有一格正好在 [param a] 某一格往 [param d] 走一步的地方
static func _meets(a: ItemInstance, b: ItemInstance, d: Vector2i) -> bool:
	var there := _cells(b)
	return _cells(a).any(func(p: Vector2i) -> bool: return there.has(p + d))


## 三件排成一条、[param mid] 在中间：另外两件贴在它相对的两边
static func _between(mid: ItemInstance, b: ItemInstance, c: ItemInstance) -> bool:
	for d: Vector2i in RuleBreakers.DIRS:
		if _meets(mid, b, d) and _meets(mid, c, -d):
			return true
	return false


## [param up] 有一格就压在 [param low] 的正上方
static func _above(up: ItemInstance, low: ItemInstance) -> bool:
	return _meets(up, low, Vector2i.DOWN)


## 有一列从上到下正好是这三件，中间不断开
static func _stacked(top: ItemInstance, mid: ItemInstance, low: ItemInstance) -> bool:
	var tops := _cells(top)
	var mids := _cells(mid)
	var lows := _cells(low)
	for p in tops:
		var q := p + Vector2i.DOWN
		if not mids.has(q):
			continue
		while mids.has(q):
			q += Vector2i.DOWN
		if lows.has(q):
			return true
	return false


## 碰到背包能放东西的最下一排
static func _at_bottom(board: GridInventory, it: ItemInstance) -> bool:
	var last := -1
	for y in board.size.y:
		for x in board.size.x:
			var p := Vector2i(x, y)
			if not board.is_blocked(p) and (not board.requires_bag or board.is_covered(p)):
				last = y
	return _cells(it).any(func(p: Vector2i) -> bool: return p.y == last)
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
		var row := worn(board, key)
		if row.is_empty():
			continue
		var items: Array[CompiledItem] = []
		for it: ItemInstance in row["items"]:
			items.append(spec.item_of(it.uid))
		if items.has(null):
			continue
		on[String(key)] = row["on"]
		_dress(spec, key, int(row["on"]), items)
	if not on.is_empty():
		spec.breakers[KEY] = on


static func _dress(spec: CombatantSpec, key: StringName, on: int, items: Array[CompiledItem]) -> void:
	match [key, on]:
		[MOURNER, 1]:
			spec.breakers[LOW] = {items[0].source_uid: LOW_PCT}
		[MOURNER, 2]:
			items[1].rules.append(_last_coat())
		[JUGGLER, 1]:
			items[0].rules.append(_three_knives(items[0].source_uid))
		[JUGGLER, 2]:
			spec.breakers[DODGE_FIRE] = items[0].source_uid
		[WELLKEEPER, 1]:
			spec.breakers[BLOCK_FIRE] = {"uid": items[0].source_uid, "n": 0}
		[WELLKEEPER, 2]:
			StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, float(BUCKET_BLOCK)).apply_to(items[1].stats, 1)
			StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, -float(HOOK_SLOW)).apply_to(items[0].stats, 1)


## 送葬人 · 铃在外套上头：自己头一次低于一半生命，补一份护甲
static func _last_coat() -> AbilityRule:
	var low := OnResourceBelow.new()
	low.percent = COAT_BELOW
	var armor := GainArmor.new()
	armor.amount = COAT_ARMOR
	return _rule(low, Always.new(), [UsesCost.new()] as Array[Cost], [armor] as Array[CombatEffect])


## 杂耍艺人 · 挤成一团：飞刀每第 3 次自己出手，多扔两把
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


## 送葬人 · 排成一条：对手低于一半生命时锹的伤害加几倍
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


## 悬浮窗：闪避一行、两种图样各一行（左边是样子，右边是效果），摆成的那种亮着
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	var key := set_of(inst.def.id) if inst != null and inst.def != null else &""
	if key == &"":
		return out
	if DODGE.has(inst.def.id):
		out.append(UiText.t("tip.outfit_dodge") % int(DODGE[inst.def.id]))
	var grid := board as GridInventory
	var here := grid != null and grid.requires_bag and grid.has_item(inst.uid)
	var row := worn(grid, key) if here else {}
	var lit := int(row["on"]) if not row.is_empty() and (row["items"] as Array).has(inst) else 0
	out.append("[color=@dim]%s[/color]" % (UiText.t("tip.outfit_head") % UiText.t("tip.list_sep").join(
		(SETS[key] as Array).map(_short))))
	for on: int in [1, 2]:
		out.append("[table=2][cell]%s[/cell][cell][color=%s]%s[/color][/cell][/table]" % [
			picture(key, on, (SETS[key] as Array).find(inst.def.id)), "@grant" if lit == on else "@dim", says(key, on)])
	return out


## 去掉「送葬人的」这半截，只留是什么
static func _short(id: StringName) -> String:
	var full := Names.of(load("res://data/items/%s.tres" % id))
	for cut: String in ["的", "'s "]:
		if full.contains(cut):
			return full.get_slice(cut, 1)
	return full


static func says(key: StringName, on: int) -> String:
	var line := UiText.t("tip.outfit_%s_%d" % [key, on])
	match [key, on]:
		[MOURNER, 1]:
			return line % (1 + floori(LOW_PCT / 100.0))
		[MOURNER, 2]:
			return line % COAT_ARMOR
		[JUGGLER, 1]:
			return line % [THROW_EVERY, THROW_MORE + 1]
		[WELLKEEPER, 1]:
			return line % BLOCKS
		[WELLKEEPER, 2]:
			return line % [BUCKET_BLOCK, HOOK_SLOW]
	return line


const TILE := 12
const MINE := "#d8b25a"
const OTHERS: Array[String] = ["#7f8c9a", "#a08672"]
const HOLE := "#00000040"
const LINE := "#1a1612"


## 图样画成小格子：手上这件用亮色，另外两件各一种暗色
static func picture(key: StringName, on: int, mine: int) -> String:
	var rows: Array = PICTURES[key][on - 1]
	var cells := ""
	for line: String in rows:
		for ch in line:
			var color := HOLE
			if ch != ".":
				var k := ch.to_int()
				color = MINE if k == mine else OTHERS[posmod(k - mine, 3) - 1]
			cells += "[cell bg=%s border=%s][img=%dx%d]res://assets/ui/tip/blank.png[/img][/cell]" % [color, LINE, TILE, TILE]
	return "[font_size=1][table=%d]%s[/table][/font_size]" % [(rows[0] as String).length(), cells]
#endregion
