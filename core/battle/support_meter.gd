## 战报的「恢复」「效果」两页（作者 2027-01-02）：一方整场回了多少生命、给出了哪些效果，各是谁给的。
##
## 只读回放日志，不碰结算。出处认事件上的 `by_side` / `by_uid` / `by`（[method BattleContext._credit] 写的）：
## - 恢复：这一方真正回上的生命（满血溢出的、上限变动带出来的不算）。每秒自动回的并成一行；没写出处、或是对手那边引出的归「其他效果」；
## - 效果：这一方叠上的状态层数和改的标准轴层数，分给对手的和给自己的。加时衰竭这类系统给的、只刷新时长的、敌人招式的标记不算
class_name SupportMeter
extends RefCounted

const REGEN := "regen"
const OTHER := "fx:"
## 信仰机制的效果类 → 信仰：出处写哪位神，不写「其他效果」
const FAITH_OF := {
	"SkillMomentum": &"skill", "HundredArms": &"skill", "HuntDismantle": &"hunt", "EarthHeaven": &"earth",
	"BruteRage": &"brute", "SunCycle": &"sun", "NatureRegrowth": &"nature", "NatureCycle": &"nature",
}

var side := 0
## 一共回了多少、最多的一次（定点）；每秒自动回的不算「一次」
var healed := 0
var best := 0
var _result: BattleResult = null
var _names: Dictionary = {}
## 出处的名字 → {name, uid, amount（定点）, times}
var _heals: Dictionary = {}
## [是不是给对手, 效果 id] → {id, name, foe, stacks, times, from: 出处的名字 → {name, uid, stacks, times}}；
## id 和效果栏的格子一样：状态 id，或 `axis:<轴>`（stacks 带符号，增减各算各的）
var _gifts: Dictionary = {}


## [param names] = 这一方的 uid → 道具名
static func of(result: BattleResult, p_side: int, names: Dictionary) -> SupportMeter:
	var m := SupportMeter.new()
	m.side = p_side
	m._result = result
	m._names = names
	for e: BattleEvent in result.log:
		match e.name:
			BattleEvent.RESOURCE_CHANGED:
				m._heal(e)
			BattleEvent.STATUS_STACKED:
				m._status(e)
			BattleEvent.AXIS_SHIFTED:
				if e.payload.has("by_side") and not e.get_bool(&"system"):     # 没写出处的是系统或付代价扣的
					var n := e.get_int(&"delta")
					m._give(e, "axis:" + String(e.get_name(&"axis")), StatAxes.name_of(e.get_name(&"axis"), n), n)
	return m


func _heal(e: BattleEvent) -> void:
	var amount := e.get_int(&"delta")
	var reason := e.get_name(&"reason")
	if e.side != side or amount <= 0 or e.get_name(&"key") != BattleStats.RES_HP or reason == BattleEvent.REASON_MAX_CHANGED:
		return
	var regen := reason == BattleEvent.REASON_REGEN
	var row := _row(_heals, [Glossary.stat_name(BattleStats.REGEN_HP), 0] if regen else _source(e), {"amount": 0})
	row["amount"] += amount
	row["times"] += 0 if regen else 1
	healed += amount
	if not regen:
		best = maxi(best, amount)


func _status(e: BattleEvent) -> void:
	var id := e.get_name(&"buff")
	if e.get_int(&"delta") > 0 and String(e.payload.get("reason", "")) != "system" and not FoeTrick.is_mark(id):
		var def: BuffDef = _result.buffs.get(id, null)
		_give(e, String(id), Names.of(def) if def != null else String(id), e.get_int(&"delta"))


func _give(e: BattleEvent, id: String, said: String, n: int) -> void:
	if e.side < 0 or e.get_int(&"by_side", e.side) != side:
		return
	var foe := e.side != side
	var gift: Dictionary = _gifts.get_or_add([foe, id, n < 0], {"id": id, "name": said, "foe": foe, "stacks": 0, "times": 0, "from": {}})
	var from := _row(gift["from"], _source(e), {"stacks": 0})
	for row: Dictionary in [gift, from]:
		row["stacks"] += n
		row["times"] += 1


static func _row(into: Dictionary, source: Array, more: Dictionary) -> Dictionary:
	return into.get_or_add(source[0], {"name": source[0], "uid": source[1], "times": 0}.merged(more))


## 这条事件是谁给的：[名字, 道具 uid（不是道具为 0）]
func _source(e: BattleEvent) -> Array:
	var uid := e.get_int(&"by_uid")
	var by := String(e.payload.get("by", OTHER))
	if e.get_int(&"by_side", side) != side:
		return [DamageMeter.label(DamageMeter.EFFECT, OTHER), 0]
	if uid != 0:
		return [DamageMeter.label(DamageMeter.ITEM, uid, _names), uid]
	if by.begins_with("reaction:"):
		return [DamageMeter.label(DamageMeter.REACTION, by.trim_prefix("reaction:")), 0]
	var faith := StringName(FAITH_OF.get(by.trim_prefix(OTHER), &""))
	return [Names.of(load(ContentPaths.FAITHS.path_join(faith + ".tres"))) if faith != &"" else DamageMeter.label(DamageMeter.EFFECT, by, {}, _result.buffs), 0]


## 恢复，一个出处一行，多的在前：[{name, uid, amount（定点）, percent, times}…]
func heal_rows() -> Array[Dictionary]:
	var out := _sorted(_heals, "amount")
	for row in out:
		row["percent"] = 100.0 * row["amount"] / maxf(1.0, healed)
	return out


## 给对手（[param foe]）或给自己的效果，一种一行，层数多的在前：[{id, name, stacks（轴带符号）, times, from: [{name, uid, stacks, times}…]}…]
func gift_rows(foe: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in _sorted(_gifts, "stacks"):
		if row["foe"] == foe:
			row["from"] = _sorted(row["from"], "stacks")
			out.append(row)
	return out


static func _sorted(rows: Dictionary, by: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row: Dictionary in rows.values():
		out.append(row.duplicate())
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [-absi(a[by]), a["name"]] < [-absi(b[by]), b["name"]])
	return out
