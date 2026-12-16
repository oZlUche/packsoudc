class_name P07SunRun
extends RefCounted
## P07-L1-05 日神借明实战（docs/collaboration/推进/发布/P07-L1-05.md；规则 docs/plans/2026-12-15-faith-discovery.md 第三节）。
##
## 身份是日神，事实只认日神自己的战记：线索 [P07SunRunClue]（`p07_sun_clue`）、借明 [P07SunCarryEffect]（二线 L2-02，`p07_sun_carry`）。
## - 出发（候选开关开着、不是教程章）建本局状态 [member RunState.sun_run]；旧局没有这个键 = 原路。
## - 线索：奉日神、昼夜对照不含混的一场里，同一个真实白昼和紧随的黑夜各有一次合格的自主武器直击（[P07SunRunClue]，相位认日神规则自己的状态）；
##   真实战斗交到 [GameFlow] 时记进本局（[method receive]）。预览、回放、试摆碰不到这里。
## - 试用：见过线索后，下一次已有的普通选牌附「借明」（[method offer]）；跳过同一时机不重弹，接受本趟有效；不占三张牌、不多给一张。
##   账号发现过且开了偏好（[member MetaState.sun_share]，同 1F 的存读）：开局拍下偏好，奉日神的普通选牌直接给「选用」，不用再见一次线索。
## - 战前：试用生效时战前屏给「借明」（[method receivers]）：本战能接收的武器（自己按节拍出手的），只能选一件；未选、目标失效或
##   这一场昼夜含混（永昼永夜、重合、日落停表）就照原路，说明原因。确认（[method submit]）绑到这一场；开战锁定（[method arm]），换了对手不算。
## - 战斗里：锁定的一场，日神规则之后接 [method P07SunCarryEffect.rule_for]（[constant LIVE] 关着 = 只预览、不改伤害）。
## - 发现：真实夜击因差额对目标有确实的正变化（[method P07SunCarry.account] 的 discovered），记本局；结算时记进账号（[method commit]），
##   和结算同一次落盘，已记过不重记。
## - 改信离开日神：本趟试用、已定和锁定的作废，给着的提议作废（[method on_faith]）。
## 不改相位速度、暴击公式、火伤、其他神。
##
## 状态：{v, run_key, faith, prefer, clue: {day_uid, day_name, day_t, night_uid, night_name, night_t, battle} | {}, clues, offer_window,
##   skipped_window, trial_run, seen: [战斗键], plan: {battle, uid, name} | {}, armed: 同形 | {}, last: {battle, given, cashed, lapsed, gain, loss, sure, dry} | {},
##   discovered, found}

const SUN := &"sun"
## 借明真的改伤害（第一段只预览：false）
const LIVE := true
## 线索那条战记的 effect
const CLUE_KEY := P07SunRunText.CLUE_KEY

const TEXT := {
	"title": {"zh": "可以试用【借明】", "en": "You can try [Borrowed Light]"},
	"title_again": {"zh": "选用【借明】", "en": "Use [Borrowed Light]"},
	"lead": {"zh": "白昼里第一次直击让出基础白昼增伤，随后的黑夜里由你选的那件武器第一次直击取回同一笔伤害。没有打中就失去。黑夜急速不变。", "en": "The first direct hit of each day gives up the basic day damage. In the night right after, the first direct hit of the weapon you pick takes the same damage back. Miss, and it is lost. Night haste is unchanged."},
	"clue": {"zh": "上次见到：%s", "en": "Last seen: %s"},
	"note": {"zh": "接受后本趟有效；跳过不影响这次选牌。", "en": "Lasts for this run once accepted. Skipping doesn't affect this pick."},
	"accept": {"zh": "试用", "en": "Try it"},
	"use": {"zh": "选用", "en": "Use it"},
	"skip": {"zh": "跳过", "en": "Skip"},
	"plan_title": {"zh": "日神 · 借明", "en": "Sun · Borrowed Light"},
	"plan_lead": {"zh": "选一件这一战能在夜里出手的武器。白昼让出 %s%% 增伤，等它在夜里打中。", "en": "Pick one weapon that strikes on its own in the night. The day gives up %s%% damage until it hits in the night."},
	"pick": {"zh": "接收的武器", "en": "Weapon to take it"},
	"none": {"zh": "背包里没有这一战能接收的武器，本场照原路。", "en": "No weapon here can take it. This fight stays as usual."},
	"confirm": {"zh": "确认借明", "en": "Confirm"},
	"set": {"zh": "这一场已定：%s 在夜里取回。开战时锁定。", "en": "Set for this fight: %s takes it back at night. Locked when the fight starts."},
	"cancel": {"zh": "取消借明", "en": "Cancel"},
	"close": {"zh": "收起", "en": "Close"},
	"key": {"zh": "借明", "en": "Borrow"},
	"key_set": {"zh": "借明：%s", "en": "Borrow: %s"},
	"where": {"zh": "%s（%d 行 %d 列）", "en": "%s (row %d, col %d)"},     # QA-Sun-Run 同名辨认：措辞为草稿
	"last": {"zh": "上一场：让出 %s，取回 %s，对目标多造成 %s。", "en": "Last fight: gave up %s, took back %s, %s more to the target."},
	"known": {"zh": "已发现【借明】", "en": "Discovered [Borrowed Light]"},
	"join": {"zh": "奉日神时在选牌处给出", "en": "Offer it at level picks with the Sun"},
}

