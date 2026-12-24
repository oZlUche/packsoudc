## 战斗里的星轨（STAR-LINES-01）：石座、负重前行只加开战护甲，编译时就给了；其余九条在这里，跟着这一方打完一场。
## 开战前由 [StarLinesFill] 填好放进 [member CombatantSpec.stars]，开打时每个单位拿一份自己的（[method fresh]）。
##
## - 出手只认武器自己到点的那一下，同一下的几段只算一次；追加、被带动的不算，所以接力多出来的一下碰不到任何一条
## - 星轨自己回的生命、返的耐力也不再引出别的星轨
## - 触发一次就报一条 [constant EFFECT]：那条线上的几件亮一下，战记写名字
class_name StarLines
extends RefCounted

const Numbers := preload("res://core/inventory/star_numbers.gd")
const Endurance := preload("res://core/battle/star_endurance.gd")
const EFFECT := "star_line"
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
## 「每场第一次」用掉了的线（第几条 → true）
var _spent: Dictionary = {}
## 每条硬撑各记各的：第几条 → [code]star_endurance.gd[/code]
var _guards: Dictionary = {}
## 第一把打中的武器
var _first := 0
## 引火已经给过的：第几条 → {uid: true}
var _fed: Dictionary = {}
## 热流让这件下一次多打百分之几
var _hot: Dictionary = {}
var _rat := 0
var _last := 0
## 接力：最近几手 [uid, 规则]
var _hands: Array[Array] = []
var _healing := false
#endregion


func add(id: String, extra: Dictionary, uids: Array) -> void:
	lines.append({"id": id, "extra": extra.duplicate(), "uids": uids.duplicate()})


func has(id: String) -> bool:
	return lines.any(func(l: Dictionary) -> bool: return l["id"] == id)


