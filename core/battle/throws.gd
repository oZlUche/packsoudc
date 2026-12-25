## THROW-01：战斗里扔出去、还没回来的东西。谁不在时别的差多少由 [ThrowPlan] 算好，这里只管进出和加减差额。
##
## 不在的那件：自己不出手，给邻居的不算，格子算空；自己的冷却回来以后才接着走。生命、护甲、耐力的**上限**不跟着变（和 [FeatherSnatch] 同一条）。
## 打完全部在原位：背包本来就没动过，战斗里只是当它不在。
class_name Throws
extends RefCounted

const EFFECT := "throw_out"
const OUT := "out"
const BACK := "back"
## 这一场不回来
const NEVER := -1
## 靠摆法管着别的东西的那几条（[RuleBreakers]、[Gloves]）
static var PLACED: Array = [RuleBreakers.SNAPPED, RuleBreakers.CLASPED, RuleBreakers.HOLLOW, Gloves.KEY, RuleBreakers.TURN, RuleBreakers.BORROW]

var plan: ThrowPlan = null
## uid → [几时回来（定点，[constant NEVER] = 不回来）, 哪条规则扔的, 回来时推迟对手多少（定点）]
var out := {}
## 出过手的（扔包不挑它们）
var acted := {}

var _row := {}
## 还没亮的矿灯：uid → true
var _dark := {}
var _links := {}
var _loaded := {}
## 被拿掉的格挡、庇护层：uid → 那一层
var _blocks := {}
var _aegis := {}
var _shelved := {}


#region 开战
static func attach(who: CombatantRuntime, p_plan: ThrowPlan) -> Throws:
	var t := Throws.new()
	t.plan = p_plan
	t._links = who.item_links
	t._loaded = who.item_loaded
	p_plan.weigh()
	t._row = p_plan.row([] as Array[int])
	return t


## 平时不亮的那几件：规则先登记着、停着，等旁边空出来
func add_sleepers(who: CombatantRuntime) -> void:
	for it in plan.sleepers():
		_dark[it.source_uid] = true
		who.item_base[it.source_uid] = it.stats
		who.item_tags[it.source_uid] = it.tags
		who.item_defs[it.source_uid] = it.def_id
		for r in it.rules:
			who._register(RuleRuntime.create(r, it.source_uid, null, who.side))
#endregion


#region 问
func is_out(uid: int) -> bool:
	return out.has(uid) or (_row.get("gone", []) as Array).has(uid) or (_dark.has(uid) and not (_row.get("woken", []) as Array).has(uid))


## 这条规则跟着停吗：不在的那件自己的，和它挂在邻居身上的
func holds(rt: RuleRuntime) -> bool:
	return is_out(rt.source_uid) or (rt.giver != 0 and is_out(rt.giver))


## 投石索手边下一块；没有 = 0
func ammo_of(uid: int) -> int:
	return int((_row.get("ammo", {}) as Dictionary).get(uid, 0))


## 扔包挑哪件：整场没动过的里最重的（同重取先放的）；没有 = 0
func heaviest_idle(who: CombatantRuntime, self_uid: int) -> int:
	var best := 0
	var uids := plan.weights.keys() if plan != null else []
	uids.sort()
	for uid: int in uids:
		if uid == self_uid or acted.has(uid) or is_out(uid) or uid == who.away_uid or int(plan.weights[uid]) <= 0:
			continue
		if best == 0 or int(plan.weights[uid]) > int(plan.weights[best]):
			best = uid
	return best
#endregion


