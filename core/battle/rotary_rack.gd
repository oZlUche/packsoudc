## 轮转架（[member ItemDef.pack] 的 `rack`，设计稿 docs/plans/2026-12-25-weather-stagger-handle.md）：架上的武器从左到右轮流出手。
##
## 算在这只包里的（伸出去的看 [BagStrap]：压着哪只包的格子最多就算哪只）、自己按间隔出手的武器都上架；按棋盘上最左边那一格排先后，一样左看谁靠上。带动别件的、被带动的不上架。
## 一件打完才轮到下一件：轮到的那件等「自己的间隔 ÷ 架上几件」就出手。耐力不够就原地等到够，不跳过；
## 缺的是别的（条件、次数），或者要的耐力比上限还多，照常算轮过一次。
## 接着别的武器出手的那一下，伤害 +[constant FOLLOW_PCT]%。
##
## 时间轮里只有轮到的那件。别的件的就绪时刻（[constant CooldownCadence.READY_AT]）是估的，只给回放画冷却用。
## 没轮到的件冷却不在走，所以「推前」「推迟」碰不到它；被停住的件轮到时等到放开那一刻。
class_name RotaryRack
extends RefCounted

const FOLLOW_PCT := 15
const AMP := &"rotary_rack"
## 缺耐力时最多隔多久再看一眼（耐力可能被别的东西补上）
@warning_ignore("integer_division")
const LOOK := StatMath.ONE / 4
## 规则状态里：这件自己的一整个间隔、上一次写进就绪时刻的估计值
const FULL := &"rack_full"
const SHOWN := &"rack_shown"
## 第一次出手另外要晚多少（[member CompiledItem.late]）：不跟着间隔一起除，用过就没了
const LATE := &"rack_late"

## 架上的，先后就是出手顺序
var uids: Array[int] = []
## 轮到第几件；上一下是谁打的（0 = 还没人打过）
var at := 0
var last := 0
var _rules: Dictionary[int, RuleRuntime] = {}


#region 摆法与编译
## 这只架子上的武器，按出手先后。[param acts] 判断一件武器能不能上架
static func order_of(board: GridInventory, bag: ItemInstance, acts: Callable) -> Array[int]:
	var rows: Array[Array] = []
	for uid in board.contents_of(bag.uid):
		var it := board.get_item(uid)
		if it == null or it.def == null or it.is_benched() or not it.def.has_tag(&"weapon") or not bool(acts.call(it)):
			continue
		var first := first_cell(it)
		rows.append([first.x, first.y, uid])
	rows.sort()
	var out: Array[int] = []
	for row in rows:
		out.append(int(row[2]))
	return out


## 最左边那一格；一样左取靠上的（棋盘坐标，架子自己转了也照棋盘看）
static func first_cell(it: ItemInstance) -> Vector2i:
	var first := Vector2i(1 << 20, 1 << 20)
	for c in it.cells():
		if c.x < first.x or (c.x == first.x and c.y < first.y):
			first = c
	return it.origin + first


## 悬浮窗、棋盘标记用：只看定义
static func self_acting(it: ItemInstance) -> bool:
	var p := BattleCompiler.profile_of(it.def, false)
	return p != null and p.rules.any(_timed) and not p.rules.any(_drives)


static func _timed(r: AbilityRule) -> bool:
	return r != null and r.trigger is OnSchedule and r.cadence is CooldownCadence


static func _drives(r: AbilityRule) -> bool:
	return r != null and r.effects.any(func(e: Variant) -> bool: return e is CallItem)


static func compile_into(spec: CombatantSpec, board: GridInventory) -> void:
	var clasped: Dictionary = spec.breakers.get(RuleBreakers.CLASPED, {})     # 迟到扣另有自己的节拍
	for bag in PackRules.bags(board, PackRules.RACK):
		var on := order_of(board, bag, func(it: ItemInstance) -> bool:
			var part := spec.item_of(it.uid)
			return part != null and not part.stopped and part.calls == 0 and not clasped.has(it.uid) \
				and part.rules.any(_timed) and not part.rules.any(_drives))
		if not on.is_empty():
			spec.racks.append(on)


