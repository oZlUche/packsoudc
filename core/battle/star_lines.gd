## 战斗里的星轨（STAR-LINES-01）：石座、负重前行只加开战护甲，编译时就给了；其余九条在这里，跟着这一方打完一场。
## 开战前由 [StarLinesFill] 填好放进 [member CombatantSpec.stars]，开打时每个单位拿一份自己的（[method fresh]）。
##
## - 出手只认武器自己到点的那一下，同一下的几段只算一次，加伤也是整下都加；追加、被带动的不算，所以接力多出来的一下碰不到任何一条
## - 星轨自己回的生命、返的耐力也不再引出别的星轨
## - 触发一次就报一条 [constant EFFECT]：那条线上的几件亮一下，战记写名字。细流、顺风、整队来得太勤，战记只写头一次（[constant OFTEN]）
## - 顺风的出手加快在开战前就加到武器上（[method quicken]）
class_name StarLines
extends RefCounted

const Numbers := preload("res://core/inventory/star_numbers.gd")
const Endurance := preload("res://core/battle/star_endurance.gd")
const EFFECT := "star_line"
const OFTEN: Array[String] = ["BB", "DD", "ABCDA"]
## 在战斗里生效的几条
const IDS: Array[String] = ["BB", "CC", "DD", "BAB", "CDC", "DCD", "ADBD", "ABCDA", "ADCBA"]
const REFUND := &"star_refund"

#region 开战前填好
## 每条 {id, extra: {字母: 几枚}, uids: 线上的几件}
var lines: Array[Dictionary] = []
## uid → 棋盘上的先后（先行后列），热流挑武器时一样长就按它
var places: Dictionary = {}
#endregion

#region 场上
## 战记写过名字的线（第几条 → true）
var _told: Dictionary = {}
## 隔几秒一次的线，什么时候又能用：第几条 → 时刻（定点）
var _ready: Dictionary = {}
## 每条硬撑各记各的：第几条 → [code]star_endurance.gd[/code]
var _guards: Dictionary = {}
## 蓄燃：数到第几次命中，数过的那一下（[member DamagePacket.fire_seq]），正在加伤的那一下
var _hits := 0
var _counted := -1
var _kindled := -1
## 引火点着的火：第几条 → {from: 哪件点的, fed: {uid: 加在它的哪一下}}
var _flames: Dictionary = {}
## 整队：换过来的这一件
var _switched := 0
## 热流让这件下一次多打百分之几
var _hot: Dictionary = {}
var _rat := 0
var _last := 0
## 接力：最近几手 [uid, 规则]
var _hands: Array[Array] = []
#endregion


func add(id: String, extra: Dictionary, uids: Array) -> void:
	lines.append({"id": id, "extra": extra.duplicate(), "uids": uids.duplicate()})


func has(id: String) -> bool:
	return lines.any(func(l: Dictionary) -> bool: return l["id"] == id)


func drop(id: String) -> void:
	lines = lines.filter(func(l: Dictionary) -> bool: return l["id"] != id)


## 顺风：这一方的武器出手加快。开战编译时调一次
func quicken(spec: CombatantSpec) -> void:
	for l in lines:
		if l["id"] != "DD":
			continue
		for item in spec.items:
			if item.tags.has(&"weapon"):
				StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, Numbers.side("DD", l["extra"])).apply_to(item.stats)


func fresh() -> StarLines:
	var s := StarLines.new()
	for l in lines:
		s.add(l["id"], l["extra"], l["uids"])
	s.places = places.duplicate()
	for i in s.lines.size():
		if s.lines[i]["id"] == "BAB":
			s._guards[i] = Endurance.new([s.lines[i]])
	return s


#region 诊断包
func data() -> Dictionary:
	return {"lines": lines.duplicate(true), "places": places.duplicate()}


## JSON 走过一圈，数字和键要变回整数
static func from_data(d: Dictionary) -> StarLines:
	var s := StarLines.new()
	for l: Dictionary in d.get("lines", []):
		var extra := {}
		for letter: String in l["extra"]:
			extra[letter] = int(l["extra"][letter])
		s.add(String(l["id"]), extra, (l["uids"] as Array).map(func(u: Variant) -> int: return int(u)))
	var at: Dictionary = d.get("places", {})
	for uid: Variant in at:
		s.places[int(uid)] = int(at[uid])
	return s
