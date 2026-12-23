## P07-L1-09：安德烈乌斯「先手准备」（A1）与 01S4（A2）的战记字。在战斗层，战记（[BattleNarrator]）用它；只认载荷里的字符串
## （effect / act / why），不认识一局的类（开场效果在 core/run/faith 的 P07AndreusOpenerEffect）。
## A1 写：先手加的那一下（第几次、加多少）、中断（为什么、掉了多少）、用完、被挡下退回一次。开场那条不写。
## A2 写（01S4，玩家看到的字暂写「假退」）：扣住哪件到几秒、放手（来袭掉没掉血）、那一下多多少、作废（没打中 / 缺耐 / 战斗先结束）、没生效的原因。
class_name P07AndreusFeintRunText
extends RefCounted

## 开场效果的战记 effect（二线 L2-03 P07AndreusOpener.KEY）
const KEY := "p07_andreus_opener"

const TEXT := {
	"prep": {"zh": "先手准备：%s第 %d 次命中多 %d。", "en": "First Strike: %s's hit %d deals %d more."},
	"end_hit": {"zh": "先手准备中断：受到攻击，失去 %s 生命。", "en": "First Strike interrupted: an attack took %s Health."},
	"end_dot": {"zh": "先手准备中断：持续伤害失去 %s 生命。", "en": "First Strike interrupted: damage over time took %s Health."},
	"end_other": {"zh": "先手准备中断：失去 %s 生命。", "en": "First Strike interrupted: lost %s Health."},
	"end_cost": {"zh": "先手准备中断：付出 %s 生命。", "en": "First Strike interrupted: paid %s Health."},
	"end_seen": {"zh": "先手准备中断：生命少了 %s。", "en": "First Strike interrupted: Health went down by %s."},
	"end_done": {"zh": "先手准备用完：三次加伤都已打出。", "en": "First Strike spent: all three bonuses landed."},
	"undo": {"zh": "这一下被挡下，先手准备退回一次。", "en": "That hit was stopped. First Strike gives the bonus back."},
	# A2
	"hold": {"zh": "假退：扣住%s，等敌人先出手，最晚第 %s 秒。", "en": "Feint: %s is held until the foe strikes, %s s at the latest."},
	"go_hit": {"zh": "假退放手：来袭失去 %s 生命，%s马上出手。", "en": "Feint released: the attack took %s Health, %s strikes now."},
	"go_safe": {"zh": "假退放手：来袭没有掉血，%s马上出手。", "en": "Feint released: the attack took no Health, %s strikes now."},
	"hit": {"zh": "假退：%s这一下多 %d。", "en": "Feint: %s deals %d more."},
	"hit_time": {"zh": "假退：没等到来袭，%s到点出手，多 %d。", "en": "Feint: no attack came, %s strikes on time, %d more."},
	"fail_no_hit": {"zh": "假退作废：%s这一下没有打中。", "en": "Feint expired: %s did not land a hit."},
	"fail_short": {"zh": "假退作废：%s耐力不够，没有出手。", "en": "Feint expired: %s lacked Stamina and did not strike."},
	"fail_other": {"zh": "假退作废：%s没有出手。", "en": "Feint expired: %s did not strike."},
	"lapse": {"zh": "假退作废：战斗结束时%s还没出手。", "en": "Feint expired: the fight ended before %s struck."},
	"closed": {"zh": "假退没有生效：%s%s", "en": "Feint did not work: %s %s"},
	"w_no_item": {"zh": "已经不在背包里。", "en": "is no longer in the bag."},
	"w_not_weapon": {"zh": "不是武器。", "en": "is not a weapon."},
	"w_called": {"zh": "要靠别的东西带动才出手。", "en": "only strikes when something else calls it."},
	"w_passive": {"zh": "不会自己出手。", "en": "never strikes on its own."},
	"w_not_timed": {"zh": "不是按间隔出手。", "en": "does not strike on a timer."},
	"w_locked": {"zh": "这一场已经抢先。", "en": "this fight already has a rush."},
}

## 01S4 的牌号（没生效那条按它认）
const FEINT := "01S4"

const END_KEYS := {"hit": "end_hit", "dot": "end_dot", "other": "end_other", "cost": "end_cost", "hp_lower": "end_seen", "done": "end_done"}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是要写的那几条
static func handles(p: Dictionary) -> bool:
	if String(p.get("effect", "")) != KEY:
		return false
	match String(p.get("act", "")):
		"prep", "prep_end", "feint_hold", "feint_go", "feint_hit", "feint_fail", "feint_lapse":
			return true
		"undo":
			return int(p.get("prep", 0)) > 0 or int(p.get("feint", 0)) > 0
		"closed":
			return String(p.get("card", "")) == FEINT
	return false


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(snappedf(StatMath.to_float(v), 0.01))


## 战记的一句（[param name_of] uid → 道具名）。不写的返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
	if not handles(p):
		return ""
	var who := String(name_of.call(int(p.get("uid", 0))))
	match String(p.get("act", "")):
		"prep":
			return tx("prep") % [who, int(p.get("n", 0)), int(p.get("bonus", 0))]
		"prep_end":
			var key := String(END_KEYS.get(String(p.get("why", "")), "end_other"))
			return tx(key) if key == "end_done" else tx(key) % num(int(p.get("amount", 0)))
		"undo":
			return tx("undo") if int(p.get("prep", 0)) > 0 else tx("fail_no_hit") % who
		"feint_hold":
			return tx("hold") % [who, num(int(p.get("until", 0)))]
		"feint_go":
			return tx("go_safe") % who if bool(p.get("safe", false)) else tx("go_hit") % [num(int(p.get("amount", 0))), who]
		"feint_hit":
			if String(p.get("by", "")) == "timeout":
				return tx("hit_time") % [who, int(p.get("bonus", 0))]
			return tx("hit") % [who, int(p.get("bonus", 0))]
		"feint_fail":
			match String(p.get("why", "")):
				"no_hit":
					return tx("fail_no_hit") % who
				"short":
					return tx("fail_short") % who if String(p.get("short", "")) == "stamina" else tx("fail_other") % who
			return tx("fail_other") % who
		"feint_lapse":
			return tx("lapse") % who
		"closed":
			var w := "w_" + String(p.get("why", ""))
			return tx("closed") % [who, tx(w) if TEXT.has(w) else tx("w_no_item")]
	return ""
