## 信仰重构 C（交接方案 §6.6）：狩猎之神「目标拆解」。一条规则（[FaithMechanicTrigger] 听开战、伤害）放整套：
##
## - 开战按对手实际有的本事挑标记：护甲（有护甲上限）→ 恢复（每秒回血）→ 攻击节奏（有会出手的东西）→ 都没有就「暴露」。
##   [member mark] 填了就用填的（玩家手选的，不适用的退回推荐）。
## - 本方武器的原始直接命中给对手攒【拆解】（debuff，一层 = 一点），全单位每 [member point_gap_sec] 秒最多一点；持续伤害、追加的不算。
## - 到 [member stage1] 点第一档：削弱 [member weaken1]%（暴露：受到伤害 +[member exposed1]%）；
##   到 [member stage2] 点第二档，总计削弱到 [member weaken2]%（暴露 [member exposed2]%）。
## - 削弱只在这一场：护甲按上限的比例拆掉当前值；恢复按每秒回血的比例压（失血轴）；攻击节奏走减速轴（保留最低出手能力）；暴露走易伤轴。
## 首领照样能拆（数值有上限，不封禁攻击或治疗）。到档写进战记
class_name HuntDismantle
extends CombatEffect

const BUFF_ID := &"hunt_dismantle"
const ARMOR := &"armor"
const REGEN := &"regen"
const TEMPO := &"tempo"
const EXPOSED := &"exposed"
const MARKS: Array[StringName] = [ARMOR, REGEN, TEMPO, EXPOSED]

@export var mark: StringName = &""
@export var point_gap_sec: float = 0.5
@export var stage1: int = 3
@export var stage2: int = 6
@export var weaken1: int = 10
@export var weaken2: int = 20
@export var exposed1: int = 5
@export var exposed2: int = 10
## P07-L1-03：分标线索（候选开关开着、奉狩猎的那一局才开；编译时由 [HuntDismantlePerk] 填）。
## 开着时第一档落下那一下另记一条 `hunt_clue`：拆的是什么、实际拆掉多少、对手此刻还有哪几样可拆（不含暴露）
@export var clue: bool = false
## 线索那条战记的键（战记由 [BattleNarrator] 用 [method clue_text] 整句写出，不走 `log.<key>` 字表）
const CLUE_KEY := "hunt_clue"
## P07-L1-03 分标第二档那条战记的键（[method split_text] 整句写出）。载荷 {kind: replace / original, target, value, main, main_value, why}
const SPLIT_KEY := "hunt_split"

## P07-L1-03 线索的局部文字（中 / 英）
const CLUE_TEXT := {
	"armor": {"zh": "护甲 −%d", "en": "Armor −%d"},
	# QA-Hunt-Split（验收定稿）：护甲真的是 0 时这一档拆不到东西；没有可靠空甲标记、也没拆到时只说本档未削减
	"armor_empty": {"zh": "护甲已空，本档未削减", "en": "Armor depleted. No armor removed this stage."},
	"armor_none": {"zh": "本档未削减护甲", "en": "No armor removed this stage."},
	"regen": {"zh": "每秒恢复 −%d", "en": "Recovery −%d/s"},
	"tempo": {"zh": "攻击速度 −%d%%", "en": "Attack speed −%d%%"},
	"exposed": {"zh": "受到伤害 +%d%%", "en": "Damage taken +%d%%"},
	"head": {"zh": "拆解第一档：%s。", "en": "Dismantle stage 1: %s. "},
	"other": {"zh": "对手还有%s可拆", "en": "The foe still has %s to take apart"},
	"none": {"zh": "这名对手没有第二种可拆的本领", "en": "This foe has nothing else to take apart"},
	"or": {"zh": "、", "en": " and "},
	# QA-Hunt-Split（验收 hunt-events）：分标第二档按本场实际写。改拆：「第二档改拆攻击节奏，攻击速度 −9%。主目标护甲已空，第一档未削减。」；
	# 回退：直接说副目标失效、继续拆主目标和本档实际变化。主目标空甲句照裁定原文，其余为草稿，待 Codex 定
	"split": {"zh": "第二档改拆%s，%s。%s", "en": "Stage 2 switched to %s. %s. %s"},
	"split_main": {"zh": "主目标第一档：%s。", "en": "Main target at stage 1: %s."},
	"split_main_empty": {"zh": "主目标护甲已空，第一档未削减。", "en": "Armor was already depleted at stage 1."},
	"split_main_none": {"zh": "主目标第一档未削减。", "en": "No reduction on the main target at stage 1."},
	"split_gone": {"zh": "副目标%s已失效，第二档继续拆%s，%s。", "en": "The second target (%s) is gone. Stage 2 stays on %s. %s."},
}

