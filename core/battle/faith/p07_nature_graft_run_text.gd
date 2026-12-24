## P07-L1-11：自然「接枝」实战线索那条战记的字。在战斗层，战记（[BattleNarrator]）和局内都用它；
## 只认载荷里的字符串和数（effect / reason / rated / actual / n / move），不认识一局的类（线索规则在 core/run/p07 的 P07NatureGraftRunClue）。
## A2：接枝本身（二线 L2-05 的 P07NatureGraftEffect，effect = [constant GRAFT_KEY]）的转出、对手没接住、没有对象、对手不受枯萎各一句；其余几条（开场、收尾、只一层）不写。
class_name P07NatureGraftRunText
extends RefCounted

## 线索那条战记的 effect（core/run/p07 的线索规则写）
const CLUE_KEY := "p07_nature_clue"
## 接枝本身那几条战记的 effect（= P07NatureGraft.KEY，战斗层不认识那个类，测试核两者相同）
const GRAFT_KEY := "p07_nature_graft"

const TEXT := {
	"clue_log": {"zh": "%s：额定 %s，实回 %s，本笔新生 %d 层。接枝会让出 %d 层。", "en": "%s: rated %s, restored %s, %d Renewal stacks from it. Graft would give %d away."},
	"src_heal": {"zh": "治疗", "en": "Heal"},
	"src_regen": {"zh": "回复", "en": "Regeneration"},
	"graft": {"zh": "接枝：本笔新生 %d 层，自留 %d 层，%d 层转给对手化作枯萎。", "en": "Graft: of these %d Renewal stacks you keep %d. %d go to the foe as Wither."},
	"not_taken": {"zh": "对手没有接住转去的 %d 层枯萎。", "en": "The foe took none of the %d Wither stacks."},
	"immune": {"zh": "对手不受枯萎，接枝没有转出。", "en": "The foe is immune to Wither. Nothing was grafted."},
	"no_target": {"zh": "接枝没有对象：新生照常留下。", "en": "Graft had no one to take it: the Renewal stays."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## 是不是接枝线索或接枝本身的战记
static func handles(p: Dictionary) -> bool:
	var effect := String(p.get("effect", ""))
	return effect == CLUE_KEY or effect == GRAFT_KEY


## 定点数写成玩家看的数
static func num(v: int) -> String:
	return TextTemplate.num(StatMath.to_float(v))


## 治疗 / 回复
static func src_text(reason: String) -> String:
	return tx("src_regen") if reason == "regen" else tx("src_heal")


## 战记的一句。不是线索、或接枝里不写的那几条，返回空串
static func log_text(p: Dictionary) -> String:
	if not handles(p):
		return ""
	if String(p.get("effect", "")) == GRAFT_KEY:
		return _graft_text(p)
	return tx("clue_log") % [src_text(String(p.get("reason", ""))), num(int(p.get("rated", 0))), num(int(p.get("actual", 0))),
		int(p.get("n", 0)), int(p.get("move", 0))]


## 接枝本身的一句：转出（自留 / 转给对手）、对手没接住、没有对象；其余不写（对手接住的枯萎由状态那一行写）
static func _graft_text(p: Dictionary) -> String:
	match String(p.get("act", "")):
		"graft":
			return tx("graft") % [int(p.get("n", 0)), int(p.get("keep", 0)), int(p.get("move", 0))]
		"not_taken":
			return tx("not_taken") % int(p.get("move", 0))
		"skip":
			if String(p.get("why", "")) == "no_target":
				return tx("no_target")
			if String(p.get("why", "")) == "immune":
				return tx("immune")
	return ""
