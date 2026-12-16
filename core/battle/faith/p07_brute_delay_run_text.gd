## P07-L1-10：蛮神「压怒」实战线索那条战记的字。在战斗层，战记（[BattleNarrator]）和局内都用它；
## 只认载荷里的字符串和数（effect / src / n / t0 / end / hits / next / gone），不认识一局的类（线索规则在 core/run/p07 的 P07BruteDelayRunClue）。
class_name P07BruteDelayRunText
extends RefCounted

## 线索那条战记的 effect（core/run/p07 的线索规则写）
const CLUE_KEY := "p07_brute_clue"

const TEXT := {
	"clue_log": {"zh": "%s：失去 %s 生命，得 %d 层怒气，%s 秒散去。", "en": "%s: lost %s Health, gained %d Rage stacks, gone at %s s."},
	"src_hit": {"zh": "敌方攻击", "en": "Enemy attack"},
	"src_dot": {"zh": "持续伤害", "en": "Damage over time"},
	"hits": {"zh": "期间出手 %d 次，最后一下是%s %s 秒。", "en": " Struck %d times meanwhile, the last by %s at %s s."},
	"no_hit": {"zh": "期间没有出手。", "en": " No strike meanwhile."},
	"next": {"zh": "散去后，%s到 %s 秒才出手。", "en": " After it was gone, %s struck at %s s."},
	"no_next": {"zh": "散去后再没有出手。", "en": " No strike after it was gone."},
	"ended": {"zh": "没散去战斗就结束了。", "en": " The fight ended before it was gone."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是压怒线索的战记
static func handles(p: Dictionary) -> bool:
	return String(p.get("effect", "")) == CLUE_KEY


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(StatMath.to_float(v))


## 战记的一句（[param name_of] uid → 本方道具名）。不是线索返回空串
static func log_text(p: Dictionary, name_of: Callable) -> String:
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