#endregion


#region 出手
## 这一下算不算「武器自己出手」
func counts(rc: RuleContext) -> bool:
	return rc.kind == RuleEngine.KIND_AUTO and rc.event == null and rc.runtime.buff == null \
		and rc.owner.tags_of(rc.source_uid()).has(&"weapon")


## 消耗付完了，还没报「出手」；[param stamina] = 实际付的耐力。顺风、整队返耐力，两样加起来不超过付的
func launching(rc: RuleContext, stamina: int) -> void:
	var uid := rc.source_uid()
	_switched = uid if _last != 0 and _last != uid else 0
	_last = uid
	var left := stamina
	for i in lines.size():
		var id: String = lines[i]["id"]
		if id != "DD" and (id != "ABCDA" or _switched == 0):
			continue
		var got := rc.owner.resources.change(BattleStats.RES_STAMINA, mini(StatMath.mul(stamina, StatMath.from_percent(_main(i))), left), REFUND) if left > 0 else 0
		left -= got
		if got > 0 or id == "ABCDA":
			_note(rc.battle, rc.owner, i, {"amount": got} if id == "DD" else {"amount": got, "percent": Numbers.side(id, lines[i]["extra"])})
	if stamina > 0:
		_count_rat(rc)


## 游走：只数付了耐力的
func _count_rat(rc: RuleContext) -> void:
	for i in lines.size():
		if lines[i]["id"] != "ADBD":
			continue
		_rat += 1
		if _rat >= _main(i):
			_rat = 0
			_note(rc.battle, rc.owner, i, {"layers": Numbers.side("ADBD", lines[i]["extra"])})
		return


## 这一下的效果全放完了。接力：最近三手是三件不同的武器，第一件再来一次，账清掉
func launched(rc: RuleContext) -> void:
	if not has("ADCBA"):
		return
	_hands.append([rc.source_uid(), rc.runtime])
	if _hands.size() > 3:
		_hands.remove_at(0)
	if _hands.size() < 3 or _hands[0][0] == _hands[1][0] or _hands[1][0] == _hands[2][0] or _hands[0][0] == _hands[2][0]:
		return
	var rt := _hands[0][1] as RuleRuntime
	_hands.clear()
	for i in lines.size():
		if lines[i]["id"] == "ADCBA":
			_again(rc, rt, i)


func _again(rc: RuleContext, rt: RuleRuntime, i: int) -> void:
	var me := rc.owner
	var foe := rc.opponent()
	if not me.is_alive() or foe == null or not foe.is_alive() or not me.owns_rule(rt) or me.stopped_uids.has(rt.source_uid):
		return
	_note(rc.battle, me, i, {"target": rt.source_uid, "amount": _main(i)})
	var extra := RuleContext.create(rc.battle, me, rt)
	extra.kind = RuleEngine.KIND_EXTRA
	extra.parent = rc.fire_seq
	extra.root = rc.root
	extra.main_mult = _main(i) / 100.0
	RuleEngine._settle(rc.battle, me, rt, extra, null)
#endregion


