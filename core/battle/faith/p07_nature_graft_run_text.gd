## P07-L1-11：自然「接枝」实战线索那条战记的字。在战斗层，战记（[BattleNarrator]）和局内都用它；
## 只认载荷里的字符串和数（effect / reason / rated / actual / n / move），不认识一局的类（线索规则在 core/run/p07 的 P07NatureGraftRunClue）。
class_name P07NatureGraftRunText
extends RefCounted

## 线索那条战记的 effect（core/run/p07 的线索规则写）
const CLUE_KEY := "p07_nature_clue"

const TEXT := {
	"clue_log": {"zh": "%s：额定 %s，实回 %s，本笔新生 %d 层。接枝会让出 %d 层。", "en": "%s: rated %s, restored %s, %d Renewal stacks from it. Graft would give %d away."},
	"src_heal": {"zh": "治疗", "en": "Heal"},
	"src_regen": {"zh": "回复", "en": "Regeneration"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是接枝线索的战记
static func handles(p: Dictionary) -> bool:
	return String(p.get("effect", "")) == CLUE_KEY


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(StatMath.to_float(v))


## 治疗 / 回复
static func src_text(reason: String) -> String:
	return tx("src_regen") if reason == "regen" else tx("src_heal")


## 战记的一句。不是线索返回空串
static func log_text(p: Dictionary) -> String:
	if not handles(p):
		return ""
	return tx("clue_log") % [src_text(String(p.get("reason", ""))), num(int(p.get("rated", 0))), num(int(p.get("actual", 0))),
		int(p.get("n", 0)), int(p.get("move", 0))]