#region 扔、收
## [param uid] 扔出去；[param flight] = 几秒后回来（定点，[constant NEVER] = 这一场不回来），[param delay] = 回来时推迟对手最快那把武器多少
func throw_away(ctx: RuleContext, uid: int, flight: int, delay: int = 0) -> void:
	var who := ctx.owner
	var battle := ctx.battle
	out[uid] = [battle.now + flight if flight >= 0 else NEVER, ctx.runtime, delay]
	if flight > 0:
		var rt := ctx.runtime
		var ready: Variant = rt.state.get(CooldownCadence.READY_AT) if rt.source_uid == uid else null
		battle.schedule.delay_item(who.side, uid, flight, true)
		if ready != null and rt.state[CooldownCadence.READY_AT] == ready:
			rt.state[CooldownCadence.READY_AT] = int(ready) + flight     # 正在出手的这条还没排回去
	if ctx.source_uid() != uid or ctx.kind != RuleEngine.KIND_AUTO:
		RotaryRack.gone(battle, who, uid)
	_shift(who, _wanted())
	battle.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": EFFECT, "phase": OUT, "uid": ctx.source_uid(), "target": uid, "fp": flight})


static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for side: CombatantRuntime in ctx.sides:
		if side.throws == null:
			continue
		for uid: int in side.throws.out:
			var at := int(side.throws.out[uid][0])
			if at != NEVER and (best < 0 or at < best):
				best = at
	return best


## 到点的回到原位（在「飞回来的那一下」之后、这一刻的出手之前）
static func resolve_due(ctx: BattleContext) -> void:
	for side: CombatantRuntime in ctx.sides:
		if side.throws != null:
			side.throws._land(ctx, side)


func _land(ctx: BattleContext, who: CombatantRuntime) -> void:
	var home := out.keys().filter(func(u: int) -> bool: return int(out[u][0]) != NEVER and int(out[u][0]) <= ctx.now)
	if home.is_empty():
		return
	home.sort()
	var pulled: Array = []
	for uid: int in home:
		pulled.append(out[uid])
		out.erase(uid)
	_shift(who, _wanted())
	for i in home.size():
		ctx.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": EFFECT, "phase": BACK, "uid": home[i], "target": home[i]})
		if int(pulled[i][2]) > 0:
			WeaponHabits.delay_fastest(RuleContext.create(ctx, who, pulled[i][1] as RuleRuntime), int(pulled[i][2]))
	ctx.drain()
#endregion


#region 差额
func _wanted() -> Dictionary:
	var away: Array[int] = []
	away.assign(out.keys())
	away.sort()
	return plan.row(away) if plan != null else {}


## 母鹫抓走、丢回之前先当全在，办完再把不在的拿掉（它记的是「抓走前的样子」）
static func aside(who: CombatantRuntime, change: Callable) -> void:
	if who.throws == null:
		change.call()
		return
	var out_ := who.throws.out
	who.throws.out = {}
	who.throws._shift(who, who.throws._wanted())
	change.call()
	who.throws.out = out_
	who.throws._links = who.item_links
	who.throws._loaded = who.item_loaded
	who.throws._shift(who, who.throws._wanted())


## 从现在这份差额换到 [param to]
func _shift(who: CombatantRuntime, to: Dictionary) -> void:
	var from := _row
	var gone_was := _absent(from, _out_was)
	var gone_now := _absent(to, out)
	var touched := {}
	for uid: int in (from.get("items", {}) as Dictionary).keys() + (to.get("items", {}) as Dictionary).keys() + gone_was.keys() + gone_now.keys():
		touched[uid] = who.item_base.has(uid)
	var items := who.item_base.duplicate()
	for uid: int in touched:
		if not touched[uid]:
			continue     # 不参战的杂物：没有属性可减
		var was: StatSet = who.item_base[uid]
		var set_ := was.clone()
		_add(set_, (from.get("items", {}) as Dictionary).get(uid, {}), -1)
		_add(set_, (to.get("items", {}) as Dictionary).get(uid, {}), 1)
		items[uid] = set_
		var off := gone_now.has(uid)
		_total(who, null if gone_was.has(uid) else was, null if off else set_)
		_layer(who.block_layers, _blocks, uid, was, set_, BattleStats.BLOCK, off)
		_layer(who.aegis_layers, _aegis, uid, was, set_, BattleStats.AEGIS, off)
	who.block_layers.sort_custom(FeatherSnatch._higher)
	who.aegis_layers.sort_custom(FeatherSnatch._higher)
	who.item_base = items
	who.item_links = _links.duplicate()
	who.item_links.merge(to.get("links", {}), true)
	who.item_loaded = _loaded.duplicate()
	who.item_loaded.merge(to.get("loaded", {}), true)
	_shelve(who, to.get("lost", {}))
	_row = to
	_out_was = out.duplicate()
	who.mark_dirty()


