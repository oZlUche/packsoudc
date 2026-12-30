## 272 战记：把一场的回放日志写成人读的一行行字（纯函数，不碰界面）。
##
## 一次出手 = 一组：从一条 item_fired 起，同一刻里同一方同一件引出的伤害、治疗、施加都归这一组；
## 没有出手事件的行（持续伤害、消失、倒下、反应……）各自成组。相邻两组的正文交替用 `log_a` / `log_b` 两种墨，
## 组内的数字与属性词仍用属性色。同一组第二行起缩进；472（作者 12-12）：每行都写全「谁使用什么」，不写「又」。
##
## 每行 `{time, group, side, at, text, kind, uid}`：`at` = 引出这一行的事件在日志里的下标（末行战报是日志长度），
## 回放放过那条事件就把这一行贴上去；472：`kind` 是这行的类型（[constant KINDS]，回放簿按它筛），`uid` 是出手的道具（没有为 0）；`text` 是 bbcode，颜色写成颜色名（`[color=@log_a]`、`@dmg_fire`……），界面按底色深浅换（[method UiPalette.resolve_styles]）。
class_name BattleNarrator
extends RefCounted

## 472：行的类型（回放簿的筛选键）。damage 出手 / 效果打的伤害，status 施加或获得状态，dot 状态跳伤，fade 状态消失，
## reaction 反应，heal 治疗，down 倒下，mech 其余机制（信仰机制、加时、轴……），report 末行战报
const KINDS: Array[String] = ["damage", "status", "dot", "fade", "reaction", "heal", "down", "mech", "report"]
## 472：事件名 → 行的类型（不在表里的写 mech）
const KIND_OF := {
	BattleEvent.DAMAGE: "damage", BattleEvent.RESOURCE_CHANGED: "heal", BattleEvent.STATUS_STACKED: "status",
	BattleEvent.STATUS_UNSTACKED: "fade", BattleEvent.DIED: "down",
}

## 战记最多留几行（超了丢最早的）
const MAX_LINES := 400


## [param names]：两方的名字；[param item_names]：两方的 uid → 道具名；[param loads]：两方的法杖 uid → 轮读的晶石 uid（按顺序）
## 451：这些出处的伤害不进战记（前面已有一行机制说明），伤害统计照记
const SILENT_ORIGINS: Array[String] = ["card:god_nature_reap"]
## QA-Skill-Log（#1618 定 B）：这些信仰机制事件不出战记行（连击层数看状态栏；清零已有「耐力不够没出手」一行）
const SILENT_MECHANICS: Array[String] = ["skill_momentum", "skill_reset"]
## 战记里数得出的格式占位（%s、%d、%5.1f……；%% 不算）
static var _slot_re: RegEx

## QA-Skill-Log（#1618 定 C）：既不静默、又没有可用战记文字的信仰机制键（开发检查读它；运行时这行直接跳过）
static var missing_mechanics: Dictionary = {}


## [param body] 里要填几个参数；格式写坏（单个 % 后面不是占位）给 -1
static func format_slots(body: String) -> int:
	if _slot_re == null:
		_slot_re = RegEx.create_from_string("%(%|[-+ 0#]*[0-9*]*(\\.[0-9*]+)?[sdifxXoc])")
	var n := 0
	var covered := 0
	for m in _slot_re.search_all(body):
		covered += m.get_string().count("%")
		if m.get_string() != "%%":
			n += 1
	return n if covered == body.count("%") else -1


## 信仰机制事件的战记一句；该静默、缺字、空字、参数对不上都给 ""（不出这一行，不把键名给玩家）
static func mechanic_line(key: String, args: Array) -> String:
	if SILENT_MECHANICS.has(key):
		return ""
	var body := UiText.pick(UiText.TEXT.get("log." + key, null), "")
	if body.strip_edges() == "" or format_slots(body) != args.size():
		missing_mechanics[key] = true
		return ""
	return body % args


