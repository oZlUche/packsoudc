## CHARM-01（docs/plans/2026-12-24-paper-charms.md）：七张纸符。开战时贴给它指着的那件东西（没转时朝下，跟着转，[ItemSide]），然后烧掉。
##
## - 指着的是空的：不贴，也不烧，留着下一场
## - 一件东西一场只贴一张：几张指着同一件时靠左的先贴，别的留着
## - 空白符照抄背包里另一张纸符的字（最靠左的那张），被抄的那张这一场不会烧掉；没有别的可抄就不贴
##
## 贴法在编译那一刻读成 [member CombatantSpec.breakers] 的 [constant KEY]，战斗里不回看背包
class_name Charms
extends RefCounted

const TAG := &"charm"
const HASTE := &"charm_haste"
const DOUBLE := &"charm_double"
const SILENCE := &"charm_silence"
const BORROW := &"charm_borrow"
const GUARD := &"charm_guard"
const SEAL := &"charm_seal"
const BLANK := &"charm_blank"
const IDS: Array[StringName] = [HASTE, DOUBLE, SILENCE, BORROW, GUARD, SEAL, BLANK]

## [member CombatantSpec.breakers] 的键：`{on: {那件的 uid: 哪种字}, burnt: [纸符 uid], twice: {uid: 还剩几次}}`
const KEY := "charms"
const EFFECT := "charm"

const HASTE_PCT := 30.0
const TWICE := 3
const QUIET_SEC := 5
const QUIET_PCT := 70.0
const BORROW_MAX := 3
const GUARD_ARMOR := 5.0
const SEAL_PCT := 35
const FOREVER := 100000 * StatMath.ONE


static func is_charm(def: ItemDef) -> bool:
	return def != null and def.tags.has(TAG)


#region 贴法
## 棋盘上的纸符这一场各贴给谁，靠左的在前：`[{uid 纸符, target 那件, kind 哪种字}]`；贴不上的不列
static func plan(board: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null:
		return out
	var all := charms_on(board)
	var taken := {}
	for it in all:
		var target := target_of(board, it)
		if target == 0 or taken.has(target):
			continue
		var kind := it.def.id
		var from := 0
		if kind == BLANK:
			var other := copied(all)
			if other == null:
				continue
			kind = other.def.id
			from = other.uid
		taken[target] = true
		out.append({"uid": it.uid, "target": target, "kind": kind, "from": from})
	return out


## 棋盘上的纸符，靠左的在前，一样靠左的看谁在上面
static func charms_on(board: GridInventory) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it: ItemInstance in board.items():
		if is_charm(it.def) and not it.is_benched() and not Showcase.shown(board, it):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return [a.origin.x, a.origin.y, a.uid] < [b.origin.x, b.origin.y, b.uid])
	return out


## 纸符指着的那件的 uid；空着、是另一张纸符、那件不参战 = 0
static func target_of(board: GridInventory, charm: ItemInstance) -> int:
	var uid := board.cell_uid(ItemSide.of(charm)[0])
	var it := board.get_item(uid) if uid != GridInventory.EMPTY_UID else null
	if it == null or it.def == null or is_charm(it.def) or board.acts_as_bag(it.def) or it.is_benched() or Showcase.shown(board, it):
		return 0
	return uid


## 空白符抄哪一张：最靠左的那张写了字的
static func copied(all: Array[ItemInstance]) -> ItemInstance:
	for it in all:
		if it.def.id != BLANK:
			return it
	return null
#endregion


#region 编译
## 放在所有加成都算完之后：借字符要比的是最后的伤害
static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	var on := {}
	var spent: Array[int] = []
	var kept := {}
	var twice := {}
	var rows := plan(board).filter(func(r: Dictionary) -> bool: return spec.item_of(r["target"]) != null)
	for r: Dictionary in rows:
		on[r["target"]] = String(r["kind"])
		if int(r["from"]) != 0:
			kept[r["from"]] = true
	for r: Dictionary in rows:
		if not kept.has(r["uid"]):
			spent.append(r["uid"])
	if on.is_empty():
		return
	var top := 0
	for it in spec.items:
		if it.tags.has(&"weapon"):
			top = maxi(top, it.stats.total_of(BattleStats.DAMAGE))
	for uid: int in on:
		var item := spec.item_of(uid)
		match StringName(on[uid]):
			HASTE:
				StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, HASTE_PCT).apply_to(item.stats)
			DOUBLE:
				twice[uid] = TWICE
			SILENCE:
				StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, QUIET_PCT).apply_to(item.stats)
				item.rules = BoardStack.scale_rules(item.rules, 1.0 + QUIET_PCT / 100.0, true)
			BORROW:
				var own := item.stats.total_of(BattleStats.DAMAGE)
				var lent := mini(top, own * BORROW_MAX)
				if lent > own:
					item.stats.ensure(BattleStats.DAMAGE).add_flat(lent - own)
			GUARD:
				BattleCompiler._attach(item, _guard_rule(), GUARD)
			SEAL:
				item.stopped = true
	for uid: int in on:     # 封字符最后算：旁边那件先吃到它自己那张
		if StringName(on[uid]) != SEAL:
			continue
		var held := board.get_item(uid)
		for near in RuleBreakers.touching(board, held) + RuleBreakers.mirror_peers(board, uid):
			_strengthen(spec.item_of(near))
	spec.breakers[KEY] = {"on": on, "burnt": spent, "twice": twice}