func drop(id: String) -> void:
	lines = lines.filter(func(l: Dictionary) -> bool: return l["id"] != id)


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
	var switched := _last != 0 and _last != uid
	_last = uid
	if stamina <= 0:
		return
	var left := stamina
	for i in lines.size():
		var back := 0
		match lines[i]["id"]:
			"DD":
				if not _spent.has(i):
					_spent[i] = true
					back = _main(i) * StatMath.ONE
			"ABCDA":
				if switched:
					back = StatMath.mul(stamina, StatMath.from_percent(_main(i)))
		if mini(back, left) <= 0:
			continue
		var got := rc.owner.resources.change(BattleStats.RES_STAMINA, mini(back, left), REFUND)
		left -= got
		if got > 0:
			_note(rc.battle, rc.owner, i, {"amount": got})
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
## 确认打得中、还没算格挡：蓄燃、引火、热流的下一次在这里乘
func confirm(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	if not _own_hit(me, packet) or packet.raw <= 0:
		return
	var uid := packet.source_uid
	for i in lines.size():
		match lines[i]["id"]:
			"CC":
				if _spent.has(i):
					continue
				_spent[i] = true
			"CDC":
				var fed: Dictionary = _fed.get_or_add(i, {})
				if _first == 0 or _first == uid or fed.has(uid) or fed.size() >= Numbers.side("CDC", lines[i]["extra"]):
					continue
				fed[uid] = true
			_:
				continue
		_louder(packet, _main(i))
		_note(ctx, me, i, {"target": uid, "amount": _main(i)})
	if _hot.has(uid):
		_louder(packet, int(_hot[uid]))
		_hot.erase(uid)


## 打中了、扣完了。热流：头一次打中，让等得最久的另一件少等一截；没有别的武器就是自己下一轮
func landed(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	if not _own_hit(me, packet) or _first != 0:
		return
	_first = packet.source_uid
	for i in lines.size():
		if lines[i]["id"] == "DCD":
			_hasten(ctx, me, i)


static func _own_hit(me: CombatantRuntime, packet: DamagePacket) -> bool:
	return packet.auto_weapon and packet.is_attack() and not packet.pure and packet.source_side == me.side and packet.victim != me


static func _louder(packet: DamagePacket, percent: int) -> void:
	packet.raw = StatMath.mul(packet.raw, StatMath.ONE + StatMath.from_percent(percent))


func _hasten(ctx: BattleContext, me: CombatantRuntime, i: int) -> void:
	var best := 0
	var longest := 0
	for rt: RuleRuntime in me.rules:
		var uid := rt.source_uid
		if uid == _first or not _waits(me, rt):
			continue
		var wait := int(rt.state.get(CooldownCadence.READY_AT, 0)) - ctx.now
		if wait > longest or wait == longest and wait > 0 and int(places.get(uid, 0)) < int(places.get(best, 0)):
			longest = wait
			best = uid
	if best == 0:
		best = _first
	for rt: RuleRuntime in me.rules:
		if rt.source_uid != best or not _waits(me, rt):
			continue
		var before := int(rt.state.get(CooldownCadence.READY_AT, 0))
		var cut := StatMath.mul(maxi(0, before - ctx.now), StatMath.from_percent(_main(i)))
		if cut <= 0:
			continue
		ctx.schedule.advance_time(rt, cut, ctx.now)     # 自己正在出手，不在队列里：改好就绪时刻，排下一次时照它
		rt.state[CooldownCadence.READY_AT] = before - cut
		_note(ctx, me, i, {"target": best, "amount": cut, "previous_ready": before, "ready_at": before - cut})
	var hotter := Numbers.side("DCD", lines[i]["extra"])
	if hotter > 0:
		_hot[best] = int(_hot.get(best, 0)) + hotter


static func _waits(me: CombatantRuntime, rt: RuleRuntime) -> bool:
	return rt.buff == null and rt.rule != null and rt.rule.is_valid() and rt.rule.trigger.is_self_driven() and rt.rule.cadence is CooldownCadence \
		and me.tags_of(rt.source_uid).has(&"weapon") and not me.stopped_uids.has(rt.source_uid)
#endregion


#region 挨打和治疗
## 挨了一下、还没判死：硬撑
func hurt(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	for i: int in _guards:
		_healing = true
		var got := (_guards[i] as Endurance).after_damage(ctx, me, packet)
		_healing = false
		if got > 0:
			_note(ctx, me, i, {"amount": got})


## 真的回上生命了：细流再多回几点，返回实际多回的（定点）
func healed(ctx: BattleContext, me: CombatantRuntime) -> int:
	var total := 0
	for i in lines.size():
		if lines[i]["id"] != "BB" or _healing or _spent.has(i):
			continue
		_spent[i] = true
		var got := me.resources.change(BattleStats.RES_HP, _main(i) * StatMath.ONE, BattleEvent.REASON_HEAL)
		if got > 0:
			_note(ctx, me, i, {"amount": got})
		total += got
	return total
#endregion


func _main(i: int) -> int:
	return Numbers.main(lines[i]["id"], lines[i]["extra"])


func _note(ctx: BattleContext, me: CombatantRuntime, i: int, more: Dictionary) -> void:
	if ctx == null:
		return
	var payload := {"effect": EFFECT, "line": lines[i]["id"], "uids": (lines[i]["uids"] as Array).duplicate()}
	payload.merge(more)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, me.side, payload)


#region 给玩家看的
static func name_of(id: String) -> String:
	return UiText.t("bag.star_rule_" + id)


## 这条线做什么，数字按多出来的几枚算好
static func describe(id: String, extra: Dictionary = {}) -> String:
	var n := Numbers.main(id, extra)
	var more := Numbers.side(id, extra)
	match id:
		"BAB", "DCD":
			return UiText.t("star.do_" + id) % n + (UiText.t("star.more_" + id) % more if more > 0 else "")
		"CDC":
			return UiText.t("star.do_CDC") % [more, n]
		"ADBD":
			return UiText.t("star.do_ADBD") % [n, more]
	return UiText.t("star.do_" + id) % n


## 战记那一行；[param item] 把 uid 变成道具名
static func told(e: BattleEvent, who: String, item: Callable) -> String:
	var id := String(e.payload.get("line", ""))
	var amount := e.get_int(&"amount")
	var did := ""
	match id:
		"BB", "BAB", "DD", "ABCDA":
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