static func lines(result: BattleResult, names: Array, item_names: Array = [], loads: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if result == null:
		return out
	var n := _Narration.new()
	n.result = result
	n.names = names
	n.item_names = item_names
	n.loads = loads
	n.run()
	out = n.out
	n.kind = "report"
	out.append(n.line(result.log.size(), result.duration, -1, null, report(result, names), false))     # 测试反馈：战报自己有秒数，行首不再写一遍
	return out


## 收尾战报：几秒、双方各造成多少（日志里的伤害加起来，治疗不算）、谁打倒了谁
static func report(result: BattleResult, names: Array) -> String:
	var dealt := [0, 0]     # 下标 = 打出的一方
	for e in result.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.DAMAGE and ev.side >= 0 and ev.side <= 1 and ev.get_int(&"amount") > 0:
			dealt[1 - ev.side] += ev.get_int(&"amount")
	dealt = [StatMath.to_int(dealt[0]), StatMath.to_int(dealt[1])]     # 加完再取整：逐条取整会多出来，和统计、掉的血对不上
	var end := UiText.t("battle.draw")
	if not result.is_draw():
		end = UiText.t("battle.defeated") % [names[result.winner], names[1 - result.winner]]
	return UiText.t("battle.report") % [result.duration_sec(), names[0], dealt[0], dealt[1], names[1], dealt[1], end]


## 一段整行的纯文字（测试、日志看）
static func plain(line: Dictionary) -> String:
	var rx := RegEx.create_from_string("\\[/?[a-z_]+(=[^\\]]*)?\\]")
	return rx.sub(String(line.get("text", "")), "", true)


## 持续伤害：[param def] 每跳打自己的伤害类型
static func dot_types(def: BuffDef) -> Array[StringName]:
	var out: Array[StringName] = []
	if def == null:
		return out
	for r in def.rules:
		for e in (r as AbilityRule).effects:
			if e is DealDamage and (e as DealDamage).target == DealDamage.Target.SELF and not out.has((e as DealDamage).damage_type):
				out.append((e as DealDamage).damage_type)
	return out


## 一场写字时的状态（一次 [method lines] 用一个）
class _Narration:
	var result: BattleResult
	var names: Array = []
	var item_names: Array = []
	var loads: Array = []
	var out: Array[Dictionary] = []
	var _time := -1
	## 这一刻出过手的组：「side:uid」→ 组
	var _fired := {}
	var _last: Dictionary = {}
	var _groups := 0
	## 两方身上现在的状态：buff id → 层数；最近叠上的排在后面（推断持续伤害是哪个状态）
	var _stacks := [{}, {}]
	var _order := [[], []]
	## 反转成治疗的那一下：它连带的那条治疗不另写
	var _skip := {}
	## 301：这一刻刚引发的反应那一组（它打的伤害缩进写在下面）
	var _react: Dictionary = {}
	var _yield_names := [{}, {}]     # QA-Skill-Log（L1-12 A2）：两方让手两件在战记里的叫法（同名才有）
	var _sun_g: Dictionary = {}     # P07-L1-05：借明那一下的组（目标实际变化缩进挂在下面）
	## 472：正在写的这一行是什么类型（[method _event] 按事件先定，跳伤等再改）
	var kind := "mech"
	## 408：这一刻收式挂在哪把武器上（「side:uid」）：它这一下写出的第一行行首标【收式】
	var _finish_due := {}

	func run() -> void:
		_pair_inverted()
		_pair_held()
		var events := result.log
		for i in events.size():
			var e := events[i] as BattleEvent
			if e.time != _time:
				_time = e.time
				_fired = {}
				_last = {}
				_react = {}
				_finish_due = {}
			_event(i, e)

	## P07-L1-10：暂存的怒气生效那一刻，怒气规则自己补上层数的那条不另写「获得」（只写「暂存的 N 层怒气生效」）
	func _pair_held() -> void:
		var events := result.log
		for j in events.size():
			var d := events[j] as BattleEvent
			var n := P07BruteDelayRunText.enter_stacks(d.payload) if d.name == BattleEvent.EFFECT_RESOLVED else 0
			if n <= 0:
				continue
			for k in range(j - 1, -1, -1):
				var r := events[k] as BattleEvent
				if r.time != d.time:
					break
				if r.name == BattleEvent.STATUS_STACKED and r.side == d.side and String(r.get_name(&"buff")) == P07BruteDelayRunText.RAGE_BUFF \
						and r.get_int(&"delta") == n and not _skip.has(k):
					_skip[k] = true
					break

	func _pair_inverted() -> void:
		var events := result.log
		for j in events.size():
			var d := events[j] as BattleEvent
			if d.name != BattleEvent.DAMAGE or d.get_int(&"amount") >= 0:
				continue
			for k in range(j - 1, -1, -1):
				var r := events[k] as BattleEvent
				if r.time != d.time:
					break
				if r.name == BattleEvent.RESOURCE_CHANGED and r.side == d.side and not _skip.has(k) \
						and String(r.get_name(&"key")) == "hp" and String(r.get_name(&"reason")) == "heal" and r.get_int(&"delta") == -d.get_int(&"amount"):
					_skip[k] = true
					break

	func _event(i: int, e: BattleEvent) -> void:
		kind = String(KIND_OF.get(e.name, "mech"))
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == ReactionResolver.EFFECT:
			kind = "reaction"
		match e.name:
			BattleEvent.ITEM_FIRED:
				_open(e.side, e.get_int(&"uid"), e.payload.get("step", -1))
			BattleEvent.DAMAGE:
				_damage(i, e)
			BattleEvent.RESOURCE_CHANGED:
				if not _skip.has(i) and String(e.get_name(&"key")) == "hp" and String(e.get_name(&"reason")) == "heal" and e.get_int(&"delta") > 0:
					_heal(i, e)
			BattleEvent.STATUS_STACKED:
				if not FoeTrick.is_mark(e.get_name(&"buff")):     # RUINS-FOE-01：标记只画在状态栏，战记写那一手自己的一行
					_stacked(i, e)
			BattleEvent.STATUS_UNSTACKED:
				_track(e)
				if e.get_int(&"stacks") <= 0 and e.side >= 0 and not FoeTrick.is_mark(e.get_name(&"buff")):
					_alone(i, e, UiText.t("log.fade") % [_who(e.side), _buff(e.get_name(&"buff"))])
			BattleEvent.EFFECT_RESOLVED:
				var effect := String(e.payload.get("effect", ""))
				if effect == ReactionResolver.EFFECT:
					var def := ReactionResolver.by_id(e.get_name(&"reaction"))
					var label := Names.of(def) if def != null else String(e.get_name(&"reaction"))
					var els: Array = e.payload.get("elements", [])
					var c := _dmg(StringName(String(els[0]))) if not els.is_empty() else "crit"
					_react = _alone(i, e, UiText.t("log.reaction") % [_who(e.side), _paint(label, c)])
				elif RoleBattle.TOLD.has(effect):     # 角色自己的事件，句子在角色的文件里
					_alone(i, e, load(RoleBattle.TOLD[effect]).told(e, _who(e.side), _item(e.side, e.get_int(&"uid"), -1)))
				elif effect == StarLines.EFFECT:     # STAR-LINES-01
					if not e.payload.has("quiet"):
						_alone(i, e, StarLines.told(e, _who(e.side), func(uid: int) -> String: return _item(e.side, uid, -1)))
				elif effect == "undying":
					_alone(i, e, UiText.t("log.undying") % _who(e.side))
				elif effect == RaiseOwnBlock.EFFECT:
					_alone(i, e, UiText.t("log.raise_block") % [_who(e.side), _item(e.side, e.get_int(&"uid"), -1), str(StatMath.to_int(e.get_int(&"amount")))])
				elif effect == WearOwnBlock.EFFECT:
					_alone(i, e, UiText.t("log.wear_block") % [_who(e.side), _item(e.side, e.get_int(&"uid"), -1), str(StatMath.to_int(e.get_int(&"amount")))])
				elif effect == MotherRevive.EFFECT:
					_alone(i, e, _who(e.side) + " " + MotherRevive.message(e))
				elif effect == ColossusWeigh.EFFECT:
					_alone(i, e, _who(e.side) + " " + ColossusWeigh.message(e))
				elif effect == ElkAntler.EFFECT:     # MAP05-D
					_alone(i, e, _who(e.side) + " " + ElkAntler.message(e))
				elif effect == FrostCrown.EFFECT:
					_alone(i, e, _who(e.side) + " " + FrostCrown.message(e))
				elif effect == String(BranchSnare.EFFECT):     # MAP06-D
					_alone(i, e, BranchSnare.message(_item(e.side, e.get_int(&"target"), -1)))
				elif effect == String(HiveSwarm.EFFECT):
					_alone(i, e, HiveSwarm.message(e))
				elif RuleBreakers.IDS.has(StringName(effect)):     # UNIQUE-01
					var broke := RuleBreakers.message(e, _item(e.side, e.get_int(&"uid"), -1) if e.payload.has("uid") else "")
					if broke != "":
						_alone(i, e, _who(e.side) + " " + broke)
				elif effect == Charms.EFFECT:     # CHARM-01
					_alone(i, e, _who(e.side) + " " + Charms.message(e, _item(e.side, e.get_int(&"uid"), -1)))
				elif effect == ArrowTrick.EFFECT:     # ARROW-01
					_alone(i, e, _who(e.side) + " " + ArrowTrick.message(e, _item(e.side, e.get_int(&"uid"), -1)))
				elif effect == SipRemedy.EFFECT:     # FUSE-01
					_alone(i, e, _who(e.side) + " " + UiText.t("log.sip_remedy") % [_item(e.side, e.get_int(&"uid"), -1), _item(e.side, e.get_int(&"target"), -1)])
				elif effect == String(Cursed.PAGE):     # CURSE-01
					_alone(i, e, _who(e.side) + " " + Cursed.message(e))
				elif Gloves.IDS.has(StringName(effect)):     # GLOVE-01
					_alone(i, e, _who(e.side) + " " + Gloves.message(e, _item(e.side, e.get_int(&"uid"), -1), _item(e.side, e.get_int(&"target"), -1)))
				elif effect == Outfits.EFFECT_DODGE or effect == Outfits.EFFECT_FIRE:     # SET-01
					_alone(i, e, _who(e.side) + " " + Outfits.message(e, _item(e.side, e.get_int(&"target"), -1) if e.payload.has("target") else ""))
				elif effect == WeaponHabits.EFFECT:     # WEAPON-01：点名的是对手还是自己的武器，看是推迟还是推动
					var habit_target := 1 - e.side if String(e.payload.get("phase", "")) == WeaponHabits.DELAY else e.side
					_alone(i, e, _who(e.side) + " " + WeaponHabits.message(e, _item(e.side, e.get_int(&"uid"), -1), _item(habit_target, e.get_int(&"target"), -1) if e.payload.has("target") else ""))
				elif effect == Instruments.EFFECT:     # INSTR-01
					_alone(i, e, _who(e.side) + " " + Instruments.message(e, _item(e.side, e.get_int(&"uid"), -1), _item(Instruments.target_side(e), e.get_int(&"target"), -1) if e.payload.has("target") else ""))
				elif effect == FlaskToss.EFFECT:     # FLASK-01
					_alone(i, e, _who(e.side) + " " + FlaskToss.message(e, _item(e.side, e.get_int(&"uid"), -1), _who(1 - e.side), Glossary.status_name(e.get_name(&"buff"))))
				elif effect == MagusMirror.EFFECT:
					var source := _item(e.get_int(&"source_side"),e.get_int(&"weapon"),-1) if e.payload.has("weapon") else ""
					_alone(i,e,source + " " + MagusMirror.message(e))
				elif effect == StaggerWeapons.EFFECT:     # TRINKET-01
					_alone(i, e, UiText.t("log.stagger_weapons") % [_who(e.side), _item(e.side, e.get_int(&"uid"), -1), _who(e.get_int(&"target_side")), TextTemplate.num(StatMath.to_float(e.get_int(&"amount")))])
				elif effect == String(ThunderFall.EFFECT):
					_alone(i, e, ThunderFall.message(e, _item(e.side, e.get_int(&"target"), -1)))
				elif effect == String(FoeTrick.EFFECT):
					_alone(i, e, FoeTrick.message(e, func(uid: int) -> String: return _item(e.side, uid, -1)))
				elif effect == String(Terrain.EFFECT):     # TERRAIN-01
					_alone(i, e, _who(e.side) + " " + Terrain.message(e, func(uid: int) -> String: return _item(e.side, uid, -1)))
				elif effect == String(EliteOriginBattle.EFFECT):     # ELITE-MOD-01
					_alone(i, e, _who(e.side) + " " + EliteOriginBattle.message(e))
				elif effect == String(FeatherSnatch.EFFECT):
					_alone(i, e, FeatherSnatch.message(e, _item(e.side, e.get_int(&"target"), -1)))
				elif effect == Throws.EFFECT:     # THROW-01
					var said_throw := Throws.message(e, _item(e.side, e.get_int(&"uid"), -1), _item(e.side, e.get_int(&"target"), -1))
					if said_throw != "":
						_alone(i, e, said_throw)
				elif effect == String(BeatClash.EFFECT):
					_alone(i, e, BeatClash.message(e, _who(e.get_int(&"loser", -1)) if e.get_int(&"loser", -1) >= 0 else ""))
				elif effect == String(OreCarts.EFFECT):
					_alone(i, e, OreCarts.message(e))
				elif effect == BattleEvent.EFFECT_CLOCK_VENT:
					var vent_line: String = _clock_vent(e)
					if vent_line != "":
						_alone(i, e, vent_line)
				elif effect == SkillMomentum.MECHANIC and String(e.payload.get("key", "")) == SkillMomentum.FINISH_KEY:
					_finish_due["%d:%d" % [e.side, e.get_int(&"uid")]] = true     # 408（作者 12-12）：收式那一击 —— 这把武器这一下的第一行前面标出来（事件可能排在出手之前）
				elif effect == SkillMomentum.MECHANIC and String(e.payload.get("key", "")) == HuntDismantle.CLUE_KEY:     # P07-L1-03：分标线索（拆了什么、实际多少、还有什么可拆）
					_alone(i, e, HuntDismantle.clue_text(e.payload))
				elif effect == SkillMomentum.MECHANIC and String(e.payload.get("key", "")) == HuntDismantle.SPLIT_KEY:     # P07-L1-03：分标第二档（两个目标各自的实际值）
					_alone(i, e, HuntDismantle.split_text(e.payload))
				elif P07SunRunText.handles(e.payload):     # P07-L1-05：日神借明的线索 / 让出 / 取回 / 作废及原因
					var sun_side := e.side
					var said := P07SunRunText.log_text(e.payload, func(uid: int) -> String: return _item(sun_side, uid, -1))
					if said != "" and String(e.payload.get("act", "")) == "landed" and not _sun_g.is_empty():
						_put(i, e, _sun_g, said)
					elif said != "":
						_sun_g = _alone(i, e, said)
				elif P07AndreusTenText.handles(e.payload):     # LIVE-ANDREUS-01：安德烈乌斯十牌（闪避、先手准备 / 乘机、游走、抢先一步、洞察）
					var ten_side := e.side
					var ten_said := P07AndreusTenText.log_text(e.payload, func(uid: int) -> String: return _item(ten_side, uid, -1))
					if ten_said != "":
						_alone(i, e, ten_said)
				elif P07BruteDelayRunText.handles(e.payload):     # P07-L1-10：压怒线索（来源、层数、散去、期间和散去后的出手）；压怒本身的压下、生效、没来得及、改变的那一击
					var rage_side := e.side
					var rage_said := P07BruteDelayRunText.log_text(e.payload, func(uid: int) -> String: return _item(rage_side, uid, -1))
					if rage_said != "":
						_alone(i, e, rage_said)
				elif P07NatureGraftRunText.handles(e.payload):     # P07-L1-11：接枝线索（来源、额定、实回、本笔新生、会让出几层）；接枝本身的转出、没接住、没有对象
					var graft_said := P07NatureGraftRunText.log_text(e.payload)
					if graft_said != "":
						_alone(i, e, graft_said)
				elif P07SkillYieldRunText.handles(e.payload):     # P07-L1-12：让手的开 / 没开、让出、接手、没让的原因
					var yield_side := e.side
					var named: Dictionary = P07SkillYieldRunText.labels(e.payload, func(uid: int) -> String: return _item(yield_side, uid, -1))
					if not named.is_empty() and yield_side >= 0 and yield_side < 2:
						_yield_names[yield_side] = named
					var own: Dictionary = _yield_names[yield_side] if yield_side >= 0 and yield_side < 2 else {}
					var yield_said := P07SkillYieldRunText.log_text(e.payload, func(uid: int) -> String: return String(own[uid]) if own.has(uid) else _item(yield_side, uid, -1))
					if yield_said != "":
						_alone(i, e, yield_said)
				elif effect == SkillMomentum.MECHANIC and String(e.payload.get("key", "")) in [String(HundredArms.HIT), String(HundredArms.MISS), String(HundredArms.HOLD), String(HundredArms.SPEND)]:
					var arm := _item(e.side, e.get_int(&"uid"), -1)
					var words: Array = [_who(e.side)] if String(e.payload["key"]) == String(HundredArms.HOLD) else [_who(e.side), arm]
					if String(e.payload["key"]) == String(HundredArms.HIT):
						words.append(UiText.t("hundred.kind_" + String(e.payload.get("kind", "other"))) + (UiText.t("log.hundred_finish") if e.get_bool(&"finish") else ""))
					_alone(i, e, UiText.t("log." + String(e.payload["key"])) % words)
				elif effect == SkillMomentum.MECHANIC:     # 信仰重构 C / D：信仰机制发生的那一下（连携、烈日……）
					var mkey := String(e.payload.get("key", ""))
					var body := UiText.pick(UiText.TEXT.get("log." + mkey, null), "")
					var args: Array = [_who(e.side)]
					if e.payload.has("arg"):
						args.append(UiText.t(String(e.payload["arg"])))
					elif e.payload.has("count") and body.contains("%d"):     # 只有字里写了数才填（以血还血、血甲的 count 只是记次数）
						args.append(int(e.payload["count"]))
					var text := BattleNarrator.mechanic_line(mkey, args)     # QA-Skill-Log：静默、缺字、参数不对 → 不出这一行，后文照写
					if text != "":
						_alone(i, e, text)
			BattleEvent.ITEM_SKIPPED:
				if String(e.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA) and e.side >= 0:     # P04-4（A9）：耐力不够没出手，战后事实链到这一行
					var uid := e.get_int(&"uid")
					_put(i, e, {"side": e.side, "uid": uid, "step": -1, "id": -1, "lines": 0},
						UiText.t("log.stamina_short") % [_who(e.side), _item(e.side, uid, -1)])
			BattleEvent.DIED:
				_alone(i, e, UiText.t("log.down") % _who(e.side))
			BattleEvent.OVERTIME_STACKED:
				if e.get_int(&"count") == 1:
					_alone(i, e, UiText.t("log.overtime") % e.get_int(&"percent"))
			BattleEvent.AXIS_SHIFTED:
				if not e.get_bool(&"system"):
					var a := e.get_name(&"axis")
					_alone(i, e, UiText.t("log.axis") % [_who(e.side), StatAxes.name_of(a, e.get_int(&"delta")), e.get_int(&"delta"), e.get_int(&"stacks")])
			BattleEvent.DECAY_STARTED:
				_alone(i, e, UiText.t("log.decay"))
			BattleEvent.DISPATCH_OVERFLOW:
				_alone(i, e, UiText.t("log.overflow"))

	## Q115：大钟排汽机制的战记——时刻由行首给，正文写清来源阀、暂存、释放与实际层数。
	func _clock_vent(e: BattleEvent) -> String:
		var src: int = e.get_int(&"source_side", -1)
		var uid: int = e.get_int(&"uid", 0)
		var actor: String = _who(src)
		var item: String = _item(src, uid, -1)
		var target: String = _who(e.side)
		var phase: String = String(e.payload.get("phase", ""))
		var requested: int = e.get_int(&"requested", 0)
		var added: int = e.get_int(&"added", 0)
		var total: int = e.get_int(&"total", 0)
		match phase:
			"hold":
				var stored: int = e.get_int(&"stored", 0)
				var held: int = e.get_int(&"held", 0)
				return UiText.pick({
					"zh": "%s 的%s本次为%s暂存 %d 层灼伤（保留 %d，累计 %d/4）；第 3 次命中时合并泄压。",
					"en": "%s's %s for %s stores %d Scorch this hit (kept %d, total %d/4); combines on the 3rd hit.",
				}) % [actor, item, target, requested, stored, held]
			"overflow":
				var held_over: int = e.get_int(&"held", 0)
				return UiText.pick({
					"zh": "%s 的%s为%s立即溢出 %d 层灼伤（实际 +%d，当前 %d 层）；暂存仍为 %d/4。",
					"en": "%s's %s for %s applies %d overflow Scorch immediately (actual +%d, now %d); stored remains %d/4.",
				}) % [actor, item, target, requested, added, total, held_over]
			"release":
				return UiText.pick({
					"zh": "%s 的%s为%s合并泄压：送出 %d 层灼伤（实际 +%d，当前 %d 层）。",
					"en": "%s's %s for %s releases %d combined Scorch (actual +%d, now %d).",
				}) % [actor, item, target, requested, added, total]
			"release_extra":
				return UiText.pick({
					"zh": "%s 的%s为%s第 3 次另有 %d 层溢出，立即施加（实际 +%d，当前 %d 层）。",
					"en": "%s's %s for %s has %d extra overflow on the 3rd hit, applied immediately (actual +%d, now %d).",
				}) % [actor, item, target, requested, added, total]
		return ""

	## 新开一组（出手，或没有出手事件的规则打出了东西）
	func _open(side: int, uid: int, step: int = -1) -> Dictionary:
		var g := {"side": side, "uid": uid, "step": step, "id": -1, "lines": 0}
		_fired["%d:%d" % [side, uid]] = g
		_last = g
		return g

	func _group_of(side: int, uid: int) -> Dictionary:
		var g: Dictionary = _fired.get("%d:%d" % [side, uid], {})
		return g if not g.is_empty() else _open(side, uid)

	func _damage(i: int, e: BattleEvent) -> void:
		var amount := e.get_int(&"amount")
		var cancelled := e.get_bool(&"cancelled")
		var absorbed := maxi(0, e.get_int(&"absorbed"))
		var block := maxi(0, e.get_int(&"block"))
		var swing := e.get_int(&"pendulum")
		if swing == 0 and amount == 0 and absorbed == 0 and block == 0 and not cancelled:
			return
		var src := e.get_int(&"source_side", -1)
		var uid := e.get_int(&"uid")
		var type := e.get_name(&"type")
		var tint := _dmg(type)
		var type_word := _paint(UiText.t("log.true_word") if e.get_bool(&"pure") else DamageTypes.name_of(type), tint)
		if uid == 0 and (src == e.side or src < 0):     # 持续伤害（身上状态自己跳的）、环境伤害
			kind = "dot"
			if cancelled:     # 281：被化解的一跳（单元素试炼）和直击同一个说法，不写 0 伤害
				_alone(i, e, UiText.t("log.dot_cancelled") % [_who(e.side), _dot_name(e.side, type)])
				return
			var n := _paint(str(StatMath.to_int(absi(amount))), tint)
			_alone(i, e, UiText.t("log.dot") % [_who(e.side), _dot_name(e.side, type), n, type_word])
			return
		var reacted := e.payload.has("reaction") and not _react.is_empty()     # 301：反应打的 —— 写在反应那一行下面
		var origin := String(e.payload.get("origin", ""))
		if SILENT_ORIGINS.has(origin):
			return     # 451（作者 12-05）：上一行已经写了「收割了对手」，斩杀那一下不再写伤害（伤害统计照记）
		var fx := uid <= 0 and origin != "" and not reacted     # 451：神牌、状态、其他效果打的 —— 写出处，不写「天生」；一下自成一组
		var g := _react if reacted else (_open(src, uid) if fx else _group_of(src, uid))
		var actor := _who(src)
		var item := _origin_name(origin) if fx else _item(src, uid, int(g["step"]))
		var body := ""
		if cancelled:
			body = UiText.t("log.cancelled") % [actor, item]
		elif amount < 0:
			body = UiText.t("log.inverted") % [actor, item, _paint(str(StatMath.to_int(-amount)), "heal")]
		else:
			var crit := e.get_bool(&"crit")
			var num_c := "crit" if crit else tint
			var dealt := _paint(str(StatMath.to_int(maxi(e.get_int(&"raw"), amount + absorbed + block))), num_c)
			if reacted:
				body = UiText.t("log.reaction_hit") % [dealt, type_word]
			else:
				body = UiText.t("log.hit") % [actor, item, dealt, type_word]     # 472（作者 12-12）：同一下的第二种伤害也写全「谁使用什么」，不用「又」
			if crit:
				body = _paint(UiText.t("log.crit"), num_c) + body
			if e.get_bool(&"pierce_block"):     # GEAR-01：蟹钳剪第三下
				body += UiText.t("log.pierce_block")
			# 309（E02，对齐 305）：格挡、护甲各写各的 —— 格挡在易伤前抵掉，护甲在最后当血的延伸吸收；
			# 数字全取伤害事件（[method DamageResolver._notify]），这里不重算减伤。生命只写这一下真扣的
			var parts: Array[String] = []
			if swing != 0:
				var phase := UiText.pick({"zh":"正摆", "en":"Forward"}) if swing < 0 else UiText.pick({"zh":"反摆首击", "en":"Reverse opener"})
				parts.append("%s %s → %s" % [phase, StatMath.to_float(e.get_int(&"pendulum_before")), StatMath.to_float(e.get_int(&"pendulum_after"))])
			if block > 0:
				parts.append(UiText.t("log.part_block") % str(StatMath.to_int(block)))
			if absorbed > 0:
				parts.append(UiText.t("log.part_armor") % str(StatMath.to_int(absorbed)))
			if e.get_bool(&"penetration"):
				parts.append(UiText.t("log.part_pierce"))
			if not parts.is_empty():
				var hp := (UiText.t("log.hp_lost") % _paint(str(StatMath.to_int(amount)), tint)) if amount > 0 else UiText.t("log.hp_none")
				body += UiText.t("log.mitigated") % [UiText.t("log.part_sep").join(parts), hp]
		_put(i, e, g, body)

	func _heal(i: int, e: BattleEvent) -> void:
		var n := _paint(str(StatMath.to_int(e.get_int(&"delta"))), "heal")
		if not _last.is_empty() and int(_last["side"]) == e.side and int(_last["uid"]) > 0:
			var g := _last
			var body: String = UiText.t("log.heal") % [_who(e.side), _item(e.side, int(g["uid"]), int(g["step"])), n]
			_put(i, e, g, body)
			return
		_alone(i, e, UiText.t("log.heal_bare") % [_who(e.side), n])

	func _stacked(i: int, e: BattleEvent) -> void:
		_track(e)
		if _skip.has(i):
			return     # P07-L1-10：暂存的怒气生效（[method _pair_held]）
		var delta := e.get_int(&"delta")
		var reason := String(e.payload.get("reason", ""))
		if delta <= 0 or reason == "system" or reason == "refresh" or e.side < 0:
			return
		var buff := _buff(e.get_name(&"buff"))
		var total := e.get_int(&"stacks")
		var good: BuffDef = result.buffs.get(e.get_name(&"buff"), null)
		# 挨打时自己攒的增益（【怒气】【困兽】）不是对手那件给的
		var own := good != null and not good.is_debuff and not _last.is_empty() and int(_last["side"]) != e.side
		if own or _last.is_empty() or int(_last["uid"]) <= 0:
			_alone(i, e, UiText.t("log.stacked") % [_who(e.side), delta, buff, total])
			return
		var g := _last
		var actor := int(g["side"])
		var body := ""
		if actor == e.side:
			body = UiText.t("log.gain") % [_who(actor), _item(actor, int(g["uid"]), int(g["step"])), delta, buff, total]
		else:
			body = UiText.t("log.apply") % [_who(actor), _item(actor, int(g["uid"]), int(g["step"])), _who(e.side), delta, buff, total]
		_put(i, e, g, body)

	## 记两方身上现在的层数（推断持续伤害来源用）
	func _track(e: BattleEvent) -> void:
		if e.side < 0 or e.side > 1:
			return
		var id := String(e.get_name(&"buff"))
		var n := e.get_int(&"stacks")
		var order: Array = _order[e.side]
		order.erase(id)
		if n > 0:
			_stacks[e.side][id] = n
			if e.name == BattleEvent.STATUS_STACKED:
				order.append(id)
			else:
				order.push_front(id)
		else:
			_stacks[e.side].erase(id)

	## 持续伤害是哪个状态跳的：身上现在有、每跳打这种类型的，取最近叠上的；推断不出写「持续效果」
	func _dot_name(side: int, type: StringName) -> String:
		if side >= 0 and side <= 1:
			var order: Array = _order[side]
			for k in range(order.size() - 1, -1, -1):
				var def: BuffDef = result.buffs.get(StringName(String(order[k])), null)
				if def != null and BattleNarrator.dot_types(def).has(type):
					return _buff(def.id)
		return UiText.t("log.dot_unknown")

	func _buff(id: StringName) -> String:
		var def: BuffDef = result.buffs.get(id, null)
		var label := Names.of(def) if def != null else String(id)
		if def != null and def.element != &"":
			return _paint(label, _dmg(def.element))
		return label

	## 伤害类型的颜色名（元素名就是伤害类型）
	func _dmg(type: StringName) -> String:
		return TextTemplate.DAMAGE_STYLE + String(type)

	func _who(side: int) -> String:
		return String(names[side]) if side >= 0 and side < names.size() else "?"

	## 451：伤害出处（[member DamagePacket.origin]）的名字，和伤害统计同一套叫法（神牌名、状态名、效果名）
	func _origin_name(origin: String) -> String:
		if origin.begins_with("buff:"):
			return "【%s】" % _buff(StringName(origin.substr(5)))
		return DamageMeter.label(DamageMeter.EFFECT, origin, {}, result.buffs)

	func _item(side: int, uid: int, step: int) -> String:
		if uid <= 0:
			return UiText.t("battle.innate")
		var table: Dictionary = item_names[side] if side >= 0 and side < item_names.size() and item_names[side] is Dictionary else {}
		var label := String(table.get(uid, "?"))
		var held: Dictionary = loads[side] if side >= 0 and side < loads.size() and loads[side] is Dictionary else {}
		var beads: Array = held.get(uid, [])
		if step >= 0 and not beads.is_empty():
			label += "·" + String(table.get(int(beads[step % beads.size()]), "?"))
		return label

	func _paint(s: String, style: String) -> String:
		return "[color=%s%s]%s[/color]" % [TextTemplate.STYLE_PREFIX, style, s]

	## 一行自成一组
	func _alone(i: int, e: BattleEvent, body: String) -> Dictionary:
		var g := {"side": e.side, "uid": 0, "step": -1, "id": -1, "lines": 0}
		_put(i, e, g, FoeSigns.log_mark(e) + body)     # FOE-READ-01
		return g

	func _put(i: int, e: BattleEvent, g: Dictionary, body: String) -> void:
		var more := int(g["lines"]) > 0
		if int(g["id"]) < 0:
			g["id"] = _groups
			_groups += 1
		g["lines"] = int(g["lines"]) + 1
		var fk := "%d:%d" % [int(g["side"]), int(g["uid"])]
		if not more and int(g["uid"]) > 0 and _finish_due.has(fk):
			_finish_due.erase(fk)
			body = "[b]%s[/b]" % _paint(UiText.t("log.finish"), "faith") + body
		out.append(line(i, e.time, int(g["side"]), g, (UiText.t("log.indent") if more else "") + body))

	## [param stamped] 假 = 不写行首的时刻（末行战报自己带秒数）
	func line(i: int, time: int, side: int, g, body: String, stamped: bool = true) -> Dictionary:
		var gid := int(g["id"]) if g is Dictionary else _groups
		if not g is Dictionary:
			_groups += 1
		var text := _paint(body, "log_a" if gid % 2 == 0 else "log_b")
		if stamped:
			text = "%s  %s" % [_paint(UiText.t("log.time") % StatMath.to_float(time), "dim"), text]
		return {"time": time, "group": gid, "side": side, "at": i, "text": text, "kind": kind, "uid": int(g["uid"]) if g is Dictionary else 0}