## 紧挨着封字符那件的：属性和效果里的数一起放大；格挡取整
static func _strengthen(item: CompiledItem) -> void:
	if item == null:
		return
	for key in item.stats.keys():
		if BoardStack.SCALED.has(StringName(key)):
			var v := item.stats.ensure(StringName(key))
			v.cut(100 + SEAL_PCT, 100)
			if key == BattleStats.BLOCK or key == BattleStats.BLOCK_RANGED:
				v.base = roundi(StatMath.to_float(v.base)) * StatMath.ONE
	item.rules = BoardStack.scale_rules(item.rules, 1.0 + SEAL_PCT / 100.0)


## 从 JSON 读回来的：字典的键成了字符串，换回 uid
static func restore(breakers: Dictionary) -> void:
	var row: Dictionary = breakers.get(KEY, {})
	for part: String in ["on", "twice"]:
		var fixed := {}
		for uid: Variant in row.get(part, {}):
			fixed[int(uid)] = row[part][uid]
		if row.has(part):
			row[part] = fixed


static func _guard_rule() -> AbilityRule:
	var trig := OnItemFired.new()
	var gain := GainArmor.new()
	gain.amount = GUARD_ARMOR
	var r := AbilityRule.new()
	r.trigger = trig
	r.cadence = Always.new()
	r.effects.append(gain)
	return r


## 这一场烧掉的那几张
static func burnt(spec: CombatantSpec) -> Array[int]:
	var out: Array[int] = []
	out.assign((spec.breakers.get(KEY, {}) as Dictionary).get("burnt", []))
	return out
#endregion


#region 战斗
static func _on(owner: CombatantRuntime) -> Dictionary:
	return (owner.breakers.get(KEY, {}) as Dictionary).get("on", {})


## 开战之前：静字符的那件停 5 秒，封字符的那件整场不动（连开战时的那一下也没有）
static func hold(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var on := _on(owner)
	for uid: int in on:
		match StringName(on[uid]):
			SILENCE:
				ItemHold.stop(ctx, owner, uid, QUIET_SEC * StatMath.ONE)
			SEAL:
				owner.held[uid] = FOREVER


## 开战：每贴上一张写一行
static func announce(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var on := _on(owner)
	for uid: int in on:
		ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": EFFECT, "phase": "stick", "kind": String(on[uid]), "uid": uid,
			"fp": QUIET_SEC * StatMath.ONE if StringName(on[uid]) == SILENCE else 0})


## 纸符停着这一件，别人也带不动它
static func holds(owner: CombatantRuntime, uid: int, now: int) -> bool:
	return StringName(_on(owner).get(uid, "")) in [SILENCE, SEAL] and now < int(owner.held.get(uid, 0))


## 重字符：这一下要再结算一次吗。要就用掉一次；自己到点、受触发、被调用的都算
static func doubles(rc: RuleContext) -> bool:
	if not rc.owner.breakers.has(KEY) or rc.runtime.buff != null or not rc.kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CHAIN, RuleEngine.KIND_CALL]:
		return false
	var twice: Dictionary = rc.owner.breakers[KEY]["twice"]
	var left := int(twice.get(rc.source_uid(), 0))
	if left <= 0:
		return false
	twice[rc.source_uid()] = left - 1
	return true
#endregion


#region 字
## 准备界面压在那件东西上的一个字
static func word(kind: StringName) -> String:
	return UiText.t("charm.word_" + String(kind).trim_prefix("charm_"))


static func message(e: BattleEvent, item: String) -> String:
	if String(e.payload.get("phase", "")) == "twice":
		return UiText.t("log.charm_twice") % item
	return UiText.t("log." + String(e.payload.get("kind", ""))) % item


## 悬浮窗：这张写的是什么；摆在棋盘上时再写这一场贴给谁
static func tip_lines(inst: ItemInstance, board: GridInventory) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not is_charm(inst.def):
		return out
	var says := UiText.t("tip." + String(inst.def.id))
	if board == null or not board.has_item(inst.uid):
		out.append(TipTone.state(says, true))
		out.append(UiText.t("tip.charm_how"))
		return out
	for r in plan(board):
		if r["uid"] == inst.uid:
			var who := Names.of_item(board.get_item(r["target"]))
			out.append(TipTone.state(says, true))
			out.append(TipTone.state(UiText.t("tip.charm_on") % who if int(r["from"]) == 0
				else UiText.t("tip.charm_copy") % [Names.of_item(board.get_item(r["from"])), who], true))
			return out
	var why := "tip.charm_empty"
	if target_of(board, inst) != 0:
		why = "tip.charm_no_word" if inst.def.id == BLANK and copied(charms_on(board)) == null else "tip.charm_taken"
	out.append(TipTone.state(says, false))
	out.append(TipTone.state(UiText.t(why), false))
	return out
#endregion
