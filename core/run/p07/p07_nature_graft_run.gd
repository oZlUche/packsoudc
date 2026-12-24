## P07-L1-11 自然接枝实战（docs/collaboration/推进/发布/P07-L1-11.md；接枝规则 docs/collaboration/推进/发布/P07-L2-05.md，
## 接入标准 docs/collaboration/推进/acceptance.md#pantheon-graft）。玩家界面叫「接枝 / Graft」。
##
## 身份是自然之神，事实只认自然自己的战记：线索 [P07NatureGraftRunClue]（`p07_nature_clue`）；接枝本身是二线 L2-05 的
## [P07NatureGraft] / [P07NatureGraftEffect]（A2 接）。
## - 出发（候选开关开着、不是教程章）建本局状态 [member RunState.nature_graft_run]；旧局没有这个键 = 原路。
## - 线索：奉自然、还没接受的一场里，第一次治疗或回复实际回上的生命按自然规则的整点给出至少两层新生（[P07NatureGraftRunClue]）：
##   来源、额定、实回、本笔新生、接枝会让出几层；真实战斗交到 [GameFlow] 时记进本局（[method receive]）。
##   满血、只得一层、加上限、轮回给的层、旧存量都不凑；预览、回放、演练碰不到这里。
## - 试用：见过线索后，下一次已有的普通选牌附「接枝」（[method offer]），按上次那笔说清自留几层、让出几层（[method preview_line]）；
##   跳过同一时机不重弹，接受本趟有效；不占三张牌、不多给一张。
##   账号发现过且开了偏好（[member MetaState.nature_share]，同 1F / L1-05 的存读）：开局拍下偏好，奉自然的普通选牌直接给「选用」。
## - 战斗里（A2）：接受后每一场，自然规则前后接 L2-05 的两条（[method P07NatureGraft.attach]）：第一次至少带来两层新生的治疗，
##   N/2（向下取整）层转给对手化作枯萎，其余留下，实回不变；没有对手接的、轮回、收割、护佑全由 L2-05 原样。
## - 发现（[method receive]）：对手实际接住正层数的枯萎（L2-05 的 found，landed > 0）才算；转出却没落层不记。记本局；结算时记进账号（[method commit]）。
## - 改信离开自然：本趟试用作废，给着的提议作废（[method on_faith]）。一战的线索与接枝只在那一战里。
## 不改治疗、新生的得层与轮回。
##
## 状态：{v, run_key, faith, prefer, clue: {reason, rated, actual, n, keep, move, guard, battle} | {}, clues, offer_window, skipped_window,
##   trial_run, seen: [战斗键], last: {battle, why, n, keep, move, landed, found} | {}, discovered, found}
class_name P07NatureGraftRun
extends RefCounted

const NATURE := &"nature"
## 线索那条战记的 effect
const CLUE_KEY := P07NatureGraftRunText.CLUE_KEY

const TEXT := {
	"title": {"zh": "可以试用【接枝】", "en": "You can try [Graft]"},
	"title_again": {"zh": "选用【接枝】", "en": "Use [Graft]"},
	"lead": {"zh": "每场第一次至少带来 2 层新生的治疗，一半新生转为对手的枯萎，其余留给自己。治疗量不变。", "en": "The first heal in each fight that brings at least 2 Renewal stacks gives half of them to the foe as Wither. You keep the rest. The heal itself is unchanged."},
	"clue": {"zh": "上次见到：%s", "en": "Last seen: %s"},
	"clue_short": {"zh": "%s实回 %s，新生 %d 层。", "en": "%s restored %s, %d Renewal stacks."},
	"preview": {"zh": "按那一笔算：自留 %d 层新生，%d 层作为枯萎交给对手。", "en": "For that heal: you keep %d Renewal stacks and %d go to the foe as Wither."},
	"note": {"zh": "接受后本趟有效；跳过不影响这次选牌。", "en": "Lasts for this run once accepted. Skipping doesn't affect this pick."},
	"accept": {"zh": "试用", "en": "Try it"},
	"use": {"zh": "选用", "en": "Use it"},
	"skip": {"zh": "跳过", "en": "Skip"},
	"last": {"zh": "上一场：%s", "en": "Last fight: %s"},
	"last_found": {"zh": "%d 层新生转给对手，对手接住 %d 层枯萎。", "en": "%d Renewal stacks went to the foe, who took %d Wither stacks."},
	"last_not_taken": {"zh": "%d 层新生转出，对手没有接住。", "en": "%d Renewal stacks went out, the foe took none."},
	"last_immune": {"zh": "对手不受枯萎，新生照常留下。", "en": "The foe is immune to Wither. Your Renewal stayed."},
	"last_none": {"zh": "没有一次治疗带来 2 层以上新生。", "en": "No heal brought 2 or more Renewal stacks."},
	"known": {"zh": "已发现【接枝】", "en": "Discovered [Graft]"},
	"join": {"zh": "奉自然时在选牌处给出", "en": "Offer it at level picks with Nature"},
}

