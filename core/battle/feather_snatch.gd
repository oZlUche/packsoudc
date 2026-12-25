## 雷羽母鹫的俯冲（RIDGE-BOSS-02，设计稿 docs/plans/2026-12-23-elites-and-matriarch.md「山径第二首领」）。
##
## 第 [constant FIRST] 起每 [constant EVERY] 一次，抓走对手背包里最轻的那件，[constant AWAY] 后丢回原位。同样轻的先取最靠上、再取最靠左。
## 抓走期间那件停用：自己不出手，给别人的邻接（数值、挂过去的规则、供给）也不算；它自己的冷却停着走，回来接着转。套装照算。
## 生命、护甲、耐力的**上限**不跟着变 —— 开战时已经灌满的池子，不因为一件东西离开几秒就漏掉一截。
##
## 抓谁由摆放定死、不掷随机数。「没有那件时别的东西是多少」在开战前编译好（[method plan]），战斗里只加减差额，不回头读背包。
class_name FeatherSnatch
extends RefCounted

const EFFECT := &"feather_snatch"
## 会俯冲的敌人（[EnemyKit]）
const BOSS := &"storm_matriarch"
const FIRST := 3 * StatMath.ONE
const EVERY := 6 * StatMath.ONE
const AWAY := 4 * StatMath.ONE

## 下一次俯冲的时刻
var due := FIRST
## 手里那件（uid；0 = 空着）和丢回去的时刻
var carried := 0
var back_at := 0
## 抓走前的样子（丢回去时还原）
var _before := {}


#region 开战前
## 会抓走 [param board] 上的哪一件（没有 = null）。包和搬货器具、换下来的、展示柜里的不算；不参战的杂物照抓，所以能拿来替别的挡一爪
static func target_of(board: GridInventory) -> ItemInstance:
	var best: ItemInstance = null
	var weight := 0
	var at := Vector2i.ZERO
	for raw in (board.items() if board != null else []):
		var item := raw as ItemInstance
		if item.def == null or board.acts_as_bag(item.def) or not item.def.haul.is_empty() or item.is_benched() or Showcase.shown(board, item):
			continue
		var w := ItemWeight.of_in(item, board)
		var top := _top_left(item)
		if best == null or w < weight or (w == weight and (top.y < at.y or (top.y == at.y and top.x < at.x))):
			best = item
			weight = w
			at = top
	return best


static func _top_left(item: ItemInstance) -> Vector2i:
	var out := Vector2i(1 << 20, 1 << 20)
	for c in item.cells():
		var p := item.origin + c
		if p.y < out.y or (p.y == out.y and p.x < out.x):
			out = p
	return out


## 抓走那件之后别的东西差多少。[param compile] = 收一个 uid、邻接当那件不在（0 = 都在）来编译 [param board] 的函数；没得抓 = 空。
## `{uid, items: {uid: {属性: [基础差, 加算差, 乘算差]}}, links: {uid: [...]}, loaded: {uid: [...]}}`，全是普通值，战斗包直接存
static func plan(board: GridInventory, compile: Callable) -> Dictionary:
	var target := target_of(board)
	if target == null:
		return {}
	var whole := compile.call(0) as CombatantSpec
	var rest := compile.call(target.uid) as CombatantSpec
	var out := {"uid": target.uid, "items": {}, "links": {}, "loaded": {}}
	for it in whole.items:
		var left := rest.item_of(it.source_uid)
		if left == null or it.source_uid == target.uid:
			continue
		var diff := _diff(it.stats, left.stats)
		if not diff.is_empty():
			out["items"][it.source_uid] = diff
		if left.linked_uids != it.linked_uids:
			out["links"][it.source_uid] = left.linked_uids.duplicate()
		if left.loaded != it.loaded:
			out["loaded"][it.source_uid] = left.loaded.duplicate(true)
	return out


static func _diff(from: StatSet, to: StatSet) -> Dictionary:
	var out := {}
	var keys := {}
	for key in from.keys() + to.keys():
		keys[key] = true
	for key: StringName in keys:
		var a := from.ensure(key) if from.has(key) else StatValue.new(BattleStats.default_base(key))
		var b := to.ensure(key) if to.has(key) else StatValue.new(BattleStats.default_base(key))
		if a.base != b.base or a.flat != b.flat or a.percent != b.percent:
			out[key] = [b.base - a.base, b.flat - a.flat, b.percent - a.percent]
	return out
#endregion


#region 战斗里
## 下一个会发生事的时刻（先丢回、再俯冲）；两边都不会俯冲 = -1
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side in ctx.sides:
		var s := (side as CombatantRuntime).snatcher
		if s != null and (best < 0 or s._next() < best):
			best = s._next()
	return best


func _next() -> int:
	return back_at if back_at > 0 else due


static func resolve_due(ctx: BattleContext) -> void:
	for side in ctx.sides:
		var boss := side as CombatantRuntime
		var s := boss.snatcher
		if s == null or s._next() > ctx.now:
			continue
		var victim := ctx.opponent_of(boss)
		if s.back_at > 0:
			s._give_back(ctx, victim)
		else:
			s._grab(ctx, victim)
		ctx.drain()


