## SKILL-HUNDRED-01 技巧之神【百器成招】在战斗里的那一半：包里每件东西排成一队轮流出招，每招付固定耐力、连击 +1。
## 谁排在前、打多重由 [SkillHundredPerk] 编译时算好放进 [member rows]；这里只管节拍、付耐力、临场三式和动作细节。
##
## - 大间隔（每件）从成功出手算起，小间隔（全身）从上一次尝试算起，都不吃急速。
## - 轮到时耐力不够：只报一次失手、断一次连击，那件留在队首，够付了再出。原武器付不起时，三式和待用的动作细节一起清掉。
## - 这一下不算那件东西出手（不发 [constant BattleEvent.ITEM_FIRED]，也不挂它的编号）：附魔、武器专属的牌、连带触发都不会被它带起来。
class_name HundredArms
extends CombatEffect

## 节拍检查的步长：大小间隔都是它的整数倍
const STEP := 0.1
const CARD := &"god_skill_hundred"
const HIT := &"hundred_hit"
const MISS := &"hundred_miss"
const HOLD := &"hundred_hold"
const SPEND := &"hundred_spend"

const D_POISON := &"poison"
const D_FIRE := &"fire"
const D_WRAP := &"wrap"
const D_HEAVY := &"heavy"
const D_KNOCK := &"knock"
const D_ECHO := &"echo"
const D_LIGHT := &"light"
## 动作细节 → 附上的状态
const ELEMENT := {D_POISON: &"poison", D_FIRE: &"scorch"}
const ELEMENT_GAP := 3.0
const WRAP_CUT := 2
const KNOCK_CUT := 1
const HEAVY_BONUS := 2
const ECHO_BONUS := 2
const FORMS := 3

## 队伍：[{uid, kind, detail, raw（整数点）}]，已按出手先后排好
@export var rows: Array[Dictionary] = []
## 每件最短多久再出一次、全身两招之间隔多久（秒）
@export var each_sec: float = 4.8
@export var gap_sec: float = 0.6
@export var cost: float = 2.0
## 临场三式第三招加几点
@export var finish_bonus: int = 3
## SKILL-HUNDRED-02【重手】：行里标了 big 的那几件加几点、打完全身多停几秒
@export var big_bonus: int = 0
@export var big_rest: float = 0.0
## 【收势】：每连出几招空过一拍（0 = 没拿），空过以后原武器下一次出手增伤几成（百分数）；攒着的没用掉就不再加
@export var hold_every: int = 0
@export var hold_pct: float = 0.0


## 这一队开战时的记录
func fresh() -> Dictionary:
	return {"queue": range(rows.size()), "ready": {}, "next": StatMath.from_float(gap_sec), "forms": [], "wrap": "", "walled": false,
		"short": false, "element": {}, "run": 0, "armed": false, "spent": []}


## 此刻轮到队里第几件（[member rows] 的下标）；没有就绪的 = -1。[param usable]：func(uid) -> bool，用尽的跳过
func due(st: Dictionary, now: int, usable: Callable = Callable()) -> int:
	if now < int(st["next"]):
		return -1
	var ready: Dictionary = st["ready"]
	for i: int in st["queue"]:
		if int(ready.get(i, 0)) <= now and (not usable.is_valid() or bool(usable.call(int(rows[i]["uid"])))):
			return i
	return -1


## 第 [param i] 件出招：记队尾、冷却、三式与动作细节，返回这一招 {raw, cut（无视几点格挡）, finish}
func strike(st: Dictionary, i: int, now: int) -> Dictionary:
	var row := rows[i]
	var kind := String(row["kind"])
	var detail := StringName(String(row["detail"]))
	(st["queue"] as Array).erase(i)
	(st["queue"] as Array).append(i)
	st["ready"][i] = now + StatMath.from_float(each_sec)
	st["run"] = int(st["run"]) + 1
	var big := big_bonus > 0 and bool(row.get("big", false))
	st["next"] = now + StatMath.from_float(gap_sec + (big_rest if big else 0.0))
	var forms: Array = st["forms"]
	var at := forms.find(kind)
	if at >= 0:
		forms = forms.slice(at + 1)     # 重复：留下末尾最长的不重复那一段
	forms.append(kind)
	var finish := forms.size() >= FORMS
	st["forms"] = [] if finish else forms
	var raw := int(row["raw"]) + (finish_bonus if finish else 0) + (big_bonus if big else 0)
	var cut := WRAP_CUT if String(st["wrap"]) != "" and String(st["wrap"]) != kind else 0
	st["wrap"] = kind if detail == D_WRAP else ""
	match detail:
		D_HEAVY:
			raw += HEAVY_BONUS if finish else 0
		D_KNOCK:
			cut = maxi(cut, KNOCK_CUT)
		D_ECHO:
			raw += ECHO_BONUS if bool(st["walled"]) else 0
	st["walled"] = false
	return {"raw": raw, "cut": cut, "finish": finish}


## 收势：连出够了，下一拍空过（不管有没有东西就绪），攒下一份增伤；返回是不是空过了
func hold(st: Dictionary, now: int) -> bool:
	if hold_every <= 0 or int(st["run"]) < hold_every or now < int(st["next"]):
		return false
	st["run"] = 0
	st["armed"] = true
	st["next"] = now + StatMath.from_float(gap_sec)
	return true


## 断连：三式和待用的动作细节都不留，收势重新数（攒下的增伤还在）
static func break_forms(st: Dictionary) -> void:
	st["run"] = 0
	st["forms"] = []
	st["wrap"] = ""