const REASON_NOT_NATURE := "not_nature"
const REASON_STALE := "stale_window"
const REASON_SKIPPED := "skipped"
const REASON_ACCEPTED := "accepted"


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 状态
## 出发时建本局状态（候选开关开着、不是教程章才调）。[param meta] 给账号的偏好（开局拍下）
static func start(run: RunState, meta: MetaState = null) -> void:
	if run == null:
		return
	run.nature_graft_run = {"v": 1, "run_key": run.run_id, "faith": String(run.active_faith_id()), "prefer": prefer(meta), "clue": {}, "clues": 0,
		"offer_window": "", "skipped_window": "", "trial_run": "", "seen": [], "last": {}, "discovered": false, "found": ""}


## 本局建过状态（属于这一局）
static func mine(run: RunState) -> bool:
	return run != null and not run.nature_graft_run.is_empty() and String(run.nature_graft_run.get("run_key", "")) == run.run_id


## 线索开着：本局的状态、现在有效奉自然
static func clue_on(run: RunState) -> bool:
	return mine(run) and run.active_faith_id() == NATURE


## 本趟接受了接枝、还奉自然
static func active(run: RunState) -> bool:
	return clue_on(run) and String(run.nature_graft_run.get("trial_run", "")) == run.run_id


## 这一场还要不要另记线索（奉自然、还没接受）
static func clue_wanted(run: RunState) -> bool:
	return clue_on(run) and not active(run)


## 改信：离开自然 = 本趟试用停用、未答的提议作废（不追改旧战报）
static func on_faith(run: RunState) -> void:
	if not mine(run):
		return
	var faith := String(run.active_faith_id())
	if faith == String(run.nature_graft_run.get("faith", "")):
		return
	run.nature_graft_run["faith"] = faith
	if faith != String(NATURE):
		run.nature_graft_run["trial_run"] = ""
		run.nature_graft_run["offer_window"] = ""


## 读档：只认这些键和类型，坏了当没有
static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := raw as Dictionary
	if int(d.get("v", 0)) != 1 or not (d.get("run_key", null) is String):
		return {}
	var s := {"v": 1, "run_key": String(d["run_key"]), "faith": String(d.get("faith", "")),
		"prefer": typeof(d.get("prefer")) == TYPE_BOOL and bool(d["prefer"]), "clue": {}, "clues": maxi(0, int(d.get("clues", 0))),
		"offer_window": String(d.get("offer_window", "")), "skipped_window": String(d.get("skipped_window", "")),
		"trial_run": String(d.get("trial_run", "")), "seen": [], "last": {},
		"discovered": typeof(d.get("discovered")) == TYPE_BOOL and bool(d["discovered"]), "found": String(d.get("found", ""))}
	if d.get("clue", null) is Dictionary and not (d["clue"] as Dictionary).is_empty():
		s["clue"] = _clue_of(d["clue"])
	if d.get("last", null) is Dictionary and not (d["last"] as Dictionary).is_empty():
		s["last"] = _last_of(d["last"])
	for k in d.get("seen", []):
		(s["seen"] as Array).append(str(k))
	return s


