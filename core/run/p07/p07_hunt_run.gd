class_name P07HuntRun
extends RefCounted
## P07-L1-03 狩猎分标实战（docs/collaboration/推进/发布/P07-L1-03.md）· 第一段：原拆解线索与战前选择预览。
##
## 身份是狩猎，事实只认狩猎自己的战记（`hunt_clue`），不借也不冒充大地的事件或状态。
## - 出发（候选开关开着、不是教程章）建本局状态 [member RunState.hunt_run]；旧局没有这个键 = 原路。
## - 线索：奉狩猎、拆解第一档落下那一下（[HuntDismantle] 的 `hunt_clue`），战记里写拆的是什么、实际多少、还有什么可拆；
##   真实战斗交到 [GameFlow] 时记进本局（[method receive]）。只有一个目标也算见过线索。预览、回放、试摆都碰不到这里。
## - 试用：见过线索后，下一次已有的普通选牌附「分标」（[method offer]），跳过同一时机不重弹，接受本趟有效；不占三张牌、不多给一张。
## - 战前：试用生效时战前屏给「分标」选择预览（[method plan]）：主目标照原推荐，另选一个不同的、对手实有的副目标，列清保留与放弃。
##   确认（[method submit]）把副目标绑到这一场（待打的点 + 对手内容），取消不消耗；开战那一刻锁定（[method arm]），换了对手就不算数。
## - 第二段（接二线 L2-01 的纯判定 [P07HuntSplit]）：锁定的那一场，狩猎拆解换成 [P07HuntRunSplit]：第二档副目标还在 = 改落副目标第一档，
##   否则照原加深；战记给两个目标各自的实际值。真实战斗交来时，改落副目标且真的拆掉了东西才记「发现」（[method receive]）。
## - 改信离开狩猎：本趟试用停用、未答的提议作废（[method on_faith]）。
## 不改原计点、敌人定义、其他神、公共伤害公式，不动随机流。
##
## 状态：{v, run_key, faith, clue: {mark, value, others, battle} | {}, clues: int, offer_window, skipped_window, trial_run, seen: [事件键],
##   plan: {battle, primary, secondary} | {}（战前确认的），armed: 同形 | {}（开战锁定的这一场），splits: int, discovered: bool, found: 战斗键}

const HUNT := &"hunt"
## 战前选择能不能确认（二线 L2-01 判定接通前是 false，只能预览）
const SUBMIT_OPEN := true

const TEXT := {
	"title": {"zh": "可以试用【分标】", "en": "You can try [Split the Mark]"},
	"lead": {"zh": "第二档不再加深主目标，改拆对手另一样本领的第一档。战前选副目标。", "en": "The second stage no longer deepens the main mark. It takes apart stage 1 of another of the foe's abilities instead. Pick the second mark before the fight."},
	"clue": {"zh": "上次见到：%s", "en": "Last seen: %s"},
	"note": {"zh": "接受后本趟有效；跳过不影响这次选牌。", "en": "Lasts for this run once accepted. Skipping doesn't affect this pick."},
	"accept": {"zh": "试用", "en": "Try it"},
	"skip": {"zh": "跳过", "en": "Skip"},
	"plan_title": {"zh": "狩猎 · 分标", "en": "Hunt · Split the Mark"},
	"main": {"zh": "主目标：%s", "en": "Main mark: %s"},
	"second": {"zh": "副目标", "en": "Second mark"},
	"keep": {"zh": "保留：%s第一档（第 %d 点）", "en": "Keep: %s stage 1 (point %d)"},
	"give": {"zh": "放弃：%s第二档的加深（第 %d 点）", "en": "Give up: deeper %s at stage 2 (point %d)"},
	"get": {"zh": "改为：%s第一档（第 %d 点）", "en": "Instead: %s stage 1 (point %d)"},
	"only_one": {"zh": "这名对手没有第二种可拆的本领，本场照原拆解。", "en": "This foe has nothing else to take apart. This fight uses the usual Dismantle."},
	"exposed_only": {"zh": "这名对手只能拆成暴露，本场照原拆解。", "en": "This foe can only be Exposed. This fight uses the usual Dismantle."},
	"confirm": {"zh": "确认分标", "en": "Confirm split"},
	"pending": {"zh": "本场仍照原拆解。", "en": "This fight still uses the usual Dismantle."},
	"key": {"zh": "分标", "en": "Split"},
	"key_set": {"zh": "分标：%s", "en": "Split: %s"},
	"close": {"zh": "收起", "en": "Close"},
	# QA-Hunt-Split（验收 hunt-events 定稿）：确认后那句，目标名随选择替换
	"set": {"zh": "本场已选【%s】为副目标，开战时锁定。", "en": "Second target for this battle: %s. Locked when battle starts."},
	"cancel": {"zh": "取消分标", "en": "Cancel split"},
}