static var _buff: BuffDef = null


static func buff_def() -> BuffDef:
	if _buff == null:
		var path := ContentPaths.asset_file("buffs", String(BUFF_ID))
		_buff = load(path) as BuffDef if ResourceLoader.exists(path) else null
	return _buff


## 对手有这样本事吗（[param m] 适不适用）
static func applies(m: StringName, foe: CombatantRuntime) -> bool:
	if foe == null:
		return false
	match m:
		ARMOR:
			return foe.resources.has(BattleStats.RES_ARMOR) and foe.resources.maximum(BattleStats.RES_ARMOR) > 0
		REGEN:
			return foe.stat(BattleStats.REGEN_HP, 0) > 0
		TEMPO:
			return not foe.rules.is_empty()
		EXPOSED:
			return true
	return false


## 推荐的标记：按 [constant MARKS] 的顺序，第一个适用的
static func recommended(foe: CombatantRuntime) -> StringName:
	for m in MARKS:
		if applies(m, foe):
			return m
	return EXPOSED


func apply(ctx: RuleContext) -> void:
	var e := ctx.event
	if e == null or ctx.owner == null:
		return
	var foe := ctx.opponent()
	var st := ctx.state()
	match e.name:
		BattleEvent.BATTLE_START:
			var m := mark if mark != &"" and applies(mark, foe) else recommended(foe)
			st["mark"] = String(m)
			ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": SkillMomentum.MECHANIC, "key": "hunt_mark", "arg": "hunt.mark_" + String(m)})
		BattleEvent.DAMAGE:
			if foe == null or foe.dead or buff_def() == null:
				return
			if e.get_int(&"source_side", -1) != ctx.owner.side or e.side == ctx.owner.side or e.get_int(&"uid") == 0 or not DamagePacket.event_is_attack(e):
				return
			if e.get_bool(&"cancelled") or e.get_int(&"amount") <= 0:
				return
			var last := int(st.get("at", -1))
			if last >= 0 and ctx.battle.now - last < StatMath.from_float(point_gap_sec):
				return
			st["at"] = ctx.battle.now
			ApplyStatus.give(ctx, foe, buff_def(), 1)
			var pts := foe.stacks_of(BUFF_ID)
			var reached := int(st.get("stage", 0))
			if reached < 1 and pts >= stage1:
				_reach(ctx, foe, 1)
			elif reached < 2 and pts >= stage2:
				_reach(ctx, foe, 2)


## 到第 [param stage] 档：把这一档比上一档多出来的那截削弱落下去
func _reach(ctx: RuleContext, foe: CombatantRuntime, stage: int) -> void:
	var st := ctx.state()
	st["stage"] = stage
	var m := StringName(String(st.get("mark", String(EXPOSED))))
	var total := _total(m, stage)
	var delta := total - int(st.get("applied", 0))
	st["applied"] = total
	if delta <= 0:
		return
	var done := _land(ctx, foe, m, st, total, delta)     # P07-L1-03：这一档实际拆掉多少（线索用）
	st["done%d" % stage] = done
	var empty := m == ARMOR and bool(st.get("armor_was_empty", false))     # QA-Hunt-Split：落下时护甲真的是 0
	var exact := float(st.get("armor_exact", 0.0)) if m == ARMOR else float(done)     # QA-Hunt-Split：护甲按定点精度拆掉多少
	st["empty%d" % stage] = empty
	st["exact%d" % stage] = exact
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": SkillMomentum.MECHANIC, "key": "hunt_stage%d" % stage, "arg": "hunt.mark_" + String(m)})
	if clue and stage == 1:
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": SkillMomentum.MECHANIC, "key": CLUE_KEY, "mark": String(m),
			"value": done, "empty": empty, "exact": exact, "others": others(m, foe)})