static func _clue_of(c: Dictionary) -> Dictionary:
	return {"reason": String(c.get("reason", "")), "rated": int(c.get("rated", 0)), "actual": int(c.get("actual", 0)), "n": int(c.get("n", 0)),
		"keep": int(c.get("keep", 0)), "move": int(c.get("move", 0)), "guard": bool(c.get("guard", false)), "battle": String(c.get("battle", ""))}


static func _last_of(l: Dictionary) -> Dictionary:
	return {"battle": String(l.get("battle", "")), "why": String(l.get("why", "")), "n": int(l.get("n", 0)), "keep": int(l.get("keep", 0)),
		"move": int(l.get("move", 0)), "landed": int(l.get("landed", 0)), "found": bool(l.get("found", false))}
#endregion


#region 账号（同 1F / L1-05 的存读：[member MetaState.nature_share]，和结算同一次落盘）
static func discovered(meta: MetaState) -> bool:
	return meta != null and bool(meta.nature_share.get("discovered", false))


static func prefer(meta: MetaState) -> bool:
	return discovered(meta) and bool(meta.nature_share.get("prefer", false))


## 万神院自然那一行的开关：没发现不能开；成了改账号（调用方落盘）。返回改没改成
static func set_prefer(meta: MetaState, value: bool) -> bool:
	if not discovered(meta):
		return false
	meta.nature_share = {"discovered": true, "prefer": value}
	return true


## 结算：本局确实发现了、账号还没有，就记上（不动偏好）。返回这一次是不是新记下
static func commit(meta: MetaState, run: RunState) -> bool:
	if meta == null or not mine(run) or not bool(run.nature_graft_run.get("discovered", false)) or discovered(meta):
		return false
	meta.nature_share = {"discovered": true, "prefer": false}
	return true


## 本局开局时开着偏好（直接给「选用」）
static func preferred(run: RunState) -> bool:
	return mine(run) and bool(run.nature_graft_run.get("prefer", false))
#endregion


#region 线索
## 编译（[NatureCyclePerk.compile_into] 调）：接受了 = 自然规则前后接接枝（L2-05 两条）；还要线索 = 自然规则之后放一条线索规则。返回放没放
static func around_nature(rules: Array[AbilityRule], run: RunState) -> bool:
	if active(run):
		return P07NatureGraft.attach(rules)
	if not clue_wanted(run):
		return false
	return P07NatureGraftRunClue.attach(rules)


## 战记里本方的线索那条（没有 = 空）
static func clue_in(result: BattleResult) -> Dictionary:
	if result == null:
		return {}
	for raw in result.log:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("effect", "")) == CLUE_KEY:
			return e.payload
	return {}


## 一场真实战斗交到 GameFlow，按战斗键去重：还要线索 = 读线索记进本局，返回记下的线索；接受了 = 读接枝的账（[method account]）
## 记进 last、确实的发现记本局，返回这一场的账。没有 = 空
static func receive(run: RunState, result: BattleResult, battle_key: String) -> Dictionary:
	if not clue_on(run) or result == null or battle_key == "":
		return {}
	var seen: Array = run.nature_graft_run["seen"]
	if seen.has(battle_key):
		return {}     # 同一结果再收一遍：认得，不重记
	seen.append(battle_key)
	if active(run):
		var acc := account(result)
		if acc.is_empty():
			return {}
		var l := acc.duplicate()
		l["battle"] = battle_key
		run.nature_graft_run["last"] = _last_of(l)
		if bool(acc["found"]) and not bool(run.nature_graft_run.get("discovered", false)):
			run.nature_graft_run["discovered"] = true     # 对手确实接住了转去的枯萎：发现（只记第一次）
			run.nature_graft_run["found"] = battle_key
		return acc
	var p := clue_in(result)
	if p.is_empty():
		return {}
	var c := _clue_of(p)
	c["battle"] = battle_key
	run.nature_graft_run["clue"] = c
	run.nature_graft_run["clues"] = int(run.nature_graft_run.get("clues", 0)) + 1
	return c