## 架上有同名的，名字前写上它第几个出手（和棋盘角上的数字一样）：不然战报里两把匕首分不清是谁打的
static func number_twins(spec: CombatantSpec, names: Dictionary) -> void:
	for on: Array in spec.racks:
		var plain := on.map(func(uid: int) -> String: return String(names.get(uid, "")))
		for i in on.size():
			if plain[i] != "" and plain.count(plain[i]) > 1:
				names[on[i]] = UiText.t("battle.rack_twin").format({"n": i + 1, "name": plain[i]})


## 估算：架上这件每秒出手的次数，是它自己出手时的几倍
static func pace(spec: CombatantSpec, uid: int, hz_of: Callable) -> float:
	for on: Array in spec.racks:
		if not on.has(uid):
			continue
		var round_sec := 0.0
		for u: int in on:
			var hz := float(hz_of.call(spec.item_of(u)))
			if hz <= 0.0:
				return 1.0
			round_sec += 1.0 / hz / on.size()
		return 1.0 / round_sec / float(hz_of.call(spec.item_of(uid)))
	return 1.0


## 估算：这件每一下因为接着别的武器多打几倍
static func follow_mult(spec: CombatantSpec, uid: int) -> float:
	return 1.0 + FOLLOW_PCT / 100.0 if spec.racks.any(func(on: Array) -> bool: return on.size() > 1 and on.has(uid)) else 1.0
#endregion


#region 战斗
static func open(rows: Array[Array]) -> Array[RotaryRack]:
	var out: Array[RotaryRack] = []
	for on in rows:
		var rack := RotaryRack.new()
		rack.uids.assign(on)
		out.append(rack)
	return out


## 这条规则归哪只架子管；不归 = null。一件武器只有头一条按间隔出手的规则跟着架子走
static func of(owner: CombatantRuntime, rt: RuleRuntime) -> RotaryRack:
	if owner.racks.is_empty() or rt.buff != null or rt.source_uid == 0 or not _timed(rt.rule):
		return null
	for rack in owner.racks:
		if rack.uids.has(rt.source_uid):
			return rack if rack._rule(owner, rt.source_uid) == rt else null
	return null


func _rule(owner: CombatantRuntime, uid: int) -> RuleRuntime:
	if not _rules.has(uid):
		for rt in owner.rules:
			if rt.source_uid == uid and rt.buff == null and _timed(rt.rule):
				_rules[uid] = rt
				break
	return _rules.get(uid)


## 开战：每件先算好自己的第一个间隔，只把第一件排进时间轮
static func prime(ctx: BattleContext, owner: CombatantRuntime) -> void:
	for rack in owner.racks:
		for uid in rack.uids:
			var rt := rack._rule(owner, uid)
			rt.state[LATE] = int(owner.item_late.get(uid, 0))
			rt.state[FULL] = maxi(CooldownCadence.MIN_PERIOD, rt.rule.cadence.next_time(RuleContext.create(ctx, owner, rt), ctx.now) - ctx.now - int(rt.state[LATE]))
		var due := ctx.now
		for uid in rack.uids:
			due += rack._share(owner, uid) + int(rack._rule(owner, uid).state[LATE])
			_show(rack._rule(owner, uid), due)
		rack._start(ctx, owner, 0)


## 轮到的这一下先别打：没轮到它（别处硬塞进时间轮的），或者耐力还不够。返回 true = 这一下不打
func waits(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext) -> bool:
	if uids[at] != rt.source_uid:
		return true
	if _away(owner, rt):
		_start(ctx, owner, at)
		return true
	var gap := _short_of(owner, rt, rc)
	if gap <= 0:
		return false
	var rate := owner.stat(BattleStats.REGEN_STAMINA)
	var wait := LOOK if rate <= 0 else clampi(ceili(float(gap) * StatMath.ONE / rate), CooldownCadence.MIN_PERIOD, LOOK)
	_push(ctx, rt, ctx.now + wait)
	return true


