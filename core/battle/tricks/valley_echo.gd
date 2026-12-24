## 喊山的人（RIDGE-BOSS-03，设计稿 docs/plans/2026-12-24-echoing-herald.md）：你每件武器打中他，过 [constant WAIT] 回声还你 [constant SHARE]%，
## 他的生命一半以后改成 [constant WAIT_LOW]。按打中的先后一件一件还，同一把武器连着打中只记后一次。
##
## 回声还来的前后 [constant NEAR] 里，你有另一把同名的武器出手，就抵掉这一下，反弹给他；一次出手抵一下，同一种武器每 [constant MEET_EVERY] 最多抵一下，同一把自己抵不了自己的。
## 刚好在到点之后才出手的那一侧这样做：到点时有同名的武器排在 [constant NEAR] 以内，先等它；等不到（被停住、付不起耐力）再落下来。
## 任意 [constant NEAR] 里最多还 [constant CROWD] 下，多的往后排。
##
## 还多少看打到他身上的量（减伤算完、格挡之前）。持续伤害、反应、宠物、不是武器的东西没有回声；反弹回去的也没有。不掷随机数
class_name ValleyEcho
extends FoeTrick

const WAIT := 3 * StatMath.ONE
const WAIT_LOW := 2 * StatMath.ONE
const SHARE := 40
@warning_ignore("integer_division")
const NEAR := StatMath.ONE / 2
const CROWD := 3
## 同一种武器抵过一下，隔这么久才抵得了下一下（出手快的两把不至于全抵掉）
const MEET_EVERY := 3 * StatMath.ONE
const PET := &"pet"
## 伤害出处（字在 `meter.fx.valley_echo`）
const ORIGIN := "fx:valley_echo"

## 还没还的，按先后：{uid, amount, type, hit, due, until}。`due` = 该还来的时刻，`until` = 等同名武器等到什么时候（没在等就等于 `due`）
var waiting: Array[Dictionary] = []
## 最近还过的几下是什么时刻
var _landed: Array[int] = []
## 哪种武器上一次是什么时刻抵的
var _met: Dictionary = {}


func struck(ctx: BattleContext, packet: DamagePacket, amount: int) -> int:
	var foe := ctx.sides[packet.source_side] as CombatantRuntime
	var tags := foe.tags_of(packet.source_uid)
	if packet.source_uid == 0 or not tags.has(&"weapon") or tags.has(PET):
		return amount
	var last: Dictionary = waiting.back() if not waiting.is_empty() else {}
	if not last.is_empty() and int(last["uid"]) == packet.source_uid:
		if int(last["hit"]) == ctx.now:     # 同一次出手拆成的几包（其中几点真实伤害、附魔）算一下
			last["amount"] = int(last["amount"]) + amount
			return amount
		waiting.pop_back()
	var me := ctx.sides[side] as CombatantRuntime
	var hp := me.resources
	var wait := WAIT_LOW if hp.current(BattleStats.RES_HP) * 2 <= hp.maximum(BattleStats.RES_HP) else WAIT
	var due_at := ctx.now + wait
	if not waiting.is_empty():
		due_at = maxi(due_at, int(waiting.back()["due"]))     # 等得短了也不插队
	waiting.append({"uid": packet.source_uid, "amount": amount, "type": DamageTypes.PHYSICAL if packet.pure or packet.def().pure else packet.type,
		"hit": ctx.now, "due": due_at, "until": due_at})
	return amount


func item_fired(ctx: BattleContext, fired_side: int, uid: int, weapon: bool) -> void:
	if fired_side == side or not weapon or waiting.is_empty():
		return
	var foe := ctx.sides[fired_side] as CombatantRuntime
	var kind := foe.def_id_of(uid)
	if not _can_meet(kind, ctx.now):
		return
	for row in waiting:
		if int(row["uid"]) != uid and absi(int(row["due"]) - ctx.now) <= NEAR and foe.def_id_of(int(row["uid"])) == kind:
			waiting.erase(row)
			_met[kind] = ctx.now
			row["by"] = uid
			_cancelled.append(row)
			return


## 刚抵掉、还没弹回去的：出手那一下结算完再弹，不插在它中间
var _cancelled: Array[Dictionary] = []


func _can_meet(kind: StringName, now: int) -> bool:
	return not _met.has(kind) or now - int(_met[kind]) >= MEET_EVERY