#region 打中
## 确认打得中、还没算格挡：蓄燃、引火、整队、热流的下一次在这里乘
func confirm(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	if not _own_hit(me, packet) or packet.raw <= 0:
		return
	var uid := packet.source_uid
	if packet.fire_seq < 0 or packet.fire_seq != _counted:
		_counted = packet.fire_seq
		_hits += 1
	for i in lines.size():
		var fresh_hit := false
		match lines[i]["id"]:
			"CC":
				if _hits % Numbers.KINDLE_EVERY != 0:
					continue
				fresh_hit = _kindled != packet.fire_seq
				_kindled = packet.fire_seq
			"CDC":
				var flame: Dictionary = _flames.get(i, {})
				if flame.is_empty() or flame["from"] == uid:
					continue
				var fed: Dictionary = flame["fed"]
				if fed.has(uid) and fed[uid] != packet.fire_seq or not fed.has(uid) and fed.size() >= Numbers.side("CDC", lines[i]["extra"]):
					continue
				fresh_hit = not fed.has(uid)
				if fed.is_empty():
					_ready[i] = _now(ctx) + StatMath.from_float(Numbers.FLAME_WAIT)
				fed[uid] = packet.fire_seq
			"ABCDA":
				if uid == _switched:
					_louder(packet, Numbers.side("ABCDA", lines[i]["extra"]))
				continue
			_:
				continue
		_louder(packet, _main(i))
		if fresh_hit:
			_note(ctx, me, i, {"target": uid, "amount": _main(i)})
	if _hot.has(uid):
		_louder(packet, int(_hot[uid]))
		_hot.erase(uid)


## 打中了、扣完了。引火：这一件点着火，等别的武器来接；热流：让等得最久的另一件少等一截，没有别的武器就是自己下一轮
func landed(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	if not _own_hit(me, packet):
		return
	for i in lines.size():
		if _now(ctx) < int(_ready.get(i, 0)):
			continue
		match lines[i]["id"]:
			"CDC":
				var flame: Dictionary = _flames.get(i, {})
				if flame.is_empty() or not flame["fed"].is_empty():
					_flames[i] = {"from": packet.source_uid, "fed": {}}
			"DCD":
				if _hasten(ctx, me, i, packet.source_uid):
					_ready[i] = _now(ctx) + StatMath.from_float(Numbers.DRAFT_WAIT)


static func _now(ctx: BattleContext) -> int:
	return ctx.now if ctx != null else 0


static func _own_hit(me: CombatantRuntime, packet: DamagePacket) -> bool:
	return packet.auto_weapon and packet.is_attack() and not packet.pure and packet.source_side == me.side and packet.victim != me


static func _louder(packet: DamagePacket, percent: int) -> void:
	packet.raw = StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(percent))


## [param from] = 打中的这件。真的提前了才算用掉
func _hasten(ctx: BattleContext, me: CombatantRuntime, i: int, from: int) -> bool:
	var best := 0
	var longest := 0
	for rt: RuleRuntime in me.rules:
		var uid := rt.source_uid
		if uid == from or not _waits(me, rt):
			continue
		var wait := int(rt.state.get(CooldownCadence.READY_AT, 0)) - ctx.now
		if wait > longest or wait == longest and wait > 0 and int(places.get(uid, 0)) < int(places.get(best, 0)):
			longest = wait
			best = uid
	if best == 0:
		best = from
	var done := false
	for rt: RuleRuntime in me.rules:
		if rt.source_uid != best or not _waits(me, rt):
			continue
		var before := int(rt.state.get(CooldownCadence.READY_AT, 0))
		var cut := StatMath.mul(maxi(0, before - ctx.now), StatMath.from_percent(_main(i)))
		if cut <= 0:
			continue
		ctx.schedule.advance_time(rt, cut, ctx.now)     # 自己正在出手，不在队列里：改好就绪时刻，排下一次时照它
		rt.state[CooldownCadence.READY_AT] = before - cut
		done = true
		_note(ctx, me, i, {"target": best, "amount": cut, "previous_ready": before, "ready_at": before - cut})
	var hotter := Numbers.side("DCD", lines[i]["extra"])
	if done and hotter > 0:
		_hot[best] = hotter
	return done


static func _waits(me: CombatantRuntime, rt: RuleRuntime) -> bool:
	return rt.buff == null and rt.rule != null and rt.rule.is_valid() and rt.rule.trigger.is_self_driven() and rt.rule.cadence is CooldownCadence \
		and me.tags_of(rt.source_uid).has(&"weapon") and not me.stopped_uids.has(rt.source_uid)
#endregion


#region 挨打和治疗
## 挨了一下、还没判死：硬撑
func hurt(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	for i: int in _guards:
		var got := (_guards[i] as Endurance).after_damage(ctx, me, packet)
		if got > 0:
			_note(ctx, me, i, {"amount": got})


## 细流：下一次什么时候（没有 = -1）
func next_due() -> int:
	var best := -1
	for i in lines.size():
		if lines[i]["id"] == "BB" and (best < 0 or _trickle_at(i) < best):
			best = _trickle_at(i)
	return best


func resolve_due(ctx: BattleContext, me: CombatantRuntime) -> void:
	for i in lines.size():
		if lines[i]["id"] != "BB" or _trickle_at(i) > ctx.now:
			continue
		_ready[i] = ctx.now + Numbers.TRICKLE_WAIT * StatMath.ONE
		var got := me.heal(ctx, _main(i) * StatMath.ONE)
		if got > 0:
			_note(ctx, me, i, {"amount": got})


func _trickle_at(i: int) -> int:
	return int(_ready.get(i, Numbers.TRICKLE_WAIT * StatMath.ONE))
#endregion


func _main(i: int) -> int:
	return Numbers.main(lines[i]["id"], lines[i]["extra"])


func _note(ctx: BattleContext, me: CombatantRuntime, i: int, more: Dictionary) -> void:
	if ctx == null:
		return
	var payload := {"effect": EFFECT, "line": lines[i]["id"], "uids": (lines[i]["uids"] as Array).duplicate()}
	payload.merge(more)
	if OFTEN.has(lines[i]["id"]):
		if _told.has(i):
			payload["quiet"] = true
		_told[i] = true
	ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, payload)


#region 给玩家看的
static func name_of(id: String) -> String:
	return UiText.t("bag.star_rule_" + id)


## 这条线做什么，数字按多出来的几枚算好
static func describe(id: String, extra: Dictionary = {}) -> String:
	var n := Numbers.main(id, extra)
	var more := Numbers.side(id, extra)
	match id:
		"CC", "DD", "ABCDA":
			return UiText.t("star.do_" + id) % ([Numbers.KINDLE_EVERY, n] if id == "CC" else [n, more])
		"BB":
			return UiText.t("star.do_BB") % [Numbers.TRICKLE_WAIT, n]
		"DCD":
			return UiText.t("star.do_DCD") % [n, TextTemplate.num(Numbers.DRAFT_WAIT)] + (UiText.t("star.more_DCD") % more if more > 0 else "")
		"BAB":
			return UiText.t("star.do_" + id) % n + (UiText.t("star.more_" + id) % more if more > 0 else "")
		"CDC":
			return UiText.t("star.do_CDC") % [more, n, TextTemplate.num(Numbers.FLAME_WAIT)]
		"ADBD":
			return UiText.t("star.do_ADBD") % [n, more]
	return UiText.t("star.do_" + id) % n


## 战记那一行；[param item] 把 uid 变成道具名
static func told(e: BattleEvent, who: String, item: Callable) -> String:
	var id := String(e.payload.get("line", ""))
	var amount := e.get_int(&"amount")
	var did := ""
	match id:
		"ABCDA":
			did = UiText.t("star.log_ABCDA") % e.get_int(&"percent") + (UiText.t("star.log_back") % TextTemplate.num(snappedf(StatMath.to_float(amount), 0.1)) if amount > 0 else "")
		"BB", "BAB", "DD":
			did = UiText.t("star.log_" + id) % TextTemplate.num(snappedf(StatMath.to_float(amount), 0.1))
		"DCD":
			did = UiText.t("star.log_DCD") % [item.call(e.get_int(&"target")), TextTemplate.num(snappedf(StatMath.to_float(amount), 0.1))]
		"ADBD":
			did = UiText.t("star.log_ADBD") % e.get_int(&"layers")
		_:
			did = UiText.t("star.log_" + id) % [item.call(e.get_int(&"target")), amount]
	return UiText.t("star.log") % [who, name_of(id), did]


## 战前、战斗里增益栏的几格
func notes() -> Array[PassiveNote]:
	var out: Array[PassiveNote] = []
	for l in lines:
		out.append(PassiveNote.make(StringName("star:" + String(l["id"])), name_of(l["id"]), 1, [], describe(l["id"], l["extra"])))
	return out
#endregion