const REASON_OFF := "off"
const REASON_NOT_SUN := "not_sun"
const REASON_STALE := "stale_window"
const REASON_SKIPPED := "skipped"
const REASON_ACCEPTED := "accepted"
const REASON_NO_BATTLE := "no_battle"
const REASON_SET := "set"


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 状态
## 出发时建本局状态（候选开关开着、不是教程章才调）。[param meta] 给账号的偏好（开局拍下，之后改偏好不追改在途远征）
static func start(run: RunState, meta: MetaState = null) -> void:
	if run == null:
		return
	run.sun_run = {"v": 1, "run_key": run.run_id, "faith": String(run.active_faith_id()), "prefer": prefer(meta), "clue": {}, "clues": 0,
		"offer_window": "", "skipped_window": "", "trial_run": "", "seen": [], "plan": {}, "armed": {}, "last": {}, "discovered": false, "found": ""}


## 本局建过状态（属于这一局）
static func mine(run: RunState) -> bool:
	return run != null and not run.sun_run.is_empty() and String(run.sun_run.get("run_key", "")) == run.run_id


## 线索开着：本局的状态、现在有效奉日神
static func clue_on(run: RunState) -> bool:
	return mine(run) and run.active_faith_id() == SUN


## 本趟接受了借明、还奉日神
static func active(run: RunState) -> bool:
	return clue_on(run) and String(run.sun_run.get("trial_run", "")) == run.run_id


## 这一场还要不要另记线索（奉日神、还没接受；接受了线索就没用了）
static func clue_wanted(run: RunState) -> bool:
	return clue_on(run) and not active(run)


## 改信：离开日神 = 本趟试用停用、已定和锁定的作废、未答的提议作废（不追改旧战报）
static func on_faith(run: RunState) -> void:
	if not mine(run):
		return
	var faith := String(run.active_faith_id())
	if faith == String(run.sun_run.get("faith", "")):
		return
	run.sun_run["faith"] = faith
	if faith != String(SUN):
		run.sun_run["trial_run"] = ""
		run.sun_run["offer_window"] = ""
		run.sun_run["plan"] = {}
		run.sun_run["armed"] = {}


