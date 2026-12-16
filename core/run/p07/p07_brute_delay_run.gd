## P07-L1-10 蛮神压怒实战（docs/collaboration/推进/发布/P07-L1-10.md；规则 docs/plans/2026-12-15-faith-discovery.md 第四节，
## 接入标准 docs/collaboration/推进/acceptance.md#brute-rules）。
##
## 身份是蛮神，事实只认蛮神自己的战记：线索 [P07BruteDelayRunClue]（`p07_brute_clue`）；压怒本身是二线 L2-04 的
## [P07BruteDelay] / [P07BruteDelayEffect]（A2 接）。
## - 出发（候选开关开着、不是教程章）建本局状态 [member RunState.brute_delay_run]；旧局没有这个键 = 原路。
## - 线索：奉蛮神、还没接受的一场里，这一场第一笔真实受伤带来的、至少两层的怒气（[P07BruteDelayRunClue]）：来源、失去的生命、
##   层数、散去时刻、这一笔还在时的出手和散去后的第一下；真实战斗交到 [GameFlow] 时记进本局（[method receive]）。
##   怒气计时被改、散去再生、旧上限的一场不写；预览、回放、演练碰不到这里。
## - 试用：见过线索后，下一次已有的普通选牌附「压怒」（[method offer]），按上次那笔说清立即少几层、何时回来（[method preview_line]）；
##   跳过同一时机不重弹，接受本趟有效；不占三张牌、不多给一张。
## - 改信离开蛮神：本趟试用作废，给着的提议作废（[method on_faith]）。一战的线索只在那一战里，战末不带进下一战。
## 不改怒气的得层、时长、节拍与按层增伤（A1 只看不改）。
##
## 状态：{v, run_key, faith, clue: {n, dur, end, t0, amount, src, hits, gone, next_t, battle} | {}, clues, offer_window, skipped_window,
##   trial_run, seen: [战斗键]}
class_name P07BruteDelayRun
extends RefCounted

const BRUTE := &"brute"
## 线索那条战记的 effect
const CLUE_KEY := P07BruteDelayRunText.CLUE_KEY

const TEXT := {
	"title": {"zh": "可以试用【压怒】", "en": "You can try [Held Rage]"},
	"lead": {"zh": "每场第一笔至少 2 层的怒气只先给一半，另一半等半个持续时间后进来，再持续一整段。", "en": "The first batch of at least 2 Rage stacks in each fight comes in half now. The other half comes in after half its duration and then lasts a full duration."},
	"clue": {"zh": "上次见到：%s", "en": "Last seen: %s"},
	"clue_short": {"zh": "得 %d 层怒气，%s 秒散去，期间出手 %d 次。", "en": "%d Rage stacks, gone at %s s, %d strikes meanwhile."},
	"preview": {"zh": "按那一笔算：立即少 %d 层（先有 %d 层），%d 层在 %s 秒后回来，再持续 %s 秒。", "en": "For that batch: %d fewer stacks now (%d at first). %d come back %s s later and last %s s."},
	"note": {"zh": "接受后本趟有效；跳过不影响这次选牌。", "en": "Lasts for this run once accepted. Skipping doesn't affect this pick."},
	"accept": {"zh": "试用", "en": "Try it"},
	"skip": {"zh": "跳过", "en": "Skip"},
}

const REASON_NOT_BRUTE := "not_brute"
const REASON_STALE := "stale_window"
const REASON_SKIPPED := "skipped"
const REASON_ACCEPTED := "accepted"


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 状态
## 出发时建本局状态（候选开关开着、不是教程章才调）
static func start(run: RunState) -> void:
	if run == null:
		return
	run.brute_delay_run = {"v": 1, "run_key": run.run_id, "faith": String(run.active_faith_id()), "clue": {}, "clues": 0,
		"offer_window": "", "skipped_window": "", "trial_run": "", "seen": []}


## 本局建过状态（属于这一局）
static func mine(run: RunState) -> bool:
	return run != null and not run.brute_delay_run.is_empty() and String(run.brute_delay_run.get("run_key", "")) == run.run_id


## 线索开着：本局的状态、现在有效奉蛮神
static func clue_on(run: RunState) -> bool:
	return mine(run) and run.active_faith_id() == BRUTE


## 本趟接受了压怒、还奉蛮神
static func active(run: RunState) -> bool:
	return clue_on(run) and String(run.brute_delay_run.get("trial_run", "")) == run.run_id


## 这一场还要不要另记线索（奉蛮神、还没接受）
static func clue_wanted(run: RunState) -> bool:
	return clue_on(run) and not active(run)


## 改信：离开蛮神 = 本趟试用停用、未答的提议作废（不追改旧战报）
static func on_faith(run: RunState) -> void:
	if not mine(run):
		return
	var faith := String(run.active_faith_id())
	if faith == String(run.brute_delay_run.get("faith", "")):
		return
	run.brute_delay_run["faith"] = faith
	if faith != String(BRUTE):
		run.brute_delay_run["trial_run"] = ""
		run.brute_delay_run["offer_window"] = ""


