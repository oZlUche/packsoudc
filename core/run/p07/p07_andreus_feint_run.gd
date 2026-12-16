## P07-L1-09 · 安德烈乌斯「先手准备与 01S4」的真实战斗（[发布卡](docs/collaboration/推进/发布/P07-L1-09.md)；A1 = 01P1 先手准备）。
##
## - 谁有：明确选了无信者出征的安德烈乌斯（[P07FaithlessRun] 那份选择账）在正常质变位上拿到 01P1。改信 = 暂停（这一场不挂），
##   旧档没有选择账 = 没有。
## - 规则全照 L2-03 `010b3c92c` 的 [P07AndreusOpenerEffect]（先手段）：每一场开打起，到第一次实际失去生命前，
##   前三次自主武器命中对手依次 +3、+6、+9（加在原始伤害上，照原类型、守方倍率与防御）；完全挡下不算掉血，治疗不重开。
##   这里只把它挂到真实战斗上：[method RunState.compile_player] 编完玩家后追加 [method rule]。
## - A2 = 01S4（玩家看到的字暂写「假退」：开场裁定第 7 条，正式字缺字期间）：普通战斗的战前屏多一枚「假退」键 → 选一件这一战
##   按间隔自己出手的武器 → 确认 = 放弃这一场偷袭直接开战（[method GameFlow.feint_battle]，不扣偷袭次数，没次数也能用）。
##   开战钩子 [method before_battle] 给玩家挂一条只扣住那件的开场规则：敌人第一次直接攻击结算后立刻出手，最晚第 3 秒；
##   命中多 12（那一下没掉血多 20）；按实际出手重计间隔，原定时没有第二下。耐力、弹药照付，缺耐照原样失败。
## - 战记：[P07AndreusFeintRunText]（core/battle/faith，战斗层只认载荷字符串）。
class_name P07AndreusFeintRun
extends RefCounted

const O := preload("res://core/run/faith/p07_andreus_opener.gd")

const PREP := "01P1"
const FEINT := "01S4"


## 拿着先手准备、现在是无信者
static func prep_held(run: RunState) -> bool:
	return run != null and P07FaithlessRun.holds(run, PREP)


## 编进玩家这一场的开场规则（没有要做的 = null）
static func rule(run: RunState) -> AbilityRule:
	return P07AndreusOpenerEffect.rule_for(prep_held(run), 0, 0)


