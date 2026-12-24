## 435（作者 12-05）：局内伤害统计 —— 一方**造成**的伤害按出处分三类记账：道具、元素反应、技能效果。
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
## 435 补充：不是伤害类型、但也记进统计的两种量（图例与色条用）：削掉的护甲、阻止的治疗
const ARMOR_TYPE := &"armor"
const HEAL_CUT_TYPE := &"heal_cut"

## 记的是哪一方造成的伤害（0 = 我方）
var side: int = 0
## 类别 → { 键 → 定点伤害 }。道具的键是 uid（int），其余是字符串
var _rows: Dictionary = {ITEM: {}, REACTION: {}, EFFECT: {}}
## 435 补充（作者 12-05「不同类型的伤害用不同颜色」）：类别 → { 键 → { 伤害类型 → 定点伤害 } }
var _types: Dictionary = {ITEM: {}, REACTION: {}, EFFECT: {}}
## 整场按伤害类型的合计：伤害类型 → 定点伤害
var by_type: Dictionary = {}
## 435 补充（作者 12-05「不扣血的反应放在另一排，写触发次数」）：这一方引发的每种反应触发了几次（反应 id → 次数）
var reaction_counts: Dictionary = {}
var total: int = 0
## STAR-READ-01：每条星轨出了多少力，线 → {damage 多打的, heal 回的命（都是定点）, times 生效几次}。多打的已经在道具那几行里，不另加进合计
var stars: Dictionary = {}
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
	_types = {ITEM: {}, REACTION: {}, EFFECT: {}}
	by_type = {}
	reaction_counts = {}
	total = 0
	stars = {}
	last_time = 0


## 喂一条事件；是这一方造成的伤害就记上，返回记了没有
func feed(e: BattleEvent) -> bool:
	if e == null:
		return false
	last_time = maxi(last_time, e.time)
	if e.name == BattleEvent.EFFECT_RESOLVED:
		return _feed_effect(e)
	if e.name != BattleEvent.DAMAGE:
		return false
	var key := classify(e, side)
	if key.is_empty():
		return false
	var amount := maxi(0, e.get_int(&"amount")) + maxi(0, e.get_int(&"absorbed"))
	return _add(key, String(e.get_name(&"type")), amount)


## 435 补充（作者 12-05 13:55「对护甲的伤害和治疗阻止也纳入统计，只计入实际生效的部分」）：
## 反应计次；我方的效果削掉对手的护甲（淬裂这类，按实际削掉的）记成「护甲」；对手身上的状态截走它的治疗（菌血这类，按真少回的）记成「阻止治疗」
func _feed_effect(e: BattleEvent) -> bool:
	var effect := String(e.payload.get("effect", ""))
	if effect == ReactionResolver.EFFECT:
		if e.get_int(&"source_side", -1) != side:
			return false
		var rid := String(e.payload.get("reaction", ""))
		reaction_counts[rid] = int(reaction_counts.get(rid, 0)) + 1
		return true
	if effect == StarLines.EFFECT or effect == StarLines.SHARE:
		if e.side != side:
			return false
		var id := String(e.payload["line"])
		var row: Dictionary = stars.get_or_add(id, {"damage": 0, "heal": 0, "times": 0})
		if effect == StarLines.EFFECT:
			row["times"] += 1
			row["heal"] += e.get_int(&"amount") if id in ["BB", "BAB"] else 0
		else:
			row["damage"] += e.get_int(&"damage")
			row["heal"] += e.get_int(&"heal")
		return true
	if effect == "change_resource":
		if e.side != side or e.get_int(&"target_side", side) == side or String(e.payload.get("key", "")) != String(BattleStats.RES_ARMOR):
			return false
		var amount := -e.get_int(&"amount")
		var key: Array
		if e.payload.has("reaction"):
			key = [REACTION, String(e.payload["reaction"])]
		elif e.get_int(&"uid") != 0:
			key = [ITEM, e.get_int(&"uid")]
		else:
			key = [EFFECT, String(e.payload.get("origin", "fx:"))]
		return _add(key, String(ARMOR_TYPE), amount)
	if effect == CombatantRuntime.HEAL_CUT_EFFECT:
		if e.side < 0 or e.side == side:
			return false
		var buff := StringName(String(e.payload.get("buff", "")))
		var rx := reaction_of_buff(buff)
		var key2: Array = [REACTION, String(rx)] if rx != &"" else [EFFECT, "buff:" + String(buff)]
		return _add(key2, String(HEAL_CUT_TYPE), e.get_int(&"amount"))
	return false