## 读档：只认这些键和类型，坏了当没有
static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := raw as Dictionary
	if int(d.get("v", 0)) != 1 or not (d.get("run_key", null) is String):
		return {}
	var s := {"v": 1, "run_key": String(d["run_key"]), "faith": String(d.get("faith", "")), "clue": {}, "clues": maxi(0, int(d.get("clues", 0))),
		"offer_window": String(d.get("offer_window", "")), "skipped_window": String(d.get("skipped_window", "")),
		"trial_run": String(d.get("trial_run", "")), "seen": []}
	if d.get("clue", null) is Dictionary and not (d["clue"] as Dictionary).is_empty():
		s["clue"] = _clue_of(d["clue"])
	for k in d.get("seen", []):
		(s["seen"] as Array).append(str(k))
	return s


static func _clue_of(c: Dictionary) -> Dictionary:
	return {"n": int(c.get("n", 0)), "dur": int(c.get("dur", 0)), "end": int(c.get("end", 0)), "t0": int(c.get("t0", 0)),
		"amount": int(c.get("amount", 0)), "src": String(c.get("src", "")), "hits": int(c.get("hits", 0)), "gone": bool(c.get("gone", false)),
		"next_t": int(c.get("next_t", -1)), "battle": String(c.get("battle", ""))}
#endregion


#region 线索
## 编译：奉蛮神、还要线索的一场，怒气规则前后放两条线索规则（[BruteRagePerk.compile_into] 调）。返回放没放
static func around_rage(rules: Array[AbilityRule], run: RunState) -> bool:
	if not clue_wanted(run):
		return false
	return P07BruteDelayRunClue.attach(rules)


## 战记里本方的线索那条（没有 = 空）
static func clue_in(result: BattleResult) -> Dictionary:
	if result == null:
		return {}
	for raw in result.log:
		var e := raw as BattleEvent
		if e != null and e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("effect", "")) == CLUE_KEY:
			return e.payload
	return {}


## 一场真实战斗交到 GameFlow：读战记里的线索，按战斗键去重记进本局。返回记下的线索（没有 = 空）
static func receive(run: RunState, result: BattleResult, battle_key: String) -> Dictionary:
	if not clue_wanted(run) or result == null or battle_key == "":
		return {}
	var seen: Array = run.brute_delay_run["seen"]
	if seen.has(battle_key):
		return {}     # 同一结果再收一遍：认得，不重记
	seen.append(battle_key)
	var p := clue_in(result)
	if p.is_empty():
		return {}
	var nx: Array = p.get("next", [])
	var c := _clue_of({"n": p.get("n", 0), "dur": p.get("dur", 0), "end": p.get("end", 0), "t0": p.get("t0", 0), "amount": p.get("amount", 0),
		"src": p.get("src", ""), "hits": (p.get("hits", []) as Array).size(), "gone": p.get("gone", false),
		"next_t": int(nx[1]) if nx.size() >= 2 else -1, "battle": battle_key})
	run.brute_delay_run["clue"] = c
	run.brute_delay_run["clues"] = int(run.brute_delay_run.get("clues", 0)) + 1
	return c


## 选牌那一块复述的线索
static func clue_line(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	return tx("clue_short") % [int(c.get("n", 0)), P07BruteDelayRunText.num(int(c.get("end", 0))), int(c.get("hits", 0))]


## 按上次那一笔算的「立即少几层、何时回来」：{now, later, due, dur}（时间是定点数；没有线索 = 空）
static func preview_of(c: Dictionary) -> Dictionary:
	if c.is_empty() or int(c.get("n", 0)) < P07BruteDelay.MIN_GAIN:
		return {}
	var parts := P07BruteDelay.split(int(c["n"]))
	var w := P07BruteDelay.times_of(0, int(c.get("dur", 0)))
	return {"now": int(parts["now"]), "later": int(parts["later"]), "due": int(w["due"]), "dur": int(c.get("dur", 0))}


## 选牌那一块的「立即少几层、何时回来」一句（没有线索 = 空串）
static func preview_line(c: Dictionary) -> String:
	var p := preview_of(c)
	if p.is_empty():
		return ""
	return tx("preview") % [int(p["later"]), int(p["now"]), int(p["later"]), P07BruteDelayRunText.num(int(p["due"])),
		P07BruteDelayRunText.num(int(p["dur"]))]
#endregion


#region 选牌
## 这次普通选牌附不附「压怒」：奉蛮神、还没接受、这一时机没跳过，并且见过线索。附就返回窗口键（同 1E / L1-05 的普通选牌时机）
static func offer(run: RunState) -> String:
	if not clue_on(run) or active(run):
		return ""
	if (run.brute_delay_run.get("clue", {}) as Dictionary).is_empty():
		return ""
	var w := P07SunRun.window_of(LevelModule.of(run))
	if w == "" or w == String(run.brute_delay_run.get("skipped_window", "")):
		return ""
	run.brute_delay_run["offer_window"] = w
	return w


## 跳过 / 接受（[param w] = 附上那一刻的窗口键）
static func answer(run: RunState, w: String, accept: bool) -> String:
	if not clue_on(run):
		return REASON_NOT_BRUTE
	if w == "" or w != String(run.brute_delay_run.get("offer_window", "")):
		return REASON_STALE
	run.brute_delay_run["offer_window"] = ""
	if accept:
		run.brute_delay_run["trial_run"] = run.run_id
		return REASON_ACCEPTED
	run.brute_delay_run["skipped_window"] = w
	return REASON_SKIPPED
#endregion