## 读档：只认这些键和类型，坏了当没有
static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := raw as Dictionary
	if int(d.get("v", 0)) != 1 or not (d.get("run_key", null) is String):
		return {}
	var s := {"v": 1, "run_key": String(d["run_key"]), "faith": String(d.get("faith", "")), "prefer": typeof(d.get("prefer")) == TYPE_BOOL and bool(d["prefer"]),
		"clue": {}, "clues": maxi(0, int(d.get("clues", 0))), "offer_window": String(d.get("offer_window", "")),
		"skipped_window": String(d.get("skipped_window", "")), "trial_run": String(d.get("trial_run", "")), "seen": [],
		"plan": _plan_of(d.get("plan", {})), "armed": {}, "last": {}, "discovered": typeof(d.get("discovered")) == TYPE_BOOL and bool(d["discovered"]),
		"found": String(d.get("found", ""))}
	if d.get("clue", null) is Dictionary and not (d["clue"] as Dictionary).is_empty():
		var c: Dictionary = d["clue"]
		s["clue"] = {"day_uid": int(c.get("day_uid", 0)), "day_name": String(c.get("day_name", "")), "day_t": int(c.get("day_t", 0)),
			"night_uid": int(c.get("night_uid", 0)), "night_name": String(c.get("night_name", "")), "night_t": int(c.get("night_t", 0)),
			"battle": String(c.get("battle", ""))}
	if d.get("last", null) is Dictionary and not (d["last"] as Dictionary).is_empty():
		var l: Dictionary = d["last"]
		s["last"] = {"battle": String(l.get("battle", "")), "given": int(l.get("given", 0)), "cashed": int(l.get("cashed", 0)),
			"lapsed": int(l.get("lapsed", 0)), "gain": int(l.get("gain", 0)), "loss": int(l.get("loss", 0)),
			"sure": bool(l.get("sure", true)), "dry": bool(l.get("dry", false))}
	for k in d.get("seen", []):
		(s["seen"] as Array).append(String(k))
	return s