func _add(key: Array, dtype: String, amount: int) -> bool:
	if amount <= 0:
		return false
	var bucket: Dictionary = _rows[key[0]]
	bucket[key[1]] = int(bucket.get(key[1], 0)) + amount
	var split: Dictionary = (_types[key[0]] as Dictionary).get(key[1], {})
	split[dtype] = int(split.get(dtype, 0)) + amount
	(_types[key[0]] as Dictionary)[key[1]] = split
	by_type[dtype] = int(by_type.get(dtype, 0)) + amount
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
		out.append({"key": k, "amount": int(bucket[k]), "types": types_of(kind, k)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["amount"]) > int(b["amount"]) or (int(a["amount"]) == int(b["amount"]) and str(a["key"]) < str(b["key"])))
	return out


## 一行按伤害类型分的量：伤害类型 → 定点伤害，多的在前（键序即画色条的顺序）
func types_of(kind: StringName, key: Variant) -> Dictionary:
	var raw: Dictionary = (_types.get(kind, {}) as Dictionary).get(key, {})
	var ks := raw.keys()
	ks.sort_custom(func(a: Variant, b: Variant) -> bool:
		return int(raw[a]) > int(raw[b]) or (int(raw[a]) == int(raw[b]) and str(a) < str(b)))
	var out := {}
	for k in ks:
		out[k] = int(raw[k])
	return out


## 不扣血的反应：这一方引发过、却没有记下任何伤害的反应，[{key, count}]，次数多的在前
func silent_reactions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hurt: Dictionary = _rows[REACTION]
	for rid in reaction_counts:
		if not hurt.has(rid):
			out.append({"key": rid, "count": int(reaction_counts[rid])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["count"]) > int(b["count"]) or (int(a["count"]) == int(b["count"]) and str(a["key"]) < str(b["key"])))
	return out


## 生效过的星轨：[{key, damage, heal, times}]，多打得多的在前，再看回得多、次数多
func star_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in stars:
		out.append({"key": id}.merged(stars[id]))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [-a["damage"], -a["heal"], -a["times"], a["key"]] < [-b["damage"], -b["heal"], -b["times"], b["key"]])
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
	return total <= 0 and reaction_counts.is_empty() and stars.is_empty()


## 写进文件 / 给人看的一份：每类每行带名字、绝对值（取一位小数）、百分比（一位小数）。[param labeler] = func(kind, key) -> String
func to_dict(labeler: Callable) -> Dictionary:
	var out := {
		"total": snappedf(StatMath.to_float(total), 0.1),
		"seconds": snappedf(StatMath.to_float(last_time), 0.1),
		"dps": snappedf(dps(), 0.1),
	}
	var bt := {}
	for ty in by_type:
		bt[ty] = {"amount": snappedf(StatMath.to_float(int(by_type[ty])), 0.1), "percent": snappedf(percent(int(by_type[ty])), 0.1)}
	out["by_type"] = bt
	var silent: Array = []
	for r in silent_reactions():
		silent.append({"name": String(labeler.call(REACTION, r["key"])), "count": int(r["count"])})
	out["reactions_no_damage"] = silent
	var counts := {}
	for rid in reaction_counts:
		counts[String(labeler.call(REACTION, rid))] = int(reaction_counts[rid])
	out["reaction_counts"] = counts
	if not stars.is_empty():     # 没有星轨的场次，文件照旧
		out["stars"] = star_rows().map(func(r: Dictionary) -> Dictionary: return {"name": StarLines.name_of(r["key"]),
			"damage": snappedf(StatMath.to_float(r["damage"]), 0.1), "heal": snappedf(StatMath.to_float(r["heal"]), 0.1), "times": r["times"]})
	for kind in KINDS:
		var list: Array = []
		for r in rows(kind):
			var split := {}
			for ty in (r["types"] as Dictionary):
				split[ty] = snappedf(StatMath.to_float(int(r["types"][ty])), 0.1)
			list.append({"name": String(labeler.call(kind, r["key"])), "amount": snappedf(StatMath.to_float(int(r["amount"])), 0.1),
				"percent": snappedf(percent(int(r["amount"])), 0.1), "types": split})
		out[String(kind)] = {"amount": snappedf(StatMath.to_float(kind_total(kind)), 0.1), "percent": snappedf(percent(kind_total(kind)), 0.1), "rows": list}
	return out


## 一种「伤害类型」给人看的名字（含 [constant ARMOR_TYPE] / [constant HEAL_CUT_TYPE]）
static func type_label(dtype: StringName) -> String:
	if dtype == ARMOR_TYPE:
		return UiText.t("meter.type_armor")
	if dtype == HEAL_CUT_TYPE:
		return UiText.t("meter.type_heal_cut")
	return Names.of(DamageTypes.get_def(dtype))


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
