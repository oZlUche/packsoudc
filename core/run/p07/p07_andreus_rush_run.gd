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
## - A2 = 01S1 抢先一步：战前屏「抢先一步」键 → 选一件这一战会按间隔自己出手的武器 → 确认 = 用掉一次偷袭并开战
##   （[method GameFlow.rush_battle]）。这一场的基础削减 30% → 20%，暗记照加，合起来只取整一次；那件第一次自己出手提前 1.5 秒、
##   最早在开场（战斗里照 [P07AndreusOpenerEffect]：耐力、弹药、之后的间隔都照旧）。选了以后换下那件 = 战斗里不生效。
## 整合（P07 一线）：L1-18 十牌候选开着时同一批牌由 [P07AndreusTen] 接手，这里的效果让位（不叠两份）。
class_name P07AndreusRushRun
extends RefCounted

const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const MARKS := "01P4"
const RUSH := "01S1"
const VERSION := 1

const TEXT := {
	"badge": {"zh": "+%d%% · 共 %d%%", "en": "+%d%% · %d%% total"},
	"tip": {"zh": "【暗记】×%d：在这里偷袭多削 %d%%，共削对方生命上限的 %d%%", "en": "[Marks] ×%d: an ambush here cuts %d%% more, %d%% of max Health in all"},
	"pre": {"zh": "【暗记】×%d：偷袭多削 %d%%，共削 %d%%", "en": "[Marks] ×%d: the ambush cuts %d%% more, %d%% in all"},
	"pre_off": {"zh": "【暗记】×%d：不偷袭，进场就清掉", "en": "[Marks] ×%d: no ambush, they go away when the fight starts"},
	# A2 · 抢先一步
	"key": {"zh": "抢先一步", "en": "Rush"},
	"title": {"zh": "抢先一步", "en": "Rush"},
	"lead": {"zh": "抢先偷袭削对方生命上限的 %d%%，选中的武器第一次出手提前 %s 秒。", "en": "A rushed ambush cuts %d%% of the foe's max Health. The picked weapon's first strike comes %s s sooner."},
	"plain": {"zh": "不抢先，偷袭削 %d%%。", "en": "Without the rush, the ambush cuts %d%%."},
	"pick": {"zh": "选一件武器：", "en": "Pick a weapon:"},
	"none": {"zh": "没有能抢先的武器。", "en": "No weapon can rush."},
	"confirm": {"zh": "抢先偷袭", "en": "Rush in"},
	"close": {"zh": "关闭", "en": "Close"},
	"x_not_held": {"zh": "还没有拿到这张牌。", "en": "You don't have this card."},
	"x_no_fight": {"zh": "现在没有要打的仗。", "en": "There is no fight now."},
	"x_no_ambush": {"zh": "这一场不能偷袭。", "en": "This fight can't be ambushed."},
	"x_no_use": {"zh": "偷袭次数用完了。", "en": "No ambush uses left."},
	"x_weapon": {"zh": "选的武器不行：%s", "en": "That weapon can't: %s"},
	"x_bad": {"zh": "不能这样选。", "en": "Not a valid choice."},
	"w_no_item": {"zh": "不在背包里。", "en": "Not in the bag."},
	"w_not_weapon": {"zh": "不是武器。", "en": "Not a weapon."},
	"w_called": {"zh": "要靠别的东西带动才出手。", "en": "Only strikes when something else calls it."},
	"w_passive": {"zh": "不会自己出手。", "en": "Never strikes on its own."},
	"w_not_timed": {"zh": "不是按间隔出手。", "en": "Does not strike on a timer."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


#region 本局
## 拿着暗记、现在是无信者
static func held(run: RunState) -> bool:
	return run != null and (P07FaithlessRun.holds(run, MARKS) and not P07AndreusTen.on(run))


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
## 立了偷袭旗、有记或定了抢先 → 这一场的削减由这里按「基础（抢先 20%）+ 每记 5%」一次取整做完，偷袭旗撤掉（次数早已在立旗时扣过）；
## 抢先还给 [param me] 挂上那件首次出手提前的规则。定的抢先只管这一场，不论打没打成都撤掉。返回 {used, cleared, pct, rush}
static func before_battle(run: RunState, me: CombatantSpec, enemy: CombatantSpec, type: StringName, node: MapNode) -> Dictionary:
	var out := {"used": 0, "cleared": 0, "pct": 0, "rush": 0}
	if run == null or run.andreus_rush.is_empty():
		return out
	var rush := int(run.andreus_rush.get("rush", 0))
	run.andreus_rush.erase("rush")
	var ambushed := run.skills != null and run.skills.armed.has(String(O.AMBUSH))
	if not (ambushed and rush_held(run)):
		rush = 0
	var st := state(run)
	var used := 0
	if own_normal(node, type):
		O.refresh(st, run.map)
		var got := O.on_enter(st, node.id, O.F_NORMAL, ambushed and held(run))
		out["cleared"] = int(got["cleared"])
		used = int(got["used"])
	if (used > 0 or rush != 0) and enemy != null:
		run.skills.armed.erase(String(O.AMBUSH))
		var before := enemy.max_hp
		out["pct"] = O.pct_of(rush != 0, used)
		enemy.max_hp = O.cut(enemy.max_hp, int(out["pct"]))
		out["used"] = used
		out["rush"] = rush
		if rush != 0 and me != null:
			me.set_rules.append(P07AndreusOpenerEffect.rule_for(false, rush, 0))
		st["last"] = {"node": node.id if node != null else -1, "used": used, "pct": int(out["pct"]), "hp_before": before, "hp_after": enemy.max_hp, "rush": rush}
	elif int(out["cleared"]) > 0:
		st["last"] = {"node": node.id, "used": 0, "cleared": int(out["cleared"])}
	return out
#endregion


#region 抢先一步（A2 · 01S1）
## 拿着抢先一步、现在是无信者
static func rush_held(run: RunState) -> bool:
	return run != null and (P07FaithlessRun.holds(run, RUSH) and not P07AndreusTen.on(run))


## 拿着的开场牌（表序；改信 = 空）
static func held_ids(run: RunState) -> Array:
	var out: Array = []
	for id in O.IDS:
		if run != null and (P07FaithlessRun.holds(run, id) and not P07AndreusTen.on(run)):
			out.append(id)
	return out


## 战前屏给不给「抢先一步」键：拿着牌、有偷袭技能、有一场等着打
static func rush_open(run: RunState) -> bool:
	return rush_held(run) and run.skills != null and run.skills.skill(O.AMBUSH) != null and run.events != null and not run.events.pending_battle.is_empty()


## 等着开打的这一场算几记（只有点自己的普通战斗、拿着暗记才算）
static func _marks_now(run: RunState) -> int:
	if run.events == null or run.events.pending_battle.is_empty() or String(run.events.pending_battle.get("kind", "")) == "search":
		return 0
	var node := run.events.pending_battle_node()
	return marks_on(run, node.id) if own_normal(node, StringName(String(run.events.pending_battle.get("type", "")))) else 0


## 这一场能不能抢先、用 [param uid] 抢先（[method P07AndreusOpener.plan] 的结果：why = X_*，pct = 合起来削多少，marks = 算几记）。
## [param spec] = 编好的玩家（null = 现编一份）
static func rush_plan(run: RunState, uid: int, spec: CombatantSpec = null) -> Dictionary:
	var pending: Dictionary = run.events.pending_battle if run != null and run.events != null else {}
	var uses := run.skills.uses_of(O.AMBUSH) if run != null and run.skills != null else 0
	var can := run.skills.can_use(O.AMBUSH) if run != null and run.skills != null else "?"
	var why_of := {}
	if uid != 0 and run != null:
		for row in O.picks(spec if spec != null else run.compile_player(true)):
			why_of[int(row["uid"])] = String(row["why"])
	var marks := _marks_now(run) if run != null else 0
	return O.plan(held_ids(run), O.fight_kind(pending), can == "" or uses <= 0, uses, O.C_RUSH, uid, why_of, marks)


## 选择那一块的内容：{why（这一场整体不行的字，"" = 能）, pct, plain（不抢先削多少）, rows [{uid, name, why（字，"" = 能选）}]}
static func rush_rows(run: RunState) -> Dictionary:
	var spec := run.compile_player(true)
	var base := rush_plan(run, 0, spec)
	var whole := String(base["why"])
	if whole == O.X_WEAPON:
		whole = ""     # 没选武器时的「武器不行」不算整场不行
	var marks := _marks_now(run)
	var out := {"why": why_text(base) if whole != "" else "", "pct": O.pct_of(true, marks), "plain": O.pct_of(false, marks), "marks": marks, "rows": []}
	var names := {}
	for inst in run.board.items():
		var it := inst as ItemInstance
		if it != null:
			names[it.uid] = Names.of_item(it)
	for row in O.picks(spec):
		var w := String(row["why"])
		if w == String(O.W_NOT_WEAPON):
			continue
		(out["rows"] as Array).append({"uid": int(row["uid"]), "name": String(names.get(int(row["uid"]), row["def"])), "why": weapon_text(w) if w != "" else ""})
	return out


## [method rush_plan] 的拒绝写成玩家看的字（"" = 能）
static func why_text(p: Dictionary) -> String:
	var why := String(p.get("why", ""))
	if why == O.X_OK:
		return ""
	if why == O.X_WEAPON:
		return tx("x_weapon") % weapon_text(String(p.get("weapon", "")))
	return tx("x_" + why) if TEXT.has("x_" + why) else tx("x_bad")


## 武器不能选的原因
static func weapon_text(w: String) -> String:
	return tx("w_" + w) if TEXT.has("w_" + w) else tx("w_no_item")


## 确认抢先：记下这一场用哪件（开战那一刻 [method before_battle] 接手）
static func arm(run: RunState, uid: int) -> void:
	state(run)["rush"] = uid


## 没开成战：撤掉
static func disarm(run: RunState) -> void:
	if not run.andreus_rush.is_empty():
		run.andreus_rush.erase("rush")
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