## 开战前的预告：耐力够付时最先的 [param n] 招 [{uid, kind, detail, sec, raw, finish}]
func plan(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st := fresh()
	if rows.is_empty():
		return out
	var step := StatMath.from_float(STEP)
	var now := 0
	while out.size() < n:
		now += step
		if hold(st, now):
			continue
		var i := due(st, now)
		if i < 0:
			continue
		var hit := strike(st, i, now)
		out.append({"uid": int(rows[i]["uid"]), "kind": rows[i]["kind"], "detail": rows[i]["detail"], "sec": StatMath.to_float(now),
			"raw": hit["raw"], "finish": hit["finish"]})
	return out


## 耐力一直够付时每秒要几点
func drain_per_sec() -> float:
	var beat := gap_sec * (hold_every + 1) / hold_every if hold_every > 0 else gap_sec     # 收势：每几招多空一拍
	return 0.0 if rows.is_empty() else cost * minf(rows.size() / each_sec, 1.0 / beat)


func apply(ctx: RuleContext) -> void:
	var me := ctx.owner
	if me == null or me.dead or rows.is_empty():
		return
	var st := ctx.state()
	if not st.has("queue"):
		st.merge(fresh())
	if ctx.event != null:
		if ctx.event.name == BattleEvent.BEFORE_DAMAGE:
			_spend(ctx, st)
			return
		if ctx.event.name == BattleEvent.ITEM_SKIPPED and ctx.event.side == me.side and SkillMomentum.is_weapon(me, ctx.event.get_int(&"uid")):
			break_forms(st)
		return
	var foe := ctx.opponent()
	if foe == null or foe.dead:
		return
	var now := ctx.battle.now
	if hold(st, now):
		_note(ctx, HOLD, {})     # 不花耐力、不算断连
		return
	var i := due(st, now, _usable.bind(me))
	if i < 0:
		return
	var uid := int(rows[i]["uid"])
	var price := StatMath.from_float(cost)
	if not me.resources.can_afford(BattleStats.RES_STAMINA, price):
		if not bool(st["short"]):
			st["short"] = true
			st["next"] = now + StatMath.from_float(gap_sec)
			break_forms(st)
			_note(ctx, MISS, {"uid": uid})
		return
	st["short"] = false
	me.resources.change(BattleStats.RES_STAMINA, -price, BattleEvent.REASON_COST)
	var hit := strike(st, i, now)
	_note(ctx, HIT, {"uid": uid, "kind": String(rows[i]["kind"]), "finish": hit["finish"]})
	_hit(ctx, st, foe, i, hit)


## 收势攒下的增伤：给原武器下一次出手（同一把、同一刻的几下都算这一次）
func _spend(ctx: RuleContext, st: Dictionary) -> void:
	var p := ctx.damage()
	var me := ctx.owner
	if p == null or p.converting or p.pure or p.source_side != me.side or p.victim == me or not p.is_attack() or not SkillMomentum.is_weapon(me, p.source_uid):
		return
	var key := [p.source_uid, ctx.battle.now]
	if bool(st["armed"]):
		st["armed"] = false
		st["spent"] = key
		_note(ctx, SPEND, {"uid": p.source_uid})
	elif st["spent"] != key:
		return
	p.add_percent(StatMath.from_float(hold_pct / 100.0))


func _note(ctx: RuleContext, key: StringName, more: Dictionary) -> void:
	more.merge({"effect": SkillMomentum.MECHANIC, "key": String(key)})
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, more)


func _hit(ctx: RuleContext, st: Dictionary, foe: CombatantRuntime, i: int, hit: Dictionary) -> void:
	var me := ctx.owner
	var raw := StatMath.mul(StatMath.from_float(float(hit["raw"])), me.axis_factor(StatAxes.DAMAGE_DEALT))
	var crit := DealDamage.roll_crit(ctx)
	if crit and not me.crit_plain:
		raw = StatMath.mul(raw, maxi(0, ctx.item_stat(BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE))))
	raw = DamageAmp.swing(me, raw)
	var p := DamagePacket.create(DamageTypes.PHYSICAL, raw, foe, me.side, 0, DamagePacket.Route.ATTACK)
	p.crit = crit
	p.ignore_block_flat = StatMath.from_float(float(hit["cut"]))
	p.origin = "card:" + String(CARD)
	if foe.trick != null:
		foe.trick.extra_strike(ctx.battle, me.side)     # WOOD-BOSS-03
	DamageResolver.resolve(ctx.battle, p)
	st["walled"] = not p.cancelled and p.final <= 0
	var buff: StringName = ELEMENT.get(StringName(String(rows[i]["detail"])), &"")
	if buff == &"" or p.applied >= 0 or foe.dead:
		return
	var times: Dictionary = st["element"]
	if ctx.battle.now < int(times.get(String(buff), 0)):
		return
	var def := SkillMomentum._load(buff)
	if def != null:
		times[String(buff)] = ctx.battle.now + StatMath.from_float(ELEMENT_GAP)
		ApplyStatus.give(ctx, foe, def, 1)


## 用尽的不出招：限次的用法都用完了，或者已经被当弹药打出去
static func _usable(uid: int, me: CombatantRuntime) -> bool:
	if me.fired.has(uid):
		return false
	var limited := false
	for raw in me.rules:
		var rt := raw as RuleRuntime
		if rt.source_uid != uid or rt.buff != null or rt.rule == null:
			continue
		for c in rt.rule.effective_costs():
			if c is UsesCost:
				limited = true
				if int(rt.state.get(UsesCost.KEY, 0)) < maxi(1, (c as UsesCost).max_uses):
					return true
	return not limited


func describe() -> String:
	return UiText.t("fx.hundred_arms")