## 还差多少耐力（定点）；0 = 不用等
static func _short_of(owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext) -> int:
	if rt.rule.free_when_loaded and owner.is_loaded(rt.source_uid):
		return 0
	var costs := rt.rule.effective_costs()
	var short := RuleEngine.unpaid(costs, rc) as ResourceCost
	if short == null or short.resource_key != BattleStats.RES_STAMINA or owner.breakers.has(RuleBreakers.NOTED):
		return 0     # 泡过水的谱子：不够就减半付、减半打，用不着等
	var need := 0
	for c in costs:
		if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_STAMINA:
			need += (c as ResourceCost).need(rc)
	if need > owner.resources.maximum(BattleStats.RES_STAMINA):
		return 0     # 怎么等都不够
	return maxi(1, need - owner.resources.current(BattleStats.RES_STAMINA))


## 冷却刚提交：记下它自己的整个间隔，就绪时刻写成「再轮一圈」。接着别的武器的这一下更疼
func committed(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext) -> void:
	rt.state[FULL] = maxi(CooldownCadence.MIN_PERIOD, int(rt.state[CooldownCadence.READY_AT]) - ctx.now)
	var due := ctx.now
	for uid in uids:
		due += _share(owner, uid)
	_show(rt, due)
	if last != 0 and last != rt.source_uid:
		rc.amps.append(DamageAmp.make(AMP, FOLLOW_PCT, DamageAmp.When.ALWAYS, DamageAmp.At.SWING))


## 这一下打完（或者轮空）：交给下一件
func pass_on(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, fired: bool) -> void:
	if fired:
		last = rt.source_uid
	var moved := int(rt.state[CooldownCadence.READY_AT]) - int(rt.state[SHOWN])     # 出手途中有别的规则改过它的下一次
	rt.state[FULL] = maxi(CooldownCadence.MIN_PERIOD, int(rt.state[FULL]) + moved)
	_start(ctx, owner, at + 1)


## 从第 [param from] 件起找一件在场的开始等；暂时一件都不在就过一会儿再看
func _start(ctx: BattleContext, owner: CombatantRuntime, from: int) -> void:
	for i in uids.size():
		at = (from + i) % uids.size()
		var rt := _rule(owner, uids[at])
		if not _away(owner, rt):
			_push(ctx, rt, maxi(ctx.now + _share(owner, uids[at]) + int(rt.state[LATE]), int(owner.held.get(uids[at], 0))))
			rt.state[LATE] = 0
			return
	at = from % uids.size()
	_push(ctx, _rule(owner, uids[at]), ctx.now + LOOK)


## 正等着的这件忽然不在了（掉进冰里、被抓走、被扔出去）：换下一件
static func gone(ctx: BattleContext, owner: CombatantRuntime, uid: int) -> void:
	for rack in owner.racks:
		if rack.uids[rack.at] == uid:
			ctx.schedule.drop(rack._rule(owner, uid))
			rack._start(ctx, owner, rack.at)


static func _push(ctx: BattleContext, rt: RuleRuntime, due: int) -> void:
	due = maxi(due, ctx.now + 1)
	_show(rt, due)
	rt.state[CooldownCadence.LAST_FULL] = due - ctx.now
	ctx.schedule.drop(rt)     # 别处可能替它排过
	ctx.schedule.push(due, rt)


static func _show(rt: RuleRuntime, due: int) -> void:
	rt.state[CooldownCadence.READY_AT] = due
	rt.state[SHOWN] = due


## 轮到 [param uid] 时要等多久：自己的间隔 ÷ 架上还在的几件
func _share(owner: CombatantRuntime, uid: int) -> int:
	var here := uids.filter(func(u: int) -> bool: return not _away(owner, _rule(owner, u))).size()
	@warning_ignore("integer_division")
	return maxi(CooldownCadence.MIN_PERIOD, int(_rule(owner, uid).state[FULL]) / maxi(1, here))


## 不在场：掉下去的、被抓走的、扔出去还没回来的
static func _away(owner: CombatantRuntime, rt: RuleRuntime) -> bool:
	var uid := rt.source_uid
	return owner.fallen.has(uid) or owner.away_uid == uid or (owner.throws != null and owner.throws.is_out(uid))
#endregion