const REASON_OK := "ok"
const REASON_OFF := "off"
const REASON_NOT_HUNT := "not_hunt"
const REASON_STALE := "stale_window"
const REASON_SKIPPED := "skipped"
const REASON_ACCEPTED := "accepted"
const REASON_ONLY_ONE := "only_one"
const REASON_EXPOSED_ONLY := "exposed_only"
const REASON_SAME := "same"
const REASON_NOT_OPEN := "not_open"
const REASON_NO_BATTLE := "no_battle"
const REASON_SET := "set"


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 状态
## 出发时建本局状态（候选开关开着、不是教程章才调）
static func start(run: RunState) -> void:
	if run == null:
		return
	run.hunt_run = {"v": 1, "run_key": run.run_id, "faith": String(run.active_faith_id()), "clue": {}, "clues": 0,
		"offer_window": "", "skipped_window": "", "trial_run": "", "seen": [], "plan": {}, "armed": {}, "splits": 0, "discovered": false, "found": ""}


## 本局建过状态（属于这一局）
static func mine(run: RunState) -> bool:
	return run != null and not run.hunt_run.is_empty() and String(run.hunt_run.get("run_key", "")) == run.run_id


## 线索开着：本局的状态、现在有效奉狩猎
static func clue_on(run: RunState) -> bool:
	return mine(run) and run.active_faith_id() == HUNT


## 本趟接受了分标试用、还奉狩猎
static func active(run: RunState) -> bool:
	return clue_on(run) and String(run.hunt_run.get("trial_run", "")) == run.run_id


## 改信：离开狩猎 = 本趟试用停用、未答的提议作废（不追改旧战报）
static func on_faith(run: RunState) -> void:
	if not mine(run):
		return
	var faith := String(run.active_faith_id())
	if faith == String(run.hunt_run.get("faith", "")):
		return
	run.hunt_run["faith"] = faith
	if faith != String(HUNT):
		run.hunt_run["trial_run"] = ""
		run.hunt_run["offer_window"] = ""
		run.hunt_run["plan"] = {}
		run.hunt_run["armed"] = {}


static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := raw as Dictionary
	if int(d.get("v", 0)) != 1 or not (d.get("run_key", null) is String):
		return {}
	var s := {"v": 1, "run_key": String(d["run_key"]), "faith": String(d.get("faith", "")), "clue": {}, "clues": maxi(0, int(d.get("clues", 0))),
		"offer_window": String(d.get("offer_window", "")), "skipped_window": String(d.get("skipped_window", "")),
		"trial_run": String(d.get("trial_run", "")), "seen": [], "plan": _plan_of(d.get("plan", {})), "armed": {},
		"splits": maxi(0, int(d.get("splits", 0))), "discovered": bool(d.get("discovered", false)), "found": String(d.get("found", ""))}
	if d.get("clue", null) is Dictionary and not (d["clue"] as Dictionary).is_empty():
		var c: Dictionary = d["clue"]
		var others: Array = []
		for x in c.get("others", []):
			others.append(String(x))
		s["clue"] = {"mark": String(c.get("mark", "")), "value": int(c.get("value", 0)), "others": others, "battle": String(c.get("battle", ""))}
	for k in d.get("seen", []):
		(s["seen"] as Array).append(String(k))
	return s


