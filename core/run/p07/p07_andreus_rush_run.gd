## P07-L1-08 · 安德烈乌斯「绕路与抢先」的真实行军（[发布卡](docs/collaboration/推进/发布/P07-L1-08.md)；A1 = 01P4 暗记）。
##
## - 谁有：明确选了无信者出征的安德烈乌斯（[P07FaithlessRun] 那份选择账）在正常质变位上拿到 01P4。改信 = 暂停（不加新记、
##   已有的不显示也不用），旧档没有选择账 = 没有。
## - 规则全照 L2-03 `010b3c92c` 的 [P07AndreusOpener]（暗记段：on_arrive / refresh / on_enter / view / pct_of / cut），
##   这里只把它接到真实行军上：
##   · 地图实际到达：[signal RunState.stepped]（走完一步、这一步的事都发生完之后；reason = &"step" 才算步行，被事件挪走、原地耗时不算）；
##   · 对方是谁「已知」= 地图上看得见那个点的敌人（[method NodeTooltip.hides_enemy] 的反面）；
##   · 开战：[method NodeEvents._fight] 记下这一场的点（[member NodeEvents.fight_node]），[method before_battle] 在立了旗的技能改对手
##     之前接手：点自己的普通战斗才算进场（清掉这一点的记）；真偷袭时用掉这些记，基础 + 每记 5% 合起来只按偷袭原本的取整算一次。
##     搜索遭遇、猎手、精英、核心不吃也不清。
## - 状态：[member RunState.andreus_rush]（{v, chapter, seen, marks, log} + last：上一次进场用了几记），随局存读；换章 = 新局，旧记不带。
class_name P07AndreusRushRun
extends RefCounted

const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const MARKS := "01P4"
const VERSION := 1