#region 假退（A2 · 01S4）
const TEXT := {
	"key": {"zh": "假退", "en": "Feint"},
	"title": {"zh": "假退", "en": "Feint"},
	"lead": {"zh": "放弃这一场偷袭，扣住一件武器：敌人第一次直接攻击之后马上出手，最晚第 %s 秒。这一下多 %d，来袭没掉血多 %d。", "en": "Skip the ambush and hold one weapon: it strikes right after the foe's first direct attack, %s s at the latest. That hit deals %d more, %d more if the attack took no Health."},
	"pick": {"zh": "选一件武器：", "en": "Pick a weapon:"},
	"none": {"zh": "没有能扣住的武器。", "en": "No weapon can be held."},
	"confirm": {"zh": "假退开战", "en": "Feint and fight"},
	"close": {"zh": "关闭", "en": "Close"},
	"x_not_held": {"zh": "还没有拿到这张牌。", "en": "You don't have this card."},
	"x_no_fight": {"zh": "现在没有要打的仗。", "en": "There is no fight now."},
	"x_not_normal": {"zh": "只有普通战斗能假退。", "en": "Only an ordinary battle allows a feint."},
	"x_locked": {"zh": "这一场已经抢先。", "en": "This fight already has a rush."},
	"x_weapon": {"zh": "选的武器不行：%s", "en": "That weapon can't: %s"},
	"x_bad": {"zh": "不能这样选。", "en": "Not a valid choice."},
	"w_no_item": {"zh": "不在背包里。", "en": "Not in the bag."},
	"where": {"zh": "%s（%d 行 %d 列）", "en": "%s (row %d, col %d)"},     # QA-Faithless-Scout 假退选件：同名按行列分（同 QA-Sun-Run 裁定 2026-12-16）
	"w_not_weapon": {"zh": "不是武器。", "en": "Not a weapon."},
	"w_called": {"zh": "要靠别的东西带动才出手。", "en": "Only strikes when something else calls it."},
	"w_passive": {"zh": "不会自己出手。", "en": "Never strikes on its own."},
	"w_not_timed": {"zh": "不是按间隔出手。", "en": "Does not strike on a timer."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 拿着 01S4、现在是无信者
static func feint_held(run: RunState) -> bool:
	return run != null and P07FaithlessRun.holds(run, FEINT)


## 拿着的开场牌（表序；改信 = 空）
static func held_ids(run: RunState) -> Array:
	var out: Array = []
	for id in O.IDS:
		if run != null and P07FaithlessRun.holds(run, id):
			out.append(id)
	return out


## 战前屏给不给「假退」键：拿着牌、等着开打的是普通战斗
static func feint_open(run: RunState) -> bool:
	return feint_held(run) and run.events != null and _kind(run) == O.F_NORMAL


static func _kind(run: RunState) -> String:
	return O.fight_kind(run.events.pending_battle) if run != null and run.events != null else O.F_NONE


## 这一场能不能假退、扣住 [param uid]（[method P07AndreusOpener.plan] 的结果；why = X_*）。[param spec] = 编好的玩家（null = 现编一份）
static func feint_plan(run: RunState, uid: int, spec: CombatantSpec = null) -> Dictionary:
	var why_of := {}
	if uid != 0 and run != null:
		for row in O.picks(spec if spec != null else run.compile_player(true)):
			why_of[int(row["uid"])] = String(row["why"])
	var uses := run.skills.uses_of(O.AMBUSH) if run != null and run.skills != null else 0
	return O.plan(held_ids(run), _kind(run), true, uses, O.C_FEINT, uid, why_of)


## 选择那一块的内容：{why（整场不行的字，"" = 能）, rows [{uid, name, label（同名带行列）, why（字，"" = 能选）}]}
static func feint_rows(run: RunState) -> Dictionary:
	var spec := run.compile_player(true)
	var base := feint_plan(run, 0, spec)
	var whole := String(base["why"])
	if whole == O.X_WEAPON:
		whole = ""     # 没选武器时的「武器不行」不算整场不行
	var out := {"why": why_text(base) if whole != "" else "", "rows": []}
	var names := {}
	var labels := {}
	for inst in run.board.items():
		var it := inst as ItemInstance
		if it != null:
			names[it.uid] = Names.of_item(it)
			labels[it.uid] = label_of(run.board, it)
	for row in O.picks(spec):
		var w := String(row["why"])
		if w == String(O.W_NOT_WEAPON):
			continue
		var uid := int(row["uid"])
		var shown := String(names.get(uid, row["def"]))
		(out["rows"] as Array).append({"uid": uid, "name": shown, "label": String(labels.get(uid, shown)), "why": weapon_text(w) if w != "" else ""})
	return out


## QA-Faithless-Scout 假退选件：给玩家看的那件的叫法。背包里同名的不止一件时带上它此刻所在的格（左上角那一格，从 1 数行、列），
## 好和背包对上。只是显示：确认、开战一律按实例编号；挪了位置重开这一块就显示新位置，原件不在了不会换成同名的另一件
static func label_of(board: GridInventory, inst: ItemInstance) -> String:
	if inst == null:
		return ""
	var shown := Names.of_item(inst)
	if board == null:
		return shown
	var same := 0
	for raw in board.items():
		var other := raw as ItemInstance
		if other != null and other.def != null and Names.of_item(other) == shown:
			same += 1
	return tx("where") % [shown, inst.origin.y + 1, inst.origin.x + 1] if same > 1 else shown


## [method feint_plan] 的拒绝写成玩家看的字（"" = 能）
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


## 确认假退：记下这一场扣住哪件（开战那一刻 [method before_battle] 接手；不存档，开战在同一次调用里）
static func arm(run: RunState, uid: int) -> void:
	run.set_meta(META, uid)


## 没开成战：撤掉
static func disarm(run: RunState) -> void:
	if run.has_meta(META):
		run.remove_meta(META)


const META := &"p07_feint_armed"


## 开战前（[method RunState] 的 before_battle 钩子）：定了假退 → 给 [param me] 挂一条只扣住那件的开场规则（先手在编进玩家的那条里）。
## 定的假退只管这一场，不论打没打成都撤掉；偷袭旗不该在（假退不扣次、直接开战），万一在也照「放弃偷袭」撤掉。返回扣住的那件（0 = 没有）
static func before_battle(run: RunState, me: CombatantSpec) -> int:
	if run == null or not run.has_meta(META):
		return 0
	var uid := int(run.get_meta(META))
	disarm(run)
	if uid == 0 or not feint_held(run) or me == null:
		return 0
	if run.skills != null:
		run.skills.armed.erase(String(O.AMBUSH))
	me.set_rules.append(P07AndreusOpenerEffect.rule_for(false, 0, uid))
	return uid
#endregion
