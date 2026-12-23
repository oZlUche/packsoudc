## P07-L1-10：蛮神「压怒」实战线索那条战记的字。在战斗层，战记（[BattleNarrator]）和局内都用它；
## A2 另写压怒本身那几条（二线 L2-04 的 P07BruteDelayEffect，effect = [constant DELAY_KEY]）：压下、暂存的生效、没来得及生效、
## 延后层改变的那一击、没有开始的原因；逐击对照、散去、开合不写（裁定第 5 条：只写一次转入，暂存分离不写散去）。
## 只认载荷里的字符串和数，不认识一局的类（线索规则在 core/run/p07 的 P07BruteDelayRunClue，压怒在 core/run/faith 的 P07BruteDelay）。
class_name P07BruteDelayRunText
extends RefCounted

## 线索那条战记的 effect（core/run/p07 的线索规则写）
const CLUE_KEY := "p07_brute_clue"
## 压怒那几条战记的 effect（二线 L2-04 P07BruteDelay.KEY）
const DELAY_KEY := "p07_brute_delay"
## 怒气的状态 id（[BruteRage.BUFF_ID]）：暂存的生效那一刻，怒气规则自己补上的层数不另写获得
const RAGE_BUFF := "brute_rage"

const TEXT := {
	"clue_log": {"zh": "%s：失去 %s 生命，得 %d 层怒气，%s 秒散去。", "en": "%s: lost %s Health, gained %d Rage stacks, gone at %s s."},
	"src_hit": {"zh": "敌方攻击", "en": "Enemy attack"},
	"src_dot": {"zh": "持续伤害", "en": "Damage over time"},
	"hits": {"zh": "期间出手 %d 次，最后一下是%s %s 秒。", "en": " Struck %d times meanwhile, the last by %s at %s s."},
	"no_hit": {"zh": "期间没有出手。", "en": " No strike meanwhile."},
	"next": {"zh": "散去后，%s到 %s 秒才出手。", "en": " After it was gone, %s struck at %s s."},
	"no_next": {"zh": "散去后再没有出手。", "en": " No strike after it was gone."},
	"ended": {"zh": "没散去战斗就结束了。", "en": " The fight ended before it was gone."},
	"split": {"zh": "压怒：这一笔 %d 层先给 %d 层，%d 层暂存到 %s 秒。", "en": "Held Rage: of these %d stacks, %d now and %d held until %s s."},
	"enter": {"zh": "暂存的 %d 层怒气生效。", "en": "%d held Rage stacks activate."},
	"lapse_dead": {"zh": "暂存的 %d 层怒气没来得及生效：已倒下。", "en": "The %d held Rage stacks never activated: already down."},
	"lapse_end": {"zh": "暂存的 %d 层怒气没来得及生效：战斗结束。", "en": "The %d held Rage stacks never activated: the fight ended."},
	"found": {"zh": "暂存的怒气让%s这一下按层多算 %s。", "en": "Held Rage: %s's hit counted %s more from stacks."},
	"closed": {"zh": "压怒没有开始：%s", "en": "Held Rage did not start: %s"},
	"w_refresh": {"zh": "挨打会让怒气重新计时。", "en": "Rage restarts its clock on every hit."},
	"w_linger": {"zh": "怒气散去会再给怒气。", "en": "Rage comes back when a batch ends."},
	"w_capped": {"zh": "怒气有层数上限。", "en": "Rage has a stack cap."},
	"w_other": {"zh": "这一场的怒气不能压。", "en": "This fight's Rage can't be held."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是压怒线索 / 压怒本身的战记
static func handles(p: Dictionary) -> bool:
	var e := String(p.get("effect", ""))
	return e == CLUE_KEY or e == DELAY_KEY


## 暂存的生效那一刻（[param p] 是 enter 那条）：补上的层数
static func enter_stacks(p: Dictionary) -> int:
	return int(p.get("n", 0)) if String(p.get("effect", "")) == DELAY_KEY and String(p.get("act", "")) == "enter" else 0


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(StatMath.to_float(v))


## 战记的一句（[param name_of] uid → 本方道具名）。不是线索返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
	if String(p.get("effect", "")) == DELAY_KEY:
		return _delay_text(p, name_of)
	if not handles(p):
		return ""
	var src := tx("src_hit") if String(p.get("src", "")) == "hit" else tx("src_dot")
	var out := tx("clue_log") % [src, num(int(p.get("amount", 0))), int(p.get("n", 0)), num(int(p.get("end", 0)))]
	var hits: Array = p.get("hits", [])
	if hits.is_empty():
		out += tx("no_hit")
	else:
		var last: Array = hits[hits.size() - 1]
		out += tx("hits") % [hits.size(), name_of.call(int(last[0])), num(int(last[1]))]
	if not bool(p.get("gone", false)):
		return out + tx("ended")
	var nx: Array = p.get("next", [])
	if nx.size() >= 2:
		return out + tx("next") % [name_of.call(int(nx[0])), num(int(nx[1]))]
	return out + tx("no_next")


## 压怒本身那几条（不写的返回空串）
static func _delay_text(p: Dictionary, name_of: Callable) -> String:
	match String(p.get("act", "")):
		"split":
			return tx("split") % [int(p.get("n", 0)), int(p.get("now", 0)), int(p.get("later", 0)), num(int(p.get("due", 0)))]
		"enter":
			return tx("enter") % int(p.get("n", 0))
		"lapse":
			return tx("lapse_dead" if String(p.get("why", "")) == "dead" else "lapse_end") % int(p.get("later", 0))
		"found":
			return tx("found") % [name_of.call(int(p.get("uid", 0))), num(int(p.get("delta", 0)))]
		"closed":
			var why := String(p.get("why", ""))
			return tx("closed") % (tx("w_" + why) if why in ["refresh", "linger", "capped"] else tx("w_other"))
	return ""
