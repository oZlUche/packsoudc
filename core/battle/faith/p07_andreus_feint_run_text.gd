## P07-L1-09：安德烈乌斯「先手准备」（A1）与 01S4（A2）的战记字。在战斗层，战记（[BattleNarrator]）用它；只认载荷里的字符串
## （effect / act / why），不认识一局的类（开场效果在 core/run/faith 的 P07AndreusOpenerEffect）。
## A1 写：先手加的那一下（第几次、加多少）、中断（为什么、掉了多少）、用完、被挡下退回一次。开场那条不写。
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
}

const END_KEYS := {"hit": "end_hit", "dot": "end_dot", "other": "end_other", "cost": "end_cost", "hp_lower": "end_seen", "done": "end_done"}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是要写的那几条
static func handles(p: Dictionary) -> bool:
	if String(p.get("effect", "")) != KEY:
		return false
	match String(p.get("act", "")):
		"prep", "prep_end":
			return true
		"undo":
			return int(p.get("prep", 0)) > 0
	return false


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(snappedf(StatMath.to_float(v), 0.01))


## 战记的一句（[param name_of] uid → 道具名）。不写的返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
	if not handles(p):
		return ""
	match String(p.get("act", "")):
		"prep":
			return tx("prep") % [String(name_of.call(int(p.get("uid", 0)))), int(p.get("n", 0)), int(p.get("bonus", 0))]
		"prep_end":
			var key := String(END_KEYS.get(String(p.get("why", "")), "end_other"))
			return tx(key) if key == "end_done" else tx(key) % num(int(p.get("amount", 0)))
		"undo":
			return tx("undo")
	return ""