func due() -> int:
	if not _cancelled.is_empty():
		return 0
	var best := -1
	for row in waiting:
		if best < 0 or int(row["until"]) < best:
			best = int(row["until"])
	return best


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var foe := ctx.opponent_of(owner)
	while not _cancelled.is_empty() and owner.is_alive():
		var back: Dictionary = _cancelled.pop_front()
		note(ctx, foe.side, {"phase": "met", "weapon": back["uid"], "by": back["by"], "hit": back["hit"]})
		DamageResolver.deal(ctx, owner, _share(back), back["type"], foe.side, 0, DamagePacket.Route.EFFECT, ORIGIN)
		ctx.drain()
	while owner.is_alive() and foe.is_alive():
		var row := _ready(ctx.now)
		if row.is_empty():
			return
		if int(row["until"]) == int(row["due"]):
			if _landed.size() >= CROWD and ctx.now - _landed[0] < NEAR:
				_put_off(_landed[0] + NEAR)
				continue
			if _about_to_fire(foe, row):
				row["until"] = int(row["due"]) + NEAR + 1
				continue
		waiting.erase(row)
		_landed.append(ctx.now)
		if _landed.size() > CROWD:
			_landed.pop_front()
		note(ctx, foe.side, {"phase": "back", "weapon": row["uid"], "hit": row["hit"]})
		DamageResolver.deal(ctx, foe, _share(row), row["type"], side, 0, DamagePacket.Route.ATTACK, ORIGIN)
		ctx.drain()


func _ready(now: int) -> Dictionary:
	for row in waiting:
		if int(row["until"]) <= now:
			return row
	return {}


## 这半秒还满了：没还的都不早于 [param at]
func _put_off(at: int) -> void:
	for row in waiting:
		if int(row["until"]) == int(row["due"]) and int(row["due"]) < at:
			row["due"] = at
			row["until"] = at


## 有没有同名的武器排在接下来的 [constant NEAR] 里出手（正好这一刻的也算：回声先于出手结算）
func _about_to_fire(foe: CombatantRuntime, row: Dictionary) -> bool:
	var kind := foe.def_id_of(int(row["uid"]))
	if not _can_meet(kind, int(row["due"]) + NEAR):
		return false
	for rt: RuleRuntime in foe.rules:
		if rt.buff == null and rt.source_uid != 0 and rt.source_uid != int(row["uid"]) and rt.state.has(CooldownCadence.READY_AT) and foe.def_id_of(rt.source_uid) == kind \
				and rt.rule.trigger is OnSchedule and not foe.stopped_uids.has(rt.source_uid) \
				and maxi(int(rt.state[CooldownCadence.READY_AT]), int(foe.held.get(rt.source_uid, 0))) <= int(row["due"]) + NEAR:
			return true
	return false


static func _share(row: Dictionary) -> int:
	return StatMath.mul(int(row["amount"]), StatMath.from_percent(SHARE))


func describe(_spec: CombatantSpec) -> String:
	return UiText.t("trick.valley") % [StatMath.to_int(WAIT), SHARE, StatMath.to_int(MEET_EVERY), StatMath.to_int(WAIT_LOW)]


func line(e: BattleEvent, item: Callable) -> String:
	return UiText.t("trick.valley_met" if e.get_name(&"phase") == &"met" else "trick.valley_back") % String(item.call(e.get_int(&"weapon")))


#region 战前那条线
const LINE_SEC := 10.0


## 照此刻的背包真打 [constant LINE_SEC] 秒，把出手和回声的时刻抄下来：
## `{fires: [{uid, at}], echoes: [{uid, hit, at, met}]}`，时刻是秒，`met` = 被抵掉了
static func preview(me: CombatantSpec, foe: CombatantSpec, rng: RandomNumberGenerator) -> Dictionary:
	if me == null or foe == null or foe.trick != &"valley_echo":
		return {}
	return read(BattleSim.run(me, foe, rng, LINE_SEC).log, me)


static func read(events: Array[BattleEvent], me: CombatantSpec) -> Dictionary:
	var fires: Array[Dictionary] = []
	var echoes: Array[Dictionary] = []
	for e in events:
		if e.time > StatMath.from_float(LINE_SEC):
			break
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			var it := me.item_of(e.get_int(&"uid"))
			if it != null and it.tags.has(&"weapon") and not it.tags.has(PET):
				fires.append({"uid": it.source_uid, "at": StatMath.to_float(e.time)})
		elif e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"trick") == &"valley_echo":
			echoes.append({"uid": e.get_int(&"weapon"), "hit": StatMath.to_float(e.get_int(&"hit")), "at": StatMath.to_float(e.time), "met": e.get_name(&"phase") == &"met"})
	return {"fires": fires, "echoes": echoes}
#endregion
