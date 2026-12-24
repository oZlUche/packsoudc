## 编目的人（RUINS-BOSS-03，设计稿 docs/plans/2026-12-24-third-bosses.md「编目的人」）：每 [constant EVERY] 登记对手背包里的一类东西，
## 按件数从多到少（一样多照 [constant KINDS] 的先后）。登记过的那一类效果 −[constant CUT]%，直到打完；
## 第 [constant ROUNDS] 次登记完他合上册子，伤害 +[constant RAGE]%，不再登记。背包里不够三类，那几次就空着，合上的时刻不变。
##
## 「效果」是：打出去的伤害、格挡、庇护、治疗、每秒回复、场上得到的护甲和格挡，和给别的东西的加成。
## 生命、护甲、耐力的上限不变（开战时已经灌满），施加的层数不变，真实伤害照旧不受影响。
##
## 哪件归哪类只看摆放（[method kinds_of]），战前标的和开战用的是同一份；给别人的加成差多少在开战前编译好（[method plan]）
class_name BagCatalog
extends FoeTrick

const ID := &"bag_catalog"
const EVERY := 5 * StatMath.ONE
const ROUNDS := 3
const CUT := 30
const RAGE := 40
const AMP := &"bag_catalog"

const WEAPON := &"weapon"
const GUARD := &"guard"
const TRINKET := &"trinket"
const PET := &"pet"
const OTHER := &"other"
const KINDS: Array[StringName] = [WEAPON, GUARD, TRINKET, PET, OTHER]
## 空白铭牌：它自己和它正上方挨着的那件哪一类都不算
const BLANK := &"blank_tag"

var _done := 0
var _plan := {}


#region 分类
## 这一件算哪类，不看摆在哪
static func kind_of(def: ItemDef) -> StringName:
	if def.has_tag(PET):
		return PET
	if def.has_tag(WEAPON):
		return WEAPON
	if def.has_tag(BattleStats.SHIELD_TAG) or def.has_tag(&"armor"):
		return GUARD
	return TRINKET if def.has_tag(TRINKET) else OTHER


## [param board] 上每一类有哪几件：类 → [uid…]。包、搬货器具、换下来的、展示柜里的不算
static func kinds_of(board: GridInventory) -> Dictionary:
	var out := {}
	if board == null:
		return out
	var unnamed := {}
	for raw in board.items():
		var tag := raw as ItemInstance
		if tag.def != null and tag.def.id == BLANK and not tag.is_benched():
			unnamed[tag.uid] = true
			for c in tag.cells():
				var over := tag.origin + c + Vector2i.UP
				if board.in_bounds(over) and board.cell_uid(over) != GridInventory.EMPTY_UID:
					unnamed[board.cell_uid(over)] = true
	for raw in board.items():
		var item := raw as ItemInstance
		if item.def == null or unnamed.has(item.uid) or board.acts_as_bag(item.def) or not item.def.haul.is_empty() \
				or item.is_benched() or Showcase.shown(board, item):
			continue
		(out.get_or_add(kind_of(item.def), []) as Array).append(item.uid)
	return out


## 会登记的几类，按先后：[[类, [uid…]], …]，最多 [constant ROUNDS] 类
static func order(board: GridInventory) -> Array[Array]:
	var kinds := kinds_of(board)
	var out: Array[Array] = []
	for kind in KINDS:
		if kinds.has(kind):
			out.append([kind, kinds[kind]])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var more := (a[1] as Array).size() - (b[1] as Array).size()
		return more > 0 or (more == 0 and KINDS.find(a[0]) < KINDS.find(b[0])))
	return out.slice(0, ROUNDS)


## 写进 [param foe]：[member uids] 是会被登记的每一件，[member CombatantSpec.trick_rows] 是它第几个被登记，
## [member value] 是几类的先后（十进制一位一类，1 起数 [constant KINDS]：132 = 武器、饰物、盾甲）
static func mark(foe: CombatantSpec, board: GridInventory) -> void:
	foe.trick_uids.clear()
	foe.trick_rows.clear()
	foe.trick_value = 0
	var listed := order(board)
	for i in listed.size():
		foe.trick_value = foe.trick_value * 10 + KINDS.find(listed[i][0]) + 1
		for uid: int in listed[i][1]:
			foe.trick_uids.append(uid)
			foe.trick_rows.append(i + 1)