const TEXT := {
	"badge": {"zh": "+%d%% · 共 %d%%", "en": "+%d%% · %d%% total"},
	"tip": {"zh": "【暗记】×%d：在这里偷袭多削 %d%%，共削对方生命上限的 %d%%", "en": "[Marks] ×%d: an ambush here cuts %d%% more, %d%% of max Health in all"},
	"pre": {"zh": "【暗记】×%d：偷袭多削 %d%%，共削 %d%%", "en": "[Marks] ×%d: the ambush cuts %d%% more, %d%% in all"},
	"pre_off": {"zh": "【暗记】×%d：不偷袭，进场就清掉", "en": "[Marks] ×%d: no ambush, they go away when the fight starts"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


#region 本局
## 拿着暗记、现在是无信者
static func held(run: RunState) -> bool:
	return run != null and P07FaithlessRun.holds(run, MARKS)


## 这一局的暗记账（没有就按这一章新开一份）
static func state(run: RunState) -> Dictionary:
	var ch := String(run.chapter.id) if run.chapter != null else ""
	if run.andreus_rush.is_empty() or String(run.andreus_rush.get("chapter", "")) != ch:
		run.andreus_rush = O.marks_new(ch)
		run.andreus_rush["last"] = {}
	return run.andreus_rush


## 地图上「对方是谁」看得见吗
static func known(run: RunState) -> Callable:
	return func(b: int) -> bool: return run.map.has_node(b) and not NodeTooltip.hides_enemy(run, run.map.get_node(b))


## [signal RunState.stepped] 接这里：拿着暗记时，步行到达就照 L2-03 的规则给相邻的普通战斗点留记。返回 on_arrive 的结果（没拿 = {}）
static func on_stepped(run: RunState, node_id: int, reason: StringName) -> Dictionary:
	if not held(run) or run.map == null:
		return {}
	var st := state(run)
	var got := O.on_arrive(st, run.map, node_id, reason, known(run))
	if not (got["added"] as Array).is_empty():
		(st["log"] as Array).append({"at": node_id, "added": (got["added"] as Array).duplicate(true)})
	return got


## 地图显示：[{at, from, n, extra, pct}]（extra = 记多削的百分点，pct = 在这里普通偷袭的总百分点）；暂停 / 没拿 = []
static func view(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not held(run) or run.andreus_rush.is_empty() or run.map == null:
		return out
	var st := state(run)
	O.refresh(st, run.map)
	for row in O.view(st):
		var n := (row["from"] as Array).size()
		out.append({"at": int(row["at"]), "from": (row["from"] as Array).duplicate(), "n": n, "extra": O.MARK_PCT * n, "pct": int(row["pct"])})
	return out


## 这个点现在有几记（暂停 / 没拿 = 0）
static func marks_on(run: RunState, node_id: int) -> int:
	for row in view(run):
		if int(row["at"]) == node_id:
			return int(row["n"])
	return 0


## 战前屏偷袭键旁边那一行：等着开打的是有记的普通战斗点才有（"" = 不写）
static func prebattle_line(run: RunState) -> String:
	if run == null or run.events == null or run.events.pending_battle.is_empty():
		return ""
	if String(run.events.pending_battle.get("kind", "")) == "search":
		return ""
	var node := run.events.pending_battle_node()
	if not own_normal(node, StringName(String(run.events.pending_battle.get("type", "")))):
		return ""
	var n := marks_on(run, node.id)
	return tx("pre") % [n, O.MARK_PCT * n, O.pct_of(false, n)] if n > 0 else ""


## 是不是这个点自己的普通战斗（搜索遭遇、猎手、精英、核心、事件里的别的打法都不是）
static func own_normal(node: MapNode, type: StringName) -> bool:
	return node != null and type == &"battle" and O.type_of(node) == &"battle"


## 开战前（[method RunState] 的 before_battle 钩子，在立了旗的技能改对手之前）：点自己的普通战斗算进场，清掉这一点的记；
## 立了偷袭旗、有记 → 这一场的削减由这里按「基础 + 每记 5%」一次取整做完，偷袭旗撤掉（次数早已在立旗时扣过）。返回 {used, cleared, pct}
static func before_battle(run: RunState, enemy: CombatantSpec, type: StringName, node: MapNode) -> Dictionary:
	var out := {"used": 0, "cleared": 0, "pct": 0}
	if run == null or run.andreus_rush.is_empty() or not own_normal(node, type):
		return out
	var st := state(run)
	O.refresh(st, run.map)
	var ambushed := run.skills != null and run.skills.armed.has(String(O.AMBUSH))
	var on := held(run)
	var got := O.on_enter(st, node.id, O.F_NORMAL, ambushed and on)
	out["cleared"] = int(got["cleared"])
	var used := int(got["used"])
	if used > 0 and enemy != null:
		run.skills.armed.erase(String(O.AMBUSH))
		var before := enemy.max_hp
		out["pct"] = O.pct_of(false, used)
		enemy.max_hp = O.cut(enemy.max_hp, int(out["pct"]))
		out["used"] = used
		st["last"] = {"node": node.id, "used": used, "pct": int(out["pct"]), "hp_before": before, "hp_after": enemy.max_hp}
	elif int(got["cleared"]) > 0:
		st["last"] = {"node": node.id, "used": 0, "cleared": int(got["cleared"])}
	return out
#endregion


#region 存读
## 读档：不认识的版本 / 坏档 = 没有记录
static func restore(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	if int(d.get("v", 0)) != VERSION or not (d.get("marks", null) is Dictionary) or not (d.get("seen", null) is Array):
		return {}
	var out := {"v": VERSION, "chapter": String(d.get("chapter", "")), "seen": [], "marks": {}, "log": (d.get("log", []) as Array).duplicate(true) if d.get("log", null) is Array else [],
		"last": (d.get("last", {}) as Dictionary).duplicate(true) if d.get("last", null) is Dictionary else {}}
	for id in d["seen"]:
		out["seen"].append(int(id))
	for key in (d["marks"] as Dictionary).keys():
		var row: Variant = d["marks"][key]
		if not (row is Dictionary) or not (row.get("from", null) is Array):
			continue
		var from: Array = []
		for f in row["from"]:
			if not from.has(int(f)) and from.size() < O.MARK_DIRS:
				from.append(int(f))
		out["marks"][str(int(str(key)))] = {"from": from, "type": String(row.get("type", "")), "enemy": String(row.get("enemy", ""))}
	return out
#endregion