## 一场的接枝账（本方，L2-05 的战记）：{why, n, keep, move, landed, found}；这一场没有接枝规则 = 空。
## found：转出的枯萎对手实际接住了正层数（L2-05 的 found 那条）
static func account(result: BattleResult) -> Dictionary:
	if result == null:
		return {}
	var mine_lines: Array[Dictionary] = []
	for raw in result.log:
		var e := raw as BattleEvent
		if e != null and e.side == 0 and e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == P07NatureGraft.KEY:
			var row := e.payload.duplicate()
			row["t"] = e.time
			mine_lines.append(row)
	var acc := P07NatureGraft.account(mine_lines)
	if (acc["open"] as Dictionary).is_empty() and (acc["closed"] as Dictionary).is_empty():
		return {}
	var g: Dictionary = acc["graft"]
	var landed := int(g.get("landed", 0))
	return {"why": String((acc["end"] as Dictionary).get("why", "")), "n": int(g.get("n", 0)), "keep": int(g.get("keep", 0)),
		"move": int(g.get("move", 0)), "landed": landed, "found": not (acc["found"] as Dictionary).is_empty() and landed > 0}


## 上一场的账一句（没有 = 空串）
static func last_line(run: RunState) -> String:
	if not mine(run):
		return ""
	var l: Dictionary = run.nature_graft_run.get("last", {})
	if l.is_empty():
		return ""
	if int(l["move"]) <= 0:
		return tx("last") % tx("last_immune" if String(l.get("why", "")) == P07NatureGraft.E_IMMUNE else "last_none")
	if bool(l["found"]):
		return tx("last") % (tx("last_found") % [int(l["move"]), int(l["landed"])])
	return tx("last") % (tx("last_not_taken") % int(l["move"]))


## 选牌那一块复述的线索
static func clue_line(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	return tx("clue_short") % [P07NatureGraftRunText.src_text(String(c.get("reason", ""))), P07NatureGraftRunText.num(int(c.get("actual", 0))),
		int(c.get("n", 0))]


## 按上次那一笔算的自留与让出：{n, keep, move}（没有线索或不足两层 = 空）
static func preview_of(c: Dictionary) -> Dictionary:
	if c.is_empty() or int(c.get("n", 0)) < P07NatureGraft.MIN_GAIN:
		return {}
	var parts := P07NatureGraft.split(int(c["n"]))
	return {"n": int(c["n"]), "keep": int(parts["keep"]), "move": int(parts["move"])}


## 选牌那一块的「自留几层、让出几层」一句（没有线索 = 空串）
static func preview_line(c: Dictionary) -> String:
	var p := preview_of(c)
	if p.is_empty():
		return ""
	return tx("preview") % [int(p["keep"]), int(p["move"])]
#endregion


#region 选牌
## 这次普通选牌附不附「接枝」：奉自然、还没接受、这一时机没跳过，并且见过线索或开局开着偏好。附就返回窗口键
static func offer(run: RunState) -> String:
	if not clue_on(run) or active(run):
		return ""
	if (run.nature_graft_run.get("clue", {}) as Dictionary).is_empty() and not preferred(run):
		return ""
	var w := P07SunRun.window_of(LevelModule.of(run))
	if w == "" or w == String(run.nature_graft_run.get("skipped_window", "")):
		return ""
	run.nature_graft_run["offer_window"] = w
	return w


## 跳过 / 接受（[param w] = 附上那一刻的窗口键）
static func answer(run: RunState, w: String, accept: bool) -> String:
	if not clue_on(run):
		return REASON_NOT_NATURE
	if w == "" or w != String(run.nature_graft_run.get("offer_window", "")):
		return REASON_STALE
	run.nature_graft_run["offer_window"] = ""
	if accept:
		run.nature_graft_run["trial_run"] = run.run_id
		return REASON_ACCEPTED
	run.nature_graft_run["skipped_window"] = w
	return REASON_SKIPPED
#endregion