func _grab(ctx: BattleContext, victim: CombatantRuntime) -> void:
	due += EVERY
	carried = int(victim.snatch_plan.get("uid", 0))
	if victim.throws != null and victim.throws.is_out(carried):
		carried = 0     # THROW-01：正飞着，抓了个空
	back_at = ctx.now + AWAY
	if carried != 0:
		victim.away_uid = carried
		victim.away_until = back_at
		ctx.schedule.delay_item(victim.side, carried, AWAY, true)
		RotaryRack.gone(ctx, victim, carried)
		Throws.aside(victim, _take_out.bind(victim))
	ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {"effect": String(EFFECT), "phase": "grab", "target": carried})


func _give_back(ctx: BattleContext, victim: CombatantRuntime) -> void:
	back_at = 0
	if carried == 0:
		return
	Throws.aside(victim, _put_back.bind(victim))
	victim.away_uid = 0
	ctx.emit(BattleEvent.EFFECT_RESOLVED, victim.side, {"effect": String(EFFECT), "phase": "back", "target": carried})
	carried = 0


func _take_out(v: CombatantRuntime) -> void:
	_before = {"items": v.item_base, "links": v.item_links, "loaded": v.item_loaded, "blocks": v.block_layers.duplicate(true),
		"aegis": v.aegis_layers.duplicate(true), "base": {}}
	var plan_: Dictionary = v.snatch_plan
	var items := v.item_base.duplicate()
	for uid: int in plan_["items"]:
		if not items.has(uid):
			continue
		var set_: StatSet = (items[uid] as StatSet).clone()
		for key: StringName in plan_["items"][uid]:
			var d: Array = plan_["items"][uid][key]
			var sv := set_.ensure(key)
			sv.base += int(d[0])
			sv.flat += int(d[1])
			sv.percent += int(d[2])
		items[uid] = set_
	# 单位级合计：抓走那件自己的一份，加上邻居变了的差额；上限不动
	for uid: int in v.item_base:
		var was: StatSet = v.item_base[uid]
		var now_: StatSet = null if uid == carried else items[uid]
		if now_ == was:
			continue
		for key: StringName in was.keys():
			if not sums(key):
				continue
			var delta := (now_.total_of(key) if now_ != null else 0) - was.total_of(key)
			if delta != 0:
				_before["base"][key] = int(_before["base"].get(key, 0)) + delta
	for key: StringName in _before["base"]:
		v.base.ensure(key).base += int(_before["base"][key])
	v.item_base = items
	v.item_links = v.item_links.duplicate()
	v.item_links.merge(plan_["links"], true)
	v.item_loaded = v.item_loaded.duplicate()
	v.item_loaded.merge(plan_["loaded"], true)
	_relayer(v.block_layers, items, BattleStats.BLOCK)
	_relayer(v.aegis_layers, items, BattleStats.AEGIS)
	v.mark_dirty()


## 盾、庇护按件一层：抓走那件的一层拿掉，邻居的按新数重写。不是道具给的（uid ≤ 0）不碰
func _relayer(layers: Array[Dictionary], items: Dictionary, key: StringName) -> void:
	for i in range(layers.size() - 1, -1, -1):
		var uid := int(layers[i]["uid"])
		if uid <= 0:
			continue
		var value := (items[uid] as StatSet).total_of(key) if uid != carried and items.has(uid) else 0
		if value > 0:
			layers[i]["value"] = value
		else:
			layers.remove_at(i)
	layers.sort_custom(_higher)


## 逐件加进单位级合计、又跟着东西来去的属性：格挡和庇护按层算，上限不动，乘法单位元的不相加
static func sums(key: StringName) -> bool:
	return key != BattleStats.BLOCK and key != BattleStats.BLOCK_RANGED and key != BattleStats.AEGIS and not String(key).begins_with(BattleStats.MAX_PREFIX) \
		and BattleStats.default_base(key) == 0 and not BattleStats.ITEM_ONLY.has(key)


static func _higher(a: Dictionary, b: Dictionary) -> bool:
	return int(a["value"]) > int(b["value"]) or (int(a["value"]) == int(b["value"]) and int(a["uid"]) < int(b["uid"]))


func _put_back(v: CombatantRuntime) -> void:
	v.item_base = _before["items"]
	v.item_links = _before["links"]
	v.item_loaded = _before["loaded"]
	for key: StringName in _before["base"]:
		v.base.ensure(key).base -= int(_before["base"][key])
	_restore(v.block_layers, _before["blocks"])
	_restore(v.aegis_layers, _before["aegis"])
	_before = {}
	v.mark_dirty()


## 道具的层照抓走前的，期间别的来源改过的层留着
static func _restore(layers: Array[Dictionary], before: Array) -> void:
	var kept := layers.filter(func(l: Dictionary) -> bool: return int(l["uid"]) <= 0)
	layers.assign(kept + before.filter(func(l: Dictionary) -> bool: return int(l["uid"]) > 0))
	layers.sort_custom(_higher)
#endregion


static func message(e: BattleEvent, item: String) -> String:
	if e.get_int(&"target") == 0:
		return UiText.t("snatch.miss")
	return UiText.t("snatch.grab") % item if e.get_name(&"phase") == &"grab" else UiText.t("snatch.back") % item


## 战前敌情那一行（不会俯冲 = 空）；写得出第一次抓哪件就写上
static func intel(spec: CombatantSpec) -> String:
	if spec == null or not spec.snatcher:
		return ""
	var line := UiText.t("snatch.intel") % [StatMath.to_int(FIRST), StatMath.to_int(EVERY), StatMath.to_int(AWAY)]
	return line + (UiText.t("snatch.aim") % spec.snatch_aim if spec.snatch_aim != "" else "")