static func _plan_of(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return {}
	var d := raw as Dictionary
	return {"battle": String(d.get("battle", "")), "uid": int(d.get("uid", 0)), "name": String(d.get("name", ""))}
#endregion


#region 账号（同 1F 的存读：[member MetaState.sun_share]，和结算同一次落盘）
static func discovered(meta: MetaState) -> bool:
	return meta != null and bool(meta.sun_share.get("discovered", false))


static func prefer(meta: MetaState) -> bool:
	return discovered(meta) and bool(meta.sun_share.get("prefer", false))


## 万神院日神那一行的开关：没发现不能开；成了改账号（调用方落盘）。返回改没改成
static func set_prefer(meta: MetaState, value: bool) -> bool:
	if not discovered(meta):
		return false
	meta.sun_share = {"discovered": true, "prefer": value}
	return true


## 结算：本局确实发现了、账号还没有，就记上（不动偏好）。返回这一次是不是新记下
static func commit(meta: MetaState, run: RunState) -> bool:
	if meta == null or not mine(run) or not bool(run.sun_run.get("discovered", false)) or discovered(meta):
		return false
	meta.sun_share = {"discovered": true, "prefer": false}
	return true


## 本局开局时开着偏好（直接给「选用」）
static func preferred(run: RunState) -> bool:
	return mine(run) and bool(run.sun_run.get("prefer", false))
#endregion


#region 线索与战记
## 一场真实战斗交到 GameFlow：读战记里的线索与借明（本方的），按战斗键去重记进本局。返回这一场借明的账（没有 = 空）
static func receive(run: RunState, result: BattleResult, battle_key: String) -> Dictionary:
	if not clue_on(run) or result == null or battle_key == "":
		return {}
	var seen: Array = run.sun_run["seen"]
	if seen.has(battle_key):
		return {}     # 同一结果再收一遍：认得，不重记
	seen.append(battle_key)
	for raw in result.log:
		var e := raw as BattleEvent
		if e == null or e.name != BattleEvent.EFFECT_RESOLVED or e.side != 0 or String(e.payload.get("effect", "")) != CLUE_KEY:
			continue
		var c := {"day_uid": int(e.payload.get("day_uid", 0)), "day_t": int(e.payload.get("day_t", 0)),
			"night_uid": int(e.payload.get("night_uid", 0)), "night_t": int(e.payload.get("night_t", 0)), "battle": battle_key}
		c["day_name"] = _name(run, int(c["day_uid"]))
		c["night_name"] = _name(run, int(c["night_uid"]))
		run.sun_run["clue"] = c
		run.sun_run["clues"] = int(run.sun_run.get("clues", 0)) + 1
		break
	var mine_lines: Array = []
	for row in P07SunCarry.lines_of(result.log):
		mine_lines.append(row)
	if mine_lines.is_empty():
		return {}
	var acc := P07SunCarry.account(mine_lines)
	run.sun_run["last"] = {"battle": battle_key, "given": int(acc["given"]), "cashed": int(acc["cashed"]), "lapsed": int(acc["lapsed"]),
		"gain": int(acc["gain"]), "loss": int(acc["loss"]), "sure": bool(acc["sure"]), "dry": bool(acc["dry"])}
	if bool(acc["discovered"]) and not bool(run.sun_run.get("discovered", false)):
		run.sun_run["discovered"] = true     # 真实夜击因差额对目标有确实的正变化：发现（只记第一次）
		run.sun_run["found"] = battle_key
	return acc


static func _name(run: RunState, uid: int) -> String:
	var inst := run.board.get_item(uid) if run != null and run.board != null and uid > 0 else null
	return Names.of_item(inst) if inst != null and inst.def != null else "?"


## 选牌那一块复述的线索
static func clue_line(c: Dictionary) -> String:
	return P07SunRunText.tx("clue_log") % [String(c.get("day_name", "?")), String(c.get("night_name", "?"))] if not c.is_empty() else ""


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return P07SunRunText.num(v)


## 战记的一句（[P07SunRunText.log_text]）
static func log_text(p: Dictionary, name_of: Callable) -> String:
	return P07SunRunText.log_text(p, name_of)
#endregion


#region 选牌
## 普通选牌时机的窗口键（同 1E：第几次普通选牌；质变、初种、改信重选不算）。不是普通选牌返回空串
static func window_of(level: LevelModule) -> String:
	if level == null:
		return ""
	var pick := level.current_pick()
	if pick.is_empty() or bool(pick.get("qual", false)) or bool(pick.get("seed", false)) or bool(pick.get("convert", false)):
		return ""
	return "pick|%d" % level.picks_done


## 这次普通选牌附不附「借明」：奉日神、还没接受、这一时机没跳过，并且见过线索或开局开着偏好。附就返回窗口键
static func offer(run: RunState) -> String:
	if not clue_on(run) or active(run):
		return ""
	if (run.sun_run.get("clue", {}) as Dictionary).is_empty() and not preferred(run):
		return ""
	var w := window_of(LevelModule.of(run))
	if w == "" or w == String(run.sun_run.get("skipped_window", "")):
		return ""
	run.sun_run["offer_window"] = w
	return w


## 跳过 / 接受（[param w] = 附上那一刻的窗口键）
static func answer(run: RunState, w: String, accept: bool) -> String:
	if not clue_on(run):
		return REASON_NOT_SUN
	if w == "" or w != String(run.sun_run.get("offer_window", "")):
		return REASON_STALE
	run.sun_run["offer_window"] = ""
	if accept:
		run.sun_run["trial_run"] = run.run_id
		return REASON_ACCEPTED
	run.sun_run["skipped_window"] = w
	return REASON_SKIPPED
#endregion


#region 战前
## 本战（此刻的摆法与牌）能不能借明、哪些武器能接收：{why: 这一场整体的原因（"" = 能）, basic, rows: [{uid, name, why}]}。
## 只读：编译一份预览（不开战、不动随机数）
static func receivers(run: RunState) -> Dictionary:
	var out := {"why": String(P07SunCarry.R_NO_SUN), "basic": 0.0, "rows": []}
	if run == null or run.board == null:
		return out
	var who := CombatantRuntime.from_spec(run.compile_player(true), 0)
	var perk := _perk(run)
	var basic := P07SunCarry.basic(perk) if perk != null else 0.0
	out["basic"] = basic
	var s := P07SunCarry.sun_of(who)
	out["why"] = String(P07SunCarry.refusal(s.get("effect", null) as SunCycle, basic)) if perk != null else String(P07SunCarry.R_NO_SUN)
	var rows: Array = []
	for inst in run.board.items():
		var it := inst as ItemInstance
		if it == null or it.def == null or not who.item_base.has(it.uid) or not who.tags_of(it.uid).has(&"weapon"):
			continue
		rows.append({"uid": it.uid, "name": Names.of_item(it), "label": label_of(run.board, it), "why": String(P07SunCarry.receiver_why(who, it.uid))})
	out["rows"] = rows
	return out


## 给玩家看的那件的叫法：背包里同名的不止一件时带上它此刻所在的格（左上角那一格，从 1 数行、列），好和背包对上。
## 只是显示：绑定、存档、核对一律按实例编号，挪了位置下次显示新位置，原件不在了不会换成同名的另一件
static func label_of(board: GridInventory, inst: ItemInstance) -> String:
	if inst == null:
		return ""
	var shown := Names.of_item(inst)
	var same := 0
	if board != null:
		for other in board.items():
			if other is ItemInstance and Names.of_item(other) == shown:
				same += 1
	if same <= 1:
		return shown
	return tx("where") % [shown, inst.origin.y + 1, inst.origin.x + 1]


## 已定的那件此刻的叫法（[method plan_now] 空 = 空串）
static func plan_label(run: RunState) -> String:
	var p := plan_now(run)
	if p.is_empty():
		return ""
	return label_of(run.board, run.board.get_item(int(p.get("uid", 0))))


## 这一局神坛里日神的核心 perk（没奉日神 = null）
static func _perk(run: RunState) -> SunCyclePerk:
	var altar := AltarModule.of(run) if run != null else null
	for p in (altar.perks() if altar != null else []):
		if p is SunCyclePerk and (p as SunCyclePerk).part == 0:
			return p as SunCyclePerk
	return null


## 待打的这一场的标识（点 + 对手内容）；没有待打的 = 空串
static func pending_key(run: RunState) -> String:
	if run == null or run.events == null or run.events.pending_battle.is_empty():
		return ""
	var pb: Dictionary = run.events.pending_battle
	var canon := JSON.stringify(JSON.parse_string(JSON.stringify(pb.get("content", {}))))     # 存读后数字成了浮点：先过一遍再比
	return "%d|%d" % [int(pb.get("node", -1)), hash(canon)]


## 战前确认借明：按此刻的摆法核对，合法就把接收的武器绑到这一场。返回原因（[constant REASON_SET] = 定了；否则 P07SunCarry 的原因）
static func submit(run: RunState, uid: int) -> String:
	if not active(run):
		return REASON_OFF
	var key := pending_key(run)
	if key == "":
		return REASON_NO_BATTLE
	var r := receivers(run)
	if String(r["why"]) != "":
		return String(r["why"])
	for row in r["rows"]:
		if int(row["uid"]) == uid:
			if String(row["why"]) != "":
				return String(row["why"])
			run.sun_run["plan"] = {"battle": key, "uid": uid, "name": String(row["name"])}
			return REASON_SET
	return String(P07SunCarry.R_RECEIVER_GONE)


## 取消（不消耗）
static func cancel(run: RunState) -> void:
	if mine(run):
		run.sun_run["plan"] = {}


## 这一场已定的借明（对手换了、那件不在了 = 不算，返回空）
static func plan_now(run: RunState) -> Dictionary:
	if not active(run):
		return {}
	var p: Dictionary = run.sun_run.get("plan", {})
	if p.is_empty() or String(p.get("battle", "")) != pending_key(run) or run.board == null or run.board.get_item(int(p.get("uid", 0))) == null:
		return {}
	return p


## 开战那一刻锁定：已定的、还是这一场的 → 记进 armed（编译时 [SunCyclePerk] 接借明那一条）；别的一律清掉
static func arm(run: RunState) -> Dictionary:
	if not mine(run):
		return {}
	var p := plan_now(run)
	run.sun_run["plan"] = {}
	run.sun_run["armed"] = p.duplicate()
	return p


## 正在打的这一场锁定的借明（没有 = 空）
static func armed(run: RunState) -> Dictionary:
	if not active(run):
		return {}
	return run.sun_run.get("armed", {})


## 一场打完（不管有没有交到 [method receive]）：锁定作废
static func disarm(run: RunState) -> void:
	if mine(run):
		run.sun_run["armed"] = {}


## 编译：日神规则之后接什么（[SunCyclePerk.compile_into] 调；[param basic_pct] = 这一局日神核心的基础昼增量）。没有 = null
static func rule_after_sun(run: RunState, basic_pct: float) -> AbilityRule:
	var a := armed(run)
	if not a.is_empty():
		return P07SunCarryEffect.rule_for(int(a["uid"]), basic_pct, not LIVE)
	if clue_wanted(run):
		return P07SunRunClue.rule_for(basic_pct)
	return null


## 上一场的账一句（战前屏写；没有 = 空串）
static func last_line(run: RunState) -> String:
	if not mine(run):
		return ""
	var l: Dictionary = run.sun_run.get("last", {})
	if l.is_empty():
		return ""
	return tx("last") % [num(int(l["given"])), num(int(l["cashed"])), num(int(l["gain"]))] + (P07SunRunText.tx("preview") if bool(l["dry"]) else "")
#endregion
