## 388：神的牌「满足条件才入池」（牌表 `when`）里写死在代码里的那几条 —— [method LevelModule.register_when] 没登记的 key 来这里找
class_name GodWhen
extends RefCounted

## 日神【永日不落】：黑夜时长到 0
const SUN_NIGHT_ZERO := &"sun_night_zero"
## 日神【永夜难明】：白昼时长到 0
const SUN_DAY_ZERO := &"sun_day_zero"
## 396 蛮神【献祭】：剩余体力大于扣的那几点，且还有质变牌可选
const BRUTE_SACRIFICE := &"brute_sacrifice"
## GAMBLER-03 赌徒【加注】【大赌局】
const GAMBLER_RAISE := &"gambler_raise"
const GAMBLER_HIGH := &"gambler_high"
## COLLECTOR-07 收藏家【加开一列】【增设一排】：柜子还没到棋盘那条边
const CASE_COLUMN := &"collector_column"
const CASE_ROW := &"collector_row"
const CollectorCase := preload("res://core/run/roles/collector_case.gd")
## SKILL-HUNDRED-01【百器成招】：棋盘上有东西能拿来出招
const SKILL_HUNDRED := &"skill_hundred"
## SKILL-HUNDRED-02 三张专精
const SKILL_JUGGLE := &"skill_juggle"
const SKILL_HEAVY := &"skill_heavy"
const SKILL_HOLD := &"skill_hold"
const GamblerTable := preload("res://core/run/roles/gambler_table.gd")


static func met(key: StringName, lv: LevelModule) -> bool:
	match key:
		SUN_NIGHT_ZERO:
			return SunCyclePerk.durations(lv).y <= 0.0
		SUN_DAY_ZERO:
			return SunCyclePerk.durations(lv).x <= 0.0
		BRUTE_SACRIFICE:
			return BruteRagePerk.can_sacrifice(lv)
		GAMBLER_RAISE:
			return GamblerTable.card_ready(lv.run_state(), false)
		GAMBLER_HIGH:
			return GamblerTable.card_ready(lv.run_state(), true)
		CASE_COLUMN:
			return CollectorCase.can_grow(lv.run_state(), false)
		CASE_ROW:
			return CollectorCase.can_grow(lv.run_state(), true)
		SKILL_HUNDRED:
			return SkillHundredPerk.ready_for(lv.run_state())
		SKILL_JUGGLE:
			return SkillHundredPerk.spec_ready(SkillHundredPerk.JUGGLE, lv.run_state())
		SKILL_HEAVY:
			return SkillHundredPerk.spec_ready(SkillHundredPerk.HEAVY, lv.run_state())
		SKILL_HOLD:
			return SkillHundredPerk.spec_ready(SkillHundredPerk.HOLD, lv.run_state())
	return false