static func _plan_of(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return {}
	var d := raw as Dictionary
	return {"battle": String(d.get("battle", "")), "primary": String(d.get("primary", "")), "secondary": String(d.get("secondary", ""))}
#endregion


#region 线索
## 一场真实战斗交到 GameFlow：读战记里的 `hunt_clue`（本方那条），按战斗键去重记进本局。返回这一场的线索（没有 = 空）
static func receive(run: RunState, result: BattleResult, battle_key: String) -> Dictionary:
	if not clue_on(run) or result == null or battle_key == "":
		return {}
	var seen: Array = run.hunt_run["seen"]
	if seen.has(battle_key):
		return run.hunt_run["clue"] if String((run.hunt_run["clue"] as Dictionary).get("battle", "")) == battle_key else {}     # 同一结果再收一遍：认得，不重记
	var got := {}
	for raw in result.log:
		var e := raw as BattleEvent
		if e == null or e.name != BattleEvent.EFFECT_RESOLVED or e.side != 0:
			continue
		var key := String(e.payload.get("key", ""))
		if key == HuntDismantle.CLUE_KEY and got.is_empty():
			got = {"mark": String(e.payload.get("mark", "")), "value": int(e.payload.get("value", 0)),
				"others": (e.payload.get("others", []) as Array).map(func(x) -> String: return String(x)), "battle": battle_key}
		elif key == HuntDismantle.SPLIT_KEY:
			run.hunt_run["splits"] = int(run.hunt_run.get("splits", 0)) + 1
			# QA-Hunt-Split：副目标实扣为正才算（不足 1 点的残甲按定点精度 `exact` 也算），空甲零变化不算
			var real := int(e.payload.get("value", 0)) > 0 or float(e.payload.get("exact", 0.0)) > 0.0
			if String(e.payload.get("kind", "")) == P07HuntSplit.D_REPLACE and real and not bool(run.hunt_run.get("discovered", false)):
				run.hunt_run["discovered"] = true     # 改落副目标、真的拆掉了东西：发现（只记第一次）
				run.hunt_run["found"] = battle_key
	seen.append(battle_key)
	if not got.is_empty():
		run.hunt_run["clue"] = got
		run.hunt_run["clues"] = int(run.hunt_run.get("clues", 0)) + 1
	return got


## 战记里那一句（同 [method HuntDismantle.clue_text]），给选牌那一块复述
static func clue_line(c: Dictionary) -> String:
	return HuntDismantle.clue_text(c) if not c.is_empty() else ""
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


## 这次普通选牌附不附「分标」：见过线索、奉狩猎、还没接受、这一时机没跳过。附就返回窗口键
static func offer(run: RunState) -> String:
	if not clue_on(run) or (run.hunt_run.get("clue", {}) as Dictionary).is_empty():
		return ""
	if String(run.hunt_run.get("trial_run", "")) == run.run_id:
		return ""
	var w := window_of(LevelModule.of(run))
	if w == "" or w == String(run.hunt_run.get("skipped_window", "")):
		return ""
	run.hunt_run["offer_window"] = w
	return w


## 跳过 / 接受（[param w] = 附上那一刻的窗口键）
static func answer(run: RunState, w: String, accept: bool) -> String:
	if not clue_on(run):
		return REASON_NOT_HUNT
	if w == "" or w != String(run.hunt_run.get("offer_window", "")):
		return REASON_STALE
	run.hunt_run["offer_window"] = ""
	if accept:
		run.hunt_run["trial_run"] = run.run_id
		return REASON_ACCEPTED
	run.hunt_run["skipped_window"] = w
	return REASON_SKIPPED
#endregion


#region 战前
## 战前「分标」选择预览：对手（编译后的单位）此刻实有的本领里，主目标照原推荐（[method HuntDismantle.recommended]），
## 副目标从其余实有的护甲 / 恢复 / 攻击节奏里挑（暴露只是兜底，不算）。[param second] 空 = 默认第一个。
## 返回 {reason, main, second, options, keep, give, get, stage1, stage2}
static func plan(foe: CombatantRuntime, second: String = "", stage1: int = 3, stage2: int = 6) -> Dictionary:
	var out := {"reason": REASON_OFF, "main": "", "second": "", "options": [], "stage1": stage1, "stage2": stage2}
	if foe == null:
		return out
	var main := String(HuntDismantle.recommended(foe))
	out["main"] = main
	if main == String(HuntDismantle.EXPOSED):
		out["reason"] = REASON_EXPOSED_ONLY
		return out
	var opts: Array = HuntDismantle.others(StringName(main), foe)
	out["options"] = opts
	if opts.is_empty():
		out["reason"] = REASON_ONLY_ONE
		return out
	if second == main:
		out["reason"] = REASON_SAME
		return out
	out["second"] = second if opts.has(second) else String(opts[0])
	out["reason"] = REASON_OK
	return out


## 这一局狩猎拆解的两档点数（神坛里那条基础拆解；没有 = 默认 3 / 6）
static func stages(run: RunState) -> Vector2i:
	var altar := AltarModule.of(run) if run != null else null
	for p in (altar.perks() if altar != null else []):
		if p is HuntDismantlePerk and (p as HuntDismantlePerk).part == 0:
			return Vector2i((p as HuntDismantlePerk).stage1, (p as HuntDismantlePerk).stage2)
	return Vector2i(3, 6)


## 战前那一场的对手（编译后的单位，只读；不开战、不动随机数）。没有待打的仗 = null
static func foe_of(run: RunState) -> CombatantRuntime:
	var spec := run.events.pending_battle_spec() if run != null and run.events != null else null
	return CombatantRuntime.from_spec(spec, 1) if spec != null else null


## 预览的几行：主目标、保留、放弃、改为（没有第二种本领 / 只能暴露各一句）
static func plan_lines(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var main := String(p.get("main", ""))
	if main == "":
		return out
	out.append(tx("main") % _mark(main))
	match String(p.get("reason", "")):
		REASON_ONLY_ONE:
			out.append(tx("only_one"))
		REASON_EXPOSED_ONLY:
			out.append(tx("exposed_only"))
		REASON_OK:
			out.append(tx("keep") % [_mark(main), int(p["stage1"])])
			out.append(tx("give") % [_mark(main), int(p["stage2"])])
			out.append(tx("get") % [_mark(String(p["second"])), int(p["stage2"])])
	return out


static func _mark(m: String) -> String:
	return UiText.t("hunt.mark_" + m)


## 待打的这一场的标识（点 + 对手内容）；没有待打的 = 空串
static func pending_key(run: RunState) -> String:
	if run == null or run.events == null or run.events.pending_battle.is_empty():
		return ""
	var pb: Dictionary = run.events.pending_battle
	return "%d|%d" % [int(pb.get("node", -1)), hash(JSON.stringify(pb.get("content", {})))]


## 战前确认分标：按对手此刻的本领核对，合法就把副目标绑到这一场。返回原因（[constant REASON_SET] = 定了）
static func submit(run: RunState, second: String) -> String:
	if not active(run):
		return REASON_OFF
	if not SUBMIT_OPEN:
		return REASON_NOT_OPEN
	var key := pending_key(run)
	if key == "":
		return REASON_NO_BATTLE
	var p := plan(foe_of(run), second)
	if String(p["reason"]) != REASON_OK:
		return String(p["reason"])
	run.hunt_run["plan"] = {"battle": key, "primary": String(p["main"]), "secondary": String(p["second"])}
	return REASON_SET


## 取消（不消耗）
static func cancel(run: RunState) -> void:
	if mine(run):
		run.hunt_run["plan"] = {}


## 确认后那一句（QA-Hunt-Split，验收定稿）：「本场已选【攻击节奏】为副目标，开战时锁定。」；英文目标名在冒号后，首字母大写
static func set_line(second: String) -> String:
	var named := UiText.t("hunt.mark_" + second)
	return tx("set") % (named.left(1).to_upper() + named.substr(1))


## 这一场已定的分标（对手换了 = 不算，返回空）
static func plan_now(run: RunState) -> Dictionary:
	if not active(run):
		return {}
	var p: Dictionary = run.hunt_run.get("plan", {})
	return p if not p.is_empty() and String(p.get("battle", "")) == pending_key(run) else {}


## 开战那一刻锁定：已定的、还是这一场的 → 记进 armed（编译时 [HuntDismantlePerk] 换分标的那一份）；别的一律清掉
static func arm(run: RunState) -> Dictionary:
	if not mine(run):
		return {}
	var p := plan_now(run)
	run.hunt_run["plan"] = {}
	run.hunt_run["armed"] = p.duplicate()
	return p


## 正在打的这一场锁定的分标（没有 = 空）
static func armed(run: RunState) -> Dictionary:
	if not active(run):
		return {}
	return run.hunt_run.get("armed", {})


## 一场打完（不管有没有交到 [method receive]）：锁定作废
static func disarm(run: RunState) -> void:
	if mine(run):
		run.hunt_run["armed"] = {}
#endregion