var _out_was := {}


## 这一刻不算数的：扔出去的、跟着不参战的、还没亮的
func _absent(row: Dictionary, gone: Dictionary) -> Dictionary:
	var all := gone.duplicate()
	for uid: int in row.get("gone", []):
		all[uid] = true
	for uid: int in _dark:
		if not (row.get("woken", []) as Array).has(uid):
			all[uid] = true
	return all


static func _add(set_: StatSet, diff: Dictionary, sign_: int) -> void:
	for key: StringName in diff:
		var sv := set_.ensure(key)
		sv.base += int(diff[key][0]) * sign_
		sv.flat += int(diff[key][1]) * sign_
		sv.percent += int(diff[key][2]) * sign_


## 单位级合计（耐力回复这类）：这一件从 [param was] 变成 [param now_]，null = 不在。上限不动
static func _total(who: CombatantRuntime, was: StatSet, now_: StatSet) -> void:
	var keys := {}
	for set_: StatSet in [was, now_]:
		if set_ != null:
			for key: StringName in set_.keys():
				keys[key] = true
	for key: StringName in keys:
		if not FeatherSnatch.sums(key):
			continue
		var delta := (now_.total_of(key) if now_ != null else 0) - (was.total_of(key) if was != null else 0)
		if delta != 0:
			who.base.ensure(key).base += delta


## 盾、庇护按件一层：不在就收起来，回来放回去；战斗里改过的数留着，只加减摆法带来的差额
static func _layer(layers: Array[Dictionary], kept: Dictionary, uid: int, was: StatSet, now_: StatSet, key: StringName, off: bool) -> void:
	var at := -1
	for i in layers.size():
		if int(layers[i]["uid"]) == uid:
			at = i
	var layer: Dictionary = layers[at] if at >= 0 else kept.get(uid, {})
	if layer.is_empty():
		return
	layer["value"] = maxi(0, int(layer["value"]) + now_.total_of(key) - was.total_of(key))
	if off and at >= 0:
		kept[uid] = layer
		layers.remove_at(at)
	elif not off and at < 0:
		kept.erase(uid)
		layers.append(layer)


func _shelve(who: CombatantRuntime, lost: Dictionary) -> void:
	for key: Variant in _shelved:
		if _shelved[key] is Dictionary and who.breakers.has(key):
			(who.breakers[key] as Dictionary).merge(_shelved[key])
		else:
			who.breakers[key] = _shelved[key]
	_shelved = {}
	for key: Variant in lost:
		if not who.breakers.has(key):
			continue
		if who.breakers[key] is Dictionary:
			var off := {}
			for uid: int in lost[key]:
				if (who.breakers[key] as Dictionary).has(uid):
					off[uid] = who.breakers[key][uid]
					(who.breakers[key] as Dictionary).erase(uid)
			_shelved[key] = off
		else:
			_shelved[key] = who.breakers[key]
			who.breakers.erase(key)
#endregion


## 战报里的一句；武器自己扔出去、回来不另写（出手和飞回来那一下已经写了）。[param item] 是扔的那件，[param target] 是被扔的
static func message(e: BattleEvent, item: String, target: String) -> String:
	if e.get_name(&"phase") != &"out" or e.get_int(&"uid") == e.get_int(&"target"):
		return ""
	return UiText.t("log.throw_out") % [item, target]
