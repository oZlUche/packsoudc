## P07-L1-12：技巧「让手」战记的字与原因。在战斗层，战记（[BattleNarrator]）、战前屏与局内都用它；
## 只认载荷里的字符串（effect / act / why），不认识一局的类（规则在 core/run/faith 的 P07SkillYield，本局在 core/run/p07 的 P07SkillYieldRun）。
class_name P07SkillYieldRunText
extends RefCounted

## 让手那几条战记的 effect（二线 L2-06 P07SkillYield.KEY）
const KEY := "p07_skill_yield"
## 开打时一对不成立的原因（L2-06 PAIR_REASONS）：「没有开」那条已经说过，结束那条不再重复
const PAIR_WHY: Array[String] = ["same_item", "missing", "not_weapon", "not_cooldown", "not_auto", "not_plain", "order", "no_skill"]

const TEXT := {
	"l_open": {"zh": "让手：%s 让给 %s。", "en": "Yield: %s gives way to %s."},
	"l_closed": {"zh": "让手没有开：%s。", "en": "Yield is off: %s."},
	"l_yield": {"zh": "%s让出这一次（耐力 %s，两件要 %s + %s），下次就绪 %s 秒。", "en": "%s gives way once (Stamina %s, the two need %s + %s), ready again at %s s."},
	"l_found": {"zh": "%s接手出手，实付 %s 耐力，剩 %s。", "en": "%s takes the turn, paying %s Stamina, %s left."},
	"l_missed": {"zh": "%s没有接着出手。", "en": "%s didn't take the turn."},
	"l_end": {"zh": "这一场没有让手：%s。", "en": "No yield this fight: %s."},
	# QA-Skill-Log（L1-12 A2）：两件同名时战记里的写法 —— 开战时格位；旧记录没有格位写让出方 / 接手方
	"n_at": {"zh": "%s（%d, %d）", "en": "%s (%d, %d)"},
	"n_yielder": {"zh": "%s（让出方）", "en": "%s (giving way)"},
	"n_receiver": {"zh": "%s（接手方）", "en": "%s (taking the turn)"},
	# 为什么不行 / 为什么没让
	"w_same_item": {"zh": "两件是同一件", "en": "Both are the same item"},
	"w_missing": {"zh": "不在背包里", "en": "Not in the bag"},
	"w_not_weapon": {"zh": "不是武器", "en": "Not a weapon"},
	"w_not_cooldown": {"zh": "不按冷却自己出手", "en": "Doesn't strike on its own cooldown"},
	"w_not_auto": {"zh": "已停止自主出手", "en": "Has stopped striking on its own"},
	"w_not_plain": {"zh": "消耗不只是耐力", "en": "Costs more than Stamina"},
	"w_order": {"zh": "让出的那件要排在前面", "en": "The one giving way must come first"},
	"w_no_skill": {"zh": "没有【连击】", "en": "No [Combo]"},
	"w_not_together": {"zh": "两件没有同时就绪", "en": "The two were never ready at once"},
	"w_third": {"zh": "同一刻还有别的出手要耐力", "en": "Something else needed Stamina at that moment"},
	"w_zero_cost": {"zh": "有一件不耗耐力", "en": "One of them costs no Stamina"},
	"w_short_yielder": {"zh": "耐力不够让出的那件", "en": "Not enough Stamina for the one giving way"},
	"w_short_receiver": {"zh": "耐力不够接手的那件", "en": "Not enough Stamina for the one taking the turn"},
	"w_both_afford": {"zh": "耐力够两件一起出手", "en": "Stamina covered both"},
	"w_used": {"zh": "这一场已经让过一次", "en": "Already used this fight"},
	"w_missed": {"zh": "接手的那件没有出手", "en": "The one taking the turn didn't strike"},
	"w_other": {"zh": "这一场不算", "en": "Doesn't count this fight"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是让手的战记
static func handles(p: Dictionary) -> bool:
	return String(p.get("effect", "")) == KEY


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(StatMath.to_float(v))


## 定点秒写两位小数（裁定 4：原始时间留在明细里）
static func secs(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


## 为什么不行 / 为什么没让（L2-06 的原因）
static func why_text(why: String) -> String:
	return tx("w_" + why) if TEXT.has("w_" + why) else tx("w_other")


## 开 / 没开那一行定下这一场两件在战记里的叫法（uid → 名）：异名照旧；同名按载荷里开战时的格位（y_at / r_at），
## 没有格位（旧记录、演练）写让出方 / 接手方。不是让手的开 / 没开行给空表
static func labels(p: Dictionary, name_of: Callable) -> Dictionary:
	if not handles(p) or not (String(p.get("act", "")) in ["open", "closed"]):
		return {}
	var y := int(p.get("yielder", 0))
	var r := int(p.get("receiver", 0))
	if y == 0 or r == 0 or y == r:
		return {}
	var ny := String(name_of.call(y))
	var nr := String(name_of.call(r))
	if ny != nr:
		return {}
	var ya: Variant = p.get("y_at", null)
	var ra: Variant = p.get("r_at", null)
	if ya is Array and ra is Array and (ya as Array).size() == 2 and (ra as Array).size() == 2 and ya != ra:
		return {y: tx("n_at") % [ny, int(ya[0]), int(ya[1])], r: tx("n_at") % [nr, int(ra[0]), int(ra[1])]}
	return {y: tx("n_yielder") % ny, r: tx("n_receiver") % nr}


## 战记的一句（[param name_of] uid → 道具名）。不写的（逐刻的「没让」、让过之后的结束）返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
	if not handles(p):
		return ""
	match String(p.get("act", "")):
		"open":
			return tx("l_open") % [name_of.call(int(p.get("yielder", 0))), name_of.call(int(p.get("receiver", 0)))]
		"closed":
			return tx("l_closed") % why_text(String(p.get("why", "")))
		"yield":
			return tx("l_yield") % [name_of.call(int(p.get("yielder", 0))), num(int(p.get("have", 0))), num(int(p.get("ny", 0))), num(int(p.get("nr", 0))),
				secs(int(p.get("next", 0)))]
		"found":
			return tx("l_found") % [name_of.call(int(p.get("receiver", 0))), num(int(p.get("paid", 0))), num(int(p.get("left", 0)))]
		"missed":
			return tx("l_missed") % name_of.call(int(p.get("receiver", 0)))
		"end":
			var why := String(p.get("why", ""))
			if bool(p.get("used", false)) or PAIR_WHY.has(why):
				return ""
			return tx("l_end") % why_text(why)
	return ""
