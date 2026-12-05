## 433（作者 12-05）：局内伤害统计 —— 一方**造成**的伤害按出处分三类记账：道具、元素反应、技能效果。
##
## 只读伤害事件（[constant BattleEvent.DAMAGE]），不碰结算：回放一条条喂进来（悬浮窗跟着走），
## 或者整场日志一次喂完（[method of_result]，每场打完写进存档目录那份）。
##
## 认法（按事件上的标签，见 [method DamageResolver._notify]）：
## - 挨打的是对手、出手方不是对手自己（持续伤害的造成者是「无来源」，挂在对手身上就算这一方的）；
## - 有 `reaction` = 元素反应，按反应 id 分；反应专门施加的状态（燃血这类，[method reaction_of_buff]）每秒跳的也算那种反应；
## - 途径是持续伤害，或带 `origin`（状态 / 神牌 / 其他效果）= 技能效果，按出处分；
## - 其余有道具 uid 的 = 道具，按 uid 分（同名的两件各算各的）。
## 一下的量 = 落到生命上的 + 被护甲吸收的（打护甲也是打出去的伤害）；被反转成治疗的不算
class_name DamageMeter
extends RefCounted

const ITEM := &"item"
const REACTION := &"reaction"
const EFFECT := &"effect"
const KINDS: Array[StringName] = [ITEM, REACTION, EFFECT]

## 记的是哪一方造成的伤害（0 = 我方）
var side: int = 0
## 类别 → { 键 → 定点伤害 }。道具的键是 uid（int），其余是字符串
var _rows: Dictionary = {ITEM: {}, REACTION: {}, EFFECT: {}}
var total: int = 0
## 最后一条喂进来的事件的时刻（定点秒）：秒伤按它除
var last_time: int = 0


static func create(p_side: int = 0) -> DamageMeter:
	var m := DamageMeter.new()
	m.side = p_side
	return m


## 整场一次算完
static func of_result(result: BattleResult, p_side: int = 0) -> DamageMeter:
	var m := create(p_side)
	if result == null:
		return m
	for e in result.log:
		m.feed(e as BattleEvent)
	m.last_time = maxi(m.last_time, StatMath.from_float(result.duration_sec()))
	return m


func reset() -> void:
	_rows = {ITEM: {}, REACTION: {}, EFFECT: {}}
	total = 0
	last_time = 0


## 喂一条事件；是这一方造成的伤害就记上，返回记了没有
func feed(e: BattleEvent) -> bool:
	if e == null:
		return false
	last_time = maxi(last_time, e.time)
	if e.name != BattleEvent.DAMAGE:
		return false
	var key := classify(e, side)
	if key.is_empty():
		return false
	var amount := maxi(0, e.get_int(&"amount")) + maxi(0, e.get_int(&"absorbed"))
	if amount <= 0:
		return false
	var bucket: Dictionary = _rows[key[0]]
	bucket[key[1]] = int(bucket.get(key[1], 0)) + amount
	total += amount
	return true


## 一条伤害事件归到哪一类哪一行：[类别, 键]；不是 [param p_side] 造成的给空
static func classify(e: BattleEvent, p_side: int) -> Array:
	var victim := e.side
	if victim < 0 or victim == p_side:
		return []
	var src := e.get_int(&"source_side", -1)
	if src == victim:
		return []     # 对手自己伤自己（以血为代价）不算
	if e.get_int(&"amount") < 0:
		return []     # 反转成治疗了
	if e.payload.has("reaction"):
		return [REACTION, String(e.payload["reaction"])]
	var origin := String(e.payload.get("origin", ""))
	var route := DamagePacket.route_of_event(e)
	if route == DamagePacket.Route.DOT and origin == "":
		origin = "dot:" + String(e.get_name(&"type"))
	if origin.begins_with("buff:"):
		var rx := reaction_of_buff(StringName(origin.substr(5)))
		if rx != &"":
			return [REACTION, String(rx)]     # 反应施加的专属状态（燃血、菌血这类）每秒跳的，算元素反应
	var uid := e.get_int(&"uid")
	if origin != "" and (uid == 0 or route == DamagePacket.Route.DOT):
		return [EFFECT, origin]
	if uid != 0:
		return [ITEM, uid]
	if src < 0:
		return []     # 无主的环境伤害
	return [EFFECT, origin if origin != "" else "fx:"]


