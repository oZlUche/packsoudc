## P07-L1-08 A2：安德烈乌斯「抢先一步」的战记字。在战斗层，战记（[BattleNarrator]）用它；只认载荷里的字符串
## （effect / act / card / why），不认识一局的类（开场效果在 core/run/faith 的 P07AndreusOpenerEffect）。
## 只写抢先那一条（哪件、从几秒提前到几秒）和它没生效的原因；其余开场记录不写。
class_name P07AndreusRushRunText
extends RefCounted

## 开场效果的战记 effect（二线 L2-03 P07AndreusOpener.KEY）
const KEY := "p07_andreus_opener"
## 抢先一步的牌
const RUSH := "01S1"

const TEXT := {
	"rush": {"zh": "抢先一步：%s第一次出手从 %s 秒提前到 %s 秒。", "en": "Rush: %s's first strike moves from %s s to %s s."},
	"closed": {"zh": "抢先一步没有生效：%s%s", "en": "Rush did not work: %s %s"},
	"w_no_item": {"zh": "已经不在背包里。", "en": "is no longer in the bag."},
	"w_not_weapon": {"zh": "不是武器。", "en": "is not a weapon."},
	"w_called": {"zh": "要靠别的东西带动才出手。", "en": "only strikes when something else calls it."},
	"w_passive": {"zh": "不会自己出手。", "en": "never strikes on its own."},
	"w_not_timed": {"zh": "不是按间隔出手。", "en": "does not strike on a timer."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是要写的那几条
static func handles(p: Dictionary) -> bool:
	if String(p.get("effect", "")) != KEY:
		return false
	var act := String(p.get("act", ""))
	return act == "rush" or (act == "closed" and String(p.get("card", "")) == RUSH)


## 定点秒写成玩家看的数（两位小数以内）
static func sec(v: int) -> String:
	return TextTemplate.num(snappedf(StatMath.to_float(v), 0.01))


## 战记的一句（[param name_of] uid → 道具名）。不写的返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
	if not handles(p):
		return ""
	var who := String(name_of.call(int(p.get("uid", 0))))
	if String(p.get("act", "")) == "rush":
		return tx("rush") % [who, sec(int(p.get("from", 0))), sec(int(p.get("to", 0)))]
	var w := "w_" + String(p.get("why", ""))
	return tx("closed") % [who, tx(w) if TEXT.has(w) else tx("w_no_item")]
