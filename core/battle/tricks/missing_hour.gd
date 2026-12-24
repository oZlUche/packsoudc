## 少掉的一小时（HOUR-BOSS-03，设计稿 docs/plans/2026-12-24-third-bosses.md「少掉的一小时」）：战斗时钟一圈 [constant ROUND]，
## 每一圈里有 [constant GAP] 是少掉的，圈圈在同一段（[member value] = 从第几秒起，三种位置每局抽一种）。
##
## 那一段里双方的道具都不出手、也不会被别的事带动；正在走的冷却照走，走到了的等这一段过完马上出手。
## 身上的状态（流血、灼伤这些）、护甲消退、每秒回复照旧；飞在半路的东西照样落下。不掷随机数
class_name MissingHour
extends FoeTrick

const ID := &"missing_hour"
const BOSS := &"missing_hour"
const ROUND := 20 * StatMath.ONE
const GAP := 5 * StatMath.ONE
## 从第几秒起少掉（一圈里头 5 秒总是有的）
const STARTS: Array[int] = [5, 10, 15]
## 节点内容里记着抽到哪种（[HourglassCore]）
const KEY := "missing_from"
## 战前写头几圈的次数
const ROUNDS_SHOWN := 2

var _next := 0


static func start_of(coded: int) -> int:
	return coded if STARTS.has(coded) else STARTS[0]


func setup(_spec: CombatantSpec) -> void:
	_next = start_of(value) * StatMath.ONE


func due() -> int:
	return _next


func resolve(ctx: BattleContext, owner: CombatantRuntime) -> void:
	_next += ROUND
	for s in ctx.sides:
		var who := s as CombatantRuntime
		for uid: int in who.item_base:
			who.held[uid] = maxi(int(who.held.get(uid, 0)), ctx.now + GAP)
	var late := ctx.schedule.wait_until(ctx.now + GAP)
	note(ctx, owner.side, {"gap": GAP, "late": late})


func describe(_spec: CombatantSpec) -> String:
	var from := start_of(value)
	return UiText.t("trick.missing") % [StatMath.to_int(ROUND), from, from + StatMath.to_int(GAP), ROUNDS_SHOWN]


func line(_e: BattleEvent, _item: Callable) -> String:
	return UiText.t("trick.missing_now") % StatMath.to_int(GAP)


## 回放的钟面要的：这一场从第几秒起少掉（从头一条记录读）；没有 = -1
static func seen_in(events: Array[BattleEvent]) -> int:
	for e in events:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.payload.has("gap"):
			return StatMath.to_int(e.time)
	return -1


#region 战前每件武器写头两圈各出手几次
## 照此刻的背包真打 [constant ROUNDS_SHOWN] 圈，数出手：uid → [第一圈, 第二圈…]。
## 数次数不该先告诉人谁会倒下，所以双方都不倒；倒下以前的每一下和真打的一样
static func preview(me: CombatantSpec, foe: CombatantSpec, rng: RandomNumberGenerator) -> Dictionary:
	if me == null or foe == null or foe.trick != ID:
		return {}
	var sec := StatMath.to_float(ROUND * ROUNDS_SHOWN)
	me.undying_sec = sec * 2.0
	foe.undying_sec = sec * 2.0
	return read(BattleSim.run(me, foe, rng, sec).log, me)


static func read(events: Array[BattleEvent], me: CombatantSpec) -> Dictionary:
	var out := {}
	for it in me.items:
		if it.tags.has(&"weapon") and it.is_active() and not it.stopped:
			var none: Array[int] = []
			none.resize(ROUNDS_SHOWN)
			none.fill(0)
			out[it.source_uid] = none
	for e in events:
		@warning_ignore("integer_division")
		var round_ := maxi(0, e.time - 1) / ROUND     # 正好 20 秒那一下算第一圈
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and round_ < ROUNDS_SHOWN and out.has(e.get_int(&"uid")):
			out[e.get_int(&"uid")][round_] += 1
	return out
#endregion