static func listed_kinds(coded: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for digit in (str(coded) if coded > 0 else ""):
		out.append(KINDS[int(digit) - 1])
	return out


static func kind_name(kind: StringName) -> String:
	return UiText.t("catalog." + String(kind))
#endregion


#region 开战前
## 每一次登记之后，别的东西少得多少加成：`[{uid: {属性: [基础, 加算, 乘算]}}, …]`，和 [method order] 一一对应，全是普通值。
## [param compile] = 收一个 uid、邻接当那件不在（0 = 都在）来编译 [param board] 的函数
static func plan(board: GridInventory, compile: Callable) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var whole: CombatantSpec = null
	for row in order(board):
		var lost := {}
		for uid: int in row[1]:
			var def := board.get_item(uid).def
			if def.adjacency == null and def.weapon_auras.is_empty():
				continue
			if whole == null:
				whole = compile.call(0) as CombatantSpec
			if whole.item_of(uid) == null:
				continue
			if def.adjacency != null:
				var rest := compile.call(uid) as CombatantSpec
				for it in whole.items:
					var left := rest.item_of(it.source_uid)
					if left != null and it.source_uid != uid:
						_take(lost, it.source_uid, FeatherSnatch._diff(it.stats, left.stats))
			for aura in def.weapon_auras:
				var times := aura.times(board, uid) if aura != null and aura.who != WeaponAura.SELF else 0
				for it in whole.items if times > 0 else []:
					if aura.fits(it, uid, board):
						for m in aura.mods:
							var full := StatMath.from_float(m.amount / 100.0 if m.is_mult() else m.amount) * times
							_take(lost, it.source_uid, {m.stat: [0, 0, -full] if m.is_mult() else [0, -full, 0]})
		out.append(lost)
	return out


static func _take(lost: Dictionary, uid: int, diff: Dictionary) -> void:
	for key: StringName in diff:
		var one: Dictionary = lost.get_or_add(uid, {})
		var sum: Array = one.get_or_add(key, [0, 0, 0])
		for i in 3:
			@warning_ignore("integer_division")
			sum[i] += int(diff[key][i]) * CUT / 100
#endregion


#region 战斗里
func setup(spec: CombatantSpec) -> void:
	for i in uids.size():
		(_plan.get_or_add(spec.trick_rows[i], []) as Array).append(uids[i])


func due() -> int:
	return EVERY * (_done + 1) if _done < ROUNDS else -1


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_done += 1
	var foe := ctx.opponent_of(owner)
	var listed: Array = _plan.get(_done, [])
	if not listed.is_empty():
		Throws.aside(foe, _enter.bind(foe, listed))     # THROW-01
		note(ctx, foe.side, {"listed": listed.duplicate(), "kind": String(listed_kinds(value)[_done - 1]), "round": _done})
	if _done == ROUNDS:
		owner.amps.append(DamageAmp.make(AMP, RAGE))
		note(ctx, side, {"closed": true})


## 登记：这几件从此效果少三成
func _enter(v: CombatantRuntime, listed: Array) -> void:
	var percents := {}
	for uid: int in listed:
		percents[uid] = -CUT
		v.dulled[uid] = CUT
	v.amps.append(DamageAmp.for_items(AMP, percents))
	var others: Dictionary = v.catalog_plan[_done - 1] if v.catalog_plan.size() >= _done else {}
	var items := v.item_base.duplicate()
	for uid: int in others:
		if not items.has(uid):
			continue
		var set_: StatSet = (items[uid] as StatSet).clone()
		for key: StringName in others[uid]:
			var d: Array = others[uid][key]
			var sv := set_.ensure(key)
			sv.base += int(d[0])
			sv.flat += int(d[1])
			sv.percent += int(d[2])
		items[uid] = set_
	for uid: int in listed:     # 自己给角色的每秒回复
		if not items.has(uid):
			continue
		var own: StatSet = (items[uid] as StatSet).clone()
		for key: StringName in own.keys():
			if String(key).begins_with(BattleStats.REGEN_PREFIX):
				own.ensure(key).cut(100 - CUT, 100)
		items[uid] = own
	for uid: int in items:     # 单位级合计里只有每秒回复是战斗中还在读的；上限不动
		var was: StatSet = v.item_base[uid]
		var now_: StatSet = items[uid]
		if was == now_:
			continue
		for key: StringName in was.keys():
			if String(key).begins_with(BattleStats.REGEN_PREFIX) and now_.total_of(key) != was.total_of(key):
				v.base.ensure(key).base += now_.total_of(key) - was.total_of(key)
		_shift(v.block_layers, uid, now_.total_of(BattleStats.BLOCK) - was.total_of(BattleStats.BLOCK))
		_shift(v.aegis_layers, uid, now_.total_of(BattleStats.AEGIS) - was.total_of(BattleStats.AEGIS))
	for layers: Array[Dictionary] in [v.block_layers, v.aegis_layers]:
		for l in layers:
			if listed.has(int(l["uid"])):
				l["value"] = v.dull(int(l["uid"]), int(l["value"]))
				if l.has("ranged"):
					l["ranged"] = v.dull(int(l["uid"]), int(l["ranged"]))
	v.item_base = items
	v.block_layers.sort_custom(FeatherSnatch._higher)
	v.mark_dirty()


## 邻居给的格挡、庇护少了几点
static func _shift(layers: Array[Dictionary], uid: int, by: int) -> void:
	for l in layers:
		if by != 0 and int(l["uid"]) == uid:
			l["value"] = maxi(0, int(l["value"]) + by)
#endregion


func describe(spec: CombatantSpec) -> String:
	var names: Array[String] = []
	for k in listed_kinds(spec.trick_value):
		names.append(kind_name(k))
	return UiText.t("trick.catalog") % [StatMath.to_int(EVERY), CUT, ROUNDS, RAGE] \
		+ (UiText.t("trick.catalog_now") % UiText.t("strip.list_sep").join(PackedStringArray(names)) if not names.is_empty() else "")


func line(e: BattleEvent, _item: Callable) -> String:
	if bool(e.payload.get("closed", false)):
		return UiText.t("trick.catalog_shut") % RAGE
	return UiText.t("trick.catalog_in") % [kind_name(e.get_name(&"kind")), CUT]