## 把 [param m] 这一截削弱（比上一档多出来的 [param delta] 成，累计 [param total] 成）落到 [param foe] 身上；[param st] 记着这个目标的轴层数。
## 返回实际拆掉多少（P07-L1-03：护甲按真扣掉的当前值、恢复按每秒、攻击节奏 / 暴露按层数 × 每层幅度）
func _land(ctx: RuleContext, foe: CombatantRuntime, m: StringName, st: Dictionary, total: int, delta: int) -> int:
	var done := 0
	match m:
		ARMOR:
			# QA-Hunt-Split：落下这一刻护甲（定点值，不按显示取整）真的是 0 = 已空；只量这一截拆掉的（定点精度另记），
			# 这一下被护甲吸收的伤害不算
			var had := foe.resources.current(BattleStats.RES_ARMOR)
			st["armor_was_empty"] = had <= 0
			st["armor_exact"] = 0.0
			var cut := StatMath.mul(foe.resources.maximum(BattleStats.RES_ARMOR), StatMath.from_percent(delta))
			if cut > 0:
				foe.resources.change(BattleStats.RES_ARMOR, -cut, BattleEvent.REASON_DAMAGE)
				done = StatMath.to_int(had - foe.resources.current(BattleStats.RES_ARMOR))
				st["armor_exact"] = StatMath.to_float(had - foe.resources.current(BattleStats.RES_ARMOR))
		REGEN:
			var regen := foe.stat(BattleStats.REGEN_HP, 0)
			var flat := ceili(StatMath.to_float(StatMath.mul(regen, StatMath.from_percent(delta))))
			ShiftAxis.shift(ctx.battle, foe, StatAxes.REGEN_HP, -maxi(1, flat), false)
			done = maxi(1, flat)
		TEMPO:
			var n := _more_stacks(st, StatAxes.ATTACK_SPEED, total)
			ShiftAxis.shift(ctx.battle, foe, StatAxes.ATTACK_SPEED, -n, false)
			done = roundi(n * float(StatAxes.info(StatAxes.ATTACK_SPEED).get("step", 1.0)))
		EXPOSED:
			var n := _more_stacks(st, StatAxes.DAMAGE_TAKEN, total)
			ShiftAxis.shift(ctx.battle, foe, StatAxes.DAMAGE_TAKEN, n, false)
			done = roundi(n * float(StatAxes.info(StatAxes.DAMAGE_TAKEN).get("step", 1.0)))
	return done


## P07-L1-03：除了 [param m]，对手此刻还有哪几样可拆（护甲 / 恢复 / 攻击节奏，按 [constant MARKS] 的顺序；暴露只是兜底，不算）
static func others(m: StringName, foe: CombatantRuntime) -> Array:
	var out: Array = []
	for x in [ARMOR, REGEN, TEMPO]:
		if x != m and applies(x, foe):
			out.append(String(x))
	return out


static func clue_tx(key: String) -> String:
	return UiText.pick(CLUE_TEXT.get(key, null), key)


## 分标第二档那一句：两个目标各自的实际值，各用各的单位，不相加（QA-Hunt-Split：按本场实际结果写）。
## 改拆：「第二档改拆攻击节奏，攻击速度 −9%。主目标护甲已空，第一档未削减。」；
## 回退（副目标到第二档时已失效）：「副目标恢复已失效，第二档继续拆护甲，护甲 −10。」
static func split_text(payload: Dictionary) -> String:
	var main := String(payload.get("main", ""))
	var target := String(payload.get("target", main))
	var now := _amount(target, int(payload.get("value", 0)), bool(payload.get("empty", false)), float(payload.get("exact", 0.0)))
	if String(payload.get("kind", "")) != "replace":
		return clue_tx("split_gone") % [UiText.t("hunt.mark_" + String(payload.get("second", ""))), UiText.t("hunt.mark_" + target), now]
	return clue_tx("split") % [UiText.t("hunt.mark_" + target), now, _main_part(payload)]