static var _reaction_buffs: Dictionary = {}
static var _reaction_buffs_ready := false


## 这个状态是哪种反应专门施加的（反应效果里施加、本身不带元素的那种）；不是给空。元素的印（灼伤、中毒、流血）不算
static func reaction_of_buff(buff_id: StringName) -> StringName:
	if not _reaction_buffs_ready:
		_reaction_buffs_ready = true
		for def in ReactionResolver.all():
			for eff in def.effects:
				var give := eff as ApplyStatus
				if give != null and give.buff != null and give.buff.element == &"":
					_reaction_buffs[give.buff.id] = def.id
	return _reaction_buffs.get(buff_id, &"")


## 某一类的行：[{key, amount（定点）}]，大的在前（一样大按键排，稳定）
func rows(kind: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bucket: Dictionary = _rows.get(kind, {})
	for k in bucket:
		out.append({"key": k, "amount": int(bucket[k])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["amount"]) > int(b["amount"]) or (int(a["amount"]) == int(b["amount"]) and str(a["key"]) < str(b["key"])))
	return out


## 某一类的合计（定点）
func kind_total(kind: StringName) -> int:
	var s := 0
	for k in (_rows.get(kind, {}) as Dictionary):
		s += int(_rows[kind][k])
	return s


## 占总伤害的百分比（0～100）；总伤害是 0 时 0
func percent(amount: int) -> float:
	return 100.0 * float(amount) / float(total) if total > 0 else 0.0


## 秒伤 = 总伤害 / 已经过去的秒数（不足 1 秒按 1 秒，开场那一下不至于跳出天文数字）
func dps() -> float:
	return StatMath.to_float(total) / maxf(1.0, StatMath.to_float(last_time))


func is_empty() -> bool:
	return total <= 0


## 写进文件 / 给人看的一份：每类每行带名字、绝对值（取一位小数）、百分比（一位小数）。[param labeler] = func(kind, key) -> String
func to_dict(labeler: Callable) -> Dictionary:
	var out := {
		"total": snappedf(StatMath.to_float(total), 0.1),
		"seconds": snappedf(StatMath.to_float(last_time), 0.1),
		"dps": snappedf(dps(), 0.1),
	}
	for kind in KINDS:
		var list: Array = []
		for r in rows(kind):
			list.append({"name": String(labeler.call(kind, r["key"])), "amount": snappedf(StatMath.to_float(int(r["amount"])), 0.1),
				"percent": snappedf(percent(int(r["amount"])), 0.1)})
		out[String(kind)] = {"amount": snappedf(StatMath.to_float(kind_total(kind)), 0.1), "percent": snappedf(percent(kind_total(kind)), 0.1), "rows": list}
	return out


## 一行的名字。[param item_names] = uid → 名字（[method CombatantSpec.item_names]）；[param buff_defs] = 状态 id → [BuffDef]（[member BattleResult.buffs]）
static func label(kind: StringName, key: Variant, item_names: Dictionary = {}, buff_defs: Dictionary = {}) -> String:
	match kind:
		ITEM:
			return String(item_names.get(int(key), item_names.get(str(key), "#%s" % str(key))))
		REACTION:
			var rd := ReactionResolver.by_id(StringName(str(key)))
			return Names.of(rd) if rd != null else str(key)
	var s := str(key)
	if s.begins_with("buff:"):
		var id := StringName(s.substr(5))
		var bd: Object = buff_defs.get(id, buff_defs.get(String(id), null))
		return Names.of(bd) if bd != null else String(id)
	if s.begins_with("dot:"):
		return Names.of(DamageTypes.get_def(StringName(s.substr(4))))
	if s.begins_with("card:"):
		var path := ContentPaths.RUN_BUFFS + "/" + s.substr(5) + ".tres"
		var cd: Resource = load(path) if ResourceLoader.exists(path) else null
		return Names.of(cd) if cd != null else s.substr(5)
	var fx_key := "meter.fx." + s.substr(3)
	return UiText.t(fx_key) if s.begins_with("fx:") and UiText.TEXT.has(fx_key) else UiText.t("meter.fx_other")