## 分标那一句里主目标停在第一档的那半句：真空甲照裁定原文；拆到了写实际值；旧载荷没拆到、又没有空甲标记，只说未削减
static func _main_part(payload: Dictionary) -> String:
	var main := String(payload.get("main", ""))
	var v := int(payload.get("main_value", 0))
	var exact := float(payload.get("main_exact", 0.0))
	if main == String(ARMOR) and bool(payload.get("main_empty", false)):
		return clue_tx("split_main_empty")
	if v <= 0 and exact <= 0.0:
		return clue_tx("split_main_none")
	return clue_tx("split_main") % _amount(main, v, false, exact)


## 一个目标的实际值，各用各的单位（QA-Hunt-Split，护甲）：真的已空（[param empty]）写「护甲已空，本档未削减」；
## 拆到不足 1 点按定点精度写（[param exact]）；没拆到、又没有可靠的空甲标记（旧线索）写「本档未削减护甲」。
## 英文整句自带句号，套进模板前去掉，免得和模板的标点重叠
static func _amount(m: String, v: int, empty: bool = false, exact: float = 0.0) -> String:
	if m == String(ARMOR):
		if empty:
			return clue_tx("armor_empty").trim_suffix(".")
		if v <= 0 and exact > 0.0:
			return clue_tx("armor").replace("%d", String.num(exact, 4))
		if v <= 0:
			return clue_tx("armor_none").trim_suffix(".")
	return clue_tx(m) % v if CLUE_TEXT.has(m) else UiText.t("hunt.mark_" + m)


## 战记里那一句：「拆解第一档：护甲 −10。对手还有恢复可拆」/「……这名对手没有第二种可拆的本领」；
## 护甲已空：「拆解第一档：护甲已空，本档未削减。对手还有……」；拆到 0.4：「护甲 −0.4」；旧线索没拆到：「本档未削减护甲」
static func clue_text(payload: Dictionary) -> String:
	var m := String(payload.get("mark", ""))
	var s := clue_tx("head") % _amount(m, int(payload.get("value", 0)), bool(payload.get("empty", false)), float(payload.get("exact", 0.0)))
	var rest: Array = payload.get("others", [])
	if rest.is_empty():
		return s + clue_tx("none")
	var names: Array[String] = []
	for x in rest:
		names.append(UiText.t("hunt.mark_" + String(x)))
	return s + clue_tx("other") % clue_tx("or").join(names)


## 轴的层数按**总量**折（至少 1 层），减去已经落下的 —— 分两档落不会因为各自取整少一层
static func _more_stacks(st: Dictionary, axis: StringName, total_percent: int) -> int:
	var want := layers_for(axis, total_percent)
	var had := int(st.get("stacks", 0))
	st["stacks"] = want
	return maxi(0, want - had)


## 累计 [param total_percent] 成在 [param axis] 上折成几层（至少 1 层，按每层幅度四舍五入）。
## QA-Hunt-Split：神坛说明照这个写实际效果（攻击节奏每层 3%：10% → 3 层 = 9%，20% → 7 层 = 21%）
static func layers_for(axis: StringName, total_percent: int) -> int:
	return maxi(1, roundi(float(total_percent) / float(StatAxes.info(axis).get("step", 1.0))))


## [param axis] 每层幅度（%）
static func step_of(axis: StringName) -> float:
	return float(StatAxes.info(axis).get("step", 1.0))


## 到第 [param stage] 档时这个标记一共削弱几成
func _total(m: StringName, stage: int) -> int:
	var hi := exposed2 if m == EXPOSED else weaken2
	var lo := exposed1 if m == EXPOSED else weaken1
	if stage >= 2:
		return hi
	return lo


func describe() -> String:
	return UiText.t("fx.hunt_dismantle")
